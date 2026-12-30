import "package:material_ui/material_ui.dart";

import "../../design/oppa_themes.dart";
import "oppa_ui.dart";

/// Status banner for offline / reconnecting / pending states.
/// Honest-state UI: the user always knows what the app knows.
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.state, this.pendingCount = 0});

  final String state; // online | reconnecting | offline
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (state == "online" && pendingCount == 0) return const SizedBox.shrink();
    final (String label, Color color, IconData icon) = switch ((state, pendingCount > 0)) {
      ("offline", _) => ("Offline — changes will send when you reconnect", theme.colorScheme.error, Icons.cloud_off_rounded),
      ("reconnecting", _) => ("Reconnecting…", theme.colorScheme.secondary, Icons.sync_rounded),
      (_, true) => ("$pendingCount change(s) waiting to send", theme.colorScheme.secondary, Icons.schedule_send_rounded),
      (_, false) => ("", theme.colorScheme.secondary, Icons.sync_rounded),
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Standard loading / empty / error states for all screens.
sealed class StateViews extends StatelessWidget {
  const StateViews({super.key});

  const factory StateViews.loading({Key? key}) = _LoadingViews;

  const factory StateViews.empty(String message, {Key? key, IconData icon}) = _EmptyViews;

  const factory StateViews.error(String message,
      {Key? key, VoidCallback? onRetry}) = _ErrorViews;
}

class _LoadingViews extends StateViews {
  const _LoadingViews({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
                strokeWidth: 2.6, color: context.oppa.gradient[0]),
          ),
        ),
      );
}

class _EmptyViews extends StateViews {
  const _EmptyViews(this.message, {super.key, this.icon});
  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ext.gradient[0].withValues(alpha: 0.12),
                border: Border.all(color: ext.border),
              ),
              child: Icon(icon ?? Icons.inbox_outlined,
                  size: 32, color: ext.gradient[0]),
            ),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: ext.muted)),
          ],
        ),
      ),
    );
  }
}

class _ErrorViews extends StateViews {
  const _ErrorViews(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.error.withValues(alpha: 0.12),
                border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.3)),
              ),
              child: Icon(Icons.error_outline_rounded,
                  size: 32, color: theme.colorScheme.error),
            ),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: ext.muted)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OppaGradientButton(
                label: "Try again",
                icon: Icons.refresh_rounded,
                expand: false,
                height: 46,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
