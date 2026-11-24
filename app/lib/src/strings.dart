import 'package:material_ui/material_ui.dart';

/// All app text, Tamil + English. Tamil needs native-speaker review (owner).
class S {
  const S(this.ta);
  final bool ta;

  static S of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode == 'ta');

  String _(String tamil, String english) => ta ? tamil : english;

  String get appName => 'Smart Agro';
  // Tabs
  String get home => _('முகப்பு', 'Home');
  String get jarvis => 'Jarvis';
  String get camera => _('கேமரா', 'Camera');
  String get market => _('சந்தை', 'Market');
  String get more => _('மேலும்', 'More');
  String get diseases => _('நோய்கள்', 'Diseases');
  String get community => _('சமூகம்', 'Community');
  String get settings => _('அமைப்புகள்', 'Settings');
  String comingSoon(String phase) =>
      _('விரைவில் வருகிறது ($phase)', 'Coming soon ($phase)');

  // Login
  String get email => _('மின்னஞ்சல்', 'Email');
  String get password => _('கடவுச்சொல்', 'Password');
  String get signIn => _('உள்நுழை', 'Sign in');
  String get signOut => _('வெளியேறு', 'Sign out');
  String get signInFailed => _(
    'உள்நுழைய முடியவில்லை. மின்னஞ்சல், கடவுச்சொல் சரிபார்க்கவும்.',
    'Sign-in failed. Check email and password.',
  );
  String get noInternet => _(
    'இணைய இணைப்பு இல்லை. இணைத்து மீண்டும் முயலுங்கள்.',
    'No internet. Connect and try again.',
  );
  String get tooManyTries => _(
    'பல முறை முயன்றீர்கள். சில நிமிடம் கழித்து முயலுங்கள்.',
    'Too many tries. Wait a few minutes and try again.',
  );
  String get language => _('மொழி', 'Language');
  String get tagline => _(
    'உங்கள் துளசி செடியின் அறிவார்ந்த பாதுகாவலர்',
    'Smart care for your tulsi plant',
  );
  String get showPw => _('கடவுச்சொல்லை காட்டு', 'Show password');
  String get hidePw => _('கடவுச்சொல்லை மறை', 'Hide password');
  String get jarvisSoon =>
      _('Jarvis உடன் தமிழில் பேசுங்கள்', 'Talk to Jarvis in Tamil');
  String get cameraSoon =>
      _('இலை படம் எடுத்து அபாயம் பாருங்கள்', 'Photo a leaf to check for risks');
  String get marketSoon =>
      _('துளசி விலை மற்றும் விற்பனை ஆலோசனை', 'Tulsi prices and selling advice');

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

  String get lastKnown =>
      _('கடைசியாக கிடைத்த அளவீடுகள்', 'Last known readings');
  String get noDataYet => _(
    'பலகையிலிருந்து முதல் தரவுக்காக காத்திருக்கிறது',
    'Waiting for the first data from the board',
  );

  /// Firmware pump_result codes in plain words (break-ui #5).
  String pumpResultText(String code) => switch (code) {
    'started' => _('தொடங்கியது', 'Started'),
    'clamped' => _(
      'பாதுகாப்பு அளவுக்குக் குறைத்து இயக்கப்பட்டது',
      'Run shortened to the safe limit',
    ),
    'done' => _('முடிந்தது', 'Finished'),
    'refused:cooldown' => _(
      '10 நிமிட இடைவெளிக்காக காத்திருக்கிறது',
      'Waiting for the 10 min safety gap',
    ),
    'refused:busy' => _('ஏற்கனவே இயங்குகிறது', 'Already running'),
    'refused:invalid' => _(
      'தவறான கட்டளை, இயக்கவில்லை',
      'Invalid command, not run',
    ),
    'ignored:stale' => _(
      'பழைய கட்டளை, புறக்கணிக்கப்பட்டது',
      'Old command, ignored',
    ),
    _ => code,
  };
  String get unknownTime =>
      _('பலகை நேரம் தெரியவில்லை', 'Board time not known yet');
  String get waiting => _('தரவுக்காக காத்திருக்கிறது…', 'Waiting for data…');
  String get notMember => _(
    'இந்த கணக்குக்கு அனுமதி இல்லை (member இல்லை)',
    'This account is not a member of this board',
  );
  String get loadFailed => _(
    'தரவு ஏற்ற முடியவில்லை. இணையத்தை சரிபார்க்கவும்.',
    'Could not load data. Check the internet.',
  );

  // Risks
  String get risks => _('நோய் அபாய எச்சரிக்கைகள்', 'Disease risk alerts');
  String get riskNote => _(
    'இது அபாய எச்சரிக்கை மட்டும், நோய் கண்டறிதல் அல்ல',
    'This is a risk alert, not a diagnosis',
  );
  String get noRisk => _(
    'சமீபத்திய அளவீடுகளில் அபாயம் எதுவும் இல்லை',
    'No risk found in recent readings',
  );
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
  String riskCount(int n) =>
      _('$n அபாயத்தை கவனிக்க வேண்டும்', '$n risk${n == 1 ? '' : 's'} to check');
  String get noHistory =>
      _('இந்த நேரத்தில் தரவு இல்லை', 'No data in this time range');
  String rainHours(String h) => _('மழை: $h மணி நேரம்', 'Rain: $h hours');
}
