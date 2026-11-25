import 'dart:convert';

import 'package:agro_engine/agro_engine.dart' as engine;

import 'reading.dart';

/// One risk alert from the P1 engine. A RISK alert, never a diagnosis.
class RiskAlert {
  const RiskAlert({
    required this.id,
    required this.level,
    required this.nameEn,
    required this.nameTa,
    required this.adviceTa,
    required this.inspectOnly,
  });
  final String id;
  final String level; // high | medium | low
  final String nameEn;
  final String nameTa;
  final String adviceTa;
  final bool inspectOnly;
}

/// Runs the shared disease rules (assets/disease_rules.json, a copy of
/// shared/disease_rules.json — a test checks they are identical).
class RiskService {
  RiskService(String rulesJson) : _doc = jsonDecode(rulesJson) as Map<String, dynamic>;

  final Map<String, dynamic> _doc;
  Map<String, dynamic> get rulesDoc => _doc;

  List<RiskAlert> assess(List<Reading> history, int nowSec) {
    final rows = [
      for (final r in history)
        if (r.t != null) r.toEngineRow(),
    ];
    final (_, alerts) = engine.assess(_doc, rows, nowSec);
    final byId = {
      for (final rule in (_doc['rules'] as List).cast<Map<String, dynamic>>()) rule['id'] as String: rule,
    };
    return [
      for (final a in alerts)
        RiskAlert(
          id: a['id'] as String,
          level: a['level'] as String,
          nameEn: a['name_en'] as String,
          nameTa: a['name_ta'] as String,
          adviceTa: (byId[a['id']]?['advice_ta'] as String?) ?? '',
          inspectOnly: a['inspect_only'] == true,
        ),
    ];
  }
}
