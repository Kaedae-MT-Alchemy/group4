import 'package:flutter/foundation.dart';

import 'app_user.dart';

/// Which kind of sign-in a role belongs to (used by the role checks).
enum PortalKind { any, learner, staff }

extension PortalKindRules on PortalKind {
  /// Does [role] (from Firestore) belong to this door?
  bool allows(String role) {
    switch (this) {
      case PortalKind.any:
        return true;
      case PortalKind.learner:
        return role == UserRole.individual || role == UserRole.employer;
      case PortalKind.staff:
        return role == UserRole.trainer;
    }
  }
}

/// Small helper used by the start page.
///
/// The site now opens straight on the public (guest) home page. Visitors sign
/// in whenever they want, and after signing in they are taken to the screen
/// for their role. [asGuest] lets a signed-in person keep browsing the public
/// site if that is ever needed.
class PortalGate extends ChangeNotifier {
  PortalGate._();
  static final PortalGate instance = PortalGate._();

  bool _asGuest = false;

  /// Always true: there is no welcome screen any more.
  bool get entered => true;

  /// True when a signed-in person chose to browse the public site.
  bool get asGuest => _asGuest;

  void enter({bool guest = false}) {
    _asGuest = guest;
    notifyListeners();
  }

  /// Called after log out: back to the public home page.
  void reset() {
    _asGuest = false;
    notifyListeners();
  }
}
