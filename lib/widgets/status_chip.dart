import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/insurance_policy.dart';
import '../theme/app_theme.dart';

class PolicyStatusChip extends StatelessWidget {
  const PolicyStatusChip({super.key, required this.status});

  final PolicyStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, icon, color) = switch (status) {
      PolicyStatus.active => ('Active', Icons.verified_rounded, AppColors.success),
      PolicyStatus.expiringSoon => ('Expiring soon', Icons.schedule_rounded, AppColors.warning),
      PolicyStatus.expired => ('Expired', Icons.error_outline_rounded, scheme.error),
      PolicyStatus.renewed => ('Renewed', Icons.autorenew_rounded, scheme.secondary),
      PolicyStatus.voided => ('Void', Icons.block_rounded, scheme.onSurfaceVariant),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          LText(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
