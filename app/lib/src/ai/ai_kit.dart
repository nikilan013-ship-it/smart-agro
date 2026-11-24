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
  });

  final PlantHub hub;
  final Jarvis jarvis;
  final DiseaseFinder finder;
  final VoiceIO voice;
  final PumpController pump;
  final bool online; // Gemini backend present (else offline answers only)
}
