import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/app_user.dart';
import '../auth/auth_provider.dart';
import '../auth/portal_gate.dart';
import '../learning/certificate_utils.dart';
import '../staff/staff_portal_screen.dart';
import 'employer_home_screen.dart';
import 'home_screen.dart';
import 'learner_home_screen.dart';
import 'staff_home_screen.dart';
import 'verify_certificate_screen.dart';

/// The app's start page.
///
///   1. A certificate QR link (?verify=...) opens the public check page.
///   2. A visitor who is not signed in sees the public website (guest).
///   3. After signing in, each role goes to its own home:
///        individual -> learner dashboard
///        employer   -> company dashboard
///        trainer    -> employee (staff) portal
///        admin      -> admin home
class HomeRouter extends StatelessWidget {
  const HomeRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final verifyId = verifyIdFromUrl();
    if (verifyId != null) return VerifyCertificateScreen(certificateId: verifyId);

    if (auth.isInitialising) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ListenableBuilder(
      listenable: PortalGate.instance,
      builder: (context, _) {
        final gate = PortalGate.instance;
        if (gate.asGuest || !auth.isLoggedIn) return const HomeScreen();

        switch (auth.role) {
          case UserRole.individual:
            return const LearnerHomeScreen();
          case UserRole.employer:
            return const EmployerHomeScreen();
          case UserRole.trainer:
            return const StaffPortalScreen();
          case UserRole.admin:
            return const StaffHomeScreen();
          default:
            return const HomeScreen();
        }
      },
    );
  }
}
