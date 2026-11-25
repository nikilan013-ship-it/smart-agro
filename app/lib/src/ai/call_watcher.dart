import 'dart:async';

import '../data/reading.dart';
import '../data/risk.dart';
import 'call_schedule.dart';
import 'jarvis_tools.dart';

/// Why Jarvis rings the owner. The first sentence is built here from real
/// data (no AI), so what Jarvis says first is always correct. [askTa]/[askEn]
/// (optional) is then asked to Jarvis (tools + number guard), e.g. the weekly
/// report.
class CallReason {
  const CallReason({
    required this.key,
    required this.titleTa,
    required this.titleEn,
    required this.messageTa,
    required this.messageEn,
    this.urgent = false,
    this.askTa,
    this.askEn,
    this.importance = 1.0,
  });

  /// How important this is, 0..1. Above [callAbove] (60 %) the phone rings
  /// like a call; otherwise an alert notification with its own sound.
  final double importance;
  static const callAbove = 0.6;
  bool get asCall => importance > callAbove;
  final String key; // same key is not called again within the cooldown
  final String titleTa;
  final String titleEn;
  final String messageTa;
  final String messageEn;
  final bool urgent; // quick "serious problem" call
  final String? askTa;
  final String? askEn;

  /// A manual "call Mooligai Nanban" (Jarvis tab).
  static const manual = CallReason(
    key: 'manual',
    titleTa: 'மூலிகை நண்பன்',
    titleEn: 'Mooligai Nanban',
    messageTa: 'வணக்கம், நான் மூலிகை நண்பன். உங்கள் துளசி செடி பற்றி கேளுங்கள்.',
    messageEn: 'Hello, I am Mooligai Nanban. Ask me about your tulsi plant.',
  );

  /// Exhibition demo from More: rings like a real urgent alert.
  static const test = CallReason(
    key: 'test',
    urgent: true,
    titleTa: 'சோதனை அழைப்பு',
    titleEn: 'Test call',
    messageTa:
        'வணக்கம், நான் மூலிகை நண்பன். இது ஒரு சோதனை அழைப்பு. செடிக்கு அபாயம் வந்தால் நான் இப்படி உங்களை அழைப்பேன். '
        'உங்கள் செடி பற்றி கேளுங்கள்.',
    messageEn:
        'Hello, I am Mooligai Nanban. This is a test call. If your plant is at risk, I will call you like this. '
        'Ask me about your plant.',
  );

  /// Weekly report call: full summary incl. the small, less important notes.
  static CallReason weekly(String week) => CallReason(
    key: 'weekly:$week',
    titleTa: 'வார அறிக்கை',
    titleEn: 'Weekly report',
    messageTa: 'வணக்கம், நான் மூலிகை நண்பன். உங்கள் துளசியின் இந்த வார அறிக்கை சொல்கிறேன்.',
    messageEn: 'Hello, I am Mooligai Nanban. Here is the weekly report of your tulsi.',
    askTa:
        'என் துளசி செடியின் இந்த வார அறிக்கை தாருங்கள்: கடந்த 7 நாட்களின் வெப்பநிலை, ஈரப்பதம், மண் ஈரம், '
        'மழை போக்கு, அபாயங்கள், சிறிய குறிப்புகள் (குறைந்த முக்கியமானவையும்), அடுத்த வாரம் என்ன செய்ய வேண்டும். '
        '6 வாக்கியங்களுக்குள்.',
    askEn:
        "Give me this week's report of my tulsi: the trend of temperature, humidity, soil moisture and "
        'rain over the last 7 days, the risks, small notes (also the less important ones), and what to do '
        'next week. At most 6 sentences.',
  );

  static CallReason sensor(List<String> missingTa, List<String> missingEn) => CallReason(
    key: 'sensor:${missingEn.join(',')}',
    urgent: true,
    // 2+ sensors 90 %, soil (watering depends on it) 80 %, temp/humidity 70 %,
    // rain alone 50 % (wetness unclear: notify, do not ring).
    importance: missingEn.length >= 2
        ? 0.9
        : missingEn.first.startsWith('soil')
        ? 0.8
        : missingEn.first.startsWith('rain')
        ? 0.5
        : 0.7,
    titleTa: 'சென்சார் கோளாறு',
    titleEn: 'Sensor problem',
    messageTa:
        'வணக்கம், நான் மூலிகை நண்பன். ${missingTa.join(', ')} சென்சாரிலிருந்து சரியான தகவல் வரவில்லை. '
        'இணைப்பையும் அளவுத்திருத்தத்தையும் சரிபார்க்கவும். அதுவரை அந்த அளவை நம்ப வேண்டாம். '
        'இது பற்றி கேள்வி இருந்தால் கேளுங்கள்.',
    messageEn:
        'Hello, I am Mooligai Nanban. The ${missingEn.join(', ')} sensor is not sending good data. '
        'Please check its wiring and calibration, and do not trust that value until then. '
        'Ask me if you have a question.',
  );

  static CallReason silent(int minutes) => CallReason(
    key: 'board:silent',
    urgent: true,
    importance: 0.8,
    titleTa: 'பலகை தகவல் அனுப்பவில்லை',
    titleEn: 'Board is silent',
    messageTa:
        'வணக்கம், நான் மூலிகை நண்பன். உங்கள் பலகை $minutes நிமிடங்களாக தகவல் அனுப்பவில்லை. '
        'மின்சாரம், யு எஸ் பி கேபிள் மற்றும் வைஃபையைச் சரிபார்க்கவும். பம்ப் தானாக அணைந்திருக்கும்.',
    messageEn:
        'Hello, I am Mooligai Nanban. Your board has not sent data for $minutes minutes. '
        'Please check its power, USB cable and Wi-Fi. The pump switches off by itself.',
  );

  static CallReason risk(RiskAlert a) => a.id == 'sensor_fault'
      ? CallReason(
          key: 'risk:sensor_fault',
          urgent: true,
          importance: a.level == 'high' ? 0.9 : 0.5,
          titleTa: a.nameTa,
          titleEn: a.nameEn,
          messageTa: 'வணக்கம், நான் மூலிகை நண்பன். ${a.adviceTa} கேள்வி இருந்தால் கேளுங்கள்.',
          messageEn:
              'Hello, I am Mooligai Nanban. A sensor is not sending good data or is stuck on one value. '
              'Please check its wiring and calibration.',
        )
      : CallReason(
          key: 'risk:${a.id}',
          urgent: true,
          importance: a.level == 'high' ? 0.85 : 0.5,
          titleTa: a.nameTa,
          titleEn: a.nameEn,
          messageTa:
              'வணக்கம், நான் மூலிகை நண்பன். உங்கள் துளசிக்கு ${a.nameTa} அபாயம் ${a.level == 'high' ? 'அதிகமாக' : 'நடுத்தரமாக'} உள்ளது. '
              '${a.adviceTa} இது ஒரு அபாய எச்சரிக்கை மட்டுமே. கேள்வி இருந்தால் கேளுங்கள்.',
          messageEn:
              'Hello, I am Mooligai Nanban. Your tulsi has a ${a.level == 'high' ? 'high' : 'medium'} risk of ${a.nameEn}. '
              'This is a risk alert, not a diagnosis. Ask me what to do.',
        );

  /// A call the owner asked for ("call me today at 6 pm"): short report.
  static CallReason scheduled(int at, String time) => CallReason(
    key: 'scheduled:$at',
    titleTa: 'நீங்கள் கேட்ட அழைப்பு · $time',
    titleEn: 'Your scheduled call · $time',
    messageTa: 'வணக்கம், நான் மூலிகை நண்பன். நீங்கள் கேட்டபடி அழைக்கிறேன். உங்கள் துளசியின் நிலை சொல்கிறேன்.',
    messageEn: 'Hello, I am Mooligai Nanban. I am calling as you asked. Here is how your tulsi is doing.',
    askTa: 'என் துளசி செடியின் சுருக்கமான அறிக்கை தாருங்கள்: இப்போதைய நிலை, அபாயங்கள், இப்போது என்ன செய்ய வேண்டும். 3 வாக்கியங்களுக்குள்.',
    askEn:
        'Give me a short report on my tulsi: current state, risks and what to do now. At most 3 sentences.',
  );

  /// The 24-hour AI helper found something to act on today.
  static CallReason ai(String text, String day) => CallReason(
    key: 'ai:$day',
    urgent: true,
    importance: 0.7,
    titleTa: 'மூலிகை நண்பன் கண்டறிந்தது',
    titleEn: 'Mooligai Nanban noticed',
    messageTa: 'வணக்கம், நான் மூலிகை நண்பன். கடந்த 24 மணி நேரத் தரவைப் பார்த்தேன். $text',
    messageEn: 'Hello, I am Mooligai Nanban. I checked the last 24 hours of data. $text',
  );
}

/// Board silent this long -> urgent call (Wi-Fi blips of a few minutes are normal).
const silentAfterSeconds = 600;

/// Which sensors in the newest reading are missing or out of range.
/// Rain (D5) missing = "wetness unclear".
({List<String> ta, List<String> en}) badSensors(Reading r) => (
  ta: [
    if (r.tempC == null || r.humidityPct == null) 'வெப்பநிலை/ஈரப்பதம்',
    if (r.soilPct == null) 'மண் ஈரம்',
    if (r.raining == null) 'மழை (ஈரம் தெளிவில்லை)',
  ],
  en: [
    if (r.tempC == null || r.humidityPct == null) 'temperature/humidity',
    if (r.soilPct == null) 'soil moisture',
    if (r.raining == null) 'rain (wetness unclear)',
  ],
);

/// ISO-like week key, e.g. 2026-W48 (local time).
String weekKey(DateTime d) {
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final first = DateTime(thursday.year, 1, 1);
  final week = 1 + thursday.difference(first).inDays ~/ 7;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}

String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// Watches live data all the time the app runs and decides when Jarvis
/// should call (pure logic; the shell shows the call screen).
/// URGENT quick calls:
/// - newest reading: a sensor bad (incl. rain = wetness unclear) in 2 readings in a row
/// - board silent longer than [silentAfterSeconds] (10 min)
/// - any HIGH risk alert, or the engine's sensor_fault (stuck/missing) alert
/// - the 24 h AI helper ([aiCheck], every [aiEvery]) says something must be done today
/// NORMAL call: weekly report, once a week from [weeklyDay] [weeklyHour] o'clock.
/// Never during a call; the same reason not again within [cooldownSec].
class CallWatcher {
  CallWatcher({
    required Stream<Reading?> latest,
    required this.snapshot,
    required this.now,
    this.aiCheck,
    this.schedule,
    this.checkEvery = const Duration(minutes: 2),
    this.firstCheck = const Duration(seconds: 20),
    this.aiEvery = const Duration(hours: 6),
    this.cooldownSec = 1800,
    this.weeklyDay = DateTime.sunday,
    this.weeklyHour = 18,
  }) {
    _sub = latest.listen(onReading, onError: (_) {});
    if (schedule != null) {
      _scheduleTimer = Timer.periodic(const Duration(seconds: 20), (_) => checkSchedule());
    }
    _first = Timer(firstCheck, () {
      tick();
      _timer = Timer.periodic(checkEvery, (_) => tick());
    });
  }

  final Future<JarvisData> Function() snapshot;
  final int Function() now; // UNIX seconds
  /// Asks Gemini to look at the last 24 h; returns text to say, or null if OK.
  final Future<String?> Function()? aiCheck;

  /// Owner-chosen call times, checked every 20 s.
  final CallSchedule? schedule;
  final Duration checkEvery;
  final Duration firstCheck;
  final Duration aiEvery;
  final int cooldownSec;
  final int weeklyDay;
  final int weeklyHour;

  final _calls = StreamController<CallReason>.broadcast();
  final _lastCalled = <String, int>{};
  StreamSubscription<Reading?>? _sub;
  Timer? _first;
  Timer? _timer;
  Timer? _scheduleTimer;
  final _pending = <int>[]; // due while a call was on
  String? _badKey; // bad-sensor key seen in the previous reading
  Reading? _last;
  int? _lastAi;
  bool inCall = false;

  Stream<CallReason> get calls => _calls.stream;

  void onReading(Reading? r) {
    if (r == null) return;
    _last = r;
    final bad = badSensors(r);
    if (bad.en.isEmpty) {
      _badKey = null;
      return;
    }
    final reason = CallReason.sensor(bad.ta, bad.en);
    if (_badKey == reason.key) ring(reason); // second bad reading in a row
    _badKey = reason.key;
  }

  /// Rings for owner-chosen times that are due (also called by tests).
  void checkSchedule() {
    final sc = schedule;
    if (sc == null) return;
    _pending.addAll(sc.takeDue(now()));
    while (_pending.isNotEmpty && !inCall) {
      final t = _pending.removeAt(0);
      ring(CallReason.scheduled(t, hhmm(t)));
    }
  }

  /// One periodic check (also called by tests).
  Future<void> tick() async {
    final t = now();
    // 1. Board silent
    final lt = _last?.t;
    if (lt != null && t - lt > silentAfterSeconds) {
      if (ring(CallReason.silent((t - lt) ~/ 60))) return;
    }
    // 2. Rule engine: high risks + sensor fault ring; medium ones notify.
    try {
      final d = await snapshot();
      final urgent = [
        for (final a in d.alerts)
          if (a.id == 'sensor_fault' || a.level == 'high') a,
        for (final a in d.alerts)
          if (a.id != 'sensor_fault' && a.level == 'medium') a,
      ];
      for (final a in urgent) {
        if (ring(CallReason.risk(a))) return; // one call at a time
      }
    } catch (_) {}
    // 3. Weekly report
    final local = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    if (local.weekday == weeklyDay && local.hour >= weeklyHour) {
      if (ring(CallReason.weekly(weekKey(local)), cooldown: 7 * 86400)) return;
    }
    // 4. 24-hour AI helper
    final ai = aiCheck;
    if (ai != null && (_lastAi == null || t - _lastAi! >= aiEvery.inSeconds)) {
      _lastAi = t;
      try {
        final text = await ai();
        if (text != null && text.trim().isNotEmpty) ring(CallReason.ai(text.trim(), dayKey(local)));
      } catch (_) {}
    }
  }

  /// Returns true if the call was placed.
  bool ring(CallReason r, {int? cooldown}) {
    if (inCall || _calls.isClosed) return false;
    final t = now();
    final last = _lastCalled[r.key];
    if (last != null && t - last < (cooldown ?? cooldownSec)) return false;
    _lastCalled[r.key] = t;
    _calls.add(r);
    return true;
  }

  void dispose() {
    _sub?.cancel();
    _first?.cancel();
    _timer?.cancel();
    _scheduleTimer?.cancel();
    _calls.close();
  }
}

/// Prompt for the 24-hour AI helper (Tamil so the reply is Tamil).
const aiCheckQuestion =
    'கடந்த 24 மணி நேரத் தரவை கருவிகள் மூலம் பார்த்து பகுப்பாய்வு செய்யுங்கள். உரிமையாளர் இன்றே செய்ய வேண்டிய '
    'முக்கியமான விஷயம் இருந்தால் "ALERT:" என்று தொடங்கி 2 சிறிய தமிழ் வாக்கியங்களில் சொல்லுங்கள். '
    'இல்லையென்றால் "OK" என்று மட்டும் பதிலளியுங்கள்.';

/// Turns the AI helper's reply into call text (null = nothing urgent).
String? parseAiCheck(String reply, {required bool online}) {
  if (!online) return null; // offline answers never trigger calls
  final r = reply.trim();
  final i = r.toUpperCase().indexOf('ALERT:');
  if (i < 0) return null;
  final text = r.substring(i + 6).trim();
  return text.isEmpty ? null : text;
}
