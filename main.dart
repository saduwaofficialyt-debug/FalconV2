import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_v2ray/flutter_v2ray.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_config.dart';

// ============================================================ theme

class C {
  static const bg = Color(0xFF030C1B);
  static const surface = Color(0xFF0A1730);
  static const surface2 = Color(0xFF0F2145);
  static const line = Color(0xFF1B3260);
  static const blue = Color(0xFF2D8CFF);
  static const cyan = Color(0xFF28D7F5);
  static const text = Color(0xFFEAF2FF);
  static const muted = Color(0xFF8CA3C7);
  static const ok = Color(0xFF2EE6A6);
  static const err = Color(0xFFFF5C7A);
  static const warn = Color(0xFFFFB84D);
}

Color al(Color c, double o) => c.withValues(alpha: o);

bool cloudOn = false;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FalconApp());
}

class FalconApp extends StatelessWidget {
  const FalconApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      title: 'Falcon VPN',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: C.bg,
        colorScheme: const ColorScheme.dark(
          primary: C.blue,
          secondary: C.cyan,
          surface: C.surface,
          error: C.err,
        ),
        textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: C.text),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: C.surface2,
          contentTextStyle: const TextStyle(color: C.text),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: C.surface,
          indicatorColor: al(C.blue, .22),
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                fontSize: 11.5,
                fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                color: s.contains(WidgetState.selected) ? C.text : C.muted,
              )),
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
                color: s.contains(WidgetState.selected) ? C.blue : C.muted,
              )),
        ),
      ),
      home: const Root(),
    );
  }
}

// ============================================================ helpers

String fmtBytes(num b) {
  if (b < 1024) return '${b.toStringAsFixed(0)} B';
  if (b < 1048576) return '${(b / 1024).toStringAsFixed(1)} KB';
  if (b < 1073741824) return '${(b / 1048576).toStringAsFixed(1)} MB';
  return '${(b / 1073741824).toStringAsFixed(2)} GB';
}

void toast(BuildContext c, String m) {
  final s = ScaffoldMessenger.of(c);
  s.hideCurrentSnackBar();
  s.showSnackBar(SnackBar(content: Text(m)));
}

Future<void> openUrl(BuildContext c, String url) async {
  if (url.trim().isEmpty) {
    toast(c, 'No contact link has been set yet.');
    return;
  }
  try {
    final ok = await launchUrl(Uri.parse(url.trim()), mode: LaunchMode.externalApplication);
    if (!ok && c.mounted) toast(c, 'Could not open the link.');
  } catch (_) {
    if (c.mounted) toast(c, 'Could not open the link.');
  }
}

Widget panel({required Widget child, EdgeInsets padding = const EdgeInsets.all(16), Color? border}) =>
    Container(
      padding: padding,
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border ?? C.line),
      ),
      child: child,
    );

InputDecoration deco(String label, {IconData? icon, Widget? suffix}) {
  final b = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: C.line),
  );
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: C.muted),
    prefixIcon: icon == null ? null : Icon(icon, size: 20, color: C.muted),
    suffixIcon: suffix,
    filled: true,
    fillColor: C.surface,
    border: b,
    enabledBorder: b,
    focusedBorder: b.copyWith(borderSide: const BorderSide(color: C.blue, width: 1.6)),
  );
}

class Appear extends StatelessWidget {
  final Widget child;
  final int ms;
  const Appear({super.key, required this.child, this.ms = 500});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: ms),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c),
        ),
        child: child,
      );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  const PrimaryButton({super.key, required this.label, this.onPressed, this.loading = false, this.icon});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: enabled ? 1 : .6,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [C.blue, Color(0xFF1A6BE0)]),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: al(C.blue, .35), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                      Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

String linkSummary(String link) {
  try {
    final scheme = link.split('://').first;
    if (scheme == 'vmess') {
      final raw = link.substring(8).split('#').first;
      final j = jsonDecode(utf8.decode(base64.decode(base64.normalize(raw)))) as Map;
      return 'vmess net=${j['net']} tls=${j['tls']} type=${j['type']} port=${j['port']}';
    }
    final u = Uri.parse(link);
    final q = u.queryParameters;
    const keys = ['type', 'security', 'flow', 'fp', 'alpn', 'mode', 'headerType', 'encryption'];
    final parts = keys.where((k) => (q[k] ?? '').isNotEmpty).map((k) => '$k=${q[k]}').join(' ');
    return '$scheme port=${u.hasPort ? u.port : '-'} $parts';
  } catch (_) {
    return 'unreadable link';
  }
}

// ============================================================ models

class ConfigItem {
  String label;
  String link;
  bool fav;
  ConfigItem(this.label, this.link, {this.fav = false});

  String get protocol {
    final i = link.indexOf('://');
    return i < 0 ? '' : link.substring(0, i).toUpperCase();
  }

  Map<String, dynamic> toJson() => {'l': label, 'k': link, 'f': fav};
  factory ConfigItem.fromJson(Map<String, dynamic> j) =>
      ConfigItem((j['l'] ?? '').toString(), (j['k'] ?? '').toString(), fav: j['f'] == true);
}

class SpeedResult {
  final double down, up;
  final int ping, jitter;
  final DateTime at = DateTime.now();
  SpeedResult(this.down, this.up, this.ping, this.jitter);
}

String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString();
int _i(Map<String, dynamic> m, String k) => m[k] is num ? (m[k] as num).toInt() : 0;

class Plan {
  final String id, name, price, period, data, devices, badge, buyUrl;
  final List<String> features;
  final int order;
  final bool active;
  Plan(this.id, Map<String, dynamic> m)
      : name = _s(m, 'name'),
        price = _s(m, 'price'),
        period = _s(m, 'period'),
        data = _s(m, 'data'),
        devices = _s(m, 'devices'),
        badge = _s(m, 'badge'),
        buyUrl = _s(m, 'buyUrl'),
        features = m['features'] is List
            ? (m['features'] as List).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
            : <String>[],
        order = _i(m, 'order'),
        active = m['active'] != false;
}

class FreeCfg {
  final String id, name, link, note;
  final int order;
  final bool active;
  FreeCfg(this.id, Map<String, dynamic> m)
      : name = _s(m, 'name'),
        link = _s(m, 'link'),
        note = _s(m, 'note'),
        order = _i(m, 'order'),
        active = m['active'] != false;
}

// ============================================================ cloud + auth

class Cloud {
  static FirebaseFirestore get db => FirebaseFirestore.instance;

  static Stream<Map<String, dynamic>> settings() =>
      db.collection('settings').doc('app').snapshots().map((d) => d.data() ?? <String, dynamic>{});

  static Stream<List<Plan>> plans() => db.collection('packages').snapshots().map((q) {
        final l = q.docs.map((d) => Plan(d.id, d.data())).where((p) => p.active).toList();
        l.sort((a, b) => a.order.compareTo(b.order));
        return l;
      });

  static Stream<List<FreeCfg>> free() => db.collection('freeConfigs').snapshots().map((q) {
        final l = q.docs.map((d) => FreeCfg(d.id, d.data())).where((p) => p.active && p.link.isNotEmpty).toList();
        l.sort((a, b) => a.order.compareTo(b.order));
        return l;
      });
}

class Auth {
  static User? get user => cloudOn ? FirebaseAuth.instance.currentUser : null;

  static String _msg(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Incorrect email or password.';
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'invalid-email':
          return 'Enter a valid email address.';
        case 'network-request-failed':
          return 'No internet connection.';
        case 'too-many-requests':
          return 'Too many attempts. Try again later.';
        case 'canceled':
        case 'web-context-canceled':
        case 'popup-closed-by-user':
          return 'Sign-in was cancelled.';
        default:
          return e.message ?? e.code;
      }
    }
    return e.toString();
  }

  static Future<String?> google() async {
    try {
      await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  static Future<String?> signIn(String email, String pass) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: pass);
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  static Future<String?> signUp(String email, String pass) async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: pass);
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  static Future<String?> reset(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  static Future<void> signOut() => FirebaseAuth.instance.signOut();
}

// ============================================================ VPN controller

class Vpn extends ChangeNotifier {
  static final Vpn i = Vpn._();
  Vpn._();

  late FlutterV2ray v2ray;
  bool ready = false;
  String? initError;
  String? lastError;
  String state = 'DISCONNECTED';
  String duration = '00:00:00';
  int downSpeed = 0, upSpeed = 0, downTotal = 0, upTotal = 0;
  List<ConfigItem> configs = [];
  int selected = -1;
  final Map<String, int> delays = {};
  final List<SpeedResult> tests = [];
  Timer? _timeout;
  Timer? _watch;
  Timer? _tick;
  DateTime? _since;
  DateTime? _startedAt;
  String rawState = '-';
  DateTime? lastEvent;
  String? coreVersion;
  int? probeMs; // null = not tested, -1 = failed
  bool probing = false;

  bool get connected => state == 'CONNECTED';
  bool get connecting => state == 'CONNECTING';
  bool? get internetOk => probeMs == null ? null : probeMs! >= 0;

  String get shownDuration {
    if (duration.isNotEmpty && duration != '00:00:00' && duration != '0') return duration;
    final s = _since;
    if (s == null) return '00:00:00';
    final d = DateTime.now().difference(s);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  void refresh() => notifyListeners();

  void _startWatch() {
    if (_watch != null && _watch!.isActive) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (connected || connecting) notifyListeners();
    });
    _watch = Timer.periodic(const Duration(seconds: 5), (_) => probe());
    probe();
  }

  void _stopWatch() {
    _watch?.cancel();
    _tick?.cancel();
    _since = null;
    probeMs = null;
  }

  /// Real check: can this app reach the internet through the tunnel?
  Future<void> probe() async {
    if (!(connected || connecting) || probing) return;
    probing = true;
    final sw = Stopwatch()..start();
    var r = -1;
    try {
      final resp = await http
          .get(Uri.parse('https://www.gstatic.com/generate_204'))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 204 || resp.statusCode == 200) r = sw.elapsedMilliseconds;
    } catch (_) {}
    probing = false;
    if (!(connected || connecting)) return;
    probeMs = r;
    if (r >= 0 && connecting) {
      // Traffic really flows, so treat it as connected even if the status event is late.
      state = 'CONNECTED';
      _since ??= DateTime.now();
      _timeout?.cancel();
      lastError = null;
    }
    notifyListeners();
  }
  ConfigItem? get current => (selected >= 0 && selected < configs.length) ? configs[selected] : null;

  Future<void> init() async {
    try {
      v2ray = FlutterV2ray(onStatusChanged: (s) {
        final st = s.state.toString().toUpperCase();
        rawState = s.state.toString();
        lastEvent = DateTime.now();
        if (st.contains('CONNECTED') && !st.contains('DIS')) {
          state = 'CONNECTED';
          _since ??= DateTime.now();
          _timeout?.cancel();
          lastError = null;
          _startWatch();
        } else if (st.contains('CONNECTING')) {
          state = 'CONNECTING';
        } else if (st.contains('DISCONNECT')) {
          final recent = _startedAt != null && DateTime.now().difference(_startedAt!).inSeconds < 15;
          if (!(connecting && recent)) {
            state = 'DISCONNECTED';
            _timeout?.cancel();
            _stopWatch();
            downSpeed = 0;
            upSpeed = 0;
          }
        }
        duration = s.duration.toString();
        downSpeed = int.tryParse(s.downloadSpeed.toString()) ?? 0;
        upSpeed = int.tryParse(s.uploadSpeed.toString()) ?? 0;
        downTotal = int.tryParse(s.download.toString()) ?? 0;
        upTotal = int.tryParse(s.upload.toString()) ?? 0;
        notifyListeners();
      });
      await v2ray.initializeV2Ray(
        notificationIconResourceType: 'drawable',
        notificationIconResourceName: 'ic_stat_falcon',
      );
      try {
        coreVersion = (await (v2ray as dynamic).getCoreVersion()).toString();
      } catch (_) {}
      ready = true;
    } catch (e) {
      initError = e.toString();
    }
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('configs');
    if (raw != null) {
      try {
        configs = (jsonDecode(raw) as List)
            .map((e) => ConfigItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {}
    }
    selected = p.getInt('selected') ?? (configs.isEmpty ? -1 : 0);
    if (selected >= configs.length) selected = configs.isEmpty ? -1 : 0;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('configs', jsonEncode(configs.map((c) => c.toJson()).toList()));
    await p.setInt('selected', selected);
  }

  String? addConfig(String link, String label) {
    link = link.trim();
    if (link.startsWith('ssh://')) {
      return 'SSH links are not supported by the V2Ray engine. Use vless://, vmess://, trojan:// or ss://.';
    }
    final ok = ['vless://', 'vmess://', 'trojan://', 'ss://'].any(link.startsWith);
    if (!ok) return 'Unsupported link. Paste a vless://, vmess://, trojan:// or ss:// link.';
    if (configs.any((c) => c.link == link)) return 'This config is already saved.';
    try {
      final p = FlutterV2ray.parseFromURL(link);
      final name = label.trim().isNotEmpty
          ? label.trim()
          : (p.remark.toString().isEmpty ? 'Server ${configs.length + 1}' : p.remark.toString());
      configs.add(ConfigItem(name, link));
    } catch (_) {
      return 'This link could not be read. Check that it is complete.';
    }
    if (selected < 0) selected = 0;
    _save();
    notifyListeners();
    return null;
  }

  (bool, String) importText(String text, String label) {
    final lines =
        const LineSplitter().convert(text).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (lines.isEmpty) return (false, 'Paste a config link first.');
    var ok = 0;
    String? err;
    for (final l in lines) {
      final e = addConfig(l, lines.length == 1 ? label : '');
      if (e == null) {
        ok++;
      } else {
        err = e;
      }
    }
    if (ok == 0) return (false, err ?? 'Nothing was imported.');
    return (true, ok == 1 ? 'Config imported.' : '$ok configs imported.');
  }

  void select(int i) {
    selected = i;
    _save();
    notifyListeners();
  }

  void toggleFav(int i) {
    configs[i].fav = !configs[i].fav;
    _save();
    notifyListeners();
  }

  void remove(int i) {
    configs.removeAt(i);
    if (configs.isEmpty) {
      selected = -1;
    } else if (selected >= configs.length) {
      selected = configs.length - 1;
    }
    _save();
    notifyListeners();
  }

  Future<void> clearAll() async {
    configs.clear();
    selected = -1;
    await _save();
    notifyListeners();
  }

  void _setState(String s) {
    state = s;
    notifyListeners();
  }

  /// Returns an error message, or null when the request was accepted.
  Future<String?> toggle() async {
    lastError = null;
    if (!ready) {
      return 'The VPN engine failed to start${initError == null ? '' : ': $initError'}';
    }
    if (connected || connecting) {
      _timeout?.cancel();
      _stopWatch();
      try {
        await Future.sync(() => v2ray.stopV2Ray());
      } catch (_) {}
      _setState('DISCONNECTED');
      return null;
    }
    final c = current;
    if (c == null) return 'Add a config first. Open the Configs tab and import a link.';
    try {
      final granted = await v2ray.requestPermission();
      if (!granted) return 'VPN permission was denied. Allow it to connect.';
      final p = FlutterV2ray.parseFromURL(c.link);
      _startedAt = DateTime.now();
      _setState('CONNECTING');
      await Future.sync(() => v2ray.startV2Ray(
            remark: p.remark,
            config: p.getFullConfiguration(),
            proxyOnly: false,
          ));
      _startWatch();
      _timeout?.cancel();
      _timeout = Timer(const Duration(seconds: 30), () {
        if (state == 'CONNECTING') {
          Future.sync(() => v2ray.stopV2Ray());
          _stopWatch();
          lastError = 'Could not establish a working connection. Open Connection details to see why.';
          _setState('DISCONNECTED');
        }
      });
      return null;
    } catch (e) {
      lastError = 'Could not start the VPN: $e';
      _setState('DISCONNECTED');
      return null;
    }
  }

  Future<void> testDelay(ConfigItem c) async {
    delays[c.link] = -2;
    notifyListeners();
    try {
      final p = FlutterV2ray.parseFromURL(c.link);
      final d = await v2ray.getServerDelay(config: p.getFullConfiguration());
      delays[c.link] = d;
    } catch (_) {
      delays[c.link] = -1;
    }
    notifyListeners();
  }

  Future<SpeedResult> runSpeedTest(void Function(String) onStage) async {
    final pings = <int>[];
    onStage('Ping');
    for (var n = 0; n < 4; n++) {
      final sw = Stopwatch()..start();
      await http.head(Uri.parse('https://www.gstatic.com/generate_204'));
      pings.add(sw.elapsedMilliseconds);
    }
    final ping = pings.reduce((a, b) => a + b) ~/ pings.length;
    var jitter = 0;
    for (var n = 1; n < pings.length; n++) {
      jitter += (pings[n] - pings[n - 1]).abs();
    }
    jitter ~/= (pings.length - 1);

    onStage('Download');
    var sw = Stopwatch()..start();
    final d = await http.get(Uri.parse('https://speed.cloudflare.com/__down?bytes=10000000'));
    final down = d.bodyBytes.length * 8 / math.max(sw.elapsedMilliseconds, 1) / 1000;

    onStage('Upload');
    sw = Stopwatch()..start();
    await http.post(Uri.parse('https://speed.cloudflare.com/__up'), body: List.filled(2000000, 0x61));
    final up = 2000000 * 8 / math.max(sw.elapsedMilliseconds, 1) / 1000;

    final r = SpeedResult(down, up, ping, jitter);
    tests.insert(0, r);
    notifyListeners();
    return r;
  }
}

// ============================================================ boot, splash, login

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  late final Future<void> boot = _boot();

  Future<void> _boot() async {
    final minWait = Future.delayed(const Duration(milliseconds: 2000));
    if (FbCfg.ready) {
      try {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: FbCfg.apiKey,
            appId: FbCfg.appId,
            messagingSenderId: FbCfg.messagingSenderId,
            projectId: FbCfg.projectId,
          ),
        );
        cloudOn = true;
      } catch (_) {
        cloudOn = false;
      }
    }
    await Vpn.i.init();
    await minWait;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: boot,
      builder: (_, snap) {
        Widget child;
        if (snap.connectionState != ConnectionState.done) {
          child = const Splash(key: ValueKey('splash'));
        } else if (!cloudOn) {
          child = const Shell(key: ValueKey('shell'));
        } else {
          child = StreamBuilder<User?>(
            key: const ValueKey('auth'),
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (_, a) {
              if (a.connectionState == ConnectionState.waiting) return const Splash();
              return a.data == null ? const LoginPage() : const Shell();
            },
          );
        }
        return AnimatedSwitcher(duration: const Duration(milliseconds: 500), child: child);
      },
    );
  }
}

class Splash extends StatelessWidget {
  const Splash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => Opacity(
            opacity: v,
            child: Transform.scale(
              scale: .82 + .18 * v,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('logo.png', width: 280),
                const SizedBox(height: 28),
                SizedBox(
                  width: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(
                      minHeight: 3,
                      color: C.blue,
                      backgroundColor: C.line,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool signUp = false, busy = false, hide = true;
  String? error;
  String? info;

  Future<void> _run(Future<String?> Function() job) async {
    setState(() {
      busy = true;
      error = null;
      info = null;
    });
    final e = await job();
    if (mounted) {
      setState(() {
        busy = false;
        error = e;
      });
    }
  }

  void _submit() {
    if (email.text.trim().isEmpty || pass.text.isEmpty) {
      setState(() => error = 'Enter your email and password.');
      return;
    }
    _run(() => signUp ? Auth.signUp(email.text, pass.text) : Auth.signIn(email.text, pass.text));
  }

  Future<void> _forgot() async {
    if (email.text.trim().isEmpty) {
      setState(() => error = 'Enter your email above, then tap Forgot password.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final e = await Auth.reset(email.text);
    if (mounted) {
      setState(() {
        busy = false;
        error = e;
        info = e == null ? 'Password reset email sent. Check your inbox.' : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Appear(
                ms: 700,
                child: Column(children: [
                  Image.asset('logo.png', width: 210),
                  const SizedBox(height: 10),
                  Text(signUp ? 'Create your account' : 'Welcome back',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Sign in to manage your VPN plans and servers.',
                      textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF1F2937),
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: busy ? null : () => _run(Auth.google),
                      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('G',
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
                        SizedBox(width: 10),
                        Text('Continue with Google',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Row(children: [
                    Expanded(child: Divider(color: C.line)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('or use email', style: TextStyle(color: C.muted, fontSize: 12.5)),
                    ),
                    Expanded(child: Divider(color: C.line)),
                  ]),
                  const SizedBox(height: 18),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: deco('Email', icon: Icons.mail_outline_rounded),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pass,
                    obscureText: hide,
                    decoration: deco(
                      'Password',
                      icon: Icons.lock_outline_rounded,
                      suffix: IconButton(
                        icon: Icon(hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 20, color: C.muted),
                        onPressed: () => setState(() => hide = !hide),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: (error != null || info != null)
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(error ?? info!,
                                  style: TextStyle(color: error != null ? C.err : C.ok, fontSize: 13.5)),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: signUp ? 'Create account' : 'Sign in',
                      loading: busy,
                      onPressed: _submit,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    TextButton(
                      onPressed: busy ? null : () => setState(() {
                        signUp = !signUp;
                        error = null;
                        info = null;
                      }),
                      child: Text(signUp ? 'I already have an account' : 'Create an account'),
                    ),
                    if (!signUp) TextButton(onPressed: busy ? null : _forgot, child: const Text('Forgot password?')),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================ shell

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Vpn.i.refresh();
      Vpn.i.probe();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeTab(onPickServer: () => setState(() => tab = 1)),
      const ConfigsTab(),
      const GetVpnTab(),
      const SpeedTab(),
      const AccountTab(),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Vpn.i,
          builder: (_, __) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.tune_outlined), selectedIcon: Icon(Icons.tune_rounded), label: 'Configs'),
          NavigationDestination(
              icon: Icon(Icons.workspace_premium_outlined),
              selectedIcon: Icon(Icons.workspace_premium_rounded),
              label: 'Get VPN'),
          NavigationDestination(
              icon: Icon(Icons.speed_outlined), selectedIcon: Icon(Icons.speed_rounded), label: 'Speed'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Account'),
        ],
      ),
    );
  }
}

// ============================================================ Home

class OrbPainter extends CustomPainter {
  final double t;
  final bool on, busy;
  OrbPainter(this.t, this.on, this.busy);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final col = on ? C.cyan : C.blue;
    canvas.drawCircle(
        c,
        122,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = C.line);
    if (on || busy) {
      for (var k = 0; k < 3; k++) {
        final p = (t + k / 3) % 1.0;
        canvas.drawCircle(
            c,
            84 + 40 * p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = al(col, (1 - p) * .4));
      }
    }
    if (busy) {
      canvas.drawArc(
          Rect.fromCircle(center: c, radius: 108),
          t * 2 * math.pi,
          math.pi * .7,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round
            ..color = col);
    }
  }

  @override
  bool shouldRepaint(covariant OrbPainter o) => true;
}

class HomeTab extends StatefulWidget {
  final VoidCallback onPickServer;
  const HomeTab({super.key, required this.onPickServer});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _stat(IconData ic, String label, String value, Color color) => Expanded(
        child: panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(children: [
            Icon(ic, size: 18, color: color),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: C.muted, fontSize: 11.5)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final v = Vpn.i;
    final noNet = v.connected && v.internetOk == false;
    final col = noNet ? C.warn : (v.connected ? C.cyan : (v.connecting ? C.blue : C.muted));
    final label = noNet
        ? 'Connected · No internet'
        : (v.connected ? 'Connected' : (v.connecting ? 'Connecting…' : 'Disconnected'));
    final cur = v.current;
    return LayoutBuilder(builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: IntrinsicHeight(
      child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(children: [
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('logo.png', width: 38, height: 38, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Falcon VPN', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: al(col, .14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: al(col, .5)),
            ),
            child: Text(noNet ? 'Check connection' : (v.connected ? 'Protected' : 'Not protected'),
                style: TextStyle(color: col, fontWeight: FontWeight.w600, fontSize: 12.5)),
          ),
        ]),
        const Spacer(),
        SizedBox(
          width: 270,
          height: 270,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => CustomPaint(
              painter: OrbPainter(_c.value, v.connected, v.connecting),
              child: Center(
                child: GestureDetector(
                  onTap: () async {
                    final err = await v.toggle();
                    if (err != null && context.mounted) toast(context, err);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: v.connected
                            ? const [Color(0xFF1AA7D9), Color(0xFF2D8CFF)]
                            : (v.connecting
                                ? const [Color(0xFF1B4FA0), Color(0xFF1A6BE0)]
                                : const [Color(0xFF15305E), Color(0xFF0C1F42)]),
                      ),
                      border: Border.all(color: al(col, .8), width: 2),
                      boxShadow: [BoxShadow(color: al(col, v.connected ? .5 : .18), blurRadius: 40)],
                    ),
                    child: Icon(Icons.power_settings_new_rounded,
                        size: 62, color: v.connected || v.connecting ? Colors.white : C.muted),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(label,
              key: ValueKey(label),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: noNet ? C.warn : (v.connected ? C.cyan : C.text))),
        ),
        const SizedBox(height: 4),
        Text(v.connected ? v.shownDuration : (v.connecting ? 'Checking the tunnel…' : 'Tap the button to connect'),
            style: const TextStyle(color: C.muted, fontSize: 14.5, fontFeatures: [FontFeature.tabularFigures()])),
        if (v.connected)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(
                v.internetOk == true
                    ? Icons.check_circle_rounded
                    : (v.internetOk == false ? Icons.warning_amber_rounded : Icons.hourglass_top_rounded),
                size: 16,
                color: v.internetOk == true ? C.ok : (v.internetOk == false ? C.warn : C.muted),
              ),
              const SizedBox(width: 6),
              Text(
                v.internetOk == true
                    ? 'Internet OK · ${v.probeMs} ms'
                    : (v.internetOk == false ? 'No internet through the tunnel' : 'Checking internet…'),
                style: TextStyle(
                    fontSize: 13, color: v.internetOk == false ? C.warn : C.muted),
              ),
            ]),
          ),
        TextButton.icon(
          onPressed: () => showDiagnostics(context),
          icon: const Icon(Icons.info_outline_rounded, size: 18),
          label: const Text('Connection details'),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: v.lastError == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(v.lastError!,
                      textAlign: TextAlign.center, style: const TextStyle(color: C.err, fontSize: 13)),
                ),
        ),
        const Spacer(),
        Row(children: [
          _stat(Icons.south_rounded, 'Download', '${fmtBytes(v.downSpeed)}/s', C.cyan),
          const SizedBox(width: 10),
          _stat(Icons.north_rounded, 'Upload', '${fmtBytes(v.upSpeed)}/s', C.blue),
          const SizedBox(width: 10),
          _stat(Icons.data_usage_rounded, 'Used', fmtBytes(v.downTotal + v.upTotal), C.text),
        ]),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: widget.onPickServer,
          child: panel(
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: al(C.blue, .16), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.dns_rounded, color: C.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(cur?.label ?? 'No server selected',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(cur == null ? 'Tap to add a config' : '${cur.protocol} · Tap to change',
                      style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
        ),
      ]),
    ),
      ),
      ),
    ));
  }
}

// ============================================================ Diagnostics

void showDiagnostics(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: C.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => const DiagSheet(),
  );
}

class DiagSheet extends StatelessWidget {
  const DiagSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Vpn.i,
      builder: (_, __) {
        final v = Vpn.i;
        final cur = v.current;
        String delayText() {
          final d = cur == null ? null : v.delays[cur.link];
          if (d == null) return 'not tested';
          if (d == -2) return 'testing…';
          return d < 0 ? 'TIMEOUT (server not reachable)' : '$d ms';
        }

        final probeText = v.probeMs == null ? 'not tested' : (v.probeMs! < 0 ? 'FAILED' : '${v.probeMs} ms');
        final rows = <(String, String)>[
          ('Engine', v.ready ? 'ready' : 'failed: ${v.initError}'),
          ('Core', v.coreVersion ?? 'unknown'),
          ('State', '${v.state} (last event: ${v.rawState})'),
          ('Last status event', v.lastEvent == null ? 'never' : '${DateTime.now().difference(v.lastEvent!).inSeconds}s ago'),
          ('Config', cur == null ? 'none' : linkSummary(cur.link)),
          ('Server test (core)', delayText()),
          ('Internet through tunnel', probeText),
          ('Traffic', 'down ${fmtBytes(v.downTotal)} / up ${fmtBytes(v.upTotal)}'),
        ];
        final report = 'Falcon VPN report\n${rows.map((r) => '${r.$1}: ${r.$2}').join('\n')}';
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(
                child: Container(
                    width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 14),
              const Text('Connection details', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 130, child: Text(r.$1, style: const TextStyle(color: C.muted, fontSize: 13))),
                    Expanded(child: Text(r.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                  ]),
                ),
              const SizedBox(height: 4),
              const Text(
                'If "Server test" says TIMEOUT, the server cannot be reached from this network. Check the link, the SIM or data package it was made for, and that no other VPN app is running.',
                style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.35),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: cur == null ? null : () => v.testDelay(cur),
                    child: const Text('Test server'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: report));
                      toast(context, 'Report copied.');
                    },
                    child: const Text('Copy report'),
                  ),
                ),
              ]),
            ]),
          ),
        );
      },
    );
  }
}

// ============================================================ Configs

class ConfigsTab extends StatefulWidget {
  const ConfigsTab({super.key});
  @override
  State<ConfigsTab> createState() => _ConfigsTabState();
}

class _ConfigsTabState extends State<ConfigsTab> {
  final link = TextEditingController();
  final label = TextEditingController();

  Future<void> _paste() async {
    final d = await Clipboard.getData('text/plain');
    if (d?.text != null) setState(() => link.text = d!.text!);
  }

  String _delay(int? d) {
    if (d == null) return '';
    if (d == -2) return 'Testing…';
    if (d < 0) return 'Timeout';
    return '$d ms';
  }

  @override
  Widget build(BuildContext context) {
    final v = Vpn.i;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
      const Text('Configs', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      const Text('Import a server link to start using Falcon VPN.', style: TextStyle(color: C.muted)),
      const SizedBox(height: 16),
      TextField(
        controller: link,
        minLines: 1,
        maxLines: 3,
        decoration: deco(
          'Paste vless:// vmess:// trojan:// ss:// link',
          icon: Icons.link_rounded,
          suffix: IconButton(
            icon: const Icon(Icons.content_paste_rounded, size: 20, color: C.blue),
            tooltip: 'Paste',
            onPressed: _paste,
          ),
        ),
      ),
      const SizedBox(height: 10),
      TextField(controller: label, decoration: deco('Label (optional)', icon: Icons.label_outline_rounded)),
      const SizedBox(height: 12),
      PrimaryButton(
        label: 'Import',
        icon: Icons.download_rounded,
        onPressed: () {
          final (ok, msg) = v.importText(link.text, label.text);
          if (ok) {
            link.clear();
            label.clear();
          }
          toast(context, msg);
        },
      ),
      const SizedBox(height: 22),
      if (v.configs.isEmpty)
        Appear(
          child: panel(
            padding: const EdgeInsets.all(28),
            child: const Column(children: [
              Icon(Icons.inbox_outlined, size: 40, color: C.muted),
              SizedBox(height: 10),
              Text('No configs yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              SizedBox(height: 4),
              Text('Paste a link above, or pick a server from the Get VPN tab.',
                  textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
            ]),
          ),
        ),
      for (var n = 0; n < v.configs.length; n++)
        Appear(
          ms: 350 + n * 70,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => v.select(n),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.fromLTRB(6, 10, 4, 10),
                decoration: BoxDecoration(
                  color: v.selected == n ? al(C.blue, .10) : C.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: v.selected == n ? C.blue : C.line, width: v.selected == n ? 1.6 : 1),
                ),
                child: Row(children: [
                  IconButton(
                    onPressed: () => v.toggleFav(n),
                    icon: Icon(v.configs[n].fav ? Icons.star_rounded : Icons.star_border_rounded,
                        color: v.configs[n].fav ? Colors.amber : C.muted),
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(v.configs[n].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(
                        '${v.configs[n].protocol}${v.delays[v.configs[n].link] == null ? '' : ' · ${_delay(v.delays[v.configs[n].link])}'}',
                        style: TextStyle(
                            color: (v.delays[v.configs[n].link] ?? 0) == -1 ? C.err : C.muted, fontSize: 12.5),
                      ),
                    ]),
                  ),
                  if (v.selected == n) const Icon(Icons.check_circle_rounded, color: C.cyan),
                  PopupMenuButton<String>(
                    color: C.surface2,
                    icon: const Icon(Icons.more_vert_rounded, color: C.muted),
                    onSelected: (s) {
                      if (s == 'test') v.testDelay(v.configs[n]);
                      if (s == 'del') v.remove(n);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'test', child: Text('Test latency')),
                      PopupMenuItem(value: 'del', child: Text('Delete')),
                    ],
                  ),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

// ============================================================ Get VPN

class GetVpnTab extends StatefulWidget {
  const GetVpnTab({super.key});
  @override
  State<GetVpnTab> createState() => _GetVpnTabState();
}

class _GetVpnTabState extends State<GetVpnTab> {
  Stream<Map<String, dynamic>>? settings;
  Stream<List<Plan>>? plans;
  Stream<List<FreeCfg>>? free;

  @override
  void initState() {
    super.initState();
    if (cloudOn) {
      settings = Cloud.settings();
      plans = Cloud.plans();
      free = Cloud.free();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!cloudOn) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Get VPN', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        panel(
          padding: const EdgeInsets.all(24),
          child: const Column(children: [
            Icon(Icons.cloud_off_rounded, size: 40, color: C.muted),
            SizedBox(height: 10),
            Text('Store is not connected', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 4),
            Text('Plans and free servers will appear here once the cloud backend is set up.',
                textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
          ]),
        ),
      ]);
    }
    return StreamBuilder<Map<String, dynamic>>(
      stream: settings,
      builder: (_, sSnap) {
        final st = sSnap.data ?? <String, dynamic>{};
        final title = _s(st, 'storeTitle').isEmpty ? 'Premium plans' : _s(st, 'storeTitle');
        final subtitle =
            _s(st, 'storeSubtitle').isEmpty ? 'Pick a plan and contact us to activate it.' : _s(st, 'storeSubtitle');
        final support = _s(st, 'supportUrl');
        return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
          const Text('Get VPN', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          if (st['announcementOn'] == true && _s(st, 'announcement').isNotEmpty)
            Appear(
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [al(C.blue, .25), al(C.cyan, .12)]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: al(C.blue, .6)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.campaign_rounded, color: C.cyan),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_s(st, 'announcement'), style: const TextStyle(height: 1.35))),
                ]),
              ),
            ),
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: C.muted)),
          const SizedBox(height: 14),
          StreamBuilder<List<Plan>>(
            stream: plans,
            builder: (_, pSnap) {
              if (pSnap.hasError) {
                return panel(child: const Text('Could not load plans. Check your connection.',
                    style: TextStyle(color: C.err)));
              }
              if (!pSnap.hasData) {
                return const Padding(
                    padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: C.blue)));
              }
              final list = pSnap.data!;
              if (list.isEmpty) {
                return panel(
                    child: const Text('No plans are available right now. Please check back soon.',
                        style: TextStyle(color: C.muted)));
              }
              return Column(children: [
                for (var n = 0; n < list.length; n++)
                  Appear(
                    ms: 400 + n * 110,
                    child: PlanCard(plan: list[n], onBuy: () => openUrl(context, list[n].buyUrl.isNotEmpty ? list[n].buyUrl : support)),
                  ),
              ]);
            },
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<FreeCfg>>(
            stream: free,
            builder: (_, fSnap) {
              final list = fSnap.data ?? <FreeCfg>[];
              if (list.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 8),
                const Text('Free servers', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                const Text('Tap Add to save a server to your Configs.', style: TextStyle(color: C.muted)),
                const SizedBox(height: 12),
                for (final f in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: panel(
                      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                      child: Row(children: [
                        const Icon(Icons.public_rounded, color: C.cyan),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(f.name.isEmpty ? 'Free server' : f.name,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (f.note.isNotEmpty)
                              Text(f.note, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                          ]),
                        ),
                        TextButton(
                          onPressed: () {
                            final e = Vpn.i.addConfig(f.link, f.name);
                            toast(context, e ?? 'Added to your Configs.');
                          },
                          child: const Text('Add'),
                        ),
                      ]),
                    ),
                  ),
              ]);
            },
          ),
          const SizedBox(height: 8),
          if (support.isNotEmpty)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.text,
                side: const BorderSide(color: C.line),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => openUrl(context, support),
              icon: const Icon(Icons.support_agent_rounded),
              label: const Text('Contact support'),
            ),
        ]);
      },
    );
  }
}

class PlanCard extends StatelessWidget {
  final Plan plan;
  final VoidCallback onBuy;
  const PlanCard({super.key, required this.plan, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    final featured = plan.badge.isNotEmpty;
    final chips = <String>[
      if (plan.period.isNotEmpty) plan.period,
      if (plan.data.isNotEmpty) plan.data,
      if (plan.devices.isNotEmpty) plan.devices,
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(featured ? 1.6 : 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: featured
            ? const LinearGradient(colors: [C.blue, C.cyan])
            : const LinearGradient(colors: [C.line, C.line]),
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(19)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(plan.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            if (featured)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [C.blue, C.cyan]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(plan.badge,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF021226))),
              ),
          ]),
          const SizedBox(height: 8),
          Text(plan.price, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: C.cyan)),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: al(C.blue, .14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(c, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ),
            ]),
          ],
          if (plan.features.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final f in plan.features)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.check_circle_rounded, size: 17, color: C.ok),
                  ),
                  const SizedBox(width: 9),
                  Expanded(child: Text(f, style: const TextStyle(height: 1.3))),
                ]),
              ),
          ],
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: PrimaryButton(label: 'Buy now', icon: Icons.shopping_bag_outlined, onPressed: onBuy)),
        ]),
      ),
    );
  }
}

// ============================================================ Speed

class GaugePainter extends CustomPainter {
  final double value; // 0..1
  final double t;
  final bool running;
  GaugePainter(this.value, this.t, this.running);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: size.width / 2 - 14);
    const start = math.pi * .75;
    const sweep = math.pi * 1.5;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = C.line;
    canvas.drawArc(rect, start, sweep, false, track);
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: start,
        endAngle: start + sweep,
        colors: [C.blue, C.cyan],
        transform: GradientRotation(0),
      ).createShader(rect);
    if (running) {
      final s = (math.sin(t * 2 * math.pi) + 1) / 2;
      canvas.drawArc(rect, start, sweep * (.12 + .5 * s), false, fg);
    } else if (value > 0) {
      canvas.drawArc(rect, start, sweep * value.clamp(0.02, 1.0), false, fg);
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter o) => true;
}

class SpeedTab extends StatefulWidget {
  const SpeedTab({super.key});
  @override
  State<SpeedTab> createState() => _SpeedTabState();
}

class _SpeedTabState extends State<SpeedTab> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  String stage = '';
  bool running = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _stat(String t, String v, Color c) => Expanded(
        child: panel(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(children: [
            Text(t, style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 6),
            Text(v, style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ),
      );

  Future<void> _run() async {
    setState(() => running = true);
    try {
      await Vpn.i.runSpeedTest((s) {
        if (mounted) setState(() => stage = s);
      });
    } catch (_) {
      if (mounted) toast(context, 'Speed test failed. Check your internet connection.');
    }
    if (mounted) setState(() => running = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Vpn.i.tests;
    final last = t.isEmpty ? null : t.first;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
      const Text('Speed test', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(Vpn.i.connected ? 'Measured through your VPN connection.' : 'Measured on your normal connection.',
          style: const TextStyle(color: C.muted)),
      const SizedBox(height: 18),
      Center(
        child: SizedBox(
          width: 230,
          height: 230,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: last == null ? 0 : (last.down / 100).clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, val, __) => AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(
                painter: GaugePainter(val, _c.value, running),
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(running ? stage : (last == null ? '0.0' : last.down.toStringAsFixed(1)),
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900)),
                    Text(running ? 'Testing…' : 'Mbps', style: const TextStyle(color: C.muted)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(children: [
        _stat('Download Mbps', last == null ? '–' : last.down.toStringAsFixed(1), C.cyan),
        const SizedBox(width: 10),
        _stat('Upload Mbps', last == null ? '–' : last.up.toStringAsFixed(1), C.blue),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _stat('Ping ms', last == null ? '–' : '${last.ping}', C.text),
        const SizedBox(width: 10),
        _stat('Jitter ms', last == null ? '–' : '${last.jitter}', C.text),
      ]),
      const SizedBox(height: 16),
      PrimaryButton(
        label: running ? 'Testing…' : 'Run speed test',
        icon: Icons.bolt_rounded,
        loading: false,
        onPressed: running ? null : _run,
      ),
      if (t.isNotEmpty) ...[
        const SizedBox(height: 22),
        const Text('Recent tests', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 10),
        for (final r in t.take(6))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Expanded(
                  child: Text('${r.down.toStringAsFixed(1)} ↓   ${r.up.toStringAsFixed(1)} ↑  Mbps',
                      style: const TextStyle(color: C.cyan, fontWeight: FontWeight.w600)),
                ),
                Text('${r.ping} ms · ${r.at.hour.toString().padLeft(2, '0')}:${r.at.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: C.muted, fontSize: 12.5)),
              ]),
            ),
          ),
      ],
    ]);
  }
}

// ============================================================ Account

class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  Widget _row(IconData ic, String t, {String? sub, VoidCallback? onTap}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: panel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(children: [
              Icon(ic, color: C.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (sub != null) Text(sub, style: const TextStyle(color: C.muted, fontSize: 12.5)),
                ]),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, color: C.muted),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final u = Auth.user;
    final name = (u?.displayName?.trim().isNotEmpty ?? false) ? u!.displayName! : (u?.email ?? 'Guest');
    final initial = name.isEmpty ? 'F' : name[0].toUpperCase();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), children: [
      const Text('Account', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      Appear(
        child: panel(
          child: Row(children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: C.blue,
              backgroundImage: (u?.photoURL != null) ? NetworkImage(u!.photoURL!) : null,
              child: (u?.photoURL == null)
                  ? Text(initial, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                Text(u?.email ?? (cloudOn ? '' : 'Offline mode'),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted)),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      _row(Icons.dns_rounded, 'Saved configs', sub: '${Vpn.i.configs.length} servers'),
      _row(Icons.info_outline_rounded, 'Falcon VPN', sub: 'Version 1.0.0'),
      _row(Icons.delete_outline_rounded, 'Clear saved configs', sub: 'Remove every server from this device',
          onTap: () async {
        final yes = await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            backgroundColor: C.surface2,
            title: const Text('Clear all configs?'),
            content: const Text('This removes every saved server from this device.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Clear')),
            ],
          ),
        );
        if (yes == true) await Vpn.i.clearAll();
      }),
      const SizedBox(height: 10),
      if (u != null)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: C.err,
            side: BorderSide(color: al(C.err, .6)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () async {
            if (Vpn.i.connected || Vpn.i.connecting) await Vpn.i.toggle();
            await Auth.signOut();
          },
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign out'),
        ),
    ]);
  }
}
