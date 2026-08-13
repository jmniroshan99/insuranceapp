import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/insurance_policy.dart';
import '../models/vehicle.dart';
import '../utils/formatters.dart';
import 'status_chip.dart';
import '../theme/app_theme.dart';

class PolicyCard extends StatelessWidget {
  const PolicyCard({
    super.key,
    required this.policy,
    required this.vehicle,
    this.onTap,
    this.compact = false,
  });

  final InsurancePolicy policy;
  final Vehicle? vehicle;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = policy.status(DateTime.now());
    final days = policy.daysRemaining(DateTime.now());

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(compact ? 14 : 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: compact ? 42 : 48,
                    height: compact ? 42 : 48,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(Icons.directions_car_filled_rounded, color: scheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LText(
                          vehicle?.displayName ?? 'Vehicle record',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 2),
                        LText(
                          vehicle?.registrationNumber ?? 'Details not loaded',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                  PolicyStatusChip(status: status),
                ],
              ),
              if (!compact) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.45)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _Info(label: 'Policy', value: policy.policyNumber),
                    ),
                    const SizedBox(width: 16),
                    _Info(label: 'Expires', value: formatDate(policy.expiryDate), alignEnd: true),
                  ],
                ),
                const SizedBox(height: 12),
                _Info(label: 'Provider', value: policy.provider),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _Info(label: 'Cover', value: policy.insuranceType)),
                    const SizedBox(width: 16),
                    _Info(label: 'Premium', value: formatCurrency(policy.premium), alignEnd: true),
                  ],
                ),
                const SizedBox(height: 12),
                if (status == PolicyStatus.expiringSoon)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: LText(
                      days == 0
                          ? 'Action required: policy expires today.'
                          : 'Reminder active • $days day${days == 1 ? '' : 's'} remaining',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value, this.alignEnd = false});

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          LText(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 3),
          LText(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      );
}
