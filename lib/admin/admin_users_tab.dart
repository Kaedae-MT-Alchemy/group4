import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../theme/app_theme.dart';
import 'admin_service.dart';

/// Users and Organizations (brief admin nav). Admins can promote an account
/// to trainer or admin. Accounts are created by registering normally.
class AdminUsersTab extends StatefulWidget {
  const AdminUsersTab({super.key});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  late final Stream<List<UserRow>> _users;
  String _filter = 'all';
  final _search = TextEditingController();

  static const _roles = [
    UserRole.individual,
    UserRole.employer,
    UserRole.trainer,
    UserRole.admin,
  ];

  @override
  void initState() {
    super.initState();
    _users = AdminService.instance.users();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _changeRole(UserRow u, String role) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change role?'),
        content: Text('Make ${u.name} (${u.email}) a $role?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Change')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await AdminService.instance.setRole(u.uid, role);
      messenger.showSnackBar(SnackBar(content: Text('${u.name} is now $role.')));
    } catch (e) {
      debugPrint('Role change failed: $e');
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not change the role.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user?.uid;

    return StreamBuilder<List<UserRow>>(
      stream: _users,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return const Text('Users could not be loaded. Are the rules published?');
        }
        final all = snap.data ?? const <UserRow>[];
        final q = _search.text.trim().toLowerCase();
        final shown = all.where((u) {
          final roleOk = _filter == 'all' || u.role == _filter;
          final textOk = q.isEmpty ||
              u.name.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              u.organisation.toLowerCase().contains(q);
          return roleOk && textOk;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search name, email or organisation',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text('All (${all.length})'),
                  selected: _filter == 'all',
                  onSelected: (_) => setState(() => _filter = 'all'),
                ),
                for (final r in _roles)
                  ChoiceChip(
                    label: Text(
                        '${r == UserRole.employer ? 'Employers / organisations' : r[0].toUpperCase() + r.substring(1)} (${all.where((u) => u.role == r).length})'),
                    selected: _filter == r,
                    onSelected: (_) => setState(() => _filter = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'To add a trainer or admin: they register normally, then you change their role here.',
              style: TextStyle(color: AppTheme.greyText, fontSize: 12),
            ),
            const SizedBox(height: 14),
            if (shown.isEmpty)
              const Text('No users found.')
            else
              for (final u in shown)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE4E0E9)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.deepBlue,
                        child: Text(
                          (u.name.isEmpty ? '?' : u.name[0]).toUpperCase(),
                          style: const TextStyle(
                              color: AppTheme.softYellow,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(u.name.isEmpty ? '(no name)' : u.name,
                                style: const TextStyle(
                                    color: AppTheme.deepBlue,
                                    fontWeight: FontWeight.w800)),
                            Text(u.email,
                                style: const TextStyle(
                                    color: AppTheme.greyText, fontSize: 12)),
                            if (u.role == UserRole.employer && u.organisation.isNotEmpty)
                              Text(
                                '${u.organisation} · ${u.industry} · ${u.employeeCount} employees · Reg. ${u.registrationNumber}',
                                style: const TextStyle(
                                    color: AppTheme.greyText, fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 140,
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('${u.uid}-${u.role}'),
                          initialValue: _roles.contains(u.role) ? u.role : null,
                          isExpanded: true,
                          isDense: true,
                          decoration: const InputDecoration(isDense: true),
                          items: [
                            for (final r in _roles)
                              DropdownMenuItem(value: r, child: Text(r)),
                          ],
                          onChanged: u.uid == me
                              ? null
                              : (v) {
                                  if (v != null && v != u.role) _changeRole(u, v);
                                },
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}
