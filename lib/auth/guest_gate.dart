import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../theme/app_theme.dart';
import 'auth_provider.dart';

/// Returns true when the visitor is signed in. For a guest it shows a
/// friendly "Please sign in or register to continue" dialog and returns
/// false. After signing in the person comes back to the page they were on
/// (for example the cart or the course page).
///
/// This only guides the visitor. The real protection is in the Firestore
/// rules (lesson content, payments and dashboards are not readable by guests).
Future<bool> requireSignIn(BuildContext context, {String action = 'continue'}) async {
  final auth = context.read<AuthProvider>();
  if (auth.isLoggedIn) return true;

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Please sign in or register to continue'),
      content: Text('You need an account to $action. Your cart is kept while you sign in.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Not now'),
        ),
        OutlinedButton(
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const RegisterScreen(returnToPrevious: true)));
          },
          child: const Text('Register'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.deepBlue, foregroundColor: Colors.white),
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const LoginScreen(returnToPrevious: true)));
          },
          child: const Text('Sign in'),
        ),
      ],
    ),
  );
  return false;
}
