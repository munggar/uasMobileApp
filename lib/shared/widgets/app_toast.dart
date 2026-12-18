import 'package:material_ui/material_ui.dart';

import '../../core/config/touchline_theme.dart';

enum AppToastKind { success, error, warning, info }

/// Shows a short, floating message for a user action or recoverable problem.
/// Persistent page errors should still keep their inline retry state.
void showAppToast(
  BuildContext context,
  String message, {
  AppToastKind kind = AppToastKind.info,
  Duration? duration,
  SnackBarAction? action,
}) {
  if (!context.mounted || message.trim().isEmpty) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final tokens = TouchlineTheme.of(context);
  final iconColor = switch (kind) {
    AppToastKind.success => tokens.accent,
    AppToastKind.error => Theme.of(context).colorScheme.error,
    AppToastKind.warning => tokens.warning,
    AppToastKind.info => tokens.accentSecondary,
  };
  final icon = switch (kind) {
    AppToastKind.success => Icons.check_circle_outline,
    AppToastKind.error => Icons.error_outline,
    AppToastKind.warning => Icons.warning_amber_rounded,
    AppToastKind.info => Icons.info_outline,
  };
  final lifetime =
      duration ??
      switch (kind) {
        AppToastKind.success => const Duration(milliseconds: 2600),
        AppToastKind.error => const Duration(seconds: 5),
        AppToastKind.warning => const Duration(seconds: 4),
        AppToastKind.info => const Duration(seconds: 3),
      };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: tokens.contentPrimary),
                ),
              ),
            ],
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.surfaceRaised,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tokens.border),
        ),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: lifetime,
        dismissDirection: DismissDirection.down,
        showCloseIcon: action == null,
        closeIconColor: tokens.contentMuted,
        action: action,
      ),
    );
}
