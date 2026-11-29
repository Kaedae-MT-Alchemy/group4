import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../admin/admin_approvals_tab.dart';
import '../admin/admin_content_tab.dart';
import '../admin/admin_certificates_tab.dart';
import '../admin/admin_courses_tab.dart';
import '../admin/admin_dashboard_tab.dart';
import '../admin/admin_payments_tab.dart';
import '../admin/admin_products_tab.dart';
import '../admin/admin_reports_tab.dart';
import '../admin/admin_settings_tab.dart';
import '../admin/admin_users_tab.dart';
import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/main_app_bar.dart';
import 'admin_enquiries_screen.dart';
import 'admin_orders_screen.dart';

/// Admin / Trainer portal (brief 4.30). Admins see every section; trainers
/// see the dashboard and course management.
///
/// Layout: a dark side menu on wide screens, and a scrolling tab strip on
/// phones and tablets.
class AdminScreen extends StatefulWidget {
  /// Title of the section to open first, e.g. "Payments" or "Approvals".
  final String? initialSection;
  const AdminScreen({super.key, this.initialSection});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _Section {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool adminOnly;
  final Widget Function()? build; // null = opens a full page instead
  final Widget Function()? page;

  const _Section(this.title, this.subtitle, this.icon,
      {this.adminOnly = false, this.build, this.page});
}

class _AdminScreenState extends State<AdminScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final want = widget.initialSection;
    if (want != null) {
      final i = _all.indexWhere((s) => s.title == want);
      if (i >= 0) _index = i;
    }
  }

  late final List<_Section> _all = [
    _Section('Dashboard', 'Users, sales and what needs your attention.',
        Icons.dashboard_outlined,
        build: () => const AdminDashboardTab()),
    _Section('Courses', 'Create, edit, publish and archive courses.',
        Icons.school_outlined,
        build: () => const AdminCoursesTab()),
    _Section('Approvals', 'Review courses submitted by trainers.',
        Icons.fact_check_outlined,
        adminOnly: true, build: () => const AdminApprovalsTab()),
    _Section('Products & Inventory', 'Add products, set prices and manage stock.',
        Icons.inventory_2_outlined,
        adminOnly: true, build: () => const AdminProductsTab()),
    _Section('Users & Organisations', 'See accounts and change roles.',
        Icons.people_alt_outlined,
        adminOnly: true, build: () => const AdminUsersTab()),
    _Section('Payments', 'Confirm or reject card payments.',
        Icons.payments_outlined,
        adminOnly: true, build: () => const AdminPaymentsTab()),
    _Section('Orders', 'Move orders from pending to delivered.',
        Icons.receipt_long_outlined,
        adminOnly: true, page: () => const AdminOrdersScreen()),
    _Section('Enquiries', 'Follow up messages from visitors and companies.',
        Icons.mark_email_unread_outlined,
        page: () => const AdminEnquiriesScreen()),
    _Section('Content', 'Articles, impact stories and testimonials.',
        Icons.article_outlined,
        adminOnly: true, build: () => const AdminContentTab()),
    _Section('Certificates', 'Certificates learners have earned.',
        Icons.workspace_premium_outlined,
        adminOnly: true, build: () => const AdminCertificatesTab()),
    _Section('Reports', 'Download enrolment, order and certificate reports.',
        Icons.bar_chart_rounded,
        adminOnly: true, build: () => const AdminReportsTab()),
    _Section('Settings', 'Shipping fee and other store values.',
        Icons.settings_outlined,
        adminOnly: true, build: () => const AdminSettingsTab()),
  ];

  void _select(List<_Section> sections, int i) {
    final s = sections[i];
    if (s.page != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => s.page!()));
    } else {
      setState(() => _index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.role == UserRole.admin;
    final sections = _all.where((s) => isAdmin || !s.adminOnly).toList();
    if (_index >= sections.length) _index = 0;
    final current = sections[_index];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: const MainAppBar(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;

          final content = SingleChildScrollView(
            padding: EdgeInsets.all(wide ? 32 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      current.title,
                      style: const TextStyle(
                        color: AppTheme.deepBlue,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(current.subtitle,
                        style: const TextStyle(
                            color: AppTheme.greyText, height: 1.4)),
                    const SizedBox(height: 22),
                    if (current.build != null) current.build!(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );

          if (!wide) {
            return Column(
              children: [
                _topNav(sections),
                Expanded(child: content),
              ],
            );
          }
          return Row(
            children: [
              _sideNav(sections, isAdmin, auth),
              Expanded(child: content),
            ],
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------ side menu
  Widget _sideNav(List<_Section> sections, bool isAdmin, AuthProvider auth) {
    return Container(
      width: 252,
      color: AppTheme.deepBlue,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
            child: Row(
              children: [
                const BrandLogo(size: 40, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAdmin ? 'Admin Portal' : 'Trainer Portal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        auth.user?.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              children: [
                for (var i = 0; i < sections.length; i++)
                  _sideItem(sections, i),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideItem(List<_Section> sections, int i) {
    final selected = i == _index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _select(sections, i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  sections[i].icon,
                  size: 20,
                  color: selected ? AppTheme.softYellow : Colors.white70,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    sections[i].title,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ tab strip
  Widget _topNav(List<_Section> sections) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE4E7EC))),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (var i = 0; i < sections.length; i++) _topItem(sections, i),
          ],
        ),
      ),
    );
  }

  Widget _topItem(List<_Section> sections, int i) {
    final selected = i == _index;
    return InkWell(
      onTap: () => _select(sections, i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppTheme.deepBlue : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(sections[i].icon,
                size: 18,
                color: selected ? AppTheme.deepBlue : AppTheme.greyText),
            const SizedBox(width: 8),
            Text(
              sections[i].title,
              style: TextStyle(
                color: selected ? AppTheme.deepBlue : AppTheme.greyText,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
