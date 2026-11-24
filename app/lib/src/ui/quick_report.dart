import 'package:material_ui/material_ui.dart';

import '../ai/jarvis.dart';
import '../ai/voice.dart';
import '../strings.dart';
import 'theme.dart';

/// P4b "AI quick report": a fresh Jarvis (no chat history) is asked for a
/// short report. Same tools, same number guard, same offline fallback.
const reportQuestionTa =
    'என் துளசி செடியின் சுருக்கமான அறிக்கை தாருங்கள்: இப்போதைய நிலை, அபாயங்கள், '
    'கடந்த 24 மணி நேரப் போக்கு, இப்போது என்ன செய்ய வேண்டும். 4 வாக்கியங்களுக்குள்.';
const reportQuestionEn =
    'Give me a short report on my tulsi plant: current state, risks, the trend over the '
    'last 24 hours, and what to do now. At most 4 sentences.';

/// Weekly Tamil summary (feature 3): same Jarvis, asked about the last 7 days.
const weeklyQuestionTa =
    'என் துளசி செடியின் இந்த வார சுருக்கம் தாருங்கள்: கடந்த 7 நாட்களின் வெப்பநிலை, ஈரப்பதம், '
    'மண் ஈரம், மழை போக்கு, அபாயங்கள், அடுத்த வாரம் என்ன செய்ய வேண்டும். 5 வாக்கியங்களுக்குள்.';
const weeklyQuestionEn =
    "Give me this week's summary of my tulsi plant: the trend of temperature, humidity, soil "
    'moisture and rain over the last 7 days, the risks, and what to do next week. At most 5 sentences.';

Future<void> showQuickReport(BuildContext context, Jarvis Function() newJarvis, VoiceIO voice,
    {bool weekly = false}) {
  final s = S.of(context);
  final future = newJarvis().ask(weekly
      ? (s.ta ? weeklyQuestionTa : weeklyQuestionEn)
      : (s.ta ? reportQuestionTa : reportQuestionEn));
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) {
      final colors = AgroColors.of(c);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: FutureBuilder<JarvisReply>(
            future: future,
            builder: (c, snap) {
              final r = snap.data;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(weekly ? s.weeklyTitle : s.reportTitle,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  if (r == null) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(s.thinking, style: TextStyle(color: colors.muted)),
                  ] else ...[
                    Text(r.text, style: const TextStyle(fontSize: 16, height: 1.5)),
                    const SizedBox(height: 8),
                    if (!r.online)
                      Text(s.offlineAnswer, style: TextStyle(color: colors.muted, fontSize: 12)),
                    const SizedBox(height: 12),
                    // Full-width button (theme minimum height 52); not inside a
                    // Row, which would give it unbounded width.
                    FilledButton.icon(
                      onPressed: () => voice.speak(r.text,
                          tamil: RegExp(r'[஀-௿]').hasMatch(r.text)),
                      icon: const Icon(Icons.volume_up_outlined),
                      label: Text(s.camSpeak),
                    ),
                    const SizedBox(height: 8),
                    if (!weekly)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(c).pop();
                          showQuickReport(context, newJarvis, voice, weekly: true);
                        },
                        icon: const Icon(Icons.date_range_outlined),
                        label: Text(s.weeklyButton),
                      ),
                    const SizedBox(height: 4),
                    Text(s.riskNote, style: TextStyle(color: colors.muted, fontSize: 12)),
                  ],
                ],
              );
            },
          ),
        ),
      );
    },
  );
}
