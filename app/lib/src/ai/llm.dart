// Small model-neutral chat types + the Firebase AI Logic backend.
// The Jarvis loop only sees these types, so tests use a fake backend.
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart' as fai;

class ToolCall {
  const ToolCall(this.name, this.args);
  final String name;
  final Map<String, Object?> args;
}

/// One message in the conversation.
class Msg {
  const Msg.user(this.text)
      : role = 'user',
        calls = const [],
        results = const [];
  const Msg.model(this.text, this.calls)
      : role = 'model',
        results = const [];
  const Msg.tool(this.results)
      : role = 'tool',
        text = null,
        calls = const [];

  final String role;
  final String? text;
  final List<ToolCall> calls;
  final List<(String, Map<String, Object?>)> results; // (tool name, result)
}

class LlmTurn {
  const LlmTurn({this.text, this.calls = const []});
  final String? text;
  final List<ToolCall> calls;
}

abstract class LlmBackend {
  Future<LlmTurn> chat(List<Msg> history);

  /// One image + prompt -> JSON text (disease finder).
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema);
}

/// Gemini through Firebase AI Logic (no API key in the app; App Check protects it).
/// Tries the models in order: a busy (503) or quota error moves to the next one.
class FirebaseLlmBackend implements LlmBackend {
  FirebaseLlmBackend({
    required this.systemPrompt,
    required this.toolsJson,
    this.models = const ['gemini-3.8-flash', 'gemini-3.5-flash-lite'],
  });

  final String systemPrompt;
  final Map<String, dynamic> toolsJson;
  final List<String> models;

  static fai.Schema _schema(Map<String, dynamic> p) {
    final d = p['description'] as String?;
    return switch (p['type']) {
      'integer' => fai.Schema.integer(description: d),
      'number' => fai.Schema.number(description: d),
      'boolean' => fai.Schema.boolean(description: d),
      _ when p['enum'] != null => fai.Schema.enumString(
          enumValues: (p['enum'] as List).cast<String>(), description: d),
      _ => fai.Schema.string(description: d),
    };
  }

  late final List<fai.FunctionDeclaration> _decls = [
    for (final t in (toolsJson['tools'] as List).cast<Map<String, dynamic>>())
      fai.FunctionDeclaration(
        t['name'] as String,
        t['description'] as String,
        parameters: {
          for (final e in (t['parameters'] as Map<String, dynamic>).entries)
            e.key: _schema(e.value as Map<String, dynamic>),
        },
        optionalParameters: [
          for (final k in (t['parameters'] as Map<String, dynamic>).keys)
            if (!((t['required'] as List?) ?? const []).contains(k)) k,
        ],
      ),
  ];

  fai.GenerativeModel _model(String name, {bool tools = true, fai.GenerationConfig? config}) =>
      fai.FirebaseAI.googleAI().generativeModel(
        model: name,
        systemInstruction: tools ? fai.Content.system(systemPrompt) : null,
        tools: tools ? [fai.Tool.functionDeclarations(_decls)] : null,
        generationConfig: config,
      );

  static List<fai.Content> toContents(List<Msg> history) => [
        for (final m in history)
          switch (m.role) {
            'user' => fai.Content.text(m.text ?? ''),
            'model' => fai.Content.model([
                if ((m.text ?? '').isNotEmpty) fai.TextPart(m.text!),
                for (final c in m.calls) fai.FunctionCall(c.name, c.args),
              ]),
            _ => fai.Content('user', [
                for (final (name, res) in m.results) fai.FunctionResponse(name, res),
              ]),
          },
      ];

  Future<T> _withFallback<T>(Future<T> Function(String model) run) async {
    Object? last;
    for (final m in models) {
      try {
        return await run(m);
      } catch (e) {
        last = e; // busy / quota / not found -> try the next model
      }
    }
    throw last ?? StateError('no model');
  }

  @override
  Future<LlmTurn> chat(List<Msg> history) => _withFallback((name) async {
        final res = await _model(name).generateContent(toContents(history));
        final calls = [
          for (final c in res.functionCalls)
            ToolCall(c.name, Map<String, Object?>.from(c.args)),
        ];
        return LlmTurn(text: calls.isEmpty ? res.text : null, calls: calls);
      });

  @override
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema) =>
      _withFallback((name) async {
        final res = await _model(
          name,
          tools: false,
          config: fai.GenerationConfig(
            responseMimeType: 'application/json',
            temperature: 0.2,
          ),
        ).generateContent([
          fai.Content.multi([
            fai.TextPart('$prompt\n\nReturn JSON matching this schema:\n${jsonEncode(schema)}'),
            fai.InlineDataPart('image/jpeg', jpeg),
          ]),
        ]);
        return res.text ?? '{}';
      });
}
