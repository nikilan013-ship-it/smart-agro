import 'package:flutter/foundation.dart';

import '../data/plant_hub.dart';
import 'disease_finder.dart';
import 'jarvis.dart';
import 'voice.dart';

/// Everything the Jarvis and Camera tabs need, built once per signed-in user.
class AiKit {
  const AiKit({
    required this.hub,
    required this.jarvis,
    required this.finder,
    required this.voice,
    required this.pump,
    required this.online,
    required this.newJarvis,
    required this.activeModel,
    this.aiUnreachable,
    this.retryAi,
  });

  final PlantHub hub;
  final Jarvis jarvis;
  final DiseaseFinder finder;
  final VoiceIO voice;
  final PumpController pump;
  final bool online; // Gemini backend present (else offline answers only)
  final Jarvis Function() newJarvis; // fresh, history-free Jarvis (quick report)
  final ValueListenable<String?> activeModel; // which Gemini model answers now
  final ValueListenable<bool>? aiUnreachable; // connection check failed
  final VoidCallback? retryAi;
}
