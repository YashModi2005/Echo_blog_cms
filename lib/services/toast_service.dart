import 'package:flutter/material.dart';
import '../widgets/premium_toast.dart';
import '../auth/login_page.dart';

class ToastService {
  static OverlayEntry? _currentEntry;

  static void show(
    BuildContext context, {
    required String message,
    required IconData icon,
    String? actionLabel,
    VoidCallback? onActionPressed,
  }) {
    // Remove current toast if any
    _currentEntry?.remove();
    _currentEntry = null;

    final overlay = Overlay.of(context);
    
    _currentEntry = OverlayEntry(
      builder: (context) => PremiumToast(
        message: message,
        icon: icon,
        actionLabel: actionLabel,
        onActionPressed: () {
          _currentEntry?.remove();
          _currentEntry = null;
          if (onActionPressed != null) {
            onActionPressed();
          }
        },
        onDismiss: () {
          _currentEntry?.remove();
          _currentEntry = null;
        },
      ),
    );

    overlay.insert(_currentEntry!);
  }

  static void showLoginToast(BuildContext context) {
    show(
      context,
      message: "Please login to use this feature",
      icon: Icons.login_rounded,
      actionLabel: "Login",
      onActionPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      },
    );
  }
}
