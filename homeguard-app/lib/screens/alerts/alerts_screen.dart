import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/alert_provider.dart';
import '../../widgets/alert_card.dart';
import '../../models/alert_model.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _tabs = const ['All', 'Active', 'Acknowledged', 'Resolved'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlertProvider>().loadAlerts();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  List<AlertModel> _filtered(List<AlertModel> all, int idx) {
    switch (idx) {
      case 1: return all.where((a) => a.status == 'active').toList();
      case 2: return all.where((a) => a.status == 'acknowledged').toList();
      case 3: return all.where((a) => a.status == 'resolved').toList();
      default: return all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AlertProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFF0F1225),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1225),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white60, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Alerts', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white60),
            onPressed: () => prov.loadAlerts(),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          indicatorColor: const Color(0xFF6C63FF),
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: const Color(0xFF6C63FF),
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: prov.loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF), strokeWidth: 2))
          : AnimatedBuilder(
              animation: _tab,
              builder: (_, __) {
                final list = _filtered(prov.alerts, _tab.index);
                if (list.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF34C759), size: 52),
                        const SizedBox(height: 12),
                        Text('No ${_tabs[_tab.index].toLowerCase()} alerts',
                            style: const TextStyle(color: Colors.white60, fontSize: 15)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: list.length,
                  itemBuilder: (_, i) => AlertCard(
                    alert: list[i],
                    onTap: () => Navigator.pushNamed(context, '/alert-detail', arguments: list[i]),
                    onAcknowledge: list[i].status == 'active'
                        ? () => prov.acknowledgeAlert(list[i].id)
                        : null,
                  ),
                );
              },
            ),
    );
  }
}
