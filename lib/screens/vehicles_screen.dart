import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';

import '../data/sri_lanka_defaults.dart';
import '../models/app_user.dart';
import '../models/vehicle.dart';
import '../models/vehicle_compliance.dart';
import '../screens/compliance_screen.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../utils/formatters.dart';
import '../widgets/policy_card.dart';
import '../widgets/vehicle_owner_picker.dart';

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
  String? _assignmentStatus;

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
      if (_assignmentStatus == 'Assigned' && v.ownerId.trim().isEmpty) return false;
      if (_assignmentStatus == 'Unassigned' && v.ownerId.trim().isNotEmpty) return false;
      if (_query.isEmpty) return true;
      final owner = c.ownerForOrNull(v.ownerId);
      final text = '${v.registrationNumber} ${v.ownerName} ${v.make} ${v.model} '
              '${v.district} ${v.province} ${v.fuelType ?? ''} ${v.color ?? ''} '
              '${owner?.nicNumber ?? ''} ${owner?.phone ?? ''} ${owner?.email ?? ''}'
          .toLowerCase();
      return text.contains(_query);
    }).toList();

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isNarrow = screenWidth < 620;
    final horizontalPadding = screenWidth < 380 ? 10.0 : (isNarrow ? 12.0 : 20.0);

    return RefreshIndicator(
      onRefresh: c.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 110),
        children: [
          if (isNarrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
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
                    labelText: context.tr('Search registration, owner, NIC or model'),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
                if (c.isAdmin) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: c.canAddVehicle ? () => _showVehicleForm(context) : null,
                    icon: const Icon(Icons.add_rounded),
                    label: const LText('Register'),
                  ),
                ],
              ],
            )
          else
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
                      labelText: context.tr('Search registration, owner, NIC or model'),
                      prefixIcon: const Icon(Icons.search_rounded),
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
                onView: c.isAdmin ? () => _showVehicleDetails(context, vehicle) : null,
                onEdit: c.isAdmin ? () => _showVehicleForm(context, existing: vehicle) : null,
                onOwner: c.isAdmin ? () => _changeVehicleOwner(context, vehicle) : null,
                onCompliance: () => showVehicleComplianceDetails(
                  context,
                  controller: c,
                  vehicle: vehicle,
                ),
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
            label: 'Owner Status',
            value: _assignmentStatus,
            values: const <String>['Assigned', 'Unassigned'],
            onChanged: (v) => setState(() => _assignmentStatus = v),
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
              _assignmentStatus = null;
            }),
            child: const LText('Clear'),
          ),
        ],
      ),
    );
  }

  void _showVehicleDetails(BuildContext context, Vehicle vehicle) {
    final c = widget.controller;
    final owner = c.ownerForOrNull(vehicle.ownerId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LText(
                vehicle.registrationNumber,
                style: Theme.of(sheetContext)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              LText('${vehicle.displayName} • ${vehicle.vehicleType} • ${vehicle.year}'),
              const SizedBox(height: 18),
              _DetailLine(label: 'Engine Number', value: vehicle.engineNumber ?? 'Not recorded'),
              _DetailLine(label: 'Chassis Number', value: vehicle.chassisNumber ?? 'Not recorded'),
              _DetailLine(label: 'Province', value: vehicle.province),
              _DetailLine(label: 'District', value: vehicle.district),
              if (vehicle.ownerAssignedAt != null)
                _DetailLine(
                  label: 'Assigned Owner Date',
                  value: formatDate(vehicle.ownerAssignedAt!),
                ),
              const SizedBox(height: 18),
              const LText(
                'Assigned Owner',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              _DetailLine(label: 'Full Name', value: owner?.fullName ?? vehicle.ownerName),
              _DetailLine(label: 'NIC', value: owner?.nicNumber ?? 'Not recorded'),
              _DetailLine(label: 'Mobile Number', value: owner?.phone.isNotEmpty == true ? owner!.phone : 'Not recorded'),
              _DetailLine(label: 'Email', value: owner?.email.isNotEmpty == true ? owner!.email : 'Not recorded'),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (c.can(AppPermission.editAllVehicles))
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _showVehicleForm(context, existing: vehicle);
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const LText('Edit Vehicle'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _changeVehicleOwner(context, vehicle);
                    },
                    icon: const Icon(Icons.manage_accounts_outlined),
                    label: const LText('Change Owner'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeVehicleOwner(BuildContext context, Vehicle vehicle) async {
    final c = widget.controller;
    if (!c.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('Administrator access required to assign vehicle owners.')),
      );
      return;
    }

    final currentOwner = c.ownerForOrNull(vehicle.ownerId);
    final selected = await showVehicleOwnerPicker(
      context,
      c,
      currentOwner: currentOwner,
    );
    if (selected == null || selected.id == vehicle.ownerId || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const LText('Change Vehicle Owner'),
        content: LText(
          'Change ownership from ${currentOwner?.fullName ?? vehicle.ownerName} to ${selected.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const LText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const LText('Change Owner'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await c.assignVehicleOwner(vehicle, selected);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(
          ok
              ? 'Vehicle ownership updated successfully.'
              : (c.actionError ?? 'Unable to change vehicle owner.'),
        ),
      ),
    );
  }

  void _showVehicleForm(BuildContext context, {Vehicle? existing}) {
    final c = widget.controller;
    final allowed = c.isAdmin &&
        (existing == null
            ? c.can(AppPermission.addCustomerVehicle)
            : c.can(AppPermission.editAllVehicles));
    if (!allowed) {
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
        ? null
        : c.customerOwners.where((u) => u.id == existing.ownerId).firstOrNull;
    var currentOwnerId = existing?.ownerId;
    var currentOwnerName = existing?.ownerName;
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
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const LText(
                          'Vehicle Owner',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        if (owner != null) ...[
                          LText(owner!.fullName),
                          if ((owner!.nicNumber ?? '').isNotEmpty)
                            LText('NIC: ${owner!.nicNumber}'),
                          if (owner!.phone.isNotEmpty) LText(owner!.phone),
                          if (owner!.email.isNotEmpty) LText(owner!.email),
                        ] else if (existing != null)
                          LText(existing.ownerName)
                        else
                          const LText('No Vehicle Owner selected.'),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: c.actionLoading
                                ? null
                                : () async {
                                    final selected = await showVehicleOwnerPicker(
                                      context,
                                      c,
                                      currentOwner: owner,
                                    );
                                    if (selected == null || !context.mounted) return;

                                    if (existing != null && selected.id != currentOwnerId) {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (dialogContext) => AlertDialog(
                                          title: const LText('Change Vehicle Owner'),
                                          content: LText(
                                            'Change ownership from ${owner?.fullName ?? currentOwnerName ?? existing.ownerName} to ${selected.fullName}?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(dialogContext, false),
                                              child: const LText('Cancel'),
                                            ),
                                            FilledButton(
                                              onPressed: () => Navigator.pop(dialogContext, true),
                                              child: const LText('Change Owner'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed != true) return;
                                      final ok = await c.assignVehicleOwner(existing, selected);
                                      if (!context.mounted) return;
                                      if (!ok) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: LText(
                                              c.actionError ?? 'Unable to change vehicle owner.',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: LText(
                                            'Vehicle ownership updated successfully.',
                                          ),
                                        ),
                                      );
                                      currentOwnerId = selected.id;
                                      currentOwnerName = selected.fullName;
                                    }

                                    setSheetState(() {
                                      owner = selected;
                                      province = selected.province;
                                      district = selected.district;
                                    });
                                  },
                            icon: const Icon(Icons.person_search_rounded),
                            label: LText(
                              existing == null && owner == null
                                  ? 'Select Vehicle Owner'
                                  : 'Change Owner',
                            ),
                          ),
                        ),
                      ],
                    ),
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
                              if ((owner == null && existing == null) ||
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

                              if (existing == null && owner != null) {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const LText('Assign Vehicle to Owner'),
                                    content: LText(
                                      'Assign ${registration.text.trim().toUpperCase()} to ${owner!.fullName}?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(dialogContext, false),
                                        child: const LText('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(dialogContext, true),
                                        child: const LText('Assign Vehicle'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true) return;
                              }

                              final draft = Vehicle(
                                id: existing?.id ?? '',
                                ownerId: owner?.id ?? existing!.ownerId,
                                ownerName: owner?.fullName ?? existing!.ownerName,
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
                ? 'No vehicles have been assigned to your account. Please contact the Administrator.'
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
    required this.onView,
    required this.onEdit,
    required this.onOwner,
    required this.onCompliance,
  });
  final InsuranceController controller;
  final Vehicle vehicle;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onOwner;
  final VoidCallback onCompliance;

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
        if (vehicle.ownerAssignedAt != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: LText(
              'Assigned on: ${formatDate(vehicle.ownerAssignedAt!)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        const SizedBox(height: 8),
        _VehicleComplianceStrip(
          controller: controller,
          vehicle: vehicle,
          onOpenDetails: onCompliance,
        ),
        if (controller.isAdmin)
          LayoutBuilder(
            builder: (context, actionConstraints) => Align(
              alignment: actionConstraints.maxWidth < 560
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: Wrap(
                alignment: actionConstraints.maxWidth < 560
                    ? WrapAlignment.start
                    : WrapAlignment.end,
                spacing: 4,
                runSpacing: 2,
                children: [
                if (onView != null)
                  TextButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const LText('View'),
                  ),
                if (onEdit != null && controller.can(AppPermission.editAllVehicles))
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const LText('Edit'),
                  ),
                if (onOwner != null)
                  TextButton.icon(
                    onPressed: onOwner,
                    icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                    label: const LText('Owner'),
                  ),
                TextButton.icon(
                  onPressed: onCompliance,
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const LText('Compliance'),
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
          ),
      ],
    );
  }
}

class _VehicleComplianceStrip extends StatelessWidget {
  const _VehicleComplianceStrip({
    required this.controller,
    required this.vehicle,
    required this.onOpenDetails,
  });

  static final Uri _officialRevenueLicenceUri =
      Uri.parse('https://www.gov.lk/services/erl/es/erl/view/index.action');

  final InsuranceController controller;
  final Vehicle vehicle;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final summary = controller.complianceForVehicle(vehicle.id);
    final revenue = controller.currentRevenueLicenceForVehicle(vehicle.id);
    final scheme = Theme.of(context).colorScheme;
    final overallColor = _overallComplianceColor(context, summary.overallStatus);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, headerConstraints) {
              final compactHeader = headerConstraints.maxWidth < 500;
              final title = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fact_check_outlined, size: 18, color: scheme.primary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: LText(
                      'Vehicle Compliance',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                ],
              );
              final statusBadge = Container(
                constraints: const BoxConstraints(maxWidth: 220),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: overallColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: LText(
                  summary.overallStatus.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: overallColor,
                  ),
                ),
              );

              if (compactHeader) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 7),
                    statusBadge,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 8),
                  statusBadge,
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final medium = constraints.maxWidth >= 560;
              final items = <Widget>[
                _VehicleDueItem(
                  label: 'Insurance',
                  icon: Icons.shield_outlined,
                  compliance: summary.insurance,
                ),
                _VehicleDueItem(
                  label: 'Revenue Licence',
                  icon: Icons.badge_outlined,
                  compliance: summary.revenueLicence,
                  detail: revenue?.licenceNumber.isNotEmpty == true
                      ? revenue!.licenceNumber
                      : (summary.revenueLicence.estimated
                          ? 'Estimated Due Date'
                          : null),
                ),
                _VehicleDueItem(
                  label: 'Emission Test',
                  icon: Icons.eco_outlined,
                  compliance: summary.emission,
                ),
              ];
              if (wide) {
                return Row(
                  // Do not use CrossAxisAlignment.stretch here. This Row sits
                  // inside a vertically unbounded vehicle-list item, so stretch
                  // asks RenderFlex for an infinite height on Flutter Web.
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      Expanded(child: items[i]),
                      if (i != items.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                );
              }

              if (medium) {
                final itemWidth = (constraints.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in items)
                      SizedBox(width: itemWidth, child: item),
                  ],
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    items[i],
                    if (i != items.length - 1) const SizedBox(height: 7),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, actionConstraints) {
              final mobileActions = actionConstraints.maxWidth < 560;
              final actions = <Widget>[
                if (controller.canManageCompliance && revenue == null)
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await showRevenueLicenceEditor(
                        context,
                        controller: controller,
                        vehicle: vehicle,
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const LText('Add Revenue Licence'),
                  ),
                if (controller.canManageCompliance && revenue != null) ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      await showRevenueLicenceEditor(
                        context,
                        controller: controller,
                        vehicle: vehicle,
                        current: revenue,
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const LText('Edit Revenue Licence'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await showRevenueLicenceEditor(
                        context,
                        controller: controller,
                        vehicle: vehicle,
                        current: revenue,
                        createRenewal: true,
                      );
                    },
                    icon: const Icon(Icons.autorenew_rounded, size: 17),
                    label: const LText('Renew Revenue Licence'),
                  ),
                ],
                TextButton.icon(
                  onPressed: () => _openOfficialService(context),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const LText('Official Revenue Licence Service'),
                ),
                TextButton.icon(
                  onPressed: onOpenDetails,
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: const LText('View Compliance'),
                ),
              ];

              if (mobileActions) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      SizedBox(width: double.infinity, child: actions[i]),
                      if (i != actions.length - 1) const SizedBox(height: 4),
                    ],
                  ],
                );
              }

              return Wrap(
                alignment: WrapAlignment.end,
                spacing: 6,
                runSpacing: 6,
                children: actions,
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openOfficialService(BuildContext context) async {
    final launched = await launchUrl(
      _officialRevenueLicenceUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: LText(
            'The official Revenue Licence service is currently unavailable. Please try again later or contact the relevant authority.',
          ),
        ),
      );
    }
  }
}

class _VehicleDueItem extends StatelessWidget {
  const _VehicleDueItem({
    required this.label,
    required this.icon,
    required this.compliance,
    this.detail,
  });

  final String label;
  final IconData icon;
  final DocumentCompliance compliance;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final tint = _vehicleComplianceColor(context, compliance.status);
    final days = compliance.daysRemaining;
    final dateLabel = compliance.expiryDate == null
        ? 'Not available'
        : formatDate(compliance.expiryDate!);
    final dueLabel = days == null
        ? 'Status Unknown'
        : days < 0
            ? '${days.abs()} day(s) overdue'
            : days == 0
                ? 'Expires today'
                : '$days day(s) remaining';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: tint),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  label,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                LText(
                  compliance.status.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: tint,
                  ),
                ),
                const SizedBox(height: 2),
                LText(
                  compliance.estimated
                      ? 'Estimated Due Date: $dateLabel'
                      : 'Expires: $dateLabel',
                  style: const TextStyle(fontSize: 11),
                ),
                LText(
                  dueLabel,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
                if (detail != null && detail!.trim().isNotEmpty)
                  LText(
                    detail!,
                    style: const TextStyle(fontSize: 10),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _vehicleComplianceColor(BuildContext context, ComplianceStatus status) {
  final scheme = Theme.of(context).colorScheme;
  return switch (status) {
    ComplianceStatus.valid => const Color(0xFF239B72),
    ComplianceStatus.dueSoon => const Color(0xFFC58A00),
    ComplianceStatus.urgent => const Color(0xFFE06D24),
    ComplianceStatus.expiresTomorrow ||
    ComplianceStatus.expiresToday ||
    ComplianceStatus.expired =>
      scheme.error,
    ComplianceStatus.unknown || ComplianceStatus.notRequired => scheme.outline,
  };
}

Color _overallComplianceColor(
  BuildContext context,
  OverallComplianceStatus status,
) {
  final scheme = Theme.of(context).colorScheme;
  return switch (status) {
    OverallComplianceStatus.allDocumentsValid => const Color(0xFF239B72),
    OverallComplianceStatus.attentionRequired => const Color(0xFFC58A00),
    OverallComplianceStatus.urgentActionRequired => const Color(0xFFE06D24),
    OverallComplianceStatus.documentExpired => scheme.error,
    OverallComplianceStatus.unknown => scheme.outline,
  };
}


class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 132,
              child: LText(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: LText(value)),
          ],
        ),
      );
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
