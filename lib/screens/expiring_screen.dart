import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../state/insurance_controller.dart';
import '../widgets/policy_card.dart';

class ExpiringScreen extends StatelessWidget {
  const ExpiringScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    final items = controller.expiringSoon;
    return RefreshIndicator(
      onRefresh: controller.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          LText(
            '${items.length} ${items.length == 1 ? 'policy' : 'policies'} within the 10-day reminder window',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: LText('No policies are expiring within 10 days.')),
            ),
          for (final policy in items) ...[
            PolicyCard(
              policy: policy,
              vehicle: controller.vehicleForOrNull(policy.vehicleId),
              compact: controller.compactMode,
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
