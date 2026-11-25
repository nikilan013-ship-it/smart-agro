// Jarvis conversation engine: user text -> Gemini with tools -> checked reply.
// - Multi-turn: keeps the history, so follow-ups refer to the last topic.
// - Facts only from tools; the number guard re-asks once, then falls back.
// - Any error (no internet, 403, quota) -> offline answer from the same data.
import 'jarvis_tools.dart';
import 'llm.dart';
import 'number_guard.dart';
import 'offline_jarvis.dart';

class JarvisReply {
  const JarvisReply(this.text, {required this.online, this.pumpSeconds, this.callAt, this.tools = const []});
  final String text;
  final bool online; // false = offline answer
  final int? pumpSeconds; // start_pump asked: UI must confirm with the owner
  final int? callAt; // schedule_call: the UI saves this call time
  final List<String> tools; // tools used (for the screen + tests)
}

class Jarvis {
  Jarvis({required this.backend, required this.snapshot, this.maxRounds = 5, this.keepMessages = 24});

  final LlmBackend? backend; // null = offline only
  final Future<JarvisData> Function() snapshot; // fresh data for every question
  final int maxRounds;
  final int keepMessages;

  final List<Msg> history = [];
  final List<Object?> _facts = []; // tool results + user words (number guard)

  /// Start a call: Jarvis already said [said] about [why], so follow-ups
  /// like "how do I fix it?" refer to it.
  void seedCall(String why, String said) {
    history.add(
      Msg.user(
        '(Mooligai Nanban phoned the owner because: $why. Continue this voice call. '
        'Keep answers short for speech.)',
      ),
    );
    history.add(Msg.model(said, const []));
    _facts.add(said);
  }

  Future<JarvisReply> ask(String question, {bool? tamil}) async {
    final tools = JarvisTools(await snapshot());
    final b = backend;
    if (b == null) return _offline(question, tools);

    final start = history.length;
    // Gemini sometimes answers Tamil to an English question: tag it.
    // [tamil] true (app in Tamil): always Tamil, even when speech recognition
    // wrote Tamil speech in English letters.
    final hasTamil = RegExp(r'[஀-௿]').hasMatch(question);
    history.add(
      Msg.user(
        tamil == true && !hasTamil
            ? '$question\n[Reply in Tamil]'
            : (tamil == false || (tamil == null && !hasTamil))
            ? '$question\n[Reply in English]'
            : question,
      ),
    );
    _facts.add(question);
    final used = <String>[];
    var corrected = false;
    try {
      for (var round = 0; round < maxRounds; round++) {
        final turn = await b.chat(history);
        if (turn.calls.isNotEmpty) {
          history.add(Msg.model(null, turn.calls));
          final results = <(String, Map<String, Object?>)>[];
          for (final c in turn.calls) {
            final r = tools.call(c.name, c.args);
            used.add(c.name);
            _facts.add(r);
            results.add((c.name, r));
          }
          history.add(Msg.tool(results));
          continue;
        }
        final text = (turn.text ?? '').trim();
        if (text.isEmpty) break;
        final bad = unsupportedNumbers(text, _facts);
        final words = hasNumberWords(text);
        if ((bad.isNotEmpty || words) && !corrected) {
          corrected = true;
          history.add(Msg.model(text, const []));
          history.add(
            Msg.user(
              bad.isNotEmpty
                  ? 'Check: your answer used numbers that are not in the tool results: '
                        '${bad.join(', ')}. Answer again using only numbers from tool results.'
                  : 'Check: write every number as digits (like 33), not as words. Answer again.',
            ),
          );
          continue;
        }
        if (bad.isNotEmpty || words) break; // still unverifiable -> offline
        history.add(Msg.model(text, const []));
        _trim();
        return JarvisReply(
          text,
          online: true,
          pumpSeconds: tools.sideEffect?.pumpSeconds,
          callAt: tools.sideEffect?.callAt,
          tools: used,
        );
      }
    } catch (_) {
      // fall through to offline
    }
    history.removeRange(start, history.length); // drop the half-finished turn
    return _offline(question, tools);
  }

  JarvisReply _offline(String question, JarvisTools tools) {
    final text = offlineAnswer(question, tools);
    history
      ..add(Msg.user(question))
      ..add(Msg.model(text, const []));
    _trim();
    return JarvisReply(text, online: false);
  }

  /// Keep the last [keepMessages], cutting only before a user message so a
  /// tool call is never separated from its result.
  void _trim() {
    if (history.length <= keepMessages) return;
    var cut = history.length - keepMessages;
    while (cut < history.length && history[cut].role != 'user') {
      cut++;
    }
    history.removeRange(0, cut);
  }

  void reset() {
    history.clear();
    _facts.clear();
  }
}
