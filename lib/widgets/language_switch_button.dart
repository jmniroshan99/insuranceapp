import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Compact language switch used on the login screen and the authenticated app bar.
///
/// The button displays the language the user can switch TO:
/// - English UI -> "සිං"
/// - Sinhala UI -> "E"
class LanguageSwitchButton extends StatelessWidget {
  const LanguageSwitchButton({
    super.key,
    required this.isSinhala,
    required this.onPressed,
    this.compact = false,
  });

  final bool isSinhala;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = isSinhala ? 'E' : 'සිං';
    final tooltip = context.tr(
      isSinhala ? 'Switch to English' : 'Switch to Sinhala',
    );

    final size = compact ? 38.0 : 42.0;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Text(
                  label,
                  key: ValueKey(label),
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: isSinhala ? 16 : 18,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: isSinhala ? 0.3 : 0,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
