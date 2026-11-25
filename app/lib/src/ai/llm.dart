// Small model-neutral chat types + the Firebase AI Logic backend.
// The Jarvis loop only sees these types, so tests use a fake backend.
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart' as fai;
import 'package:flutter/foundation.dart';

class ToolCall {
  const ToolCall(this.name, this.args);
  final String name;
  final Map<String, Object?> args;
}

/// One message in the conversation.
class Msg {
  const Msg.user(this.text) : role = 'user', calls = const [], results = const [];
  const Msg.model(this.text, this.calls) : role = 'model', results = const [];
  const Msg.tool(this.results) : role = 'tool', text = null, calls = const [];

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
  /// The model that answered last (null = none yet / offline). The Jarvis
  /// screen shows it.
  final ValueNotifier<String?> active = ValueNotifier<String?>(null);

  /// True after a connection check found no working model (the screen then
  /// says "offline answers" with a retry button instead of "connecting…").
  final ValueNotifier<bool> unreachable = ValueNotifier<bool>(false);

  /// Called at app start: finds a working model before the first question.
  Future<String?> warmUp() async => null;

  Future<LlmTurn> chat(List<Msg> history);

  /// One image + prompt -> JSON text (disease finder).
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema);
}

/// Gemini through Firebase AI Logic (no API key in the app; App Check protects it).
/// Tries the models in order: a busy (503) or quota error moves to the next one.
class FirebaseLlmBackend extends LlmBackend {
  FirebaseLlmBackend({
    required this.systemPrompt,
    required this.toolsJson,
    // All three: "billing not required" (Firebase AI Logic models page,
    // checked 2026-11-24). Lite first: fast, and it passed the Tamil Q&A set
    // while 3.8-flash was answering 503 busy.
    this.models = const ['gemini-3.5-flash-lite', 'gemini-3.8-flash', 'gemini-4-hydrogen'],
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
        enumValues: (p['enum'] as List).cast<String>(),
        description: d,
      ),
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
        _ => fai.Content('user', [for (final (name, res) in m.results) fai.FunctionResponse(name, res)]),
      },
  ];

  late final ModelRotation _rotation = ModelRotation(
    models,
    onActive: (m) {
      active.value = m;
      unreachable.value = false;
    },
  );

  /// A model that hangs is abandoned after this and the next one is tried.
  static const chatTimeout = Duration(seconds: 20);
  static const visionTimeout = Duration(seconds: 60);

  /// Tiny request to each model in turn until one answers (no tools, 1 token).
  @override
  Future<String?> warmUp() async {
    final m = await _rotation.probe(
      (m) => _model(
        m,
        tools: false,
        config: fai.GenerationConfig(maxOutputTokens: 4, temperature: 0),
      ).generateContent([fai.Content.text('Reply OK')]).timeout(const Duration(seconds: 10)),
    );
    if (m == null && active.value == null) unreachable.value = true;
    return m;
  }

  Future<T> _withFallback<T>(Future<T> Function(String model) run) => _rotation.run(run);

  @override
  Future<LlmTurn> chat(List<Msg> history) => _withFallback((name) async {
    final res = await _model(name).generateContent(toContents(history)).timeout(chatTimeout);
    final calls = [for (final c in res.functionCalls) ToolCall(c.name, Map<String, Object?>.from(c.args))];
    return LlmTurn(text: calls.isEmpty ? res.text : null, calls: calls);
  });

  @override
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema) =>
      _withFallback((name) async {
        final res =
            await _model(
                  name,
                  tools: false,
                  config: fai.GenerationConfig(responseMimeType: 'application/json', temperature: 0.2),
                )
                .generateContent([
                  fai.Content.multi([
                    fai.TextPart('$prompt\n\nReturn JSON matching this schema:\n${jsonEncode(schema)}'),
                    fai.InlineDataPart('image/jpeg', jpeg),
                  ]),
                ])
                .timeout(visionTimeout);
        return res.text ?? '{}';
      });
}

/// Tries models in order. A model that fails (busy 503, quota 429, ...) is
/// skipped for [cooldown], so the next questions don't wait on it again.
/// If every model is cooling down, they are all tried anyway (oldest first).
class ModelRotation {
  ModelRotation(
    this.models, {
    this.cooldown = const Duration(minutes: 5),
    DateTime Function()? clock,
    this.onActive,
  }) : _clock = clock ?? DateTime.now;

  final List<String> models;
  final void Function(String model)? onActive;

  /// Last model that worked: tried first next time ("stick with what works").
  String? preferred;
  final Duration cooldown;
  final DateTime Function() _clock;
  final _busyUntil = <String, DateTime>{};

  /// Models to try now: ready ones first (in priority order), then cooling ones.
  List<String> order() {
    final now = _clock();
    bool ready(String m) => !(_busyUntil[m]?.isAfter(now) ?? false);
    final cooling = [
      for (final m in models)
        if (!ready(m)) m,
    ]..sort((a, b) => _busyUntil[a]!.compareTo(_busyUntil[b]!));
    final readyList = [
      for (final m in models)
        if (ready(m)) m,
    ];
    final p = preferred;
    if (p != null && readyList.remove(p)) readyList.insert(0, p);
    return [...readyList, ...cooling];
  }

  void _ok(String m) {
    _busyUntil.remove(m);
    preferred = m;
    onActive?.call(m);
  }

  /// App start: ping models in order; the first that answers becomes
  /// [preferred]. Returns it, or null if none answered (offline mode).
  Future<String?> probe(Future<Object?> Function(String model) ping) async {
    for (final m in order()) {
      try {
        await ping(m);
        _ok(m);
        return m;
      } catch (_) {
        _busyUntil[m] = _clock().add(cooldown);
      }
    }
    return null;
  }

  Future<T> run<T>(Future<T> Function(String model) call) async {
    Object? last;
    for (final m in order()) {
      try {
        final r = await call(m);
        _ok(m);
        return r;
      } catch (e) {
        last = e;
        _busyUntil[m] = _clock().add(cooldown);
      }
    }
    throw last ?? StateError('no model');
  }
}
