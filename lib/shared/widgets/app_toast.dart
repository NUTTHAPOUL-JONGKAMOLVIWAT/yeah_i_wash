import 'package:flutter/material.dart';

enum AppToastType {
  success,
  error,
  warning,
  info,
}

class AppToast {
  static OverlayEntry? _currentEntry;

  static void show(
    BuildContext context, {
    required String message,
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);

    _currentEntry?.remove();

    final theme = _toastTheme(type);
    final topPadding = MediaQuery.of(context).padding.top + 12;

    final entry = OverlayEntry(
      builder: (context) => Positioned(
        top: topPadding,
        left: 16,
        right: 16,
        child: _ToastBanner(
          message: message,
          backgroundColor: theme.backgroundColor,
          foregroundColor: theme.foregroundColor,
          icon: theme.icon,
        ),
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);

    Future.delayed(duration, () {
      entry.remove();
      if (_currentEntry == entry) {
        _currentEntry = null;
      }
    });
  }

  static _ToastTheme _toastTheme(AppToastType type) {
    switch (type) {
      case AppToastType.success:
        return const _ToastTheme(
          backgroundColor: Color(0xFF1CA7A6),
          foregroundColor: Colors.white,
          icon: Icons.check_circle,
        );
      case AppToastType.error:
        return const _ToastTheme(
          backgroundColor: Color(0xFFE53935),
          foregroundColor: Colors.white,
          icon: Icons.error,
        );
      case AppToastType.warning:
        return const _ToastTheme(
          backgroundColor: Color(0xFFFF9800),
          foregroundColor: Colors.white,
          icon: Icons.warning,
        );
      case AppToastType.info:
        return const _ToastTheme(
          backgroundColor: Color(0xFF37474F),
          foregroundColor: Colors.white,
          icon: Icons.info,
        );
    }
  }
}

class _ToastTheme {
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;

  const _ToastTheme({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
  });
}

class _ToastBanner extends StatelessWidget {
  final String message;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;

  const _ToastBanner({
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: foregroundColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: foregroundColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
