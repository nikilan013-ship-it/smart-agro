// Offline Jarvis: no internet, no Gemini. Answers the common questions from
// the same tool data with fixed, reviewed sentences (spoken-Tamil style).
// Stage safety net: if Gemini or Wi-Fi fails, Jarvis still answers correctly.
import 'jarvis_tools.dart';

bool _isTamil(String s) => RegExp(r'[஀-௿]').hasMatch(s);

String _n(Object? v) => v is num ? v.round().toString() : '--';

String offlineAnswer(String question, JarvisTools tools) {
  final ta = _isTamil(question) || question.trim().isEmpty;
  String t(String tamil, String english) => ta ? tamil : english;
  final q = question.toLowerCase();
  bool has(List<String> words) => words.any(q.contains);

  final d = tools.sensorData();
  if (d['available'] != true) {
    return t(
      'பலகையிலிருந்து இன்னும் தரவு வரவில்லை. பலகையின் மின்சாரம் மற்றும் வைஃபையைச் சரிபார்க்கவும்.',
      'The board has not sent data yet. Please check its power and Wi-Fi.',
    );
  }
  final stale = d['data_is_stale'] == true;
  final staleNote = stale
      ? t(' இது பழைய தரவு, பலகை இப்போது அனுப்பவில்லை.', ' This is old data; the board is not sending now.')
      : '';

  if (has(['பம்ப்', 'pump'])) {
    return t(
          'பம்ப் இயக்க இணைய இணைப்பு தேவை. மண் ஈரப்பதம் ${_n(d['soil_moisture_pct'])} சதவீதம்.',
          'Starting the pump needs the internet. Soil moisture is ${_n(d['soil_moisture_pct'])} percent.',
        ) +
        staleNote;
  }
  if (has(['மழை', 'rain'])) {
    final r = d['raining_now'];
    return (r == null
            ? t('மழை சென்சாரிலிருந்து தகவல் இல்லை.', 'No data from the rain sensor.')
            : r == true
            ? t('இப்போது மழை பெய்கிறது. தண்ணீர் ஊற்ற வேண்டாம்.', 'It is raining now. No need to water.')
            : t('இப்போது மழை இல்லை.', 'It is not raining now.')) +
        staleNote;
  }
  if (has(['தண்ணீர்', 'நீர்', 'water', 'மண்', 'soil', 'காய்'])) {
    final s = d['soil_state'];
    final pct = _n(d['soil_moisture_pct']);
    return switch (s) {
          'dry' => t(
            'மண் காய்ந்துள்ளது, ஈரப்பதம் $pct சதவீதம். செடிக்கு தண்ணீர் தேவை.',
            'The soil is dry at $pct percent. The plant needs water.',
          ),
          'wet' => t(
            'மண் ஈரமாக உள்ளது, ஈரப்பதம் $pct சதவீதம். இப்போது தண்ணீர் வேண்டாம்.',
            'The soil is wet at $pct percent. No water needed now.',
          ),
          'ok' => t(
            'மண் ஈரப்பதம் $pct சதவீதம், சரியான அளவு. இப்போது தண்ணீர் தேவையில்லை.',
            'Soil moisture is $pct percent, a good level. No water needed now.',
          ),
          _ => t(
            'மண் சென்சாரிலிருந்து தகவல் இல்லை. கம்பியைச் சரிபார்க்கவும்.',
            'No data from the soil sensor. Please check its wire.',
          ),
        } +
        staleNote;
  }
  if (has(['வெப்ப', 'சூடு', 'temperature', 'temp', 'hot', 'heat'])) {
    return (d['temperature_c'] == null
            ? t('வெப்பநிலை சென்சாரிலிருந்து தகவல் இல்லை.', 'No data from the temperature sensor.')
            : t(
                'வெப்பநிலை ${_n(d['temperature_c'])} டிகிரி செல்சியஸ்.',
                'The temperature is ${_n(d['temperature_c'])} degrees Celsius.',
              )) +
        staleNote;
  }
  if (has(['ஈரப்பதம்', 'humidity', 'humid'])) {
    return (d['air_humidity_pct'] == null
            ? t('ஈரப்பத சென்சாரிலிருந்து தகவல் இல்லை.', 'No data from the humidity sensor.')
            : t(
                'காற்றின் ஈரப்பதம் ${_n(d['air_humidity_pct'])} சதவீதம்.',
                'Air humidity is ${_n(d['air_humidity_pct'])} percent.',
              )) +
        staleNote;
  }
  // Default and "how is my plant / risk / report" questions.
  final risks = tools.diseaseRisks();
  final alerts = (risks['alerts'] as List?) ?? const [];
  final summary = t(
    'வெப்பநிலை ${_n(d['temperature_c'])} டிகிரி, மண் ஈரப்பதம் ${_n(d['soil_moisture_pct'])} சதவீதம்.',
    'Temperature ${_n(d['temperature_c'])} degrees, soil moisture ${_n(d['soil_moisture_pct'])} percent.',
  );
  if (alerts.isEmpty) {
    return t('செடி நலமாக உள்ளது. ', 'The plant is doing well. ') + summary + staleNote;
  }
  final a = alerts.first as Map;
  return t('${a['name_ta']} அபாயம் உள்ளது. ${a['advice_ta']} ', '${a['name_en']} risk. ') +
      summary +
      staleNote;
}
