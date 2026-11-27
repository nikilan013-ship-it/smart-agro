import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/call_watcher.dart';
import '../ai/call_schedule.dart';
import '../ai/jarvis.dart';
import '../ai/voice.dart';
import '../data/plant_hub.dart';
import '../strings.dart';
import 'dot_wave.dart';
import 'pump_sheet.dart';
import 'theme.dart';

enum _Call { ringing, connecting, listening, thinking, speaking, idle, ended }

/// Full-screen phone-call style Jarvis.
/// Incoming ([incoming] true): rings (vibration + spoken ring) until answered,
/// declined, or 40 s pass. Then: Jarvis says [reason] (built from real data),
/// and the call runs hands-free: listen -> answer from tools -> speak -> listen.
/// The mic is never open while Jarvis speaks.
class JarvisCallScreen extends StatefulWidget {
  const JarvisCallScreen({
    super.key,
    required this.reason,
    required this.jarvis,
    required this.voice,
    required this.pump,
    required this.pumpResults,
    this.incoming = true,
    this.ringFor = const Duration(seconds: 40),
  });

  final CallReason reason;
  final Jarvis jarvis; // fresh for every call
  final VoiceIO voice;
  final PumpController pump;
  final Stream<String?> pumpResults;
  final bool incoming;
  final Duration ringFor;

  @override
  State<JarvisCallScreen> createState() => _JarvisCallScreenState();
}

class _JarvisCallScreenState extends State<JarvisCallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  _Call _state = _Call.ringing;
  bool _canListen = false;
  String _jarvisText = '';
  String _heard = '';
  int _seconds = 0;
  int _silent = 0; // listens in a row that heard nothing
  bool _muted = false; // mic off: the friend keeps talking, but does not listen
  Timer? _ringTimer, _timeout, _clock;

  bool get _ta => S.of(context).ta;
  bool get _live => mounted && _state != _Call.ended;

  @override
  void initState() {
    super.initState();
    widget.voice.init().then((v) {
      if (mounted) setState(() => _canListen = v.listen);
    });
    if (widget.incoming) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ring());
      _timeout = Timer(widget.ringFor, () => _end(missed: true));
    } else {
      _state = _Call.connecting;
      WidgetsBinding.instance.addPostFrameCallback((_) => _answer());
    }
  }

  @override
  void dispose() {
    _ringTimer?.cancel();
    _timeout?.cancel();
    _clock?.cancel();
    _pulse.dispose();
    widget.voice.stopListening();
    widget.voice.stopSpeaking();
    super.dispose();
  }

  Future<void> _ring() async {
    final s = S.of(context);
    _ringTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
      HapticFeedback.vibrate();
    });
    while (mounted && _state == _Call.ringing) {
      try {
        await widget.voice.speak(
          widget.reason.urgent ? s.callRingUrgent : s.callRingSay,
          tamil: s.ta,
        );
      } catch (_) {}
      for (var i = 0; i < 15 && mounted && _state == _Call.ringing; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  Future<void> _answer() async {
    _ringTimer?.cancel();
    _timeout?.cancel();
    await widget.voice.stopSpeaking();
    if (!mounted) return;
    setState(() => _state = _Call.connecting);
    // The call may have started while the phone was locked, when Android does not
    // allow the mic. Set it up again now that the app is in front.
    if (!_canListen) {
      try {
        final v = await widget.voice.init();
        if (mounted) setState(() => _canListen = v.listen);
      } catch (_) {}
    }
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
    final r = widget.reason;
    final said = _ta ? r.messageTa : r.messageEn;
    widget.jarvis.seedCall(r.titleEn, said);
    await _say(said);
    final q = _ta ? r.askTa : r.askEn;
    if (q != null && _live) {
      setState(() => _state = _Call.thinking);
      final reply = await widget.jarvis.ask(q, tamil: _ta);
      if (reply.callAt != null) await CallSchedule.instance.add(reply.callAt!);
      await _say(reply.text);
    }
    _next();
  }

  Future<void> _say(String text) async {
    if (!_live) return;
    setState(() {
      _state = _Call.speaking;
      _jarvisText = text;
    });
    try {
      await widget.voice.speak(text, tamil: RegExp(r'[஀-௿]').hasMatch(text));
    } catch (_) {}
    if (_live) setState(() => _state = _Call.idle);
  }

  void _next() {
    // A call keeps listening until End (up to 6 silent tries in a row).
    if (_live && !_muted && _state == _Call.idle && _canListen && _silent < 6) {
      _listen();
    }
  }

  Future<void> _listen() async {
    if (!_live || !_canListen || _muted) return;
    setState(() {
      _state = _Call.listening;
      _heard = '';
    });
    var sent = false;
    await widget.voice.listen(
      localeId: _ta ? widget.voice.tamilLocale : 'en_IN',
      onWords: (w, isFinal) {
        if (!_live) return;
        setState(() => _heard = w);
        if (isFinal && w.trim().isNotEmpty && !sent) {
          sent = true;
          _ask(w.trim());
        }
      },
      onEnd: () {
        if (!_live || sent || _state != _Call.listening) return;
        final w = _heard.trim();
        if (w.isNotEmpty) {
          sent = true;
          _ask(w);
        } else {
          _silent++;
          setState(() => _state = _Call.idle);
          _next(); // listen once more, then wait for a tap
        }
      },
    );
  }

  Future<void> _ask(String q) async {
    _silent = 0;
    await widget.voice.stopListening(); // mic OFF before thinking/speaking
    if (!_live) return;
    setState(() {
      _state = _Call.thinking;
      _heard = q;
    });
    final reply = await widget.jarvis.ask(q, tamil: _ta);
    if (!_live) return;
    await _say(reply.text);
    if (reply.pumpSeconds != null) await _confirmPump(reply.pumpSeconds!);
    _next();
  }

  Future<void> _confirmPump(int seconds) async {
    final s = S.of(context);
    final ok = await confirmPumpSheet(context, seconds);
    if (!_live) return;
    if (!ok) return _say(s.pumpCancelled);
    try {
      final first = widget.pumpResults
          .where((r) => r != null)
          .first
          .timeout(const Duration(seconds: 30));
      await widget.pump.request(seconds);
      await _say(s.pumpSent);
      final r = await first;
      await _say(s.pumpSays(s.pumpResultText(r!)));
    } on TimeoutException {
      await _say(s.pumpNoReply);
    } catch (_) {
      await _say(s.pumpFailed);
    }
  }

  Future<void> _tapMic() async {
    if (!_canListen) {
      try {
        final v = await widget.voice.init();
        if (mounted) setState(() => _canListen = v.listen);
      } catch (_) {}
      if (!_canListen) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(
                _ta
                    ? 'மைக் அனுமதி இல்லை: Settings → Apps → Smart Agro → Microphone → Allow'
                    : 'Mic not allowed: Settings → Apps → Smart Agro → Microphone → Allow',
              ),
            ),
          );
        }
        return;
      }
    }
    if (_muted) {
      setState(() => _muted = false);
    }
    if (_state == _Call.listening || _state == _Call.speaking) {
      await widget.voice.stopListening();
      await widget.voice.stopSpeaking();
      if (_live) setState(() => _state = _Call.idle);
    } else if (_state == _Call.idle) {
      _silent = 0;
      _listen();
    }
  }

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    if (_muted && _state == _Call.listening) {
      await widget.voice.stopListening();
      if (_live) setState(() => _state = _Call.idle);
    } else if (!_muted && _state == _Call.idle) {
      _silent = 0;
      _listen();
    }
  }

  Future<void> _end({bool missed = false}) async {
    if (!mounted || _state == _Call.ended) return;
    _ringTimer?.cancel();
    _clock?.cancel();
    setState(() => _state = _Call.ended);
    await widget.voice.stopListening();
    await widget.voice.stopSpeaking();
    await WidgetsBinding.instance.endOfFrame; // rebuild so canPop is true
    if (mounted) Navigator.of(context).pop(missed ? 'missed' : 'ended');
  }

  String get _clockText =>
      '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final ink = c.bandInk;
    final r = widget.reason;
    final ringing = _state == _Call.ringing;
    final status = switch (_state) {
      _Call.ringing => s.callIncoming,
      _Call.connecting => s.callConnecting,
      _Call.listening => s.listening,
      _Call.thinking => s.thinking,
      _Call.speaking => s.speaking,
      _Call.idle => _canListen ? s.callTapToTalk : _clockText,
      _Call.ended => s.callEnded,
    };
    return PopScope(
      canPop: _state == _Call.ended,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _end();
      },
      child: Scaffold(
        backgroundColor: kInk, // same dark as the header and Jarvis bar; the colour wave stays visible
        bottomNavigationBar: DotWave(
          height: 56,
          mode: switch (_state) {
            _Call.ringing || _Call.speaking => WaveMode.speaking,
            _Call.listening => WaveMode.listening,
            _Call.thinking || _Call.connecting => WaveMode.thinking,
            _ => WaveMode.idle,
          },
        ),
        body: CustomPaint(
          painter: KolamPainter(ink.withValues(alpha: 0.05)),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Text(
                            r.key == 'manual'
                                ? s.callOutgoing
                                : (r.urgent ? s.callUrgent : s.callFromJarvis),
                            style: TextStyle(
                              color: ink.withValues(alpha: 0.7),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 32),
                          _Avatar(
                            pulse: _pulse,
                            active: ringing || _state == _Call.speaking,
                            ink: ink,
                            accent: c.turmeric,
                            small: MediaQuery.sizeOf(context).height < 700,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            s.jarvisName,
                            style: TextStyle(
                              color: ink,
                              fontSize: 32,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (!ringing && _state != _Call.ended) ...[
                            const SizedBox(height: 4),
                            Text(
                              _clockText,
                              style: TextStyle(
                                color: ink,
                                fontSize: 22,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            _muted && !ringing
                                ? '${s.ta ? 'மைக் அணைக்கப்பட்டது' : 'Mic off'}  ·  $status'
                                : status,
                            style: TextStyle(
                              color: ink.withValues(alpha: 0.8),
                              fontSize: 16,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (r.key != 'manual') ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: ink.withValues(alpha: 0.3),
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    r.urgent
                                        ? Icons.warning_amber_outlined
                                        : Icons.date_range_outlined,
                                    size: 16,
                                    color: c.turmeric,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      s.ta ? r.titleTa : r.titleEn,
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Column(
                            children: [
                              if (_jarvisText.isNotEmpty)
                                Text(
                                  _jarvisText,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 18,
                                    height: 1.5,
                                  ),
                                ),
                              if (_heard.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                Text(
                                  '“$_heard”',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: ink.withValues(alpha: 0.7),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (ringing) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _SwipeUpButton(
                          key: const Key('swipe-decline'),
                          icon: Icons.call_end,
                          color: c.bad,
                          label: s.callDecline,
                          ink: ink,
                          onAction: _end,
                        ),
                        _SwipeUpButton(
                          key: const Key('swipe-answer'),
                          icon: Icons.call,
                          color: c.good,
                          label: s.callAccept,
                          ink: ink,
                          onAction: _answer,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.ta ? 'மேலே தள்ளுங்கள்' : 'Swipe up',
                      style: TextStyle(
                        color: ink.withValues(alpha: 0.6),
                        fontSize: 13,
                      ),
                    ),
                  ] else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _RoundButton(
                          icon: _muted
                              ? Icons.mic_off
                              : Icons.mic_external_on_outlined,
                          color: _muted ? c.bad : ink.withValues(alpha: 0.18),
                          label: _muted
                              ? (s.ta ? 'மைக் ஆன்' : 'Mic on')
                              : (s.ta ? 'மைக் ஆஃப்' : 'Mute'),
                          ink: ink,
                          onTap: _toggleMute,
                        ),
                        _RoundButton(
                          icon: _state == _Call.listening
                              ? Icons.mic
                              : Icons.mic_none,
                          color: _state == _Call.listening
                              ? c.turmeric
                              : ink.withValues(alpha: 0.18),
                          label:
                              _state == _Call.listening ||
                                  _state == _Call.speaking
                              ? s.stop
                              : s.callTalk,
                          ink: ink,
                          onTap:
                              _state != _Call.thinking &&
                                  _state != _Call.connecting
                              ? _tapMic
                              : null,
                        ),
                        _RoundButton(
                          icon: Icons.call_end,
                          color: c.bad,
                          label: s.callEnd,
                          ink: ink,
                          onTap: _end,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.pulse,
    required this.active,
    required this.ink,
    required this.accent,
    this.small = false,
  });
  final Animation<double> pulse;
  final bool active, small;
  final Color ink, accent;

  @override
  Widget build(BuildContext context) {
    final d = small ? 80.0 : 112.0;
    final box = d * 1.57;
    final core = Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ink.withValues(alpha: 0.12),
        border: Border.all(color: accent, width: 2),
      ),
      child: Icon(Icons.spa_outlined, size: d * 0.46, color: ink),
    );
    if (!active || MediaQuery.disableAnimationsOf(context)) {
      return SizedBox(
        width: box,
        height: box,
        child: Center(child: core),
      );
    }
    return AnimatedBuilder(
      animation: pulse,
      builder: (_, child) {
        final t = pulse.value;
        return SizedBox(
          width: box,
          height: box,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: d + (box - d) * t,
                height: d + (box - d) * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.25 * (1 - t)),
                ),
              ),
              child!,
            ],
          ),
        );
      },
      child: core,
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.ink,
    required this.onTap,
  });
  final IconData icon;
  final Color color, ink;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: onTap == null ? color.withValues(alpha: 0.4) : color,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: Icon(icon, size: 32, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ExcludeSemantics(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ink, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One call button you swipe up (a tap also works, for accessibility).
class _SwipeUpButton extends StatefulWidget {
  const _SwipeUpButton({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.ink,
    required this.onAction,
  });
  final IconData icon;
  final Color color, ink;
  final String label;
  final VoidCallback onAction;
  @override
  State<_SwipeUpButton> createState() => _SwipeUpButtonState();
}

class _SwipeUpButtonState extends State<_SwipeUpButton>
    with SingleTickerProviderStateMixin {
  static const _travel = 90.0;
  double _dy = 0; // 0 .. -_travel
  bool _done = false;
  late final AnimationController _hint = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _hint.dispose();
    super.dispose();
  }

  void _fire() {
    if (_done) return;
    _done = true;
    widget.onAction();
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: widget.label,
        onTap: _fire,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _fire,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _hint,
                builder: (_, _) => Transform.translate(
                  offset: Offset(0, -8 * _hint.value),
                  child: Opacity(
                    opacity: (1 - _hint.value) * (_dy == 0 ? 1 : 0),
                    child: Icon(
                      Icons.keyboard_arrow_up,
                      color: widget.ink.withValues(alpha: 0.8),
                      size: 28,
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, _dy),
                child: GestureDetector(
                  onTap: _fire,
                  onVerticalDragUpdate: (d) {
                    if (_done) return;
                    setState(
                      () => _dy = (_dy + d.delta.dy).clamp(-_travel, 0.0),
                    );
                  },
                  onVerticalDragEnd: (d) {
                    if (_done) return;
                    if (_dy < -_travel * 0.6 ||
                        (d.primaryVelocity ?? 0) < -800) {
                      _fire();
                    } else {
                      setState(() => _dy = 0);
                    }
                  },
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color,
                    ),
                    child: Icon(widget.icon, color: Colors.white, size: 32),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                style: TextStyle(color: widget.ink, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
