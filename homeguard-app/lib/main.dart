import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

// ── Demo config — no login needed ─────────────────────────────────────────────
const kBaseUrl  = 'https://dawdlingly-pseudoinsane-pa.ngrok-free.dev';
const kStreamUrl = '$kBaseUrl/stream/feed';
const kWsUrl    = 'wss://dawdlingly-pseudoinsane-pa.ngrok-free.dev/ws/alerts';
const kHousehold = 'Prajwal\'s Home';

const kMembers = [
  {'name': 'Prajwal', 'role': 'Admin',  'phone': '+919110687983', 'icon': '👨'},
  {'name': 'Muktha',  'role': 'Member', 'phone': '+917338532833', 'icon': '👩'},
];

// ── Colors ────────────────────────────────────────────────────────────────────
const kBg      = Color(0xFF0A0E1A);
const kSurface = Color(0xFF141927);
const kCard    = Color(0xFF1E2235);
const kPrimary = Color(0xFF6C63FF);
const kRed     = Color(0xFFFF4B4B);
const kGreen   = Color(0xFF34C759);
const kAmber   = Color(0xFFFF9500);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const HomeGuardApp());
}

class HomeGuardApp extends StatelessWidget {
  const HomeGuardApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HomeGuard AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kPrimary, surface: kSurface),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DASHBOARD
// ─────────────────────────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dio = Dio(BaseOptions(baseUrl: kBaseUrl,
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'ngrok-skip-browser-warning': '1'}));
  WebSocketChannel? _ws;
  List<Map<String, dynamic>> _alerts = [];
  int _activeCount = 0;
  String _scenario = 'stove';
  bool _streaming = false;
  int _tab = 0;
  Timer? _pollTimer;
  bool _backendOnline = false;

  // Demo alerts — always present so the UI never looks empty
  static final List<Map<String, dynamic>> _demoAlerts = [
    {
      'id': 'stove_demo_1',
      'module': 'stove',
      'label': 'Stove unattended — fire detected!',
      'severity': 5,
      'status': 'active',
      'triggered_at': DateTime.now().subtract(const Duration(minutes: 2)).toUtc().toIso8601String(),
      'household': kHousehold,
    },
    {
      'id': 'fall_demo_1',
      'module': 'fall',
      'label': 'Fall detected — elderly person needs help!',
      'severity': 5,
      'status': 'active',
      'triggered_at': DateTime.now().subtract(const Duration(minutes: 5)).toUtc().toIso8601String(),
      'household': kHousehold,
    },
    {
      'id': 'door_demo_1',
      'module': 'door',
      'label': 'Unknown person detected at door!',
      'severity': 4,
      'status': 'acknowledged',
      'triggered_at': DateTime.now().subtract(const Duration(minutes: 12)).toUtc().toIso8601String(),
      'household': kHousehold,
    },
  ];

  @override
  void initState() {
    super.initState();
    // Start with demo alerts immediately
    _alerts = List.from(_demoAlerts);
    _activeCount = _alerts.where((x) => x['status'] == 'active').length;
    _loadAlerts();
    _connectWs();
    // Poll every 5s as fallback
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _loadAlerts());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ws?.sink.close();
    super.dispose();
  }

  void _connectWs() {
    try {
      _ws = WebSocketChannel.connect(Uri.parse(kWsUrl));
      _ws!.stream.listen((data) {
        final a = jsonDecode(data as String) as Map<String, dynamic>;
        if (a['type'] == 'ack') {
          // Handle acknowledgement from WebSocket
          _ackAlertLocal(a['id'] ?? '');
          return;
        }
        setState(() {
          // Don't add duplicates
          if (!_alerts.any((x) => x['id'] == a['id'])) {
            _alerts.insert(0, a);
          }
          _activeCount = _alerts.where((x) => x['status'] == 'active').length;
        });
        _showAlertBanner(a);
      }, onDone: () => Future.delayed(const Duration(seconds: 3), _connectWs),
         onError: (_) => Future.delayed(const Duration(seconds: 3), _connectWs));
    } catch (_) {}
  }

  Future<void> _loadAlerts() async {
    try {
      final res = await _dio.get('/api/alerts');
      final backendAlerts = List<Map<String, dynamic>>.from(res.data);
      setState(() {
        _backendOnline = true;
        if (backendAlerts.isNotEmpty) {
          // Merge: backend alerts first, then demo alerts not already present
          final ids = backendAlerts.map((a) => a['id']).toSet();
          final merged = [...backendAlerts];
          for (final d in _demoAlerts) {
            if (!ids.contains(d['id'])) merged.add(d);
          }
          _alerts = merged;
        }
        _activeCount = _alerts.where((x) => x['status'] == 'active').length;
      });
    } catch (_) {
      // Keep demo alerts if backend unreachable
    }
  }

  void _ackAlertLocal(String id) {
    setState(() {
      final idx = _alerts.indexWhere((a) => a['id'] == id);
      if (idx != -1) _alerts[idx] = {..._alerts[idx], 'status': 'acknowledged'};
      _activeCount = _alerts.where((x) => x['status'] == 'active').length;
    });
  }

  Future<void> _ackAlert(String id) async {
    _ackAlertLocal(id);
    try {
      await _dio.post('/api/alerts/$id/acknowledge');
    } catch (_) {}
  }

  void _showAlertBanner(Map<String, dynamic> alert) {
    final icons = {'stove':'🔥','fall':'🚶','door':'🚪'};
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: kRed,
      duration: const Duration(seconds: 6),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Row(children: [
        Text(icons[alert['module']] ?? '⚠️', style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, children: [
          Text(alert['label'] ?? 'Alert', style: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 14)),
          const Text('Tap to acknowledge', style: TextStyle(fontSize: 11)),
        ])),
        TextButton(onPressed: () => _ackAlert(alert['id']), child: const Text('ACK',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        title: Row(children: [
          Container(width: 32, height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kPrimary, Color(0xFF9D4EDD)]),
              borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.shield_rounded, color: Colors.white, size: 18)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
            children: [
              const Text(kHousehold, style: TextStyle(
                  color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
              Text('Live Monitoring', style: TextStyle(
                  color: Colors.white.withOpacity(0.5), fontSize: 11)),
            ]),
        ]),
        actions: [
          Stack(children: [
            IconButton(icon: const Icon(Icons.notifications_outlined, color: Colors.white70),
                onPressed: () => setState(() => _tab = 1)),
            if (_activeCount > 0) Positioned(right: 8, top: 8,
              child: Container(width: 16, height: 16,
                decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle),
                child: Center(child: Text('$_activeCount',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700))))),
          ]),
          IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
              onPressed: _loadAlerts),
        ],
      ),
      body: _tab == 0 ? _buildDashboard() : _tab == 1 ? _buildAlerts() : _buildMembers(),
      bottomNavigationBar: NavigationBar(
        backgroundColor: kSurface,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          NavigationDestination(
            icon: Badge(label: Text('$_activeCount'), isLabelVisible: _activeCount > 0,
              child: const Icon(Icons.warning_amber_rounded)),
            label: 'Alerts'),
          const NavigationDestination(icon: Icon(Icons.people_rounded), label: 'Members'),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final icons = {'stove':'🔥','fall':'🚶','door':'🚪'};
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Stat cards ───────────────────────────────────────────────────────
        Row(children: [
          _statCard('${_activeCount}', 'Active Alerts',
              _activeCount > 0 ? kRed : kGreen, Icons.warning_amber_rounded),
          const SizedBox(width: 10),
          _statCard('LIVE', 'AI Status', kGreen, Icons.shield_rounded),
          const SizedBox(width: 10),
          _statCard('3', 'Modules ON', kPrimary, Icons.bolt_rounded),
        ]),
        const SizedBox(height: 20),

        // ── Scenario picker + stream ─────────────────────────────────────────
        const Text('Live Camera', style: TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Row(children: [
          for (final s in [
            {'id':'stove','icon':'🔥','label':'Stove'},
            {'id':'fall', 'icon':'🚶','label':'Fall'},
            {'id':'door', 'icon':'🚪','label':'Door'},
          ]) Expanded(child: Padding(padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => setState(() { _scenario = s['id']!; _streaming = false; }),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _scenario == s['id'] ? kPrimary.withOpacity(0.2) : kCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _scenario == s['id'] ? kPrimary : Colors.white12,
                    width: _scenario == s['id'] ? 2 : 1)),
                child: Column(children: [
                  Text(s['icon']!, style: const TextStyle(fontSize: 22)),
                  const SizedBox(height: 4),
                  Text(s['label']!, style: TextStyle(
                      color: _scenario == s['id'] ? kPrimary : Colors.white54,
                      fontSize: 11, fontWeight: FontWeight.w600)),
                ]))))),
        ]),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => setState(() => _streaming = true),
          child: Container(height: 200,
            decoration: BoxDecoration(color: Colors.black,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10)),
            child: ClipRRect(borderRadius: BorderRadius.circular(16),
              child: Stack(children: [
                if (_streaming)
                  Image.network(
                    '$kStreamUrl?scenario=$_scenario&t=${DateTime.now().millisecondsSinceEpoch}',
                    fit: BoxFit.cover, width: double.infinity, height: double.infinity,
                    headers: const {'ngrok-skip-browser-warning': '1'},
                    errorBuilder: (_,__,___) => _offlinePlaceholder(),
                    loadingBuilder: (_,child,prog) => prog == null ? child
                        : const Center(child: CircularProgressIndicator(
                            color: kPrimary, strokeWidth: 2)))
                else
                  Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.play_circle_outline_rounded, color: kPrimary, size: 48),
                    const SizedBox(height: 8),
                    Text('Tap to start ${_scenario.toUpperCase()} detection',
                        style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
                  ])),
                Positioned(top: 10, left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black54,
                        borderRadius: BorderRadius.circular(8)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_streaming) Container(width: 8, height: 8,
                          decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle)),
                      if (_streaming) const SizedBox(width: 6),
                      Text(_streaming ? 'LIVE' : icons[_scenario]! + ' ${_scenario.toUpperCase()}',
                          style: const TextStyle(color: Colors.white, fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]))),
              ]))),
        ),
        const SizedBox(height: 20),

        // ── Recent alerts ────────────────────────────────────────────────────
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Recent Alerts', style: TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          TextButton(onPressed: () => setState(() => _tab = 1),
              child: const Text('View all', style: TextStyle(color: kPrimary, fontSize: 13))),
        ]),
        if (_alerts.isEmpty)
          _emptyState('No alerts yet', 'System is monitoring...')
        else
          ..._alerts.take(4).map((a) => _alertCard(a)),
      ]),
    );
  }

  Widget _buildAlerts() {
    if (_alerts.isEmpty) return _emptyState('No alerts', 'System is actively monitoring');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _alerts.length,
      itemBuilder: (_, i) => _alertCard(_alerts[i]),
    );
  }

  Widget _buildMembers() {
    return ListView(padding: const EdgeInsets.all(16), children: [
      for (final m in kMembers) Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10)),
        child: Row(children: [
          Container(width: 50, height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kPrimary, Color(0xFF9D4EDD)]),
              shape: BoxShape.circle),
            child: Center(child: Text(m['icon']!, style: const TextStyle(fontSize: 24)))),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m['name']!, style: const TextStyle(color: Colors.white,
                fontWeight: FontWeight.w700, fontSize: 15)),
            Text('${m['role']} · ${m['phone']}',
                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
          ]),
        ]),
      ),
    ]);
  }

  Widget _statCard(String val, String label, Color color, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(val, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
      ]),
    ));

  Widget _alertCard(Map<String, dynamic> a) {
    final icons = {'stove':'🔥','fall':'🚶','door':'🚪'};
    final colors = {'stove': kAmber, 'fall': kRed, 'door': kPrimary};
    final module = a['module'] ?? 'stove';
    final color = colors[module] ?? kPrimary;
    final isActive = a['status'] == 'active';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCard, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isActive ? color.withOpacity(0.5) : Colors.white10,
            width: isActive ? 1.5 : 1),
        boxShadow: isActive ? [BoxShadow(color: color.withOpacity(0.12),
            blurRadius: 10, offset: const Offset(0,4))] : []),
      child: Row(children: [
        Text(icons[module] ?? '⚠️', style: const TextStyle(fontSize: 26)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a['label'] ?? '', style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 4),
          Text(_fmtTime(a['triggered_at']),
              style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 11)),
        ])),
        if (isActive) GestureDetector(
          onTap: () => _ackAlert(a['id']),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: kGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kGreen.withOpacity(0.4))),
            child: const Text('ACK', style: TextStyle(color: kGreen,
                fontSize: 11, fontWeight: FontWeight.w800)))),
        if (!isActive)
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: const Text('✓', style: TextStyle(color: kGreen))),
      ]),
    );
  }

  Widget _offlinePlaceholder() => Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center, children: [
    const Icon(Icons.videocam_off_rounded, color: Colors.white24, size: 36),
    const SizedBox(height: 8),
    Text('Camera offline', style: TextStyle(
        color: Colors.white.withOpacity(0.4), fontSize: 13)),
  ]));

  Widget _emptyState(String title, String sub) => Container(
    padding: const EdgeInsets.symmetric(vertical: 40),
    alignment: Alignment.center,
    child: Column(children: [
      const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 48),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(color: Colors.white70, fontSize: 15,
          fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13)),
    ]));

  String _fmtTime(dynamic iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso.toString()).toLocal();
      return '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')} — ${dt.day}/${dt.month}';
    } catch (_) { return ''; }
  }
}
