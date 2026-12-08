import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';

/// Displays a warning dialog blocking Guest access to restricted features
/// and offering a direct button to navigate to the Login / Register screen.
Future<void> showGuestBlockedDialog(
  BuildContext context, {
  String? featureName,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final colors = Theme.of(context).colorScheme;
  final message = featureName == null
      ? l10n.guestRestrictionDetailMessage
      : l10n.guestRestrictionFeatureMessage(featureName);

  final goToLogin = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(Icons.lock_outline, size: 36, color: colors.primary),
      title: Text(l10n.guestRestrictionTitle),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(dialogContext, true),
          icon: const Icon(Icons.login, size: 18),
          label: Text(l10n.guestGoToLoginButton),
        ),
      ],
    ),
  );

  if (goToLogin == true && context.mounted) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    context.read<AuthProvider>().openAuthScreen();
  }
}

/// Blurs and disables pointer interactions on [child] when [locked] is true,
/// displaying a clear call-to-action card to sign in or register.
class LockedContent extends StatelessWidget {
  const LockedContent({
    super.key,
    required this.locked,
    required this.child,
    this.featureName,
    this.onLoginPressed,
  });

  final bool locked;
  final Widget child;
  final String? featureName;
  final VoidCallback? onLoginPressed;

  @override
  Widget build(BuildContext context) {
    if (!locked) return child;

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: IgnorePointer(ignoring: true, child: child),
        ),
        Container(
          color: colors.surface.withValues(alpha: 0.45),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: colors.primaryContainer,
                      child: Icon(
                        Icons.lock_outline,
                        size: 28,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.lockedContentTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      featureName == null
                          ? l10n.lockedContentSubtitle
                          : l10n.guestRestrictionFeatureMessage(featureName!),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            onLoginPressed ??
                            () {
                              Navigator.of(
                                context,
                              ).popUntil((route) => route.isFirst);
                              context.read<AuthProvider>().openAuthScreen();
                            },
                        icon: const Icon(Icons.login),
                        label: Text(l10n.guestGoToLoginButton),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
