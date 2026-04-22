import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/member_model.dart';
import '../../providers/household_provider.dart';

class MemberFormScreen extends StatefulWidget {
  final MemberModel? existing;
  const MemberFormScreen({super.key, this.existing});
  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _notesCtrl;
  String _role = 'adult';
  bool _loading = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    _nameCtrl = TextEditingController(text: m?.name ?? '');
    _phoneCtrl = TextEditingController(text: m?.phone ?? '');
    _emailCtrl = TextEditingController(text: m?.email ?? '');
    _ageCtrl = TextEditingController(text: m != null ? '${m.age}' : '');
    _notesCtrl = TextEditingController(text: m?.notes ?? '');
    _role = m?.role ?? 'adult';
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _phoneCtrl, _emailCtrl, _ageCtrl, _notesCtrl]) c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final body = {
      'name': _nameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'email': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
      'age': int.tryParse(_ageCtrl.text) ?? 0,
      'role': _role,
      'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    };
    final prov = context.read<HouseholdProvider>();
    final ok = _isEditing
        ? await prov.updateMember(widget.existing!.id, body)
        : await prov.addMember(body);
    if (mounted) setState(() => _loading = false);
    if (ok && mounted) {
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(prov.error ?? 'Failed'),
        backgroundColor: const Color(0xFFFF4B4B),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1225),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1225),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white60, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isEditing ? 'Edit Member' : 'Add Member',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Role selector
              const Text('Role', style: TextStyle(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              Row(
                children: ['adult', 'elderly', 'child'].map((r) {
                  final selected = _role == r;
                  final color = r == 'elderly' ? const Color(0xFFFF9500) : r == 'child' ? const Color(0xFF5AC8FA) : const Color(0xFF34C759);
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _role = r),
                      child: Container(
                        margin: EdgeInsets.only(right: r != 'child' ? 8 : 0),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: selected ? color.withOpacity(0.15) : const Color(0xFF1E2235),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: selected ? color.withOpacity(0.6) : Colors.white10, width: selected ? 1.5 : 1),
                        ),
                        child: Column(
                          children: [
                            Icon(r == 'elderly' ? Icons.elderly_rounded : r == 'child' ? Icons.child_care_rounded : Icons.person_rounded,
                                color: selected ? color : Colors.white38, size: 22),
                            const SizedBox(height: 4),
                            Text(r.toUpperCase(), style: TextStyle(color: selected ? color : Colors.white38, fontSize: 11, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              _field(ctrl: _nameCtrl, label: 'Full name', hint: 'John Doe', icon: Icons.person_outline_rounded,
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              _field(ctrl: _phoneCtrl, label: 'Phone number', hint: '+91 98765 43210', icon: Icons.phone_outlined,
                  type: TextInputType.phone, validator: (v) => v == null || v.isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              _field(ctrl: _emailCtrl, label: 'Email (optional)', hint: 'john@example.com', icon: Icons.email_outlined, type: TextInputType.emailAddress),
              const SizedBox(height: 14),
              _field(ctrl: _ageCtrl, label: 'Age', hint: '65', icon: Icons.cake_outlined, type: TextInputType.number,
                  validator: (v) { final n = int.tryParse(v ?? ''); return n == null || n < 1 ? 'Enter valid age' : null; }),
              const SizedBox(height: 14),
              _field(ctrl: _notesCtrl, label: 'Notes (optional)', hint: 'e.g. takes heart medication', icon: Icons.notes_rounded, maxLines: 2),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_isEditing ? 'Save Changes' : 'Add Member',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? type,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      validator: validator,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38, fontSize: 13),
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
        prefixIcon: Icon(icon, color: Colors.white38, size: 20),
        filled: true,
        fillColor: const Color(0xFF1E2235),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF4B4B))),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF4B4B), width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
