import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../security/permissions.dart';
import '../state/insurance_controller.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    final allowed = controller.can(AppPermission.viewReports) || controller.can(AppPermission.viewOperationalReports);
    if (!allowed) return const Center(child: LText('You do not have permission to perform this action.'));

    final providerCounts = <String, int>{};
    for (final policy in controller.policies) {
      providerCounts.update(policy.provider, (value) => value + 1, ifAbsent: () => 1);
    }
    final districtCounts = <String, int>{};
    for (final vehicle in controller.vehicles) {
      districtCounts.update(vehicle.district, (value) => value + 1, ifAbsent: () => 1);
    }
    final providers = providerCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final districts = districtCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return RefreshIndicator(
      onRefresh: controller.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _Stat(label: 'Vehicles', value: controller.totalVehicleCount),
              _Stat(label: 'Policies', value: controller.totalPolicyCount),
              _Stat(label: 'Active', value: controller.activeCount),
              _Stat(label: 'Expiring', value: controller.expiringCount),
              _Stat(label: 'Expired', value: controller.expiredCount),
              _Stat(label: 'Revenue Due', value: controller.revenueDueSoonCount),
              _Stat(label: 'Revenue Expired', value: controller.revenueExpiredCount),
              _Stat(label: 'Emission Due', value: controller.emissionDueCount),
              _Stat(label: 'Fully Compliant', value: controller.fullyCompliantCount),
            ],
          ),
          const SizedBox(height: 24),
          LText('Policies by provider', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          if (providers.isEmpty) const LText('No policy data loaded yet.'),
          for (final entry in providers.take(8))
            _BarRow(label: entry.key, value: entry.value, max: providers.isEmpty ? 1 : providers.first.value),
          const SizedBox(height: 24),
          LText('Vehicles by district', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          if (districts.isEmpty) const LText('No vehicle data loaded yet.'),
          for (final entry in districts.take(8))
            _BarRow(label: entry.key, value: entry.value, max: districts.isEmpty ? 1 : districts.first.value),
          if (controller.hasMorePolicies || controller.hasMoreVehicles) ...[
            const SizedBox(height: 18),
            LText(
              'Detailed breakdowns are based on the currently loaded paginated records; dashboard totals come from secure PostgreSQL metrics.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
        width: 150,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LText('$value', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
            LText(label),
          ],
        ),
      );
}

class _BarRow extends StatelessWidget {
  const _BarRow({required this.label, required this.value, required this.max});
  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final fraction = max <= 0 ? 0.0 : value / max;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: LText(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              LText('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: fraction.clamp(0.0, 1.0), minHeight: 7, borderRadius: BorderRadius.circular(99)),
        ],
      ),
    );
  }
}
