import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../screens/about_screen.dart';
import '../screens/admin_enquiries_screen.dart';
import '../screens/admin_orders_screen.dart';
import '../screens/admin_screen.dart';
import '../screens/assign_course_screen.dart';
import '../screens/employees_screen.dart';
import '../screens/purchase_courses_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/contact_screen.dart';
import '../screens/courses_screen.dart';
import '../screens/digital_library_screen.dart';
import '../screens/my_orders_screen.dart';
import '../screens/my_payments_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/services_screen.dart';
import '../screens/store_screen.dart';
import '../theme/app_theme.dart';
import 'brand_logo.dart';
import 'notification_bell.dart';
import '../staff/staff_portal_screen.dart';
import 'cart_badge_button.dart';
import 'page_title.dart';

/// Shared header used by the role dashboards (and any other page that wants
/// the same navigation): logo, main menu, cart, account menu.
class MainAppBar extends StatefulWidget implements PreferredSizeWidget {
  /// Optional browser tab title for the page that uses this header.
  final String? pageTitle;

  const MainAppBar({super.key, this.pageTitle});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 8);

  @override
  State<MainAppBar> createState() => _MainAppBarState();
}

class _MainAppBarState extends State<MainAppBar>
    with PageTitleMixin<MainAppBar> {
  @override
  String? get pageTitle => widget.pageTitle;

  static final Map<String, Widget Function()> _pages = {
    'About': () => const AboutScreen(),
    'Services': () => const ServicesScreen(),
    'Upskilling': () => const CoursesScreen(),
    'Store': () => const StoreScreen(),
    'Insights': () => const InsightsScreen(),
    'Contact': () => const ContactScreen(),
  };

  /// Opens the screen a notification points to.
  void _openNotificationLink(String link) {
    switch (link) {
      case 'payments':
        _open(const AdminScreen(initialSection: 'Payments'));
        break;
      case 'approvals':
        _open(const AdminScreen(initialSection: 'Approvals'));
        break;
      case 'enquiries':
        _open(const AdminEnquiriesScreen());
        break;
      case 'learners':
        _open(const StaffPortalScreen(initialTab: 1));
        break;
      case 'courses':
        _open(const StaffPortalScreen());
        break;
      default:
        break;
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {}); // refresh cart badge
  }

  String _roleLabel(String role) {
    switch (role) {
      case UserRole.individual:
        return 'Individual Learner';
      case UserRole.employer:
        return 'Employer';
      case UserRole.trainer:
        return 'Employee (MT Alchemy staff)';
      case UserRole.admin:
        return 'Administrator';
      default:
        return 'Guest';
    }
  }

  Widget _account(AuthProvider auth, bool desktop) {
    if (auth.isInitialising) return const SizedBox.shrink();

    if (!auth.isLoggedIn) {
      if (!desktop) {
        return IconButton(
          tooltip: 'Sign in',
          onPressed: () => _open(const LoginScreen()),
          icon: const Icon(Icons.login_rounded),
        );
      }
      return Row(
        children: [
          TextButton(
            onPressed: () => _open(const LoginScreen()),
            style: TextButton.styleFrom(
              backgroundColor: AppTheme.deepBlue,
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13)),
            ),
            child: const Text('Sign in',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => _open(const RegisterScreen()),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.deepBlue,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppTheme.deepBlue),
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            child: const Text('Register',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      );
    }

    final user = auth.user!;
    final trimmed = user.name.trim();
    final first = trimmed.isEmpty ? 'Account' : trimmed.split(' ').first;
    final photo = '${user.extra['photoUrl'] ?? ''}';

    return PopupMenuButton<String>(
      tooltip: 'Account',
      offset: const Offset(0, 48),
      onSelected: (v) async {
        final navigator = Navigator.of(context);
        final messenger = ScaffoldMessenger.of(context);
        if (v == 'dashboard') {
          navigator.popUntil((r) => r.isFirst);
        } else if (v == 'orders') {
          _open(const MyOrdersScreen());
        } else if (v == 'payments') {
          _open(const MyPaymentsScreen());
        } else if (v == 'library') {
          _open(const DigitalLibraryScreen());
        } else if (v == 'profile') {
          _open(const ProfileScreen());
        } else if (v == 'learning') {
          _open(const CoursesScreen());
        } else if (v == 'employees') {
          _open(const EmployeesScreen());
        } else if (v == 'assign') {
          _open(const AssignCourseScreen());
        } else if (v == 'purchase') {
          _open(const PurchaseCoursesScreen());
        } else if (v == 'reports') {
          _open(const ReportsScreen());
        } else if (v == 'portal') {
          _open(const AdminScreen());
        } else if (v == 'adminOrders') {
          _open(const AdminOrdersScreen());
        } else if (v == 'enquiries') {
          _open(const AdminEnquiriesScreen());
        } else if (v == 'approvals') {
          _open(const AdminScreen(initialSection: 'Approvals'));
        } else if (v == 'staffCourses') {
          _open(const StaffPortalScreen());
        } else if (v == 'staffLearners') {
          _open(const StaffPortalScreen(initialTab: 1));
        } else if (v == 'logout') {
          navigator.popUntil((r) => r.isFirst);
          await auth.logout();
          messenger.showSnackBar(
            const SnackBar(content: Text('You have been signed out.')),
          );
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trimmed.isEmpty ? 'Account' : trimmed,
                style: const TextStyle(
                  color: AppTheme.darkText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(user.email,
                  style: const TextStyle(
                      color: AppTheme.greyText, fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                _roleLabel(user.role),
                style: const TextStyle(
                  color: AppTheme.purple,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        // Each role gets its own menu.
        if (user.role == UserRole.employer) ...[
          const PopupMenuItem<String>(
              value: 'dashboard', child: Text('Employer Dashboard')),
          const PopupMenuItem<String>(
              value: 'employees', child: Text('Manage Team Members')),
          const PopupMenuItem<String>(
              value: 'assign', child: Text('Assign Courses')),
          const PopupMenuItem<String>(
              value: 'purchase', child: Text('Purchase Courses')),
          const PopupMenuItem<String>(
              value: 'reports', child: Text('Learning Reports')),
          const PopupMenuDivider(),
          const PopupMenuItem<String>(value: 'orders', child: Text('My Orders')),
          const PopupMenuItem<String>(
              value: 'payments', child: Text('My Payments')),
        ] else if (user.role == UserRole.admin) ...[
          const PopupMenuItem<String>(
              value: 'dashboard', child: Text('Admin Home')),
          const PopupMenuItem<String>(
              value: 'portal', child: Text('Admin Portal')),
          const PopupMenuItem<String>(
              value: 'approvals', child: Text('Course Approvals')),
          const PopupMenuItem<String>(
              value: 'adminOrders', child: Text('Manage Orders')),
          const PopupMenuItem<String>(
              value: 'enquiries', child: Text('Enquiries')),
        ] else if (user.role == UserRole.trainer) ...[
          const PopupMenuItem<String>(
              value: 'dashboard', child: Text('Employee Home')),
          const PopupMenuItem<String>(
              value: 'staffCourses', child: Text('My Courses')),
          const PopupMenuItem<String>(
              value: 'staffLearners', child: Text('My Learners')),
        ] else ...[
          const PopupMenuItem<String>(
              value: 'dashboard', child: Text('My Dashboard')),
          const PopupMenuItem<String>(
              value: 'learning', child: Text('My Courses')),
          const PopupMenuDivider(),
          const PopupMenuItem<String>(value: 'orders', child: Text('My Orders')),
          const PopupMenuItem<String>(
              value: 'payments', child: Text('My Payments')),
          const PopupMenuItem<String>(
              value: 'library', child: Text('My Digital Products')),
        ],
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
            value: 'profile', child: Text('My Profile')),
        const PopupMenuItem<String>(value: 'logout', child: Text('Log out')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE4E0E9)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppTheme.deepBlue,
              backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
              onBackgroundImageError: photo.isEmpty ? null : (_, _) {},
              child: photo.isEmpty
                  ? Text(
                      first[0].toUpperCase(),
                      style: const TextStyle(
                        color: AppTheme.softYellow,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    )
                  : null,
            ),
            if (desktop) ...[
              const SizedBox(width: 8),
              Text(first,
                  style: const TextStyle(
                    color: AppTheme.darkText,
                    fontWeight: FontWeight.w700,
                  )),
            ],
            const Icon(Icons.arrow_drop_down, color: AppTheme.greyText),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 900;
    final auth = context.watch<AuthProvider>();

    return AppBar(
      backgroundColor: const Color(0xFFF7F6F9),
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: kToolbarHeight + 8,
      titleSpacing: desktop ? 48 : 18,
      title: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(size: 42, radius: 12),
            const SizedBox(width: 12),
            const Text(
              'MT Alchemy',
              style: TextStyle(
                color: AppTheme.darkText,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (desktop)
          for (final entry in _pages.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextButton(
                onPressed: () => _open(entry.value()),
                child: Text(
                  entry.key,
                  style: const TextStyle(
                    color: AppTheme.darkText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
        else
          PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onSelected: (t) => _open(_pages[t]!()),
            itemBuilder: (_) => [
              for (final t in _pages.keys)
                PopupMenuItem<String>(value: t, child: Text(t)),
            ],
          ),
        const SizedBox(width: 4),
        if (auth.isLoggedIn)
          NotificationBell(
            email: auth.user?.email ?? '',
            uid: auth.role == UserRole.trainer ? (auth.user?.uid ?? '') : '',
            adminFeed: auth.role == UserRole.admin,
            onSelect: _openNotificationLink,
          ),
        CartBadgeButton(onPressed: () => _open(const CartScreen())),
        const SizedBox(width: 4),
        _account(auth, desktop),
        SizedBox(width: desktop ? 48 : 12),
      ],
    );
  }
}
