import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/household_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _smsEnabled = true;
  bool _callEnabled = true;
  bool _quietHours = false;
  String _quietStart = '22:00';
  String _quietEnd = '07:00';
  int _smsSec = 30;
  int _callSec = 60;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSettings());
  }

  Future<void> _loadSettings() async {
    setState(() => _loading = true);
    final prov = context.read<HouseholdProvider>();
    await prov.loadSettings();
    final s = prov.settings;
    if (s != null && mounted) {
      setState(() {
        _smsEnabled = s['sms_enabled'] ?? true;
        _callEnabled = s['call_enabled'] ?? true;
        final qh = s['quiet_hours'];
        if (qh != null) {
          _quietHours = qh['enabled'] ?? false;
          _quietStart = qh['start'] ?? '22:00';
          _quietEnd = qh['end'] ?? '07:00';
        }
        final esc = s['escalation'];
        if (esc != null) {
          _smsSec = esc['sms_delay_seconds'] ?? 30;
          _callSec = esc['call_delay_seconds'] ?? 60;
        }
      });
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await context.read<HouseholdProvider>().saveSettings({
      'sms_enabled': _smsEnabled,
      'call_enabled': _callEnabled,
      'quiet_hours': {'enabled': _quietHours, 'start': _quietStart, 'end': _quietEnd},
      'escalation': {'sms_delay_seconds': _smsSec, 'call_delay_seconds': _callSec},
    });
    if (mounted) setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Settings saved' : 'Failed to save'),
        backgroundColor: ok ? const Color(0xFF34C759) : const Color(0xFFFF4B4B),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFF0F1225),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1225),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white60, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6C63FF)))
                : const Text('Save', style: TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF), strokeWidth: 2))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Account info
                  _SectionHeader('Account'),
                  _InfoRow(label: 'Household', value: auth.householdName),
                  _InfoRow(label: 'Admin email', value: auth.user?['email'] ?? '—'),
                  const SizedBox(height: 24),

                  // Alert escalation
                  _SectionHeader('Alert Escalation'),
                  _ToggleRow(
                    label: 'SMS Alerts',
                    sub: 'Send SMS when alert triggers',
                    value: _smsEnabled,
                    onChanged: (v) => setState(() => _smsEnabled = v),
                  ),
                  _ToggleRow(
                    label: 'Voice Calls',
                    sub: 'Auto-call if alert not acknowledged',
                    value: _callEnabled,
                    onChanged: (v) => setState(() => _callEnabled = v),
                  ),
                  const SizedBox(height: 16),
                  _SliderRow(
                    label: 'SMS delay',
                    value: _smsSec.toDouble(),
                    min: 10,
                    max: 120,
                    suffix: 's',
                    onChanged: (v) => setState(() => _smsSec = v.round()),
                  ),
                  _SliderRow(
                    label: 'Call delay',
                    value: _callSec.toDouble(),
                    min: 30,
                    max: 300,
                    suffix: 's',
                    onChanged: (v) => setState(() => _callSec = v.round()),
                  ),
                  const SizedBox(height: 24),

                  // Quiet hours
                  _SectionHeader('Quiet Hours'),
                  _ToggleRow(
                    label: 'Enable quiet hours',
                    sub: 'Suppress non-critical alerts during sleep',
                    value: _quietHours,
                    onChanged: (v) => setState(() => _quietHours = v),
                  ),
                  if (_quietHours) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _TimeField(label: 'Start', value: _quietStart, onChanged: (v) => setState(() => _quietStart = v))),
                        const SizedBox(width: 12),
                        Expanded(child: _TimeField(label: 'End', value: _quietEnd, onChanged: (v) => setState(() => _quietEnd = v))),
                      ],
                    ),
                  ],
                  const SizedBox(height: 32),

                  // Sign out
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.logout_rounded, color: Color(0xFFFF4B4B), size: 20),
                      label: const Text('Sign Out', style: TextStyle(color: Color(0xFFFF4B4B), fontSize: 15, fontWeight: FontWeight.w600)),
                      onPressed: () => auth.logout(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0x44FF4B4B)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title.toUpperCase(), style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: const Color(0xFF1E2235), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14)),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label, sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({required this.label, required this.sub, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFF1E2235), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
              ],
            ),
          ),
          Switch(activeColor: const Color(0xFF6C63FF), value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label, suffix;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  const _SliderRow({required this.label, required this.value, required this.min, required this.max, required this.suffix, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(color: const Color(0xFF1E2235), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
              const Spacer(),
              Text('${value.round()}$suffix', style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 14, fontWeight: FontWeight.w700)),
            ],
          ),
          Slider(activeColor: const Color(0xFF6C63FF), inactiveColor: Colors.white12, min: min, max: max, value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  final String label, value;
  final ValueChanged<String> onChanged;
  const _TimeField({required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final parts = value.split(':');
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
        );
        if (picked != null) {
          onChanged('${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: const Color(0xFF1E2235), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
        child: Row(
          children: [
            Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
            const Spacer(),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            const Icon(Icons.access_time_rounded, color: Colors.white38, size: 16),
          ],
        ),
      ),
    );
  }
}
