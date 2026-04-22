import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/alert_model.dart';
import '../../providers/alert_provider.dart';

class AlertDetailScreen extends StatelessWidget {
  const AlertDetailScreen({super.key});

  Color _severityColor(int sev) {
    switch (sev) {
      case 3: return const Color(0xFFFF4B4B);
      case 2: return const Color(0xFFFF9500);
      default: return const Color(0xFFFFCC00);
    }
  }

  IconData _moduleIcon(String module) {
    switch (module) {
      case 'stove': return Icons.local_fire_department_rounded;
      case 'fall': return Icons.personal_injury_rounded;
      case 'child': return Icons.child_care_rounded;
      case 'door': return Icons.door_front_door_rounded;
      case 'medtrack': return Icons.medication_rounded;
      default: return Icons.warning_amber_rounded;
    }
  }

  String _severityLabel(int sev) {
    switch (sev) {
      case 3: return 'CRITICAL';
      case 2: return 'HIGH';
      default: return 'MEDIUM';
    }
  }

  @override
  Widget build(BuildContext context) {
    final alert = ModalRoute.of(context)!.settings.arguments as AlertModel;
    final prov = context.read<AlertProvider>();
    final color = _severityColor(alert.severity);

    return Scaffold(
      backgroundColor: const Color(0xFF0F1225),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1225),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white60, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Alert Detail', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero card ─────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2235),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.4), width: 1.5),
                boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 6))],
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
                    child: Icon(_moduleIcon(alert.module), color: color, size: 36),
                  ),
                  const SizedBox(height: 16),
                  Text(alert.label, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text(_severityLabel(alert.severity), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Details ────────────────────────────────────────────────────
            _InfoTile(label: 'Module', value: alert.module.toUpperCase()),
            _InfoTile(label: 'Status', value: alert.status.toUpperCase()),
            _InfoTile(label: 'Triggered', value: _formatDt(alert.triggeredAt)),
            if (alert.description != null) _InfoTile(label: 'Description', value: alert.description!),
            if (alert.confidence != null)
              _InfoTile(label: 'Confidence', value: '${(alert.confidence! * 100).toStringAsFixed(1)}%'),

            const SizedBox(height: 28),

            // ── Actions ─────────────────────────────────────────────────────
            if (alert.status == 'active') ...[
              _ActionButton(
                label: 'Acknowledge Alert',
                icon: Icons.check_circle_outline_rounded,
                color: Colors.green,
                onTap: () async {
                  await prov.acknowledgeAlert(alert.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              const SizedBox(height: 12),
              _ActionButton(
                label: 'Mark as False Positive',
                icon: Icons.thumb_down_off_alt_rounded,
                color: Colors.white38,
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      backgroundColor: const Color(0xFF1E2235),
                      title: const Text('False positive?', style: TextStyle(color: Colors.white)),
                      content: const Text('This will delete the alert and help improve detection accuracy.', style: TextStyle(color: Colors.white60)),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm', style: TextStyle(color: Color(0xFFFF4B4B)))),
                      ],
                    ),
                  );
                  if (confirm == true && context.mounted) {
                    await prov.markFalsePositive(alert.id);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDt(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2235),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        icon: Icon(icon, color: color, size: 20),
        label: Text(label, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w600)),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withOpacity(0.4)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
