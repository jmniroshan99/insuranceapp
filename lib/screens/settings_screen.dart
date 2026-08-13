import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../config/app_config.dart';
import '../data/sri_lanka_defaults.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    if (!controller.can(AppPermission.manageSystemSettings)) {
      return const Center(child: LText('You do not have permission to perform this action.'));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        LText('System configuration', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        LText('Administrative view of the Sri Lanka operating defaults and security architecture.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 20),
        const ListTile(leading: Icon(Icons.currency_rupee_rounded), title: LText('Currency'), subtitle: LText('Sri Lankan Rupee'), trailing: LText(SriLankaDefaults.currencyCode)),
        const ListTile(leading: Icon(Icons.phone_in_talk_outlined), title: LText('Country code'), trailing: LText(SriLankaDefaults.phonePrefix)),
        const ListTile(leading: Icon(Icons.schedule_rounded), title: LText('Timezone'), trailing: LText('Asia/Colombo')),
        const ListTile(leading: Icon(Icons.map_outlined), title: LText('Geographic defaults'), subtitle: LText('9 provinces and 25 districts are preloaded.')),
        ListTile(leading: const Icon(Icons.notifications_active_rounded), title: const LText('Expiry reminder window'), subtitle: const LText('Primary app reminder threshold'), trailing: LText('${AppConfig.reminderDays} days')),
        const Divider(height: 28),
        LText('Appearance', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          value: controller.isSinhala,
          onChanged: (_) => controller.toggleLanguage(),
          secondary: const Icon(Icons.translate_rounded),
          title: const LText('Language'),
          subtitle: LText(controller.isSinhala ? 'Sinhala' : 'English'),
        ),
        SwitchListTile.adaptive(
          value: controller.isDarkMode,
          onChanged: (_) => controller.toggleThemeMode(),
          secondary: Icon(controller.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          title: const LText('Theme'),
          subtitle: LText(controller.isDarkMode ? 'Dark mode' : 'Light mode'),
        ),
        const Divider(height: 28),
        const ListTile(leading: Icon(Icons.storage_rounded), title: LText('Backend'), subtitle: LText('Supabase Auth + PostgreSQL + Row Level Security')),
        const ListTile(leading: Icon(Icons.security_rounded), title: LText('Privileged operations'), subtitle: LText('Role changes use RPC; account administration and resend actions use protected Edge Functions.')),
        const ListTile(leading: Icon(Icons.key_off_rounded), title: LText('Client secrets'), subtitle: LText('No service-role key or PostgreSQL password is stored in the Flutter client.')),
      ],
    );
  }
}
