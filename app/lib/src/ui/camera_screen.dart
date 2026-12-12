import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../ai/disease_finder.dart';
import '../ai/voice.dart';
import '../data/plant_hub.dart';
import '../strings.dart';
import 'theme.dart';

/// Photo source; tests pass a fake.
typedef PhotoPicker = Future<Uint8List?> Function(bool camera);

Future<Uint8List?> devicePicker(bool camera) async {
  final f = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1280,
    imageQuality: 85,
  );
  return f?.readAsBytes();
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({
    super.key,
    required this.finder,
    required this.hub,
    required this.voice,
    this.picker = devicePicker,
  });

  final DiseaseFinder finder;
  final PlantHub hub;
  final VoiceIO voice;
  final PhotoPicker picker;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  Uint8List? _photo;
  DiseaseResult? _result;
  bool _busy = false;

  Future<void> _take(bool camera) async {
    Uint8List? bytes;
    try {
      bytes = await widget.picker(camera);
    } catch (_) {}
    if (bytes == null || !mounted) return;
    setState(() {
      _photo = bytes;
      _result = null;
      _busy = true;
    });
    final tamil = S.of(context).ta;
    final data = await widget.hub.snapshot();
    final r = await widget.finder.analyze(bytes, data, tamil: tamil);
    if (!mounted) return;
    setState(() {
      _result = r;
      _busy = false;
    });
    _speak(r);
  }

  String _spoken(DiseaseResult r, S s) => switch (r.status) {
    'possible' => s.camSpokenPossible(
      s.ta ? r.nameTa : r.nameEn,
      r.percent,
      r.adviceTa,
      sensor: r.sensorLevel != null,
      serious: r.confidence >= 0.7 || r.sensorLevel == 'high',
    ),
    'healthy' => s.camHealthy,
    'retake' => s.camRetake,
    'not_tulsi' => s.camNotTulsi,
    'offline' => s.camOffline,
    'quota' => s.camQuota,
    'locked' => s.camLocked,
    _ => s.camUnknown,
  };

  Future<void> _speak(DiseaseResult r) async {
    final s = S.of(context);
    try {
      await widget.voice.speak(_spoken(r, s), tamil: s.ta);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final r = _result;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(s.camIntro, style: TextStyle(color: c.muted)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _take(true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(s.camTake),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: _busy ? null : () => _take(false),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(s.camGallery),
              ),
            ),
          ],
        ),
        if (_photo != null) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(_photo!, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          ),
        ],
        if (_busy) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(s.camChecking, style: TextStyle(color: c.muted)),
        ],
        if (r != null) ...[
          const SizedBox(height: 16),
          _ResultCard(result: r, spoken: _spoken(r, s), onSpeak: () => _speak(r)),
        ],
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.spoken, required this.onSpeak});
  final DiseaseResult result;
  final String spoken;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final r = result;
    final possible = r.status == 'possible';
    final color = !possible
        ? (r.status == 'healthy' ? c.good : c.muted)
        : (r.confidence >= 0.7 ? c.bad : c.warn);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    possible ? s.camPossible(s.ta ? r.nameTa : r.nameEn) : s.camTitle(r.status),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                ),
                IconButton(
                  tooltip: s.camSpeak,
                  onPressed: onSpeak,
                  icon: const Icon(Icons.volume_up_outlined),
                ),
              ],
            ),
            if (r.error.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${s.camErrorDetail}: ${r.error}', style: TextStyle(color: c.muted, fontSize: 11)),
            ],
            if (possible) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(s.camConfidence, style: TextStyle(color: c.muted)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: r.confidence,
                        minHeight: 8,
                        color: color,
                        backgroundColor: c.line,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${r.percent}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
            if (r.signs.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(s.camSeen, style: TextStyle(color: c.muted, fontSize: 13)),
              const SizedBox(height: 4),
              Text(r.signs, style: const TextStyle(height: 1.45)),
            ],
            if (possible) ...[
              if (r.sensorLevel != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.sensors_outlined, size: 16, color: c.muted),
                    const SizedBox(width: 8),
                    Expanded(child: Text(s.camSensorAgrees(s.level(r.sensorLevel!)))),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Text(s.camWhatToDo, style: TextStyle(color: c.muted, fontSize: 13)),
              const SizedBox(height: 4),
              if (s.ta)
                Text(r.adviceTa, style: const TextStyle(height: 1.45))
              else
                for (final x in r.cureEn)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('- $x', style: const TextStyle(height: 1.4)),
                  ),
            ] else if (r.status != 'healthy') ...[
              const SizedBox(height: 8),
              Text(spoken, style: const TextStyle(height: 1.45)),
            ],
            const SizedBox(height: 12),
            Text(s.camNote, style: TextStyle(color: c.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
