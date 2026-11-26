import '../ui/iks_screen.dart' show tamilMonths, tamilMonthIndex;
import 'reading.dart';
import 'risk.dart';

/// One traditional (IKS) tip for the Home screen, chosen from the live
/// risk alerts (thresholds come from the sourced rules engine), the rain
/// sensor, then the Tamil month. Never a diagnosis.
class IksTip {
  const IksTip(this.ta, this.en, this.why);
  final String ta, en;
  final String why; // rule id, 'rain', 'month:<name>' — for tests and Jarvis
}

const _byRule = <String, (String, String)>{
  'fungus': (
    'இலைகளுக்குக் காற்றோட்டம் கொடுங்கள். மழை இல்லாத காலையில் வேம்புத் தெளிப்பு, மாலையில் நீர் வேண்டாம்.',
    'Give the leaves air. Spray neem on a dry morning and do not water in the evening.',
  ),
  'pests': (
    'வேப்பங்கொட்டைச் சாறு: சாறு உறிஞ்சும் பூச்சிகளுக்கு நம் முன்னோர்களின் முதல் தீர்வு.',
    'Neem seed kernel extract: the traditional first answer to sucking pests.',
  ),
  'wet': (
    'நீர் பாய்ச்சுவதை நிறுத்துங்கள். உயர்ந்த துளசி மாடம் போல, நீர் வடியும் இடத்தில் தொட்டியை வையுங்கள்.',
    'Stop watering. Like a raised tulsi maadam, keep the pot where water drains away.',
  ),
  'wilt': (
    'வாடிய கிளையை நீக்கி, மற்ற செடிகளிடமிருந்து தள்ளி வையுங்கள். வேளாண் அலுவலரிடம் கேளுங்கள்.',
    'Remove the wilted stem and keep it away from other plants. Ask an agriculture officer.',
  ),
  'heat': (
    'சித்திரை வெயில் போல: காய்ந்த இலை மூடாக்கு போட்டு, அதிகாலையில் நீர் ஊற்றுங்கள்.',
    'Like Chithirai heat: mulch with dry leaves and water at dawn.',
  ),
  'cold': (
    'மார்கழிப் பனி போல: இரவில் மெல்லிய பருத்தித் துணியால் மூடுங்கள், மாலையில் நீர் வேண்டாம்.',
    'Like Margazhi dew: cover lightly with a cotton cloth at night, no evening watering.',
  ),
  'dry': (
    'அதிகாலையில் நீர் ஊற்றி, மூடாக்கு போடுங்கள்: மண் நீண்ட நேரம் ஈரமாக இருக்கும்.',
    'Water at dawn, then mulch: the soil stays moist for longer.',
  ),
};

const _group = <String, String>{
  'downy_mildew': 'fungus',
  'botrytis': 'fungus',
  'leaf_spot': 'fungus',
  'powdery_mildew': 'fungus',
  'spider_mites_thrips': 'pests',
  'sap_suckers': 'pests',
  'root_rot': 'wet',
  'overwatering': 'wet',
  'fusarium_wilt': 'wilt',
  'heat_stress': 'heat',
  'cold_stress': 'cold',
  'underwatering': 'dry',
};

/// The traditional tip for one rule id, or null.
IksTip? iksTipForRule(String id) {
  final g = _group[id];
  if (g == null) return null;
  final (ta, en) = _byRule[g]!;
  return IksTip(ta, en, id);
}

const _levelRank = {'high': 3, 'medium': 2, 'low': 1};

IksTip iksTipFor({required DateTime now, Reading? latest, bool stale = false, List<RiskAlert>? alerts}) {
  if (latest != null && !stale) {
    final ranked = [...?alerts]
      ..removeWhere((a) => !_group.containsKey(a.id) || (_levelRank[a.level] ?? 0) < 2)
      ..sort((a, b) => (_levelRank[b.level] ?? 0).compareTo(_levelRank[a.level] ?? 0));
    if (ranked.isNotEmpty) {
      final (ta, en) = _byRule[_group[ranked.first.id]]!;
      return IksTip(ta, en, ranked.first.id);
    }
    if (latest.raining == true) {
      return const IksTip(
        'மழை பெய்கிறது: இன்று இயற்கையே நீர் ஊற்றுகிறது. நீர் பாய்ச்ச வேண்டாம்.',
        'It is raining: nature waters the plant today. No watering needed.',
        'rain',
      );
    }
  }
  final m = tamilMonths[tamilMonthIndex(now)];
  return IksTip('${m.ta}: ${m.doTa}', '${m.en}: ${m.doEn}', 'month:${m.en}');
}
