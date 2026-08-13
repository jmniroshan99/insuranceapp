import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../data/sri_lanka_defaults.dart';
import '../models/app_user.dart';
import '../state/insurance_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF123E82), AppColors.surfaceHigh],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.softBlue.withValues(alpha: 0.24),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 24,
                offset: const Offset(0, 12),
                color: AppColors.electricBlue.withValues(alpha: 0.12),
              ),
            ],
          ),
          child: Row(
            children: [
              _ProfileAvatar(user: user, radius: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      user.fullName,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    if (user.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      LText(user.email, style: const TextStyle(color: Color(0xFFE4EDFF))),
                    ],
                    const SizedBox(height: 7),
                    LText('${user.role.label} • ${user.accountStatus.label}', style: const TextStyle(color: Color(0xFFE4EDFF), fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('Edit profile'),
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionCard(
          title: 'Personal Information',
          icon: Icons.badge_outlined,
          children: [
            _InfoRow(label: 'NIC', value: user.nicNumber),
            _InfoRow(
              label: 'Date of birth',
              value: user.dateOfBirth == null ? null : formatDate(user.dateOfBirth!),
            ),
            _InfoRow(label: 'Gender', value: user.gender),
            _InfoRow(label: 'Mobile', value: user.phone.isEmpty ? null : '+94 ${user.phone}'),
            _InfoRow(label: 'Alternative phone', value: user.alternativePhone),
            _InfoRow(label: 'Preferred language', value: user.preferredLanguage),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Address',
          icon: Icons.location_on_outlined,
          children: [
            _InfoRow(label: 'Address line 1', value: user.addressLine1),
            _InfoRow(label: 'Address line 2', value: user.addressLine2),
            _InfoRow(label: 'City / Town', value: user.city),
            _InfoRow(label: 'Province', value: user.province),
            _InfoRow(label: 'District', value: user.district),
            _InfoRow(label: 'Postal code', value: user.postalCode),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Emergency Contact',
          icon: Icons.health_and_safety_outlined,
          children: [
            _InfoRow(label: 'Name', value: user.emergencyContactName),
            _InfoRow(label: 'Phone', value: user.emergencyContactNumber),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Account',
          icon: Icons.security_outlined,
          children: [
            _InfoRow(label: 'Email', value: user.email),
            _InfoRow(label: 'Role', value: user.role.label),
            _InfoRow(label: 'Status', value: user.accountStatus.label),
            _InfoRow(
              label: 'Member since',
              value: user.createdAt == null ? null : formatDate(user.createdAt!),
            ),
            _InfoRow(
              label: 'Last updated',
              value: user.updatedAt == null ? null : formatDate(user.updatedAt!),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Column(
            children: [
              SwitchListTile.adaptive(
                value: controller.isSinhala,
                onChanged: (_) => controller.toggleLanguage(),
                title: const LText('Language'),
                subtitle: LText(controller.isSinhala ? 'Sinhala' : 'English'),
                secondary: const Icon(Icons.translate_rounded),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                value: controller.isDarkMode,
                onChanged: (_) => controller.toggleThemeMode(),
                title: const LText('Theme'),
                subtitle: LText(controller.isDarkMode ? 'Dark mode' : 'Light mode'),
                secondary: Icon(controller.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SwitchListTile.adaptive(
          value: controller.animationsEnabled,
          onChanged: controller.toggleAnimations,
          title: const LText('Smart animations'),
          subtitle: const LText('Smooth lightweight transitions'),
          secondary: const Icon(Icons.auto_awesome_rounded),
        ),
        SwitchListTile.adaptive(
          value: controller.compactMode,
          onChanged: controller.toggleCompactMode,
          title: const LText('Compact cards'),
          subtitle: const LText('Fit more information on screen'),
          secondary: const Icon(Icons.view_agenda_outlined),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: controller.logout,
          icon: const Icon(Icons.logout_rounded),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: LText('Sign out'),
          ),
        ),
      ],
    );
  }

  void _edit(BuildContext context) {
    final user = controller.currentUser!;
    final fullName = TextEditingController(text: user.fullName);
    final phone = TextEditingController(text: user.phone);
    final nic = TextEditingController(text: user.nicNumber ?? '');
    final altPhone = TextEditingController(text: user.alternativePhone ?? '');
    final address1 = TextEditingController(text: user.addressLine1 ?? '');
    final address2 = TextEditingController(text: user.addressLine2 ?? '');
    final city = TextEditingController(text: user.city ?? '');
    final postal = TextEditingController(text: user.postalCode ?? '');
    final emergencyName = TextEditingController(text: user.emergencyContactName ?? '');
    final emergencyPhone = TextEditingController(text: user.emergencyContactNumber ?? '');
    final photoUrl = TextEditingController(text: user.profilePhotoUrl ?? '');
    var province = user.province;
    var district = user.district;
    var gender = user.gender ?? SriLankaDefaults.genders.last;
    var preferredLanguage = user.preferredLanguage;
    DateTime? dateOfBirth = user.dateOfBirth;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final districts =
              SriLankaDefaults.districtsByProvince[province] ?? const <String>[];
          if (!districts.contains(district) && districts.isNotEmpty) {
            district = districts.first;
          }

          Future<void> pickDob() async {
            final picked = await showDatePicker(
              context: context,
              initialDate: dateOfBirth ?? DateTime(1990, 1, 1),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (picked != null) setSheetState(() => dateOfBirth = picked);
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    'Edit Profile',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 5),
                  const LText(
                    'Your role, account status and authentication email are managed securely and cannot be changed here.',
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: fullName,
                    decoration: InputDecoration(labelText: context.tr('Full Name')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nic,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(labelText: context.tr('NIC Number')),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: pickDob,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: context.tr('Date of Birth'),
                        prefixIcon: Icon(Icons.cake_outlined),
                      ),
                      child: LText(
                        dateOfBirth == null ? 'Not set' : formatDate(dateOfBirth!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: gender,
                    decoration: InputDecoration(labelText: context.tr('Gender')),
                    items: SriLankaDefaults.genders
                        .map((e) => DropdownMenuItem(value: e, child: LText(e)))
                        .toList(),
                    onChanged: (value) => setSheetState(() => gender = value ?? gender),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: phone,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: context.tr('Mobile Number'),
                            prefixText: '+94 ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: altPhone,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: context.tr('Alternative Phone'),
                            prefixText: '+94 ',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: address1,
                    decoration: InputDecoration(labelText: context.tr('Address Line 1')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: address2,
                    decoration: InputDecoration(labelText: context.tr('Address Line 2')),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: city,
                          decoration: InputDecoration(labelText: context.tr('City / Town')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: postal,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: context.tr('Postal Code')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: province,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.tr('Province')),
                    items: SriLankaDefaults.provinces
                        .map((item) => DropdownMenuItem(value: item, child: LText(item)))
                        .toList(),
                    onChanged: (value) => setSheetState(() {
                      province = value ?? province;
                      district = (SriLankaDefaults.districtsByProvince[province] ??
                                  const <String>[])
                              .firstOrNull ??
                          district;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: district,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.tr('District')),
                    items: districts
                        .map((item) => DropdownMenuItem(value: item, child: LText(item)))
                        .toList(),
                    onChanged: (value) =>
                        setSheetState(() => district = value ?? district),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: preferredLanguage,
                    decoration: InputDecoration(labelText: context.tr('Preferred Language')),
                    items: SriLankaDefaults.preferredLanguages
                        .map((item) => DropdownMenuItem(value: item, child: LText(item)))
                        .toList(),
                    onChanged: (value) => setSheetState(
                      () => preferredLanguage = value ?? preferredLanguage,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emergencyName,
                    decoration: InputDecoration(labelText: context.tr('Emergency Contact Name')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emergencyPhone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: context.tr('Emergency Contact Number'),
                      prefixText: '+94 ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: photoUrl,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: context.tr('Profile Photo URL (optional)'),
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: controller.actionLoading
                          ? null
                          : () async {
                              if (fullName.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: LText('Full name is required.')),
                                );
                                return;
                              }
                              final updated = user.copyWith(
                                fullName: fullName.text.trim(),
                                phone: phone.text.trim(),
                                nicNumber: nic.text.trim(),
                                dateOfBirth: dateOfBirth,
                                gender: gender,
                                alternativePhone: altPhone.text.trim(),
                                addressLine1: address1.text.trim(),
                                addressLine2: address2.text.trim(),
                                city: city.text.trim(),
                                province: province,
                                district: district,
                                postalCode: postal.text.trim(),
                                preferredLanguage: preferredLanguage,
                                emergencyContactName: emergencyName.text.trim(),
                                emergencyContactNumber: emergencyPhone.text.trim(),
                                profilePhotoUrl: photoUrl.text.trim(),
                              );
                              final ok =
                                  await controller.updateOwnProfile(profile: updated);
                              if (ok && sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                              if (!ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: LText(
                                      controller.actionError ??
                                          'Unable to update profile.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.save_rounded),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 13),
                        child: LText('Save Profile'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.user, required this.radius});
  final AppUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final url = user.profilePhotoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      backgroundImage: url == null || url.isEmpty ? null : NetworkImage(url),
      child: url == null || url.isEmpty
          ? LText(
              user.fullName.isEmpty ? '?' : user.fullName[0].toUpperCase(),
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            )
          : null,
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: scheme.primary),
              const SizedBox(width: 9),
              LText(
                title,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 130,
              child: LText(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(child: LText(value == null || value!.isEmpty ? 'Not set' : value!)),
          ],
        ),
      );
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
