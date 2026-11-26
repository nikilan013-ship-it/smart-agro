import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import 'theme.dart';

/// One traditional practice and what Smart Agro's sensors add to it.
class IksItem {
  const IksItem(this.ta, this.en, this.howTa, this.howEn, this.techTa, this.techEn);
  final String ta, en, howTa, howEn, techTa, techEn;
}

const iksPractices = <IksItem>[
  IksItem(
    'பஞ்சகவ்யா',
    'Panchagavya',
    'பசுவின் ஐந்து பொருட்களைப் புளிக்க வைத்து, நீரில் கலந்து தெளிக்கும் வளர்ச்சி ஊக்கி.',
    'Five cow products fermented together, diluted in water and sprayed to boost growth.',
    'ஈரப்பதம் குறைவான காலையில் தெளிக்க ஆப் நேரம் சொல்லும்.',
    'The app suggests a dry morning to spray, from the humidity sensor.',
  ),
  IksItem(
    'ஜீவாமிர்தம்',
    'Jeevamirtham',
    'சாணம், கோமியம், வெல்லம், பயறு மாவு, மண் சேர்த்துப் புளிக்க வைத்த மண் உரம்.',
    'Dung, cow urine, jaggery, pulse flour and soil fermented to feed soil life.',
    'மண் ஈர சென்சார் ஊற்றிய பின் மண் எவ்வளவு ஈரம் தாங்குகிறது என்று காட்டும்.',
    'The soil sensor shows how long the soil holds water after you apply it.',
  ),
  IksItem(
    'வேப்பங்கொட்டை சாறு',
    'Neem seed kernel extract',
    'சாறு உறிஞ்சும் பூச்சிகளுக்கு எதிரான பாரம்பரிய இயற்கைத் தெளிப்பு (TNAU).',
    'A traditional botanical spray against sucking pests (TNAU).',
    'பூஞ்சை அல்லது பூச்சி அபாயம் உயரும்போது ஆப் எச்சரித்து வேம்பைப் பரிந்துரைக்கும்.',
    'When pest or fungus risk rises, the app warns and suggests neem first.',
  ),
  IksItem(
    'மூடாக்கு',
    'Mulching',
    'காய்ந்த இலைகளால் மண்ணை மூடுவது: நீர் ஆவியாவது குறைகிறது.',
    'Covering soil with dry leaves so less water evaporates.',
    'மண் ஈரம் நீண்ட நேரம் இருப்பதால் தானியங்கி பம்ப் குறைவாக ஓடும்.',
    'Soil stays moist longer, so the automatic pump runs less often.',
  ),
  IksItem(
    'மழை அறிதல்',
    'Reading the rain',
    'வானம், காற்று பார்த்து மழையை முன்பே அறிந்து நீர் பாய்ச்சுவதைத் தவிர்ப்பது.',
    'Farmers watch the sky and wind and skip watering before rain.',
    'மழை சென்சாரும் 3 நாள் வானிலை முன்னறிவிப்பும் இதையே தானாகச் செய்கின்றன.',
    'Our rain sensor and the 3-day forecast do the same automatically.',
  ),
];

/// Traditional uses only. Not medical advice.
const iksHerbs = <(String, String, String, String)>[
  ('துளசி', 'Tulsi', 'சளி, இருமலுக்கு வீட்டு வைத்தியமாகப் பயன்பட்டது', 'Used at home for cold and cough'),
  ('கற்பூரவல்லி', 'Karpooravalli', 'குழந்தைகளின் சளிக்கு இலைச் சாறு பயன்பட்டது', "Leaf juice used for children's colds"),
  ('கற்றாழை', 'Aloe vera', 'தோல், சிறு தீக்காயங்களுக்கு ஜெல் பயன்பட்டது', 'Gel used on skin and small burns'),
  ('புதினா', 'Mint', 'செரிமானத்துக்காக உணவில் சேர்க்கப்பட்டது', 'Added to food to help digestion'),
];

/// Plant id (lib/src/data/plants.dart) -> row in [iksHerbs].
const iksHerbIndex = {'tulsi': 0, 'karpooravalli': 1, 'kattralai': 2, 'pudhina': 3};

/// Classical Tamil sayings on farming (public domain).
const iksSayings = <(String, String)>[
  ('நீரின்றி அமையாது உலகு', 'Without water, the world cannot go on. (Thirukkural 20)'),
  ('சுழன்றும்ஏர்ப் பின்னது உலகம்', 'However the world turns, it follows the plough. (Thirukkural 1031)'),
  ('ஆடிப் பட்டம் தேடி விதை', 'Seek the Aadi season to sow.'),
];

/// Aadi month (about 17 July to 16 August): the traditional sowing season.
bool isAadi(DateTime d) =>
    (d.month == 7 && d.day >= 17) || (d.month == 8 && d.day <= 16);


/// Tamil solar months (start day is approximate, can shift by one day) and
/// what to do for the herbs in each season. Season facts are general Tamil
/// Nadu weather: hot Chithirai–Vaikasi, northeast monsoon Aippasi–Margazhi.
class TamilMonth {
  const TamilMonth(this.ta, this.en, this.month, this.day, this.doTa, this.doEn);
  final String ta, en;
  final int month, day; // starts on this Gregorian date (approx.)
  final String doTa, doEn;
}

const tamilMonths = <TamilMonth>[
  TamilMonth('சித்திரை', 'Chithirai', 4, 14, 'கடும் வெயில்: மூடாக்கு போட்டு, அதிகாலையில் நீர்.', 'Hottest weeks: mulch and water early morning.'),
  TamilMonth('வைகாசி', 'Vaikasi', 5, 15, 'வெயில் தொடரும்: இளம் செடிக்கு நிழல், இலைகளைக் காலையில் பறிக்கவும்.', 'Still hot: shade young plants, pick leaves in the morning.'),
  TamilMonth('ஆனி', 'Aani', 6, 15, 'காற்று அதிகம்: உயரமான செடிக்குக் குச்சி கட்டவும்.', 'Windy: tie tall plants to a stick.'),
  TamilMonth('ஆடி', 'Aadi', 7, 17, 'ஆடிப் பட்டம்: புதிய செடி நட நல்ல காலம்.', 'Aadi pattam: the traditional time to plant.'),
  TamilMonth('ஆவணி', 'Avani', 8, 17, 'புதிய செடி வேர் பிடிக்கும்: களை எடுக்கவும்.', 'New plants take root: remove weeds.'),
  TamilMonth('புரட்டாசி', 'Purattasi', 9, 17, 'மழை தொடங்கும்: தொட்டியில் நீர் வடிகிறதா பாருங்கள்.', 'Rains begin: check the pot drains well.'),
  TamilMonth('ஐப்பசி', 'Aippasi', 10, 18, 'வடகிழக்கு பருவமழை: நீர் தேங்காமல் பாருங்கள், பூஞ்சை கவனம்.', 'Northeast monsoon: no standing water, watch for fungus.'),
  TamilMonth('கார்த்திகை', 'Karthigai', 11, 17, 'மழையும் ஈரமும்: மழை இல்லாத நாளில் வேம்புத் தெளிப்பு.', 'Rain and damp: spray neem on a dry day.'),
  TamilMonth('மார்கழி', 'Margazhi', 12, 16, 'பனிக் காலம்: மாலையில் நீர் வேண்டாம். கோலம் போடும் மாதம்.', 'Cool, dewy mornings: no evening watering. The month of kolam.'),
  TamilMonth('தை', 'Thai', 1, 14, 'பொங்கல்: அறுவடை, செடியைக் கவாத்து செய்யவும்.', 'Pongal: harvest and trim the plants.'),
  TamilMonth('மாசி', 'Maasi', 2, 13, 'வறட்சி தொடங்கும்: சென்சார் சொல்வதைப் பார்த்து நீர்.', 'Dry season starts: water by the soil sensor.'),
  TamilMonth('பங்குனி', 'Panguni', 3, 15, 'வெப்பம் கூடும்: கோடைக்கு மூடாக்கு தயார் செய்யவும்.', 'Getting hot: get mulch ready for summer.'),
];

/// Index into [tamilMonths] for a date.
int tamilMonthIndex(DateTime d) {
  final key = d.month * 100 + d.day;
  var best = -1, bestKey = -1;
  for (var i = 0; i < tamilMonths.length; i++) {
    final m = tamilMonths[i];
    final k = m.month * 100 + m.day;
    if (k <= key && k > bestKey) {
      best = i;
      bestKey = k;
    }
  }
  return best >= 0 ? best : tamilMonths.indexWhere((m) => m.en == 'Margazhi'); // 1 Jan – 13 Jan
}

class IksScreen extends StatelessWidget {
  const IksScreen({super.key, this.now});
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final ta = s.ta;
    final aadi = isAadi(now ?? DateTime.now());
    Widget head(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
    );
    return Scaffold(
      appBar: AppBar(title: Text(ta ? 'பாரம்பரிய அறிவு' : 'Traditional knowledge')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            ta
                ? 'நம் முன்னோர்களின் வேளாண் அறிவு (IKS), சென்சார்களுடன் சேர்ந்து.'
                : 'Indian Knowledge Systems for farming, working together with our sensors.',
            style: TextStyle(color: c.muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.calendar_month_outlined, color: aadi ? c.leaf : c.muted),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      aadi
                          ? (ta ? 'இப்போது ஆடிப் பட்டம்: புதிய செடி நட நல்ல காலம்.' : 'It is Aadi pattam now: a good time to plant.')
                          : (ta ? 'ஆடிப் பட்டம் (ஜூலை 17 – ஆகஸ்ட் 16) பாரம்பரிய நடவுக் காலம்.' : 'Aadi pattam (17 July – 16 August) is the traditional planting season.'),
                      style: const TextStyle(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          head(ta ? 'தமிழ் மாத மூலிகை நாட்காட்டி' : 'Tamil month herb calendar'),
          _MonthCalendar(current: tamilMonthIndex(now ?? DateTime.now())),
          head(ta ? 'இயற்கை வேளாண் முறைகள்' : 'Natural farming practices'),
          for (final p in iksPractices)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ta ? p.ta : p.en, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                    if (ta) Text(p.en, style: TextStyle(color: c.muted, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text(ta ? p.howTa : p.howEn, style: const TextStyle(height: 1.5)),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 8),
                          child: Icon(Icons.sensors, size: 18, color: c.leaf),
                        ),
                        Expanded(child: Text(ta ? p.techTa : p.techEn, style: TextStyle(color: c.leaf, height: 1.5))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              ta ? 'சரியான அளவுகளை உள்ளூர் வேளாண் அலுவலரிடம் கேளுங்கள்.' : 'Ask your local agriculture officer for exact recipes.',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
          head(ta ? 'மூலிகைகளின் பாரம்பரியப் பயன்' : 'Traditional herbal uses'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                children: [
                  for (final (nTa, nEn, uTa, uEn) in iksHerbs)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 110, child: Text(ta ? nTa : nEn, style: const TextStyle(fontWeight: FontWeight.w500))),
                          Expanded(child: Text(ta ? uTa : uEn, style: const TextStyle(height: 1.4))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              ta ? 'இது பாரம்பரியப் பயன் மட்டும், மருத்துவ ஆலோசனை அல்ல. மருத்துவரிடம் கேளுங்கள்.' : 'Traditional use only, not medical advice. Ask a doctor.',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
          head(ta ? 'முன்னோர் மொழி' : 'Words of our elders'),
          for (final (t, e) in iksSayings)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t, style: TextStyle(fontSize: 17, color: c.leaf, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text(e, style: TextStyle(color: c.muted)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthCalendar extends StatefulWidget {
  const _MonthCalendar({required this.current});
  final int current;

  @override
  State<_MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<_MonthCalendar> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final ta = s.ta;
    final n = tamilMonths.length;
    final order = [for (var k = 0; k < n; k++) (widget.current + k) % n];
    final shown = _all ? order : order.take(1).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final i in shown)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        ta ? tamilMonths[i].ta : tamilMonths[i].en,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: i == widget.current ? c.leaf : null,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (i == widget.current)
                            Text(ta ? 'இந்த மாதம்' : 'This month', style: TextStyle(color: c.leaf, fontSize: 12)),
                          Text(ta ? tamilMonths[i].doTa : tamilMonths[i].doEn, style: const TextStyle(height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(_all ? (ta ? 'சுருக்கு' : 'Show less') : (ta ? '12 மாதங்களையும் காட்டு' : 'Show all 12 months')),
            ),
          ],
        ),
      ),
    );
  }
}
