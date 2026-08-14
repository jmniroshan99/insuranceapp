import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../models/app_user.dart';
import '../state/insurance_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/metric_card.dart';
import '../widgets/policy_card.dart';
import '../widgets/reveal.dart';
import '../widgets/skeleton.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenPolicies,
  });

  final InsuranceController controller;
  final VoidCallback onOpenPolicies;

  @override
  Widget build(BuildContext context) {
    if (controller.loading) return const _DashboardLoading();
    final scheme = Theme.of(context).colorScheme;
    final animations = controller.animationsEnabled && !MediaQuery.disableAnimationsOf(context);
    final expiring = controller.expiringSoon.take(4).toList();

    return RefreshIndicator(
      onRefresh: controller.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          Reveal(
            enabled: animations,
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: const [Color(0xFF0D49B8), AppColors.navy],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.softBlue.withValues(alpha: 0.28)),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 30,
                    offset: const Offset(0, 16),
                    color: AppColors.electricBlue.withValues(alpha: 0.18),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LText(
                          controller.dashboardHeadline,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: scheme.onPrimary,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 8),
                        LText(
                          controller.dashboardDescription,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: scheme.onPrimary.withValues(alpha: 0.84),
                                height: 1.35,
                              ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _HeroTag(icon: Icons.verified_user_rounded, text: controller.currentUser!.role.label),
                            _HeroTag(
                              icon: Icons.location_on_rounded,
                              text: controller.isOwner ? controller.currentUser!.district : 'Sri Lanka portfolio',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Hero(
                    tag: 'shield',
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(color: scheme.onPrimary.withValues(alpha: 0.13), shape: BoxShape.circle),
                      child: Icon(Icons.shield_rounded, color: scheme.onPrimary, size: 34),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          _metrics(context, animations),
          if (controller.isOwner && controller.nextExpiry != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_available_rounded),
                  const SizedBox(width: 12),
                  Expanded(child: LText('Next insurance expiry: ${formatDate(controller.nextExpiry!)}')),
                ],
              ),
            ),
          ],
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(child: LText('Needs attention', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900))),
              TextButton(onPressed: onOpenPolicies, child: const LText('View all')),
            ],
          ),
          const SizedBox(height: 10),
          if (expiring.isEmpty)
            _EmptyAttention(scheme: scheme)
          else
            for (var i = 0; i < expiring.length; i++) ...[
              Reveal(
                enabled: animations,
                delay: Duration(milliseconds: 130 + (i * 45)),
                child: PolicyCard(
                  policy: expiring[i],
                  vehicle: controller.vehicleForOrNull(expiring[i].vehicleId),
                  compact: controller.compactMode,
                ),
              ),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: scheme.secondaryContainer.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(22)),
            child: Row(
              children: [
                Icon(Icons.notifications_active_rounded, color: scheme.secondary),
                const SizedBox(width: 12),
                const Expanded(
                  child: LText(
                    'Automatic reminders are designed for 10, 7, 3 and 1 day(s) before expiry, the expiry day, and a one-time expired alert.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metrics(BuildContext context, bool animations) {
    final scheme = Theme.of(context).colorScheme;
    final items = <({IconData icon, String label, int value, Color tint})>[];
    if (controller.role == UserRole.administrator) {
      items.addAll([
        (icon: Icons.group_rounded, label: 'Users', value: controller.metric('users', controller.directoryUsers.length), tint: scheme.primary),
        (icon: Icons.people_rounded, label: 'Owners', value: controller.ownerCount, tint: scheme.primary),
        (icon: Icons.badge_rounded, label: 'Officers', value: controller.officerCount, tint: scheme.secondary),
        (icon: Icons.directions_car_rounded, label: 'Vehicles', value: controller.totalVehicleCount, tint: scheme.tertiary),
        (icon: Icons.verified_rounded, label: 'Active Policies', value: controller.activeCount, tint: AppColors.success),
        (icon: Icons.schedule_rounded, label: 'Expiring 10d', value: controller.expiringCount, tint: AppColors.warning),
        (icon: Icons.error_outline_rounded, label: 'Expired', value: controller.expiredCount, tint: scheme.error),
        (icon: Icons.badge_outlined, label: 'Revenue Due', value: controller.revenueDueSoonCount, tint: AppColors.warning),
        (icon: Icons.badge_rounded, label: 'Revenue Expired', value: controller.revenueExpiredCount, tint: scheme.error),
        (icon: Icons.eco_rounded, label: 'Emission Due', value: controller.emissionDueCount, tint: scheme.tertiary),
        (icon: Icons.fact_check_rounded, label: 'Fully Compliant', value: controller.fullyCompliantCount, tint: AppColors.success),
        (icon: Icons.login_rounded, label: 'Logins Today', value: controller.successfulLoginsToday, tint: scheme.secondary),
        (icon: Icons.warning_amber_rounded, label: 'Failed Logins', value: controller.failedLoginsToday, tint: scheme.error),
      ]);
    } else if (controller.role == UserRole.insuranceOfficer) {
      items.addAll([
        (icon: Icons.people_rounded, label: 'Customers', value: controller.ownerCount, tint: scheme.primary),
        (icon: Icons.directions_car_rounded, label: 'Vehicles', value: controller.totalVehicleCount, tint: scheme.tertiary),
        (icon: Icons.verified_rounded, label: 'Active', value: controller.activeCount, tint: AppColors.success),
        (icon: Icons.schedule_rounded, label: 'Expiring', value: controller.expiringCount, tint: AppColors.warning),
        (icon: Icons.error_outline_rounded, label: 'Expired', value: controller.expiredCount, tint: scheme.error),
        (icon: Icons.autorenew_rounded, label: 'Renewals', value: controller.metric('pending_renewals', 0), tint: scheme.secondary),
      ]);
    } else {
      items.addAll([
        (icon: Icons.directions_car_rounded, label: 'My Vehicles', value: controller.totalVehicleCount, tint: scheme.primary),
        (icon: Icons.verified_rounded, label: 'Active', value: controller.activeCount, tint: AppColors.success),
        (icon: Icons.schedule_rounded, label: 'Expiring', value: controller.expiringCount, tint: AppColors.warning),
        (icon: Icons.error_outline_rounded, label: 'Expired', value: controller.expiredCount, tint: scheme.error),
        (icon: Icons.badge_outlined, label: 'Revenue Due', value: controller.revenueDueSoonCount, tint: AppColors.warning),
        (icon: Icons.fact_check_rounded, label: 'Compliant', value: controller.fullyCompliantCount, tint: AppColors.success),
      ]);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 760 ? 3 : 2;
        final spacing = 12.0;
        final itemWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < items.length; i++)
              SizedBox(
                width: itemWidth,
                child: Reveal(
                  enabled: animations,
                  delay: Duration(milliseconds: 60 + i * 35),
                  child: MetricCard(icon: items[i].icon, label: items[i].label, value: items[i].value, tint: items[i].tint),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 15),
            const SizedBox(width: 6),
            LText(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _EmptyAttention extends StatelessWidget {
  const _EmptyAttention({required this.scheme});
  final ColorScheme scheme;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
        child: const Row(children: [Icon(Icons.task_alt_rounded), SizedBox(width: 12), Expanded(child: LText('No insurance policies need attention right now.'))]),
      );
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          SkeletonBlock(height: 170, radius: 28),
          SizedBox(height: 20),
          Row(children: [Expanded(child: SkeletonBlock(height: 84, radius: 22)), SizedBox(width: 12), Expanded(child: SkeletonBlock(height: 84, radius: 22))]),
          SizedBox(height: 12),
          Row(children: [Expanded(child: SkeletonBlock(height: 84, radius: 22)), SizedBox(width: 12), Expanded(child: SkeletonBlock(height: 84, radius: 22))]),
          SizedBox(height: 28),
          SkeletonBlock(height: 22, width: 160, radius: 8),
          SizedBox(height: 12),
          SkeletonBlock(height: 180, radius: 24),
        ],
      );
}
