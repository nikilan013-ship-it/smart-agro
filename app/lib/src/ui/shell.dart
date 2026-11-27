import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_update.dart';
import '../data/plants.dart';
import '../data/weather.dart';
import '../data/risk.dart';
import '../data/sensor_repo.dart';
import '../strings.dart';
import '../ai/ai_kit.dart';
import '../ai/alert_notifier.dart';
import '../ai/keep_alive.dart';
import '../ai/call_schedule.dart';
import '../ai/call_watcher.dart';
import 'call_screen.dart';
import 'camera_screen.dart';
import 'community_screen.dart';
import 'dashboard.dart';
import 'diseases_screen.dart';
import 'iks_screen.dart';
import 'jarvis_screen.dart';
import '../data/mandi.dart';
import 'market_screen.dart';
import 'plant_picker.dart';
import 'forecast_card.dart';
import 'pump_control.dart';
import 'schedule_screen.dart';
import 'quick_report.dart';
import 'theme.dart';

/// Email/password sign-in for the owner account (must be a device member).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _busy = false;
  String? _failure; // shown under the form; says what went wrong
  bool _hide = true;

  Future<void> _signIn() async {
    final s = S.of(context); // read before the network wait
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _pw.text,
      );
    } on FirebaseAuthException catch (e) {
      // unslop copy pass: the error says what happened, not a guess.
      final msg = switch (e.code) {
        'network-request-failed' => s.noInternet,
        'too-many-requests' => s.tooManyTries,
        _ => s.signInFailed,
      };
      if (mounted) setState(() => _failure = msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: c.band,
            child: CustomPaint(
              painter: KolamPainter(c.bandInk.withValues(alpha: 0.13)),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.spa_outlined, size: 36, color: c.turmeric),
                      const SizedBox(height: 16),
                      Text(
                        s.appName,
                        style: TextStyle(
                          color: c.bandInk,
                          fontSize: 30,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.tagline,
                        style: TextStyle(
                          color: c.bandInk.withValues(alpha: 0.85),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AutofillGroup(
                  child: Column(
                    children: [
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(
                          labelText: s.email,
                          prefixIcon: const Icon(Icons.mail_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _pw,
                        obscureText: _hide,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: s.password,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _hide ? s.showPw : s.hidePw,
                            icon: Icon(
                              _hide
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                        onSubmitted: (_) => _signIn(),
                      ),
                    ],
                  ),
                ),
                if (_failure != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.error_outline, color: c.bad, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_failure!, style: TextStyle(color: c.bad)),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _signIn,
                  child: _busy
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: scheme.onPrimary,
                          ),
                        )
                      : Text(s.signIn),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom tabs. Only Home works in P4; others are labelled with their phase.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.repo,
    required this.risk,
    required this.tamil,
    required this.onLanguage,
    required this.onSignOut,
    this.ai,
    this.watchCalls = true,
  });

  final bool watchCalls; // tests turn the background watcher off
  final SensorRepo repo;
  final RiskService risk;
  final AiKit? ai; // null = Jarvis/Camera show "coming soon"
  final bool tamil;
  final ValueChanged<bool> onLanguage;
  final VoidCallback onSignOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _visited = <int>{
    0,
  }; // build a tab only when first opened (mic permission etc.)
  CallWatcher? _watcher;
  StreamSubscription<CallReason>? _callSub;

  @override
  void initState() {
    super.initState();
    _watch();
    PlantChoice.instance.addListener(_onPlant);
    // In-app update: quietly check the website for a newer APK.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => checkForAppUpdate(context, quiet: true),
    );
  }

  void _onPlant() => setState(() {});

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    if (old.ai != widget.ai) _watch();
  }

  @override
  void dispose() {
    PlantChoice.instance.removeListener(_onPlant);
    _callSub?.cancel();
    _watcher?.dispose();
    super.dispose();
  }

  /// Proactive Jarvis: live data -> CallWatcher -> incoming call screen.
  void _watch() {
    _callSub?.cancel();
    _watcher?.dispose();
    _watcher = null;
    final ai = widget.ai;
    if (ai == null || !widget.watchCalls) return;
    final w = CallWatcher(
      latest: ai.hub.latestStream,
      snapshot: ai.hub.snapshot,
      now: () => ai.hub.now,
      schedule: CallSchedule.instance,
      // 24-hour AI helper: Gemini looks at the last day every 6 h.
      aiCheck: ai.online
          ? () async {
              final r = await ai.newJarvis().ask(aiCheckQuestion);
              return parseAiCheck(r.text, online: r.online);
            }
          : null,
    );
    _watcher = w;
    // Important (> 60 %) rings like a call; smaller things notify with a sound.
    _callSub = w.calls.listen((r) => r.asCall ? _call(r) : _notify(r));
  }

  void _notify(CallReason r) {
    if (!mounted) return;
    final s = S.of(context);
    final title = s.ta ? r.titleTa : r.titleEn;
    final body = s.ta ? r.messageTa : r.messageEn;
    AlertNotifier.instance.show(title, body);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title · ${s.alertSmall}'),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  Future<void> _call(CallReason reason, {bool incoming = true}) async {
    final ai = widget.ai;
    if (ai == null || !mounted) return;
    _watcher?.inCall = true;
    // Phone locked or app in the background: ring over the lock screen too.
    if (incoming &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      final s = S.of(context);
      AlertNotifier.instance.showCall(
        s.ta ? reason.titleTa : reason.titleEn,
        s.ta ? reason.messageTa : reason.messageEn,
      );
      unawaited(wakeForCall()); // screen on + call over the lock screen
    }
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => JarvisCallScreen(
          reason: reason,
          incoming: incoming,
          jarvis: ai.newJarvis(),
          voice: ai.voice,
          pump: ai.pump,
          pumpResults: ai.hub.pumpResults,
        ),
      ),
    );
    AlertNotifier.instance.cancelCall();
    callScreenDone();
    _watcher?.inCall = false;
    if (mounted && result == 'missed') {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.of(context).callMissed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ai = widget.ai;
    final pages = [
      ValueListenableBuilder<String>(
        valueListenable: PlantChoice.instance,
        builder: (_, _, _) => PlantChoice.instance.plant.connected
            ? DashboardScreen(
                repo: widget.repo,
                risk: widget.risk,
                pumpControl: ai == null
                    ? null
                    : PumpControlCard(
                        pump: ai.pump,
                        pumpResults: ai.hub.pumpResults,
                      ),
                forecast: ForecastCard(weather: WeatherService.instance),
              )
            : PlantNotConnected(plant: PlantChoice.instance.plant),
      ),
      ai == null
          ? _Soon(Icons.mic_none, s.jarvisSoon, 'P5')
          : !_visited.contains(1)
          ? const SizedBox.shrink()
          : JarvisScreen(
              jarvis: ai.jarvis,
              voice: ai.voice,
              pump: ai.pump,
              pumpResults: ai.hub.pumpResults,
              online: ai.online,
              activeModel: ai.activeModel,
              aiUnreachable: ai.aiUnreachable,
              onRetryAi: ai.retryAi,
            ),
      ai == null
          ? _Soon(Icons.photo_camera_outlined, s.cameraSoon, 'P6')
          : !_visited.contains(2)
          ? const SizedBox.shrink()
          : CameraScreen(finder: ai.finder, hub: ai.hub, voice: ai.voice),
      MarketScreen(
        mandi: widget.repo is FirebaseSensorRepo
            ? mandiStream((widget.repo as FirebaseSensorRepo).deviceId)
            : null,
      ),
      _More(
        onDiseases: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DiseasesScreen(
              rulesDoc: widget.risk.rulesDoc,
              alerts: ai == null
                  ? Future.value(const [])
                  : ai.hub.snapshot().then((d) => d.alerts),
            ),
          ),
        ),
        onTestCall: ai == null ? null : () => _call(CallReason.test),
        onTestCallLater: ai == null
            ? null
            : () {
                final s = S.of(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      s.ta
                          ? '10 விநாடியில் அழைக்கும். இப்போது போனைப் பூட்டுங்கள்.'
                          : 'Calling in 10 seconds. Lock the phone now.',
                    ),
                  ),
                );
                Future.delayed(const Duration(seconds: 10), () {
                  if (mounted) _call(CallReason.test);
                });
              },
        onWeeklyCall: ai == null
            ? null
            : () => _call(CallReason.weekly(weekKey(DateTime.now()))),
        tamil: widget.tamil,
        onLanguage: widget.onLanguage,
        onSignOut: widget.onSignOut,
      ),
    ];
    final titles = [s.appName, s.jarvis, s.camera, s.market, s.more];
    return Scaffold(
      appBar: AppBar(
        title: _tab == 0
            ? PlantPicker(choice: PlantChoice.instance)
            : Text(titles[_tab]),
        actions: [
          if (_tab == 1 && ai != null)
            TextButton.icon(
              onPressed: () => _call(CallReason.manual, incoming: false),
              icon: const Icon(Icons.call_outlined),
              label: Text(s.callJarvis),
            ),
          if (_tab == 0 && ai != null && PlantChoice.instance.plant.connected)
            TextButton.icon(
              onPressed: () => showQuickReport(context, ai.newJarvis, ai.voice),
              icon: const Icon(Icons.summarize_outlined),
              label: Text(s.reportButton),
            ),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() {
          _tab = i;
          _visited.add(i);
        }),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.spa_outlined),
            selectedIcon: const Icon(Icons.spa),
            label: s.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.mic_none),
            selectedIcon: const Icon(Icons.mic),
            label: s.jarvisNav,
          ),
          NavigationDestination(
            icon: const Icon(Icons.photo_camera_outlined),
            selectedIcon: const Icon(Icons.photo_camera),
            label: s.camera,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront),
            label: s.market,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu),
            selectedIcon: const Icon(Icons.menu_open),
            label: s.more,
          ),
        ],
      ),
    );
  }
}

/// Friendly "coming soon" page for tabs built in later phases.
class _Soon extends StatelessWidget {
  const _Soon(this.icon, this.text, this.phase);
  final IconData icon;
  final String text;
  final String phase;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: scheme.primary),
            const SizedBox(height: 20),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              s.comingSoon(phase),
              style: TextStyle(color: AgroColors.of(context).muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _More extends StatelessWidget {
  const _More({
    this.onDiseases,
    this.onTestCall,
    this.onTestCallLater,
    this.onWeeklyCall,
    required this.tamil,
    required this.onLanguage,
    required this.onSignOut,
  });
  final VoidCallback? onDiseases;
  final VoidCallback? onTestCall;
  final VoidCallback? onTestCallLater;
  final VoidCallback? onWeeklyCall;
  final bool tamil;
  final ValueChanged<bool> onLanguage;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    Widget group(List<Widget> tiles) => Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: tiles),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        group([
          ListTile(
            leading: const Icon(Icons.spa_outlined),
            title: Text(
              s.ta ? 'பாரம்பரிய அறிவு (IKS)' : 'Traditional knowledge (IKS)',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const IksScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.coronavirus_outlined),
            title: Text(s.diseases),
            trailing: const Icon(Icons.chevron_right),
            onTap: onDiseases,
          ),
          if (onTestCall != null)
            ListTile(
              leading: const Icon(Icons.call_outlined),
              title: Text(s.callTest),
              subtitle: Text(s.callTestNote),
              trailing: const Icon(Icons.chevron_right),
              onTap: onTestCall,
            ),
          ListTile(
            leading: const Icon(Icons.system_update_outlined),
            title: Text(s.ta ? 'புதிய பதிப்பு உள்ளதா?' : 'Check for update'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => checkForAppUpdate(context, quiet: false),
          ),
          if (onTestCallLater != null)
            ListTile(
              leading: const Icon(Icons.phonelink_lock_outlined),
              title: Text(
                s.ta
                    ? 'அழைப்பு அமைப்பு (பூட்டிய திரை)'
                    : 'Call setup (lock screen)',
              ),
              subtitle: Text(
                s.ta
                    ? 'பூட்டிய போனிலும் அழைப்பு வர 3 அனுமதிகள்'
                    : '3 permissions so calls ring on a locked phone',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => const _CallSetupSheet(),
              ),
            ),
          if (onTestCallLater != null)
            ListTile(
              leading: const Icon(Icons.lock_clock_outlined),
              title: Text(
                s.ta
                    ? 'பூட்டிய திரையில் சோதனை அழைப்பு'
                    : 'Lock-screen test call',
              ),
              subtitle: Text(
                s.ta
                    ? '10 விநாடியில் அழைக்கும்; அதற்குள் போனைப் பூட்டுங்கள்'
                    : 'Rings in 10 seconds; lock the phone first',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onTestCallLater,
            ),
          if (onWeeklyCall != null)
            ListTile(
              leading: const Icon(Icons.alarm_outlined),
              title: Text(s.schedTitle),
              subtitle: Text(s.schedSub),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ScheduleScreen(schedule: CallSchedule.instance),
                ),
              ),
            ),
          if (onWeeklyCall != null)
            ListTile(
              leading: const Icon(Icons.date_range_outlined),
              title: Text(s.callWeekly),
              subtitle: Text(s.callTestNote),
              trailing: const Icon(Icons.chevron_right),
              onTap: onWeeklyCall,
            ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: Text(s.community),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CommunityScreen()),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            s.settings,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        group([
          SwitchListTile(
            secondary: const Icon(Icons.translate_outlined),
            title: Text(s.language),
            subtitle: Text(tamil ? 'தமிழ்' : 'English'),
            value: tamil,
            onChanged: onLanguage,
          ),
          ListTile(
            leading: Icon(Icons.logout_outlined, color: c.bad),
            title: Text(s.signOut, style: TextStyle(color: c.bad)),
            onTap: onSignOut,
          ),
        ]),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Smart Agro v0.1',
            style: TextStyle(color: c.muted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

/// More → Call setup: the three Android permissions a lock-screen call needs.
class _CallSetupSheet extends StatefulWidget {
  const _CallSetupSheet();
  @override
  State<_CallSetupSheet> createState() => _CallSetupSheetState();
}

class _CallSetupSheetState extends State<_CallSetupSheet>
    with WidgetsBindingObserver {
  ({bool overlay, bool battery})? _st;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load(); // back from Settings
  }

  Future<void> _load() async {
    final v = await callSetupStatus();
    if (mounted) setState(() => _st = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final ta = s.ta;
    Widget row(String title, String why, bool? ok, VoidCallback onTap) =>
        ListTile(
          leading: Icon(
            ok == true ? Icons.check_circle : Icons.radio_button_unchecked,
            color: ok == true ? c.good : c.muted,
          ),
          title: Text(title),
          subtitle: Text(why),
          trailing: ok == true
              ? null
              : TextButton(
                  onPressed: onTap,
                  child: Text(ta ? 'அனுமதி' : 'Allow'),
                ),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                ta ? 'பூட்டிய போனில் அழைப்பு' : 'Calls on a locked phone',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            row(
              ta ? 'மற்ற ஆப்களின் மேல் காட்டு' : 'Display over other apps',
              ta
                  ? 'திரையை எழுப்பி அழைப்பைக் காட்ட'
                  : 'Wakes the screen and shows the call',
              _st?.overlay,
              () => openOverlaySetting(),
            ),
            row(
              ta ? 'பேட்டரி கட்டுப்பாடு வேண்டாம்' : 'No battery restriction',
              ta
                  ? 'போன் தூங்கும்போதும் கவனிக்க'
                  : 'Keeps watching while the phone sleeps',
              _st?.battery,
              () => openBatterySetting(),
            ),
            row(
              ta ? 'முழுத்திரை அறிவிப்பு' : 'Full-screen notifications',
              ta
                  ? 'Android 14+: அமைப்பில் அனுமதிக்கவும்'
                  : 'Android 14+: allow it in Settings',
              null,
              () => AlertNotifier.instance.askFullScreen(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(
                ta
                    ? 'Xiaomi/Vivo/Oppo/Realme: Settings → Apps → Smart Agro → Autostart ஆன் செய்யவும்.'
                    : 'Xiaomi/Vivo/Oppo/Realme: also turn on Settings → Apps → Smart Agro → Autostart.',
                style: TextStyle(color: c.muted, fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks the website for a newer APK; offers a download (Android then installs it).
Future<void> checkForAppUpdate(
  BuildContext context, {
  required bool quiet,
}) async {
  final u = await AppUpdate.check();
  if (!context.mounted) return;
  final s = S.of(context);
  final ta = s.ta;
  if (u == null) {
    if (!quiet) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ta
                ? 'நீங்கள் புதிய பதிப்பையே பயன்படுத்துகிறீர்கள்'
                : 'You have the latest version',
          ),
        ),
      );
    }
    return;
  }
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ta ? 'புதிய பதிப்பு ${u.name}' : 'New version ${u.name}'),
      content: Text(
        [
          if ((ta ? u.notesTa : u.notesEn).isNotEmpty)
            ta ? u.notesTa : u.notesEn,
          ta
              ? 'பதிவிறக்கியதும் "Install" அழுத்துங்கள். உங்கள் தரவு அப்படியே இருக்கும்.'
              : 'After the download, tap "Install". Your data stays.',
        ].join('\n\n'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(ta ? 'பிறகு' : 'Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ta ? 'புதுப்பி' : 'Update'),
        ),
      ],
    ),
  );
  if (go == true) {
    await launchUrl(Uri.parse(u.url), mode: LaunchMode.externalApplication);
  }
}
