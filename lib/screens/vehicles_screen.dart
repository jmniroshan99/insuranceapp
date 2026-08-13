import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../data/sri_lanka_defaults.dart';
import '../models/app_user.dart';
import '../models/vehicle.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../utils/formatters.dart';
import '../widgets/policy_card.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _type;
  String? _province;
  String? _district;
  String? _ownerId;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final canView = c.can(
      c.isOwner ? AppPermission.viewOwnVehicles : AppPermission.viewAllVehicles,
    );
    if (!canView) {
      return const Center(
        child: LText('You do not have permission to perform this action.'),
      );
    }

    final vehicles = c.vehicles.where((v) {
      if (_type != null && v.vehicleType != _type) return false;
      if (_province != null && v.province != _province) return false;
      if (_district != null && v.district != _district) return false;
      if (_ownerId != null && v.ownerId != _ownerId) return false;
      if (_query.isEmpty) return true;
      final text = '${v.registrationNumber} ${v.ownerName} ${v.make} ${v.model} '
              '${v.district} ${v.province} ${v.fuelType ?? ''} ${v.color ?? ''}'
          .toLowerCase();
      return text.contains(_query);
    }).toList();

    return RefreshIndicator(
      onRefresh: c.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 280), () {
                      if (mounted) {
                        setState(() => _query = value.trim().toLowerCase());
                      }
                    });
                  },
                  decoration: InputDecoration(
                    labelText: context.tr('Search registration, owner or model'),
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              if (c.isAdmin) ...[
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: c.canAddVehicle ? () => _showVehicleForm(context) : null,
                  icon: const Icon(Icons.add_rounded),
                  label: const LText('Register'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (!c.isOwner) _filters(context),
          const SizedBox(height: 14),
          LText(
            c.isOwner
                ? 'My Vehicles'
                : '${vehicles.length} visible vehicle${vehicles.length == 1 ? '' : 's'}',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          if (vehicles.isEmpty)
            _EmptyVehicles(isOwner: c.isOwner)
          else
            for (final vehicle in vehicles) ...[
              _VehicleTile(
                controller: c,
                vehicle: vehicle,
                onEdit: c.isAdmin ? () => _showVehicleForm(context, existing: vehicle) : null,
              ),
              const SizedBox(height: 12),
            ],
          if (c.hasMoreVehicles)
            Center(
              child: OutlinedButton.icon(
                onPressed: c.actionLoading ? null : c.loadMoreVehicles,
                icon: const Icon(Icons.expand_more_rounded),
                label: const LText('Load more vehicles'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final c = widget.controller;
    final districts = _province == null
        ? (SriLankaDefaults.districtsByProvince.values
              .expand((e) => e)
              .toSet()
              .toList()
          ..sort())
        : List<String>.from(
            SriLankaDefaults.districtsByProvince[_province] ?? const <String>[],
          );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterDropdown<String>(
            label: 'Type',
            value: _type,
            values: SriLankaDefaults.vehicleTypes,
            onChanged: (v) => setState(() => _type = v),
          ),
          const SizedBox(width: 8),
          _FilterDropdown<String>(
            label: 'Province',
            value: _province,
            values: SriLankaDefaults.provinces,
            onChanged: (v) => setState(() {
              _province = v;
              if (v != null &&
                  !(SriLankaDefaults.districtsByProvince[v] ?? const <String>[])
                      .contains(_district)) {
                _district = null;
              }
            }),
          ),
          const SizedBox(width: 8),
          _FilterDropdown<String>(
            label: 'District',
            value: _district,
            values: districts,
            onChanged: (v) => setState(() => _district = v),
          ),
          const SizedBox(width: 8),
          _FilterDropdown<String>(
            label: 'Owner',
            value: _ownerId,
            values: c.customerOwners.map((u) => u.id).toList(),
            labelFor: (id) => c.customerOwners
                .firstWhere((u) => u.id == id)
                .fullName,
            onChanged: (v) => setState(() => _ownerId = v),
          ),
          TextButton(
            onPressed: () => setState(() {
              _type = null;
              _province = null;
              _district = null;
              _ownerId = null;
            }),
            child: const LText('Clear'),
          ),
        ],
      ),
    );
  }

  void _showVehicleForm(BuildContext context, {Vehicle? existing}) {
    final c = widget.controller;
    if (!c.isAdmin || !c.can(AppPermission.addCustomerVehicle)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('You do not have permission to add vehicles.')),
      );
      return;
    }

    final registration = TextEditingController(text: existing?.registrationNumber ?? '');
    final make = TextEditingController(text: existing?.make ?? '');
    final model = TextEditingController(text: existing?.model ?? '');
    final year = TextEditingController(
      text: (existing?.year ?? DateTime.now().year).toString(),
    );
    final chassis = TextEditingController(text: existing?.chassisNumber ?? '');
    final engine = TextEditingController(text: existing?.engineNumber ?? '');
    final color = TextEditingController(text: existing?.color ?? '');

    AppUser? owner = existing == null
        ? c.customerOwners.firstOrNull
        : c.customerOwners.where((u) => u.id == existing.ownerId).firstOrNull;
    var vehicleType = existing?.vehicleType ?? SriLankaDefaults.vehicleTypes.first;
    var fuelType = existing?.fuelType ?? SriLankaDefaults.fuelTypes.first;
    var province = existing?.province ?? owner?.province ?? SriLankaDefaults.defaultProvince;
    var district = existing?.district ?? owner?.district ?? SriLankaDefaults.defaultDistrict;
    var registrationDate = existing?.registrationDate ?? DateTime.now();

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

          Future<void> pickRegistrationDate() async {
            final picked = await showDatePicker(
              context: context,
              initialDate: registrationDate,
              firstDate: DateTime(1950),
              lastDate: DateTime.now(),
            );
            if (picked != null) setSheetState(() => registrationDate = picked);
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
                    existing == null ? 'Register Vehicle' : 'Edit Vehicle',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 5),
                  const LText('Vehicles can only be registered and assigned by an Administrator.'),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: owner?.id,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.tr('Vehicle Owner')),
                    items: c.customerOwners
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.id,
                            child: LText(
                              '${u.fullName}${u.email.isEmpty ? '' : ' • ${u.email}'}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      final selected = c.customerOwners
                          .where((u) => u.id == id)
                          .firstOrNull;
                      if (selected == null) return;
                      setSheetState(() {
                        owner = selected;
                        province = selected.province;
                        district = selected.district;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: registration,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: context.tr('Registration Number'),
                      hintText: context.tr('e.g. CAB-4587'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: vehicleType,
                          decoration: InputDecoration(labelText: context.tr('Vehicle Type')),
                          items: SriLankaDefaults.vehicleTypes
                              .map((e) => DropdownMenuItem(value: e, child: LText(e)))
                              .toList(),
                          onChanged: (v) => setSheetState(
                            () => vehicleType = v ?? vehicleType,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: fuelType,
                          decoration: InputDecoration(labelText: context.tr('Fuel Type')),
                          items: SriLankaDefaults.fuelTypes
                              .map((e) => DropdownMenuItem(value: e, child: LText(e)))
                              .toList(),
                          onChanged: (v) => setSheetState(
                            () => fuelType = v ?? fuelType,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: make,
                          decoration: InputDecoration(labelText: context.tr('Make')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: model,
                          decoration: InputDecoration(labelText: context.tr('Model')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: year,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: context.tr('Manufacture Year')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: color,
                          decoration: InputDecoration(labelText: context.tr('Vehicle Colour')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: province,
                    decoration: InputDecoration(labelText: context.tr('Province')),
                    items: SriLankaDefaults.provinces
                        .map((e) => DropdownMenuItem(value: e, child: LText(e)))
                        .toList(),
                    onChanged: (v) => setSheetState(() {
                      province = v ?? province;
                      district = (SriLankaDefaults.districtsByProvince[province] ??
                                  const <String>[])
                              .firstOrNull ??
                          district;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: district,
                    decoration: InputDecoration(labelText: context.tr('District')),
                    items: districts
                        .map((e) => DropdownMenuItem(value: e, child: LText(e)))
                        .toList(),
                    onChanged: (v) => setSheetState(() => district = v ?? district),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: chassis,
                    decoration: InputDecoration(labelText: context.tr('Chassis Number')),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: engine,
                    decoration: InputDecoration(labelText: context.tr('Engine Number')),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: pickRegistrationDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: context.tr('Registration Date'),
                        prefixIcon: Icon(Icons.event_outlined),
                      ),
                      child: LText(formatDate(registrationDate)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: c.actionLoading
                          ? null
                          : () async {
                              if (owner == null ||
                                  registration.text.trim().isEmpty ||
                                  make.text.trim().isEmpty ||
                                  model.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: LText(
                                      'Owner, registration, make and model are required.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final draft = Vehicle(
                                id: existing?.id ?? '',
                                ownerId: owner!.id,
                                ownerName: owner!.fullName,
                                registrationNumber:
                                    registration.text.trim().toUpperCase(),
                                make: make.text.trim(),
                                model: model.text.trim(),
                                year: int.tryParse(year.text) ?? DateTime.now().year,
                                vehicleType: vehicleType,
                                province: province,
                                district: district,
                                chassisNumber: chassis.text.trim().isEmpty
                                    ? null
                                    : chassis.text.trim(),
                                engineNumber: engine.text.trim().isEmpty
                                    ? null
                                    : engine.text.trim(),
                                fuelType: fuelType,
                                color: color.text.trim().isEmpty
                                    ? null
                                    : color.text.trim(),
                                registrationDate: registrationDate,
                                isActive: existing?.isActive ?? true,
                                createdAt: existing?.createdAt,
                              );
                              final ok = existing == null
                                  ? await c.addVehicle(draft)
                                  : await c.updateVehicle(draft);
                              if (ok && sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                              if (!ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: LText(
                                      c.actionError ?? 'Unable to save vehicle.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.save_rounded),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: LText(existing == null ? 'Register Vehicle' : 'Save Changes'),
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

class _EmptyVehicles extends StatelessWidget {
  const _EmptyVehicles({required this.isOwner});
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(Icons.directions_car_outlined, size: 42, color: scheme.primary),
          const SizedBox(height: 12),
          LText(
            isOwner ? 'No vehicles registered yet' : 'No matching vehicles found',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 7),
          LText(
            isOwner
                ? 'No vehicles have been registered to your account yet.\nPlease contact the Administrator to register your vehicle.'
                : 'Try changing the search or filters.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _VehicleTile extends StatelessWidget {
  const _VehicleTile({
    required this.controller,
    required this.vehicle,
    required this.onEdit,
  });
  final InsuranceController controller;
  final Vehicle vehicle;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final policy = controller.currentPolicyForVehicle(vehicle.id);
    final card = policy == null
        ? Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.directions_car_rounded),
              title: LText(
                vehicle.registrationNumber,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: LText(
                '${vehicle.displayName} • ${vehicle.district}'
                '${vehicle.fuelType == null ? '' : ' • ${vehicle.fuelType}'}',
              ),
            ),
          )
        : PolicyCard(
            policy: policy,
            vehicle: vehicle,
            compact: controller.compactMode,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!controller.isOwner)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 7),
            child: LText(
              '${vehicle.ownerName} • ${vehicle.district}, ${vehicle.province}',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        Opacity(opacity: vehicle.isActive ? 1 : 0.55, child: card),
        if (controller.isAdmin)
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 4,
              children: [
                if (onEdit != null && controller.can(AppPermission.editAllVehicles))
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const LText('Edit'),
                  ),
                if (controller.can(AppPermission.deactivateVehicles))
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await controller.setVehicleActive(
                        vehicle.id,
                        !vehicle.isActive,
                      );
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: LText(
                              controller.actionError ?? 'Unable to update vehicle.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      vehicle.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
                    label: LText(vehicle.isActive ? 'Deactivate' : 'Activate'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
    this.labelFor,
  });
  final String label;
  final T? value;
  final List<T> values;
  final ValueChanged<T?> onChanged;
  final String Function(T value)? labelFor;

  @override
  Widget build(BuildContext context) => DropdownButton<T?>(
        value: value,
        hint: LText(label),
        items: [
          DropdownMenuItem<T?>(value: null, child: LText('All $label')),
          for (final item in values)
            DropdownMenuItem<T?>(
              value: item,
              child: LText(labelFor?.call(item) ?? '$item'),
            ),
        ],
        onChanged: onChanged,
      );
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
