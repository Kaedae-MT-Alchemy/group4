import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Sets the browser tab / window title, e.g. "Services | MT Alchemy".
void setPageTitle(String? title) {
  final label =
      (title == null || title.isEmpty) ? 'MT Alchemy' : '$title | MT Alchemy';
  SystemChrome.setApplicationSwitcherDescription(
    ApplicationSwitcherDescription(label: label, primaryColor: 0xFF1800AC),
  );
}

class _AppRouteObserver extends RouteObserver<ModalRoute<void>> {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    // Back on the home page: restore the default title.
    if (previousRoute != null && previousRoute.isFirst) setPageTitle(null);
  }
}

/// Add to MaterialApp(navigatorObservers: [appRouteObserver]).
final RouteObserver<ModalRoute<void>> appRouteObserver = _AppRouteObserver();

/// Gives a page a browser title that is restored when you navigate back to it.
mixin PageTitleMixin<T extends StatefulWidget> on State<T>
    implements RouteAware {
  String? get pageTitle;

  ModalRoute<void>? _subscribedTo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedTo) {
      if (_subscribedTo != null) appRouteObserver.unsubscribe(this);
      _subscribedTo = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  void _applyTitle() {
    final t = pageTitle;
    if (t != null) setPageTitle(t);
  }

  @override
  void didPush() => _applyTitle();

  @override
  void didPopNext() => _applyTitle();

  @override
  void didPop() {}

  @override
  void didPushNext() {}
}
