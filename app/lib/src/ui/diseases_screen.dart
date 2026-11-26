import 'package:material_ui/material_ui.dart';

import '../data/iks_tips.dart';
import '../data/risk.dart';
import '../strings.dart';
import 'theme.dart';

/// Diseases tab (More): the 12 checked tulsi problems from the rules file,
/// each with today's sensor risk. Risk alert only, never a diagnosis.
class DiseasesScreen extends StatelessWidget {
  const DiseasesScreen({super.key, required this.rulesDoc, required this.alerts});
  final Map<String, dynamic> rulesDoc;
  final Future<List<RiskAlert>> alerts;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final rules = (rulesDoc['rules'] as List).cast<Map<String, dynamic>>();
    Color colorOf(String? l) => switch (l) {
      'high' => c.bad,
      'medium' => c.warn,
      'low' => c.turmeric,
      _ => c.good,
    };
    return Scaffold(
      appBar: AppBar(title: Text(s.diseases)),
      body: FutureBuilder<List<RiskAlert>>(
        future: alerts,
        builder: (context, snap) {
          final level = {for (final a in snap.data ?? const <RiskAlert>[]) a.id: a.level};
          final sorted = [...rules]..sort((a, b) => _rank(level[b['id']]).compareTo(_rank(level[a['id']])));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.dzIntro, style: TextStyle(color: c.muted, fontSize: 13)),
              const SizedBox(height: 12),
              if (snap.connectionState != ConnectionState.done) const LinearProgressIndicator(),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final r in sorted)
                      ListTile(
                        leading: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: colorOf(level[r['id']])),
                        ),
                        title: Text(s.ta ? '${r['name_ta']}' : '${r['name_en']}'),
                        subtitle: Text(
                          level[r['id']] == null ? s.dzNoRisk : s.dzRisk(s.level(level[r['id']]!)),
                          style: TextStyle(color: colorOf(level[r['id']])),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _DiseaseDetail(rule: r, level: level[r['id']]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static int _rank(String? l) => switch (l) {
    'high' => 3,
    'medium' => 2,
    'low' => 1,
    _ => 0,
  };
}

class _DiseaseDetail extends StatelessWidget {
  const _DiseaseDetail({required this.rule, required this.level});
  final Map<String, dynamic> rule;
  final String? level;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
    final cures = (rule['organic_cure'] as List? ?? const []).cast<String>();
    return Scaffold(
      appBar: AppBar(title: Text(s.ta ? '${rule['name_ta']}' : '${rule['name_en']}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${rule['name_en']}', style: TextStyle(color: c.muted)),
          const SizedBox(height: 8),
          Text(
            level == null ? s.dzNoRisk : s.dzRisk(s.level(level!)),
            style: TextStyle(
              color: level == null ? c.good : (level == 'high' ? c.bad : c.warn),
              fontSize: 16,
            ),
          ),
          section(
            s.dzWhatToDo,
            Text('${rule['advice_ta']}', style: const TextStyle(fontSize: 17, height: 1.5)),
          ),
          if (s.ta)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(s.dzEnglishNote, style: TextStyle(color: c.muted, fontSize: 12)),
            ),
          section(s.dzLooks, Text('${rule['effect']}')),
          section(s.dzCause, Text('${rule['cause']}')),
          if (rule['spread'] != null) section(s.dzSpread, Text('${rule['spread']}')),
          section(
            s.dzCure,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final x in cures)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 7, right: 8),
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: c.leaf),
                          ),
                        ),
                        Expanded(child: Text(x)),
                      ],
                    ),
                  ),
                if (iksTipForRule('${rule['id']}') case final tip?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 8),
                          child: Icon(Icons.spa_outlined, size: 16, color: c.leaf),
                        ),
                        Expanded(child: Text(s.ta ? tip.ta : tip.en, style: TextStyle(color: c.leaf, height: 1.4))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(s.riskNote, style: TextStyle(color: c.muted, fontSize: 12)),
          Text(s.dzSource, style: TextStyle(color: c.muted, fontSize: 12)),
        ],
      ),
    );
  }
}
