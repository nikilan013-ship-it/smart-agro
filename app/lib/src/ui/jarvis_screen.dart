import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/call_schedule.dart';
import '../ai/jarvis.dart';
import '../ai/voice.dart';
import '../data/plant_hub.dart';
import '../strings.dart';
import 'dot_wave.dart';
import 'pump_sheet.dart';
import 'theme.dart';

enum _Mode { idle, listening, thinking, speaking }

class _Line {
  const _Line(this.text, {required this.mine, this.offline = false});
  final String text;
  final bool mine;
  final bool offline;
}

/// Two-way Tamil conversation: mic -> Jarvis (tools) -> voice -> mic again.
class JarvisScreen extends StatefulWidget {
  const JarvisScreen({
    super.key,
    required this.jarvis,
    required this.voice,
    required this.pump,
    required this.pumpResults,
    this.online = true,
    this.activeModel,
    this.aiUnreachable,
    this.onRetryAi,
  });

  final Jarvis jarvis;
  final VoiceIO voice;
  final PumpController pump;
  final Stream<String?> pumpResults;
  final bool online; // Gemini configured (else offline answers only)
  final ValueListenable<String?>? activeModel; // shown next to the status dot
  final ValueListenable<bool>? aiUnreachable;
  final VoidCallback? onRetryAi;

  @override
  State<JarvisScreen> createState() => _JarvisScreenState();
}

class _JarvisScreenState extends State<JarvisScreen> {
  final _lines = <_Line>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  _Mode _mode = _Mode.idle;
  String _partial = '';
  bool _canListen = false;
  bool _tamilVoice = false;
  bool _autoListen = true;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    widget.voice.init().then((v) {
      if (!mounted) return;
      setState(() {
        _canListen = v.listen;
        _tamilVoice = v.speakTamil;
        _ready = true;
      });
    });
  }

  @override
  void dispose() {
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _tamilUi => S.of(context).ta;

  void _add(_Line l) {
    setState(() => _lines.add(l));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _listen() async {
    if (!_canListen || _mode != _Mode.idle) return;
    setState(() {
      _mode = _Mode.listening;
      _partial = '';
    });
    var sent = false;
    await widget.voice.listen(
      localeId: _tamilUi ? widget.voice.tamilLocale : 'en_IN',
      onWords: (w, isFinal) {
        if (!mounted) return;
        setState(() => _partial = w);
        if (isFinal && w.trim().isNotEmpty && !sent) {
          sent = true;
          _ask(w.trim());
        }
      },
      onEnd: () {
        if (!mounted) return;
        if (!sent && _mode == _Mode.listening) {
          final w = _partial.trim();
          if (w.isNotEmpty) {
            sent = true;
            _ask(w);
          } else {
            setState(() => _mode = _Mode.idle);
          }
        }
      },
    );
  }

  Future<void> _ask(String q) async {
    await widget.voice.stopListening(); // mic OFF before thinking/speaking
    _add(_Line(q, mine: true));
    setState(() {
      _mode = _Mode.thinking;
      _partial = '';
    });
    final reply = await widget.jarvis.ask(q, tamil: _tamilUi);
    if (reply.callAt != null) await CallSchedule.instance.add(reply.callAt!);
    if (!mounted) return;
    _add(_Line(reply.text, mine: false, offline: !reply.online));
    await _say(reply.text);
    if (!mounted) return;
    if (reply.pumpSeconds != null) {
      await _confirmPump(reply.pumpSeconds!);
      return;
    }
    _afterSpeaking();
  }

  Future<void> _say(String text) async {
    setState(() => _mode = _Mode.speaking);
    try {
      await widget.voice.speak(text, tamil: RegExp(r'[஀-௿]').hasMatch(text));
    } catch (_) {}
    if (mounted) setState(() => _mode = _Mode.idle);
  }

  void _afterSpeaking() {
    if (_autoListen && _canListen && mounted && _mode == _Mode.idle) _listen();
  }

  Future<void> _confirmPump(int seconds) async {
    final s = S.of(context);
    final ok = await confirmPumpSheet(context, seconds);
    if (!mounted) return;
    if (!ok) {
      _add(_Line(s.pumpCancelled, mine: false));
      await _say(s.pumpCancelled);
      return;
    }
    try {
      // Listen BEFORE sending so a fast board reply is not missed.
      final first = widget.pumpResults.where((r) => r != null).first.timeout(const Duration(seconds: 30));
      await widget.pump.request(seconds);
      _add(_Line(s.pumpSent, mine: false));
      await _say(s.pumpSent);
      final r = await first;
      if (!mounted) return;
      final said = s.pumpSays(s.pumpResultText(r!));
      _add(_Line(said, mine: false));
      await _say(said);
    } on TimeoutException {
      if (!mounted) return;
      _add(_Line(s.pumpNoReply, mine: false));
      await _say(s.pumpNoReply);
    } catch (_) {
      if (!mounted) return;
      _add(_Line(s.pumpFailed, mine: false));
      await _say(s.pumpFailed);
    }
  }

  Future<void> _stop() async {
    await widget.voice.stopListening();
    await widget.voice.stopSpeaking();
    if (mounted) setState(() => _mode = _Mode.idle);
  }

  void _sendTyped() {
    final q = _input.text.trim();
    if (q.isEmpty || _mode == _Mode.thinking) return;
    _input.clear();
    _ask(q);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final status = switch (_mode) {
      _Mode.listening => _partial.isEmpty ? s.listening : _partial,
      _Mode.thinking => s.thinking,
      _Mode.speaking => s.speaking,
      _Mode.idle => s.jarvisHint,
    };
    // Info rows scroll with the chat (break-ui: fixed rows + 200 % text
    // overflowed small phones). Only the capped bottom panel is fixed.
    final header = <Widget>[
      Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: widget.online ? c.good : c.muted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.activeModel, widget.aiUnreachable]),
              builder: (_, _) {
                final model = widget.activeModel?.value;
                final down = widget.aiUnreachable?.value ?? false;
                final text = !widget.online
                    ? s.aiOffline
                    : model != null
                    ? s.aiModel(model)
                    : down
                    ? s.aiUnreachable
                    : s.aiConnecting;
                return Row(
                  children: [
                    Expanded(
                      child: Text(text, style: TextStyle(color: c.muted, fontSize: 13)),
                    ),
                    if (widget.online && model == null && down && widget.onRetryAi != null)
                      TextButton(
                        onPressed: () {
                          (widget.aiUnreachable as ValueNotifier<bool>?)?.value = false;
                          widget.onRetryAi!();
                        },
                        child: Text(s.aiRetry),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      if (_ready && !_canListen) _note(s.noMic, c),
      if (_ready && !_tamilVoice && s.ta && !kIsWeb) _note(s.noTamilVoice, c, tip: true),
      const SizedBox(height: 12),
    ];
    return Column(
      children: [
        Expanded(
          child: _lines.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ...header,
                    for (final q in s.suggestions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _mode == _Mode.idle ? () => _ask(q) : null,
                          child: Text(q),
                        ),
                      ),
                  ],
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: _lines.length + 1,
                  itemBuilder: (_, i) => i == 0
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: header)
                      : _Bubble(line: _lines[i - 1]),
                ),
        ),
        // Jarvis bar (design ref: owner's video 648): one dark rounded panel,
        // status as the placeholder, round controls, dot-wave voice glow.
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            // break-ui: at 200 % font on a small phone the panel must not push
            // the conversation off-screen; cap it and let it scroll.
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: Material(
                color: _barColor,
                borderRadius: BorderRadius.circular(28),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
                        child: TextField(
                          controller: _input,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendTyped(),
                          minLines: 1,
                          maxLines: 3,
                          style: const TextStyle(color: _barInk, fontSize: 16),
                          cursorColor: c.turmeric,
                          decoration: InputDecoration(
                            hintText: _mode == _Mode.idle ? s.typeHere : status,
                            hintStyle: TextStyle(color: _barInk.withValues(alpha: 0.5), fontSize: 16),
                            hintMaxLines: 2,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                        child: Row(
                          children: [
                            _RoundIcon(
                              icon: _autoListen ? Icons.repeat : Icons.repeat_one,
                              tooltip: s.askAgainAuto,
                              selected: _autoListen,
                              onTap: () => setState(() => _autoListen = !_autoListen),
                            ),
                            const Spacer(),
                            _RoundIcon(icon: Icons.send_outlined, tooltip: s.send, onTap: _sendTyped),
                            const SizedBox(width: 8),
                            _MicButton(
                              mode: _mode,
                              enabled: _canListen,
                              onTap: _mode == _Mode.idle ? _listen : _stop,
                              label: _mode == _Mode.idle ? s.jarvisHint : s.stop,
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                          child: Text(
                            status,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _barInk.withValues(alpha: 0.6), fontSize: 12),
                          ),
                        ),
                      ),
                      DotWave(
                        mode: switch (_mode) {
                          _Mode.idle => WaveMode.idle,
                          _Mode.listening => WaveMode.listening,
                          _Mode.thinking => WaveMode.thinking,
                          _Mode.speaking => WaveMode.speaking,
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _note(String text, AgroColors c, {bool tip = false}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Icon(tip ? Icons.lightbulb_outline : Icons.info_outline, size: 16, color: tip ? c.muted : c.warn),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: tip ? c.muted : c.warn, fontSize: 13)),
        ),
      ],
    ),
  );
}

const _barColor = Color(0xFF1B211D); // near-black with a leaf tint
const _barInk = Color(0xFFF2F5F0);

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.tooltip, required this.onTap, this.selected = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: selected ? 0.16 : 0.08),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 48, height: 48, child: Icon(icon, size: 20, color: _barInk)),
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.mode, required this.enabled, required this.onTap, required this.label});
  final _Mode mode;
  final bool enabled;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AgroColors.of(context);
    final busy = mode != _Mode.idle;
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Material(
          shape: CircleBorder(
            side: BorderSide(color: mode == _Mode.listening ? c.turmeric : Colors.transparent, width: 3),
          ),
          color: !(enabled || busy)
              ? Colors.white.withValues(alpha: 0.12)
              : mode == _Mode.listening
              ? c.turmeric
              : Colors.white,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled || busy ? onTap : null,
            child: Icon(
              busy ? Icons.stop : Icons.mic_none,
              color: enabled || busy ? _barColor : _barInk.withValues(alpha: 0.5),
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line});
  final _Line line;

  @override
  Widget build(BuildContext context) {
    final c = AgroColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final s = S.of(context);
    return Align(
      alignment: line.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: line.mine ? c.leaf.withValues(alpha: 0.12) : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: line.mine ? null : Border.all(color: c.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(line.text, style: const TextStyle(height: 1.45, fontSize: 16)),
              if (line.offline) ...[
                const SizedBox(height: 4),
                Text(s.offlineAnswer, style: TextStyle(color: c.muted, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
