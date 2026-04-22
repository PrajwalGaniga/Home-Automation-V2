import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/household_provider.dart';
import '../../widgets/member_card.dart';
import 'member_form_screen.dart';

class HouseholdScreen extends StatefulWidget {
  const HouseholdScreen({super.key});
  @override
  State<HouseholdScreen> createState() => _HouseholdScreenState();
}

class _HouseholdScreenState extends State<HouseholdScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HouseholdProvider>()
        ..loadMembers()
        ..loadZones();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<HouseholdProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFF0F1225),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1225),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white60, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Household', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          if (_tab.index == 0)
            IconButton(
              icon: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF6C63FF)),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MemberFormScreen()),
              ).then((_) => prov.loadMembers()),
            ),
        ],
        bottom: TabBar(
          controller: _tab,
          onTap: (_) => setState(() {}),
          indicatorColor: const Color(0xFF6C63FF),
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: const Color(0xFF6C63FF),
          unselectedLabelColor: Colors.white38,
          tabs: const [Tab(text: 'Members'), Tab(text: 'Zones')],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          // ── Members ─────────────────────────────────────────────────────
          prov.loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF), strokeWidth: 2))
              : prov.members.isEmpty
                  ? _empty(Icons.people_outline_rounded, 'No members yet', 'Tap + to add household members')
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: prov.members.length,
                      itemBuilder: (_, i) => MemberCard(
                        member: prov.members[i],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => MemberFormScreen(existing: prov.members[i])),
                        ).then((_) => prov.loadMembers()),
                        onDelete: () => _confirmDelete(context, prov, prov.members[i].id, prov.members[i].name),
                      ),
                    ),

          // ── Zones ────────────────────────────────────────────────────────
          prov.loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF), strokeWidth: 2))
              : prov.zones.isEmpty
                  ? _empty(Icons.map_outlined, 'No zones configured', 'Zones define monitored areas in your home')
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: prov.zones.length,
                      itemBuilder: (_, i) {
                        final z = prov.zones[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E2235),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6C63FF).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.map_rounded, color: Color(0xFF6C63FF), size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(z.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${z.type.toUpperCase()}  ·  ${z.assignedModules.join(', ')}',
                                      style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: z.active ? const Color(0xFF34C759) : Colors.white24,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }

  Widget _empty(IconData icon, String title, String sub) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white24, size: 52),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.white60, fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 13), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext ctx, HouseholdProvider prov, String id, String name) async {
    final ok = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E2235),
        title: Text('Remove $name?', style: const TextStyle(color: Colors.white)),
        content: const Text('This will permanently remove the member.', style: TextStyle(color: Colors.white60)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(_, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(_, true), child: const Text('Remove', style: TextStyle(color: Color(0xFFFF4B4B)))),
        ],
      ),
    );
    if (ok == true) prov.deleteMember(id);
  }
}
