import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/alert_provider.dart';
import '../../widgets/alert_card.dart';
import '../../widgets/stream_viewer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final alerts = context.read<AlertProvider>();
      alerts.loadAlerts(status: 'active');
      alerts.connectWs(auth.householdId);
    });
  }

  @override
  void dispose() {
    context.read<AlertProvider>().disconnectWs();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final alerts = context.watch<AlertProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0F1225),
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 100,
            pinned: true,
            backgroundColor: const Color(0xFF0F1225),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              title: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF9D4EDD)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.shield_rounded, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.householdName,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Dashboard',
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              // Alerts badge
              Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined, color: Colors.white70),
                    onPressed: () => Navigator.pushNamed(context, '/alerts'),
                  ),
                  if (alerts.activeCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF4B4B),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${alerts.activeCount > 9 ? '9+' : alerts.activeCount}',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                onPressed: () => _showMenu(context, auth),
              ),
            ],
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Status Cards ────────────────────────────────────────────
                Row(
                  children: [
                    _StatCard(
                      icon: Icons.warning_amber_rounded,
                      label: 'Active Alerts',
                      value: '${alerts.activeCount}',
                      color: alerts.activeCount > 0
                          ? const Color(0xFFFF4B4B)
                          : const Color(0xFF34C759),
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      icon: Icons.shield_rounded,
                      label: 'AI Status',
                      value: 'MOCKED',
                      color: const Color(0xFFFF9500),
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      icon: Icons.videocam_rounded,
                      label: 'Camera',
                      value: 'Live',
                      color: const Color(0xFF6C63FF),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Live Camera ─────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Live Camera', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/household'),
                      child: const Text('Manage', style: TextStyle(color: Color(0xFF6C63FF), fontSize: 13)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const StreamViewer(height: 220),
                const SizedBox(height: 24),

                // ── Quick Actions ────────────────────────────────────────────
                const Text('Quick Actions', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _QuickAction(
                      icon: Icons.people_rounded,
                      label: 'Members',
                      onTap: () => Navigator.pushNamed(context, '/household'),
                    ),
                    const SizedBox(width: 10),
                    _QuickAction(
                      icon: Icons.map_rounded,
                      label: 'Zones',
                      onTap: () => Navigator.pushNamed(context, '/household'),
                    ),
                    const SizedBox(width: 10),
                    _QuickAction(
                      icon: Icons.history_rounded,
                      label: 'All Alerts',
                      onTap: () => Navigator.pushNamed(context, '/alerts'),
                    ),
                    const SizedBox(width: 10),
                    _QuickAction(
                      icon: Icons.settings_rounded,
                      label: 'Settings',
                      onTap: () => Navigator.pushNamed(context, '/settings'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Recent Active Alerts ─────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Active Alerts', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/alerts'),
                      child: const Text('View all', style: TextStyle(color: Color(0xFF6C63FF), fontSize: 13)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (alerts.loading)
                  const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF), strokeWidth: 2))
                else if (alerts.activeAlerts.isEmpty)
                  _EmptyState(
                    icon: Icons.check_circle_outline_rounded,
                    message: 'No active alerts',
                    sub: 'Your home is safe right now',
                  )
                else
                  ...alerts.activeAlerts.take(5).map((a) => AlertCard(
                        alert: a,
                        onTap: () => Navigator.pushNamed(context, '/alert-detail', arguments: a),
                        onAcknowledge: () => alerts.acknowledgeAlert(a.id),
                      )),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenu(BuildContext context, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E2235),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.settings_outlined, color: Colors.white70),
              title: const Text('Settings', style: TextStyle(color: Colors.white)),
              onTap: () { Navigator.pop(context); Navigator.pushNamed(context, '/settings'); },
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Color(0xFFFF4B4B)),
              title: const Text('Sign out', style: TextStyle(color: Color(0xFFFF4B4B))),
              onTap: () { Navigator.pop(context); auth.logout(); },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2235),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2235),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF6C63FF), size: 24),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String sub;
  const _EmptyState({required this.icon, required this.message, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF34C759), size: 48),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13)),
        ],
      ),
    );
  }
}
