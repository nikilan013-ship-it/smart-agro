import 'package:material_ui/material_ui.dart';

/// All app text, Tamil + English. Tamil needs native-speaker review (owner).
class S {
  const S(this.ta);
  final bool ta;

  static S of(BuildContext context) => S(Localizations.localeOf(context).languageCode == 'ta');

  String _(String tamil, String english) => ta ? tamil : english;

  String get appName => 'Smart Agro';
  // Tabs
  String get home => _('முகப்பு', 'Home');
  String get jarvis => _('மூலிகை நண்பன்', 'Mooligai Nanban');
  String get camera => _('கேமரா', 'Camera');
  String get market => _('சந்தை', 'Market');
  String get more => _('மேலும்', 'More');
  String get diseases => _('நோய்கள்', 'Diseases');
  String get community => _('சமூகம்', 'Community');
  String get settings => _('அமைப்புகள்', 'Settings');
  String comingSoon(String phase) => _('விரைவில் வருகிறது ($phase)', 'Coming soon ($phase)');

  // Login
  String get email => _('மின்னஞ்சல்', 'Email');
  String get password => _('கடவுச்சொல்', 'Password');
  String get signIn => _('உள்நுழை', 'Sign in');
  String get signOut => _('வெளியேறு', 'Sign out');
  String get signInFailed => _(
    'உள்நுழைய முடியவில்லை. மின்னஞ்சல், கடவுச்சொல் சரிபார்க்கவும்.',
    'Sign-in failed. Check email and password.',
  );
  String get noInternet =>
      _('இணைய இணைப்பு இல்லை. இணைத்து மீண்டும் முயலுங்கள்.', 'No internet. Connect and try again.');
  String get tooManyTries => _(
    'பல முறை முயன்றீர்கள். சில நிமிடம் கழித்து முயலுங்கள்.',
    'Too many tries. Wait a few minutes and try again.',
  );
  String get language => _('மொழி', 'Language');
  String get tagline => _('உங்கள் துளசி செடியின் அறிவார்ந்த பாதுகாவலர்', 'Smart care for your tulsi plant');
  String get showPw => _('கடவுச்சொல்லை காட்டு', 'Show password');
  String get hidePw => _('கடவுச்சொல்லை மறை', 'Hide password');
  String get jarvisSoon => _('மூலிகை நண்பனுடன் தமிழில் பேசுங்கள்', 'Talk to Mooligai Nanban in Tamil');
  String get cameraSoon => _('இலை படம் எடுத்து அபாயம் பாருங்கள்', 'Photo a leaf to check for risks');
  String get marketSoon => _('துளசி விலை மற்றும் விற்பனை ஆலோசனை', 'Tulsi prices and selling advice');

  // Dashboard
  String get plant => _('துளசி செடி', 'Tulsi plant');
  String get temperature => _('வெப்பநிலை', 'Temperature');
  String get humidity => _('ஈரப்பதம்', 'Humidity');
  String get soil => _('மண் ஈரப்பதம்', 'Soil moisture');
  String get rain => _('மழை', 'Rain');
  String get raining => _('பெய்கிறது', 'Raining');
  String get notRaining => _('இல்லை', 'No rain');
  String get pump => _('பம்ப்', 'Pump');
  String get on => _('இயங்குகிறது', 'ON');
  String get off => _('நின்றுள்ளது', 'OFF');
  String lastPump(String r) => _('கடைசி இயக்கம்: $r', 'Last run: $r');
  String get noData => '--';
  String live(int min) => min <= 0
      ? _('இப்போது புதுப்பிக்கப்பட்டது', 'Updated just now')
      : _('$min நிமிடம் முன் புதுப்பிக்கப்பட்டது', 'Updated $min min ago');

  /// Board silent for [sec] seconds, in the biggest sensible unit
  /// (break-ui #4: never "4320 min").
  String stale(int sec) {
    final m = sec ~/ 60, h = sec ~/ 3600, d = sec ~/ 86400;
    final ta = d >= 1
        ? '$d ${d == 1 ? 'நாளாக' : 'நாட்களாக'}'
        : h >= 1
        ? '$h மணி நேரமாக'
        : '$m நிமிடமாக';
    final en = d >= 1
        ? '$d ${d == 1 ? 'day' : 'days'}'
        : h >= 1
        ? '$h ${h == 1 ? 'hour' : 'hours'}'
        : '$m min';
    return _('பலகை $ta தரவு அனுப்பவில்லை', 'Board silent for $en');
  }

  String get lastKnown => _('கடைசியாக கிடைத்த அளவீடுகள்', 'Last known readings');
  String get noDataYet =>
      _('பலகையிலிருந்து முதல் தரவுக்காக காத்திருக்கிறது', 'Waiting for the first data from the board');

  /// Firmware pump_result codes in plain words (break-ui #5).
  String pumpResultText(String code) => switch (code) {
    'started' => _('தொடங்கியது', 'Started'),
    'clamped' => _('பாதுகாப்பு அளவுக்குக் குறைத்து இயக்கப்பட்டது', 'Run shortened to the safe limit'),
    'done' => _('முடிந்தது', 'Finished'),
    'refused:cooldown' => _('10 நிமிட இடைவெளிக்காக காத்திருக்கிறது', 'Waiting for the 10 min safety gap'),
    'refused:busy' => _('ஏற்கனவே இயங்குகிறது', 'Already running'),
    'refused:invalid' => _('தவறான கட்டளை, இயக்கவில்லை', 'Invalid command, not run'),
    'ignored:stale' => _('பழைய கட்டளை, புறக்கணிக்கப்பட்டது', 'Old command, ignored'),
    _ => code,
  };
  String get unknownTime => _('பலகை நேரம் தெரியவில்லை', 'Board time not known yet');
  String get waiting => _('தரவுக்காக காத்திருக்கிறது…', 'Waiting for data…');
  String get notMember =>
      _('இந்த கணக்குக்கு அனுமதி இல்லை (member இல்லை)', 'This account is not a member of this board');
  String get loadFailed =>
      _('தரவு ஏற்ற முடியவில்லை. இணையத்தை சரிபார்க்கவும்.', 'Could not load data. Check the internet.');

  // Risks
  String get risks => _('நோய் அபாய எச்சரிக்கைகள்', 'Disease risk alerts');
  String get riskNote =>
      _('இது அபாய எச்சரிக்கை மட்டும், நோய் கண்டறிதல் அல்ல', 'This is a risk alert, not a diagnosis');
  String get noRisk => _('சமீபத்திய அளவீடுகளில் அபாயம் எதுவும் இல்லை', 'No risk found in recent readings');
  String level(String l) => switch (l) {
    'high' => _('அதிகம்', 'High'),
    'medium' => _('நடுத்தரம்', 'Medium'),
    _ => _('குறைவு', 'Low'),
  };
  String get inspect => _('இலைகளை பார்த்து சரிபார்க்கவும்', 'Check the leaves');

  // History
  String get history => _('வரலாறு', 'History');
  String get h24 => _('24 மணி', '24 h');
  String get d7 => _('7 நாள்', '7 days');
  String get minL => _('குறைந்தது', 'Min');
  String get avgL => _('சராசரி', 'Avg');
  String get maxL => _('அதிகம்', 'Max');

  // Header
  String get checking => _('சரிபார்க்கிறது…', 'Checking…');
  String get plantSafe => _('செடி நலமாக உள்ளது', 'The plant is doing well');
  String riskCount(int n) => _('$n அபாயத்தை கவனிக்க வேண்டும்', '$n risk${n == 1 ? '' : 's'} to check');
  String get noHistory => _('இந்த நேரத்தில் தரவு இல்லை', 'No data in this time range');
  String rainHours(String h) => _('மழை: $h மணி நேரம்', 'Rain: $h hours');

  // Mooligai Nanban
  String get jarvisHint => _('மைக்கை அழுத்தி தமிழில் கேளுங்கள்', 'Tap the mic and ask in Tamil');
  String get listening => _('கேட்கிறேன்…', 'Listening…');
  String get thinking => _('யோசிக்கிறேன்…', 'Thinking…');
  String get speaking => _('பேசுகிறேன்…', 'Speaking…');
  String get typeHere => _('இங்கே எழுதவும்', 'Type here');
  String get send => _('அனுப்பு', 'Send');
  String get stop => _('நிறுத்து', 'Stop');
  String get askAgainAuto => _('பதிலுக்குப் பின் மீண்டும் கேட்கும்', 'Listen again after answering');
  String get offlineAnswer => _('இணையம் இல்லாத பதில்', 'Offline answer');
  String get aiOnline => _('Gemini AI இணைப்பில் உள்ளது', 'Gemini AI connected');
  String get aiOffline => _('இணையம் இல்லாமல் அடிப்படை பதில்கள்', 'Basic answers without internet');
  String get noMic => _(
    'இந்த போனில் குரல் உள்ளீடு இல்லை. எழுதிக் கேளுங்கள்.',
    'Voice input is not available on this phone. Type your question.',
  );
  String get noTamilVoice => _(
    'குறிப்பு: மூலிகை நண்பனின் தமிழ் குரல் கேட்கவில்லை என்றால், போன் அமைப்புகள் > உரை-குரல் > Google > தமிழ் குரலை நிறுவுங்கள்.',
    'Tip: if Mooligai Nanban does not speak Tamil, install the Tamil voice in phone Settings > Text-to-speech > Google.',
  );
  String get aiUnreachable =>
      _('Gemini இப்போது கிடைக்கவில்லை · அடிப்படை பதில்கள்', 'Gemini not reachable now · basic answers');
  String get aiRetry => _('மீண்டும் முயல்', 'Retry');
  List<String> get suggestions => ta
      ? const [
          'செடிக்கு தண்ணீர் தேவையா?',
          'என் செடி நலமாக இருக்கிறதா?',
          'இலை ஏன் மஞ்சளாக உள்ளது?',
          'இப்போது வெப்பநிலை என்ன?',
        ]
      : const [
          'Does the plant need water?',
          'Is my plant okay?',
          'Why are the leaves yellow?',
          'What is the temperature now?',
        ];
  String pumpConfirm(int sec) => _('பம்பை $sec விநாடி இயக்கவா?', 'Run the pump for $sec seconds?');
  String get pumpConfirmNote => _(
    'பலகை அதிகபட்சம் 20 விநாடி, 10 நிமிட இடைவெளி விதிகளைப் பின்பற்றும்.',
    'The board keeps its limits: max 20 seconds, 10 minute gap.',
  );
  String get yesRun => _('ஆம், இயக்கு', 'Yes, run');
  String get no => _('வேண்டாம்', 'No');
  String get pumpSent => _(
    'பம்ப் இயக்கக் கோரிக்கை அனுப்பினேன். பலகையின் பதிலுக்காக காத்திருக்கிறேன்.',
    'I sent the pump request. Waiting for the board.',
  );
  String get pumpCancelled => _('சரி, பம்பை இயக்கவில்லை.', 'Okay, I did not run the pump.');
  String get pumpFailed => _(
    'கோரிக்கையை அனுப்ப முடியவில்லை. இணையத்தைச் சரிபார்க்கவும்.',
    'Could not send the request. Check the internet.',
  );
  String get pumpNoReply => _(
    'பலகையிடமிருந்து பதில் வரவில்லை. பலகை இயங்குகிறதா என்று பாருங்கள்.',
    'No reply from the board. Check that it is on.',
  );
  String pumpSays(String r) => _('பலகை: $r', 'Board: $r');

  // Disease finder (camera)
  String get camIntro => _(
    'இலையை அருகில், நல்ல வெளிச்சத்தில் படம் எடுங்கள். AI பார்த்து, சென்சார் தரவுடன் சேர்த்து சொல்லும்.',
    'Photograph one leaf up close in good light. The AI checks it together with the sensor data.',
  );
  String get camTake => _('படம் எடு', 'Take photo');
  String get camGallery => _('கேலரி', 'Gallery');
  String get camChecking => _('இலையைப் பார்க்கிறேன்…', 'Checking the leaf…');
  String get camSpeak => _('கேட்க', 'Listen');
  String get camConfidence => _('நம்பிக்கை', 'Confidence');
  String get camSeen => _('படத்தில் தெரிவது', 'Seen in the photo');
  String get camWhatToDo => _('என்ன செய்யலாம்', 'What to do');
  String get camNote => _(
    'இது வாய்ப்பு மட்டும், நோய் கண்டறிதல் அல்ல. சந்தேகம் இருந்தால் வேளாண்மை அலுவலரிடம் கேளுங்கள்',
    'This is a possibility, not a diagnosis. If unsure, ask an agriculture officer',
  );
  String camPossible(String name) => _('$name ஆக இருக்கலாம்', 'Possibly $name');
  String camSensorAgrees(String level) =>
      _('சென்சார்களும் இந்த அபாயத்தைக் காட்டுகின்றன ($level)', 'The sensors also show this risk ($level)');
  String camTitle(String status) => switch (status) {
    'healthy' => _('இலை நலமாகத் தெரிகிறது', 'The leaf looks healthy'),
    'retake' => _('மீண்டும் படம் எடுங்கள்', 'Please retake the photo'),
    'not_tulsi' => _('இது துளசி இலையாகத் தெரியவில்லை', 'This does not look like a tulsi leaf'),
    'offline' => _('AI இப்போது கிடைக்கவில்லை', 'AI is not available now'),
    'quota' => _('இன்றைய இலவச AI அளவு முடிந்தது', "Today's free AI limit is used up"),
    'locked' => _('AI போன் ஆப்பில் மட்டும்', 'AI works in the phone app'),
    _ => _('உறுதியாகச் சொல்ல முடியவில்லை', 'Not sure from this photo'),
  };
  String get camHealthy => _(
    'இலை நலமாகத் தெரிகிறது. நோய் அறிகுறி எதுவும் தெரியவில்லை.',
    'The leaf looks healthy. No signs of disease are visible.',
  );
  String get camRetake => _(
    'படம் தெளிவாக இல்லை. நல்ல வெளிச்சத்தில், இலையை அருகில் வைத்து மீண்டும் எடுங்கள்.',
    'The photo is not clear. Retake it close up in good light.',
  );
  String get camNotTulsi => _(
    'இது துளசி இலையாகத் தெரியவில்லை. ஒரு துளசி இலையைப் படம் எடுங்கள்.',
    'This does not look like a tulsi leaf. Please photograph a tulsi leaf.',
  );
  String get camQuota => _(
    'இன்றைய இலவச Gemini அளவு முடிந்துவிட்டது. சில நிமிடங்கள் கழித்து அல்லது மதியம் 1:30க்குப் பிறகு மீண்டும் முயலுங்கள்.',
    "Today's free Gemini limit is used up. Try again in a few minutes or after 1:30 pm.",
  );
  String get camLocked => _(
    'பாதுகாப்புக்காக, இலை சோதனை AI எங்கள் போன் ஆப்பில் மட்டும் இயங்கும். இணையதளம் நேரடி தரவைக் காட்ட மட்டுமே.',
    'For safety, the leaf-check AI runs only in our phone app. The website shows live data only.',
  );
  String get camOffline => _(
    'AI இப்போது கிடைக்கவில்லை. இணையத்தைச் சரிபார்த்து மீண்டும் முயலுங்கள்.',
    'The AI is not available now. Check the internet and try again.',
  );
  String get camUnknown => _(
    'இந்தப் படத்திலிருந்து உறுதியாகச் சொல்ல முடியவில்லை. வேறு கோணத்தில் எடுங்கள்.',
    'I cannot tell from this photo. Try another angle.',
  );
  String camSpokenPossible(
    String name,
    int pct,
    String advice, {
    required bool sensor,
    required bool serious,
  }) => ta
      ? 'இது $name ஆக இருக்கலாம். நம்பிக்கை $pct சதவீதம். '
            '${sensor ? 'சென்சார்களும் இதே அபாயத்தைக் காட்டுகின்றன. ' : ''}$advice'
            '${serious ? ' அருகில் உள்ள வேளாண்மை அலுவலரிடமும் கேளுங்கள்.' : ''}'
      : 'This may be $name, about $pct percent sure. '
            '${sensor ? 'The sensors show the same risk. ' : ''}'
            '${serious ? 'Please also ask a local agriculture officer.' : ''}';

  // Quick report (P4b)
  String get reportButton => _('AI அறிக்கை', 'AI report');
  String get reportTitle => _('செடியின் AI அறிக்கை', 'AI plant report');
  // Mooligai Nanban call screen (needs native Tamil review)
  String get jarvisName => _('மூலிகை நண்பன்', 'Mooligai Nanban');
  String get callIncoming => _('அழைக்கிறது…', 'Calling…');
  String get callConnecting => _('இணைக்கிறது…', 'Connecting…');
  String get callFromJarvis =>
      _('மூலிகை நண்பன் அழைப்பு · உங்கள் துளசி பற்றி', 'Mooligai Nanban call · about your tulsi');
  String get callOutgoing => _('மூலிகை நண்பனுடன் பேசுகிறீர்கள்', 'You are talking to Mooligai Nanban');
  String get callRingSay => _('மூலிகை நண்பன் அழைக்கிறது', 'Mooligai Nanban is calling');
  String get callRingUrgent => _('அவசரம்: மூலிகை நண்பன் அழைக்கிறது', 'Urgent: Mooligai Nanban is calling');
  String get callUrgent => _('அவசர அழைப்பு · உங்கள் துளசி', 'Urgent call · your tulsi');
  String get callWeekly => _('வார அறிக்கை அழைப்பு', 'Weekly report call');
  // Pump sentence sheet
  String get sheetWater => _('துளசிக்கு', 'Water the tulsi for');
  String sheetSeconds(int n) => _('$n விநாடி தண்ணீர்', '$n seconds');
  String get sheetStarting => _('தொடங்குவது', 'starting');
  String get sheetNow => _('இப்போது', 'now');
  String get mkHarvestReset => _('அறுவடை திட்டம் மீட்டமைக்கப்பட்டது', 'Harvest plan reset');
  // Manual pump control (Home)
  String get pumpManual => _('பம்ப் கட்டுப்பாடு', 'Pump control');
  String get pumpManualNote => _(
    'பலகை விதிகள்: அதிகபட்சம் 20 விநாடி, பிறகு 10 நிமிட ஓய்வு',
    'Board rules: max 20 s, then a 10 min rest',
  );
  String get pumpWater => _('தண்ணீர் விடு', 'Water now');
  String pumpSecs(int n) => _('$n விநாடி', '$n s');
  // Scheduled Mooligai Nanban calls
  String get schedTitle => _('மூலிகை நண்பன் அழைப்பு நேரங்கள்', 'Mooligai Nanban call times');
  String get schedSub =>
      _('குறிப்பிட்ட நேரத்தில் மூலிகை நண்பன் அழைக்கும்', 'Mooligai Nanban calls you at the times you set');
  String get schedAdd => _('அழைப்பு நேரம் சேர்', 'Add a call time');
  String get schedEmpty => _(
    'நேரம் எதுவும் இல்லை. சேர்க்கவும், அல்லது மூலிகை நண்பனிடம் "இன்று மாலை 6 மணிக்கு அழை" என்று சொல்லுங்கள்.',
    'No call times yet. Add one, or tell Mooligai Nanban "call me today at 6 pm".',
  );
  String get schedNote => _(
    'ஆப் திறந்திருக்கும்போது அல்லது சமீபத்திய ஆப்களில் இருக்கும்போது அழைக்கும்.',
    'Mooligai Nanban calls while the app is open or in recent apps.',
  );
  String get schedChange => _('நேரத்தை மாற்று', 'Change time');
  String get schedDelete => _('நீக்கு', 'Delete');
  String get schedPast => _('அந்த நேரம் கடந்துவிட்டது', 'That time has passed');
  // Diseases screen (details in English from the checked rules file; Tamil advice)
  String get dzIntro => _(
    'சென்சார் தரவின் இன்றைய அபாயம். இது அபாய எச்சரிக்கை மட்டுமே, நோய் கண்டறிதல் அல்ல.',
    "Today's risk from the sensor data. A risk alert only, not a diagnosis.",
  );
  String get dzNoRisk => _('இப்போது அபாயம் இல்லை', 'No risk now');
  String dzRisk(String level) => _('அபாயம்: $level', 'Risk: $level');
  String get dzWhatToDo => _('என்ன செய்வது', 'What to do');
  String get dzLooks => _('எப்படித் தெரியும்', 'What it looks like');
  String get dzCause => _('காரணம்', 'Cause');
  String get dzSpread => _('எப்படிப் பரவும்', 'How it spreads');
  String get dzCure => _('இயற்கை, பாரம்பரியத் தீர்வு', 'Organic and traditional remedy');
  String get dzEnglishNote =>
      _('விவரங்கள் சரிபார்த்த ஆதாரங்களிலிருந்து ஆங்கிலத்தில் உள்ளன', 'Details are from checked sources');
  String get jarvisNav => _('நண்பன்', 'Nanban');
  String get dzSource =>
      _('ஆதாரம்: TNAU மற்றும் பிற (docs/SOURCES.md)', 'Source: TNAU and others (docs/SOURCES.md)');
  // Garden: more plants (dropdown on Home)
  String get plantPick => _('செடியைத் தேர்வு செய்க', 'Choose a plant');
  String plantTotal(int n, int live) =>
      _('மொத்தம் $n செடிகள் · $live இணைப்பில்', 'Total $n plants · $live connected');
  String get plantLive => _('சென்சார் இணைப்பில் · நேரடி தரவு', 'Sensor connected · live data');
  String get plantNotConnected => _('சென்சார் இன்னும் இணைக்கப்படவில்லை', 'No sensor yet');
  String get plantNoBoard =>
      _('இந்த செடிக்கு இன்னும் சென்சார் பலகை இல்லை', 'This plant has no sensor board yet');
  String get plantNoBoardHow => _(
    'எதிர்காலத்தில் இதற்கும் ஒரு ESP8266 பலகையை (வெப்பநிலை, ஈரப்பதம், மண் ஈரம், மழை சென்சார்கள்) இணைத்தால், துளசியைப் போலவே இங்கே நேரடி தரவு, அபாய எச்சரிக்கை மற்றும் தானியங்கி நீர்ப்பாசனம் வரும். புதிய செடிகளையும் இந்தப் பட்டியலில் சேர்க்கலாம்.',
    'In future, connect an ESP8266 board (temperature, humidity, soil and rain sensors) to this plant and it gets live data, risk alerts and automatic watering here, just like the tulsi. More plants can be added to this list too.',
  );
  String get alertSmall => _('சிறிய எச்சரிக்கை', 'small alert');
  String get camErrorDetail => _('விவரம்', 'Detail');
  String get plantCare => _('அடிப்படை பராமரிப்பு', 'Basic care');
  String get plantNoCare => _(
    'சரிபார்த்த பராமரிப்பு தகவல் இன்னும் இல்லை. உள்ளூர் வேளாண்மை அலுவலரிடம் கேளுங்கள்.',
    'No checked care facts yet. Ask a local agriculture officer.',
  );
  String get plantSource => _('ஆதாரம்', 'Source');
  // Weather (Open-Meteo)
  String get wxTitle => _('வானிலை முன்னறிவிப்பு', 'Weather forecast');
  String get wxDistrict => _('உங்கள் மாவட்டம்', 'Your district');
  String get wxToday => _('இன்று', 'Today');
  String get wxTomorrow => _('நாளை', 'Tomorrow');
  String get wxDayAfter => _('நாளை மறுநாள்', 'Day after');
  String get wxUnavailable => _('முன்னறிவிப்பு இப்போது கிடைக்கவில்லை', 'Forecast not available now');
  String wxRainSoon(int p) => _(
    'அடுத்த 6 மணி நேரத்தில் மழை வாய்ப்பு $p% · தானியங்கி நீர் நிறுத்தப்படும்',
    'Rain chance $p% in the next 6 h · automatic watering pauses',
  );
  String get wxSource => _('வானிலை: Open-Meteo (CC BY 4.0)', 'Weather: Open-Meteo (CC BY 4.0)');
  String get callAccept => _('ஏற்க', 'Answer');
  String get callDecline => _('நிராகரி', 'Decline');
  String get callEnd => _('முடி', 'End');
  String get callTalk => _('பேசு', 'Talk');
  String get callTapToTalk => _('பேச மைக்கைத் தட்டவும்', 'Tap the mic to talk');
  String get callEnded => _('அழைப்பு முடிந்தது', 'Call ended');
  String get callJarvis => _('மூலிகை நண்பனை அழை', 'Call Mooligai Nanban');
  String get callTest => _('சோதனை: மூலிகை நண்பன் அழைப்பு', 'Test: Mooligai Nanban calls me');
  String get callTestNote => _('கண்காட்சி டெமோவுக்கு', 'For the exhibition demo');
  String get callMissed =>
      _('மூலிகை நண்பன் அழைப்பைத் தவறவிட்டீர்கள்', 'You missed a call from Mooligai Nanban');
  String get weeklyTitle => _('இந்த வார சுருக்கம்', "This week's summary");
  String get weeklyButton => _('இந்த வார சுருக்கம்', "This week's summary");

  // Market (P7 exhibition cut)
  String get mkHarvest => _('அறுவடை திட்டம்', 'Harvest plan');
  String get mkPickPlanted => _('நட்ட தேதியைத் தேர்வு செய்க', 'Pick the planting date');
  String mkPlanted(String d) => _('நட்டது: $d', 'Planted: $d');
  String get mkHarvestHint => _(
    'நட்ட தேதியைத் தேர்வு செய்தால் அடுத்த அறுவடை நாள் தெரியும்.',
    'Pick the planting date to see the next harvest day.',
  );
  String mkNextHarvest(int n, String d) => _('அறுவடை $n: $d', 'Harvest $n: $d');
  String get mkToday => _('இன்றே அறுவடை செய்யலாம்', 'You can harvest today');
  String mkDaysLeft(int left, int age) =>
      _('இன்னும் $left நாட்கள் (செடியின் வயது $age நாட்கள்)', '$left days left (plant is $age days old)');
  String get mkHarvestNote => _(
    'TNAU: முதல் அறுவடை 90 நாளில் (முழு பூக்கும் நிலை), பிறகு 75 நாளுக்கு ஒருமுறை. இலை தரத்துக்கு பூக்கும் முன் அறுவடை செய்யலாம்.',
    'TNAU: first harvest at 90 days (full bloom), then every 75 days. For leaf quality you may harvest just before flowering.',
  );
  String get mkProfit => _('லாபம் / நஷ்டம்', 'Profit / loss');
  String get mkPrice => _('உள்ளூர் விலை (₹ / கிலோ)', 'Local price (₹ / kg)');
  String get mkPriceHint => _('சந்தையில் கேட்டு எழுதவும்', 'Ask at your market');
  String get mkYield => _('விளைச்சல் (கிலோ)', 'Yield (kg)');
  String get mkCost => _('மொத்த செலவு (₹)', 'Total cost (₹)');
  String get mkFillIn => _('விலை மற்றும் விளைச்சலை எழுதவும்.', 'Enter the price and the yield.');
  String get mkRevenue => _('வருமானம்', 'Revenue');
  String get mkCostTotal => _('செலவு', 'Cost');
  String get mkProfitWord => _('லாபம்', 'Profit');
  String get mkLoss => _('நஷ்டம்', 'Loss');
  String mkBreakEven(String p) =>
      _('நஷ்டம் இல்லாமல் இருக்க குறைந்தபட்ச விலை: $p / கிலோ', 'Break-even price: $p / kg');
  String mkWhatIf(int pct) => _('விலை $pct% மாறினால்', 'If the price changes by $pct%');
  String get mkPriceNote => _(
    'விலை நீங்கள் எழுதியது மட்டுமே. நேரடி சந்தை விலை இணைப்பு அடுத்த கட்டத்தில்.',
    'Prices are only what you enter. Live mandi prices come in the next version.',
  );

  String get aiConnecting => _('Gemini AI உடன் இணைக்கிறது…', 'Connecting to Gemini AI…');
  String aiModel(String m) => _('Gemini AI இணைப்பில் உள்ளது ($m)', 'Gemini AI connected ($m)');

  // Community map (P8 exhibition cut)
  String get sampleNote => _(
    'மாதிரி தரவு: இவை உண்மையான விவசாயிகள் அல்ல. எதிர்காலத்தில் அருகிலுள்ள துளசி வளர்ப்பவர்கள் இங்கே தெரிவார்கள்.',
    'Sample data: these are not real growers. In future, nearby tulsi growers will appear here.',
  );
  String get sampleWord => _('மாதிரி', 'sample');
  String sampleRisk(String level) => _('அபாயம்: $level (மாதிரி)', 'Risk: $level (sample)');
  String get close => _('மூடு', 'Close');
}
