import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class SaveWarning extends StatelessWidget {
  const SaveWarning({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  Future<void> _details(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.saveWarningTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.retrySave),
          ),
        ],
      ),
    );
    if (retry == true && context.mounted) onRetry();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final compact =
        size.height < 550 ||
        size.width < MediaQuery.textScalerOf(context).scale(350);
    return Material(
      color: colors.errorContainer,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: compact
            ? Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      label: message,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onErrorContainer,
                        ),
                        icon: const Icon(Icons.info_outline),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l10n.saveWarningTitle),
                        ),
                        onPressed: () => _details(context),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.retrySave,
                    onPressed: onRetry,
                    color: colors.onErrorContainer,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: colors.onErrorContainer,
                    ),
                    onPressed: onRetry,
                    child: Text(l10n.retrySave),
                  ),
                ],
              ),
      ),
    );
  }
}
