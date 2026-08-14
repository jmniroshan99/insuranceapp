import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../models/vehicle.dart';
import '../models/vehicle_compliance.dart';
import '../services/compliance_calculator.dart';
import '../state/insurance_controller.dart';
import '../utils/formatters.dart';

Future<void> showVehicleComplianceDetails(
  BuildContext context, {
  required InsuranceController controller,
  required Vehicle vehicle,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.92,
      child: _ComplianceDetails(
        controller: controller,
        vehicle: vehicle,
      ),
    ),
  );
}

Future<bool> showRevenueLicenceEditor(
  BuildContext context, {
  required InsuranceController controller,
  required Vehicle vehicle,
  RevenueLicence? current,
  bool createRenewal = false,
}) async {
  final number = TextEditingController(text: createRenewal ? '' : (current?.licenceNumber ?? ''));
  final fee = TextEditingController(
    text: current?.annualFee == null ? '' : current!.annualFee!.toStringAsFixed(2),
  );
  final notes = TextEditingController(text: createRenewal ? '' : (current?.notes ?? ''));
  var issue = createRenewal ? DateTime.now() : (current?.issueDate ?? DateTime.now());
  var expiry = createRenewal
      ? DateTime.now().add(const Duration(days: 365))
      : (current?.expiryDate ?? DateTime.now().add(const Duration(days: 365)));
  var source = createRenewal ? ComplianceSource.actual : (current?.source ?? ComplianceSource.actual);
  final allowedSources = <ComplianceSource>[
    ComplianceSource.actual,
    ComplianceSource.manual,
    ComplianceSource.estimated,
    if (current?.source == ComplianceSource.verified) ComplianceSource.verified,
  ];

  Future<DateTime?> pickDate(BuildContext pickerContext, DateTime initial) => showDatePicker(
        context: pickerContext,
        initialDate: initial,
        firstDate: DateTime(1990),
        lastDate: DateTime.now().add(const Duration(days: 3650)),
      );

  final save = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: LText(createRenewal
            ? 'Renew Revenue Licence'
            : (current == null ? 'Add Revenue Licence' : 'Edit Revenue Licence')),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.registrationNumber,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      Text(vehicle.displayName),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: number,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    label: LText('Revenue Licence Number'),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ComplianceSource>(
                  initialValue: source,
                  decoration: const InputDecoration(label: LText('Source')),
                  items: allowedSources
                      .map((item) => DropdownMenuItem(
                            value: item,
                            child: LText(item.label),
                          ))
                      .toList(),
                  onChanged: (value) => setDialogState(() => source = value ?? source),
                ),
                if (current?.source == ComplianceSource.verified) ...[
                  const SizedBox(height: 6),
                  const LText(
                    'Government Verified is preserved only for an already verified record. Manual edits cannot create government verification.',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: fee,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    label: LText('Annual Licence Fee (LKR, optional)'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  maxLines: 3,
                  decoration: const InputDecoration(label: LText('Notes')),
                ),
                const SizedBox(height: 10),
                _DateButton(
                  label: 'Issue Date',
                  date: issue,
                  onPressed: () async {
                    final picked = await pickDate(dialogContext, issue);
                    if (picked != null) setDialogState(() => issue = picked);
                  },
                ),
                _DateButton(
                  label: 'Expiry Date',
                  date: expiry,
                  onPressed: () async {
                    final picked = await pickDate(dialogContext, expiry);
                    if (picked != null) setDialogState(() => expiry = picked);
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const LText('Cancel'),
          ),
          FilledButton(
            onPressed: number.text.trim().isEmpty
                ? null
                : () => Navigator.pop(dialogContext, true),
            child: LText(createRenewal ? 'Save Renewal' : 'Save Revenue Licence'),
          ),
        ],
      ),
    ),
  );
  if (save != true) return false;

  final annualFee = double.tryParse(fee.text.trim());
  final ok = await controller.saveRevenueLicence(
    RevenueLicence(
      id: createRenewal ? '' : (current?.id ?? ''),
      vehicleId: vehicle.id,
      licenceNumber: number.text.trim(),
      issueDate: issue,
      expiryDate: expiry,
      source: source,
      verifiedAt: current?.source == ComplianceSource.verified &&
              source == ComplianceSource.verified
          ? current?.verifiedAt
          : null,
      annualFee: annualFee,
      notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
    ),
  );
  if (!context.mounted) return ok;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: LText(ok
          ? (createRenewal
              ? 'Revenue Licence renewal record added.'
              : 'Revenue Licence updated.')
          : (controller.actionError ?? 'Unable to save compliance details.')),
    ),
  );
  return ok;
}

class ComplianceScreen extends StatefulWidget {
  const ComplianceScreen({super.key, required this.controller});

  final InsuranceController controller;

  @override
  State<ComplianceScreen> createState() => _ComplianceScreenState();
}

class _ComplianceScreenState extends State<ComplianceScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final vehicles = c.vehicles.where((vehicle) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      final revenueNumber =
          c.currentRevenueLicenceForVehicle(vehicle.id)?.licenceNumber ?? '';
      final policyNumber = c.currentPolicyForVehicle(vehicle.id)?.policyNumber ?? '';
      final owner = c.ownerForOrNull(vehicle.ownerId);
      return vehicle.registrationNumber.toLowerCase().contains(q) ||
          vehicle.displayName.toLowerCase().contains(q) ||
          vehicle.ownerName.toLowerCase().contains(q) ||
          revenueNumber.toLowerCase().contains(q) ||
          policyNumber.toLowerCase().contains(q) ||
          (owner?.nicNumber ?? '').toLowerCase().contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: c.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              label: LText('Search vehicle compliance'),
              hintText: 'Registration, owner, NIC, policy or licence number',
            ),
          ),
          const SizedBox(height: 12),
          if (c.isAdmin)
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _openComplianceSettings(context),
                icon: const Icon(Icons.tune_rounded),
                label: const LText('Compliance Settings'),
              ),
            ),
          const SizedBox(height: 12),
          if (vehicles.isEmpty)
            const _EmptyCompliance()
          else
            for (final vehicle in vehicles) ...[
              _ComplianceCard(
                controller: c,
                vehicle: vehicle,
                onOpen: () => _openDetails(context, vehicle),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Future<void> _openComplianceSettings(BuildContext context) async {
    final c = widget.controller;
    final upTo6 = TextEditingController(
      text: c.complianceSetting('penalty_up_to_6_months_percent', 10).toStringAsFixed(0),
    );
    final sixTo12 = TextEditingController(
      text: c.complianceSetting('penalty_6_to_12_months_percent', 20).toStringAsFixed(0),
    );
    final over12 = TextEditingController(
      text: c.complianceSetting('penalty_over_12_months_percent', 30).toStringAsFixed(0),
    );
    final workingDays = TextEditingController(
      text: c.complianceSetting('revenue_payment_working_days', 3).toStringAsFixed(0),
    );
    final newVehicleDays = TextEditingController(
      text: c.complianceSetting('new_vehicle_initial_days', 7).toStringAsFixed(0),
    );

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const LText('Compliance Settings'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _NumberField(controller: upTo6, label: 'Penalty up to 6 months (%)'),
              _NumberField(controller: sixTo12, label: 'Penalty 6–12 months (%)'),
              _NumberField(controller: over12, label: 'Penalty over 12 months (%)'),
              _NumberField(controller: workingDays, label: 'Revenue payment working days'),
              _NumberField(controller: newVehicleDays, label: 'New vehicle initial days'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const LText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const LText('Save'),
          ),
        ],
      ),
    );
    if (save != true) return;
    final values = <String, double>{
      'penalty_up_to_6_months_percent': double.tryParse(upTo6.text) ?? 10,
      'penalty_6_to_12_months_percent': double.tryParse(sixTo12.text) ?? 20,
      'penalty_over_12_months_percent': double.tryParse(over12.text) ?? 30,
      'revenue_payment_working_days': double.tryParse(workingDays.text) ?? 3,
      'new_vehicle_initial_days': double.tryParse(newVehicleDays.text) ?? 7,
    };
    final ok = await c.updateComplianceSettings(values);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(ok
            ? 'Compliance settings updated.'
            : (c.actionError ?? 'Unable to save compliance settings.')),
      ),
    );
    if (ok) setState(() {});
  }

  Future<void> _openDetails(BuildContext context, Vehicle vehicle) async {
    await showVehicleComplianceDetails(
      context,
      controller: widget.controller,
      vehicle: vehicle,
    );
    if (mounted) setState(() {});
  }
}

class _ComplianceCard extends StatelessWidget {
  const _ComplianceCard({
    required this.controller,
    required this.vehicle,
    required this.onOpen,
  });

  final InsuranceController controller;
  final Vehicle vehicle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final summary = controller.complianceForVehicle(vehicle.id);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(Icons.fact_check_rounded, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.registrationNumber,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      Text('${vehicle.displayName} • ${vehicle.ownerName}'),
                    ],
                  ),
                ),
                _OverallBadge(summary: summary),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniStatus(
                  label: 'Insurance',
                  compliance: summary.insurance,
                  icon: Icons.shield_outlined,
                ),
                _MiniStatus(
                  label: 'Revenue Licence',
                  compliance: summary.revenueLicence,
                  icon: Icons.badge_outlined,
                ),
                _MiniStatus(
                  label: 'Emission Test',
                  compliance: summary.emission,
                  icon: Icons.eco_outlined,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: onOpen,
                icon: const Icon(Icons.chevron_right_rounded),
                label: const LText('View Compliance'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplianceDetails extends StatefulWidget {
  const _ComplianceDetails({
    required this.controller,
    required this.vehicle,
  });

  final InsuranceController controller;
  final Vehicle vehicle;

  @override
  State<_ComplianceDetails> createState() => _ComplianceDetailsState();
}

class _ComplianceDetailsState extends State<_ComplianceDetails> {
  static final Uri _officialRevenueLicenceUri =
      Uri.parse('https://www.gov.lk/services/erl/es/erl/view/index.action');

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final vehicle = widget.vehicle;
    final summary = c.complianceForVehicle(vehicle.id);
    final revenue = c.currentRevenueLicenceForVehicle(vehicle.id);
    final emission = c.currentEmissionForVehicle(vehicle.id);
    final fitness = c.currentFitnessForVehicle(vehicle.id);
    final scheme = Theme.of(context).colorScheme;
    final revenuePaymentDeadline = summary.revenueLicence.expiryDate == null
        ? null
        : ComplianceCalculator.calculateRevenueLicencePaymentDeadline(
            summary.revenueLicence.expiryDate!,
            publicHolidays: c.sriLankaPublicHolidays,
            workingDays: c
                .complianceSetting('revenue_payment_working_days', 3)
                .round(),
          );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    'Vehicle Compliance Details',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text('${vehicle.registrationNumber} • ${vehicle.displayName}'),
                ],
              ),
            ),
            _OverallBadge(summary: summary),
          ],
        ),
        const SizedBox(height: 18),
        _DocumentSection(
          title: 'Insurance',
          icon: Icons.shield_rounded,
          compliance: summary.insurance,
          issueDate: c.currentPolicyForVehicle(vehicle.id)?.startDate,
          sourceLabel: 'Insurance certificate',
        ),
        _DocumentSection(
          title: 'Revenue Licence',
          icon: Icons.badge_rounded,
          compliance: summary.revenueLicence,
          issueDate: revenue?.issueDate,
          sourceLabel: revenue?.source.label ??
              (summary.revenueLicence.estimated
                  ? 'Calculated estimate'
                  : 'Not available'),
          extra: revenue == null
              ? null
              : [
                  if (revenue.licenceNumber.isNotEmpty)
                    'Licence: ${revenue.licenceNumber}',
                  if (revenue.notes?.trim().isNotEmpty == true)
                    'Notes: ${revenue.notes}',
                  if (revenue.updatedAt != null)
                    'Last updated: ${formatDate(revenue.updatedAt!)}',
                ].join(' • '),
        ),
        if (revenue != null &&
            summary.revenueLicence.status == ComplianceStatus.expired &&
            revenue.annualFee != null)
          _PenaltyEstimate(revenue: revenue, controller: c),
        if (c.revenueLicences.where((item) => item.vehicleId == vehicle.id).length > 1)
          _RevenueLicenceHistory(
            records: c.revenueLicences
                .where((item) => item.vehicleId == vehicle.id)
                .toList()
              ..sort((a, b) => b.expiryDate.compareTo(a.expiryDate)),
          ),
        if (revenuePaymentDeadline != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.event_available_rounded),
                const SizedBox(width: 10),
                Expanded(
                  child: LText(
                    'Revenue Licence working-day payment deadline: ${formatDate(revenuePaymentDeadline)}',
                  ),
                ),
              ],
            ),
          ),
        if (summary.revenueLicence.estimated)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded),
                SizedBox(width: 10),
                Expanded(
                  child: LText(
                    'This Revenue Licence date is a calculated estimate from the registration anniversary. Confirm the actual date using the latest licence or official service.',
                  ),
                ),
              ],
            ),
          ),
        _DocumentSection(
          title: 'Emission Test',
          icon: Icons.eco_rounded,
          compliance: summary.emission,
          issueDate: emission?.issueDate,
          sourceLabel: emission?.provider ?? 'Certificate record',
          extra: emission?.certificateNumber == null
              ? null
              : 'Certificate: ${emission!.certificateNumber}',
        ),
        _DocumentSection(
          title: 'Fitness Certificate',
          icon: Icons.health_and_safety_rounded,
          compliance: summary.fitness,
          issueDate: fitness?.issueDate,
          sourceLabel: fitness?.required == true ? 'Required' : 'Not required',
          extra: fitness?.certificateNumber == null
              ? null
              : 'Certificate: ${fitness!.certificateNumber}',
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: summary.readyForRevenueLicenceRenewal
                ? scheme.primaryContainer.withValues(alpha: 0.55)
                : scheme.errorContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                summary.readyForRevenueLicenceRenewal
                    ? Icons.task_alt_rounded
                    : Icons.warning_amber_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LText(
                  summary.readyForRevenueLicenceRenewal
                      ? 'Ready for Revenue Licence renewal checks'
                      : 'Vehicle documents require attention before Revenue Licence renewal',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _RenewalChecklist(summary: summary),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _openOfficialService,
          icon: const Icon(Icons.open_in_new_rounded),
          label: const LText('Check Official Revenue Licence'),
        ),
        const SizedBox(height: 6),
        const LText(
          'InsureDrive does not claim estimated dates are government-verified. The official service opens externally and its CAPTCHA, OTP and access controls are not bypassed.',
          style: TextStyle(fontSize: 12),
        ),
        if (c.canManageCompliance) ...[
          const SizedBox(height: 18),
          LText(
            'Administrator Compliance Actions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _editRevenueLicence(revenue),
                icon: const Icon(Icons.badge_outlined),
                label: LText(revenue == null
                    ? 'Add Revenue Licence'
                    : 'Update Revenue Licence'),
              ),
              if (revenue != null)
                OutlinedButton.icon(
                  onPressed: () => _editRevenueLicence(revenue, createRenewal: true),
                  icon: const Icon(Icons.autorenew_rounded),
                  label: const LText('Add Renewal Record'),
                ),
              OutlinedButton.icon(
                onPressed: () => _editEmission(emission),
                icon: const Icon(Icons.eco_outlined),
                label: LText(emission == null
                    ? 'Add Emission Certificate'
                    : 'Update Emission Certificate'),
              ),
              OutlinedButton.icon(
                onPressed: () => _editFitness(fitness),
                icon: const Icon(Icons.health_and_safety_outlined),
                label: LText(fitness == null
                    ? 'Add Fitness Certificate'
                    : 'Update Fitness Certificate'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _openOfficialService() async {
    final launched = await launchUrl(
      _officialRevenueLicenceUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LText('Unable to open the official service.')),
      );
    }
  }

  Future<DateTime?> _pickDate(DateTime initial) => showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(1990),
        lastDate: DateTime.now().add(const Duration(days: 3650)),
      );

  Future<void> _editRevenueLicence(
    RevenueLicence? current, {
    bool createRenewal = false,
  }) async {
    final ok = await showRevenueLicenceEditor(
      context,
      controller: widget.controller,
      vehicle: widget.vehicle,
      current: current,
      createRenewal: createRenewal,
    );
    if (ok && mounted) setState(() {});
  }


  Future<void> _editEmission(EmissionCertificate? current) async {
    final number = TextEditingController(text: current?.certificateNumber ?? '');
    final provider = TextEditingController(text: current?.provider ?? '');
    var issue = current?.issueDate ?? DateTime.now();
    var expiry = current?.expiryDate ?? DateTime.now().add(const Duration(days: 365));
    var required = current?.required ?? true;
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const LText('Emission Certificate'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: required,
                  onChanged: (value) => setState(() => required = value),
                  title: const LText('Required'),
                ),
                TextField(
                  controller: number,
                  decoration: const InputDecoration(label: LText('Certificate Number')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: provider,
                  decoration: const InputDecoration(label: LText('Provider')),
                ),
                const SizedBox(height: 12),
                _DateButton(
                  label: 'Issue Date',
                  date: issue,
                  onPressed: () async {
                    final picked = await _pickDate(issue);
                    if (picked != null) setState(() => issue = picked);
                  },
                ),
                _DateButton(
                  label: 'Expiry Date',
                  date: expiry,
                  onPressed: () async {
                    final picked = await _pickDate(expiry);
                    if (picked != null) setState(() => expiry = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const LText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const LText('Save'),
            ),
          ],
        ),
      ),
    );
    if (save != true) return;
    final ok = await widget.controller.saveEmissionCertificate(
      EmissionCertificate(
        id: current?.id ?? '',
        vehicleId: widget.vehicle.id,
        certificateNumber: number.text.trim().isEmpty ? null : number.text.trim(),
        provider: provider.text.trim().isEmpty ? null : provider.text.trim(),
        issueDate: issue,
        expiryDate: expiry,
        required: required,
      ),
    );
    if (!mounted) return;
    _showResult(ok, 'Emission Certificate updated.');
  }

  Future<void> _editFitness(FitnessCertificate? current) async {
    final number = TextEditingController(text: current?.certificateNumber ?? '');
    var required = current?.required ?? false;
    var issue = current?.issueDate ?? DateTime.now();
    var expiry = current?.expiryDate ?? DateTime.now().add(const Duration(days: 365));
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const LText('Fitness Certificate'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: required,
                  onChanged: (value) => setState(() => required = value),
                  title: const LText('Required'),
                ),
                TextField(
                  controller: number,
                  decoration: const InputDecoration(label: LText('Certificate Number')),
                ),
                if (required) ...[
                  const SizedBox(height: 12),
                  _DateButton(
                    label: 'Issue Date',
                    date: issue,
                    onPressed: () async {
                      final picked = await _pickDate(issue);
                      if (picked != null) setState(() => issue = picked);
                    },
                  ),
                  _DateButton(
                    label: 'Expiry Date',
                    date: expiry,
                    onPressed: () async {
                      final picked = await _pickDate(expiry);
                      if (picked != null) setState(() => expiry = picked);
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const LText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const LText('Save'),
            ),
          ],
        ),
      ),
    );
    if (save != true) return;
    final ok = await widget.controller.saveFitnessCertificate(
      FitnessCertificate(
        id: current?.id ?? '',
        vehicleId: widget.vehicle.id,
        certificateNumber: number.text.trim().isEmpty ? null : number.text.trim(),
        issueDate: required ? issue : null,
        expiryDate: required ? expiry : null,
        required: required,
      ),
    );
    if (!mounted) return;
    _showResult(ok, 'Fitness Certificate updated.');
  }

  void _showResult(bool ok, String success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: LText(ok
            ? success
            : (widget.controller.actionError ?? 'Unable to save compliance details.')),
      ),
    );
    if (ok) setState(() {});
  }
}

class _RevenueLicenceHistory extends StatelessWidget {
  const _RevenueLicenceHistory({required this.records});
  final List<RevenueLicence> records;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LText(
            'Revenue Licence History',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          for (final record in records.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded, size: 17),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${record.licenceNumber} • ${formatDate(record.issueDate)} → ${formatDate(record.expiryDate)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RenewalChecklist extends StatelessWidget {
  const _RenewalChecklist({required this.summary});
  final VehicleComplianceSummary summary;

  bool _acceptable(ComplianceStatus status) => switch (status) {
        ComplianceStatus.valid ||
        ComplianceStatus.dueSoon ||
        ComplianceStatus.urgent ||
        ComplianceStatus.expiresTomorrow ||
        ComplianceStatus.expiresToday ||
        ComplianceStatus.notRequired =>
          true,
        _ => false,
      };

  @override
  Widget build(BuildContext context) {
    final rows = <(String, bool)>[
      ('Insurance Valid', _acceptable(summary.insurance.status)),
      ('Emission Test Valid', _acceptable(summary.emission.status)),
      ('Fitness Certificate Valid / N/A', _acceptable(summary.fitness.status)),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LText(
            'Before renewing your Revenue Licence',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(
                    row.$2 ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    size: 18,
                    color: row.$2
                        ? const Color(0xFF239B72)
                        : Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: LText(row.$1)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PenaltyEstimate extends StatelessWidget {
  const _PenaltyEstimate({required this.revenue, required this.controller});
  final RevenueLicence revenue;
  final InsuranceController controller;

  @override
  Widget build(BuildContext context) {
    final now = ComplianceCalculator.colomboBusinessDate();
    final upTo6 = controller
        .complianceSetting('penalty_up_to_6_months_percent', 10)
        .round();
    final sixTo12 = controller
        .complianceSetting('penalty_6_to_12_months_percent', 20)
        .round();
    final over12 = controller
        .complianceSetting('penalty_over_12_months_percent', 30)
        .round();
    final percent = ComplianceCalculator.estimatedPenaltyPercent(
      expiryDate: revenue.expiryDate,
      now: now,
      upToSixMonthsPercent: upTo6,
      sixToTwelveMonthsPercent: sixTo12,
      overTwelveMonthsPercent: over12,
    );
    final amount = ComplianceCalculator.estimatedPenalty(
      expiryDate: revenue.expiryDate,
      now: now,
      annualFee: revenue.annualFee,
      upToSixMonthsPercent: upTo6,
      sixToTwelveMonthsPercent: sixTo12,
      overTwelveMonthsPercent: over12,
    );
    if (percent == null || amount == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LText(
            'Estimated Late Penalty',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text('$percent% • LKR ${amount.toStringAsFixed(2)}'),
          const SizedBox(height: 5),
          const LText(
            'Estimated penalty only. Confirm the final amount with the relevant authority.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _DocumentSection extends StatelessWidget {
  const _DocumentSection({
    required this.title,
    required this.icon,
    required this.compliance,
    required this.sourceLabel,
    this.issueDate,
    this.extra,
  });

  final String title;
  final IconData icon;
  final DocumentCompliance compliance;
  final DateTime? issueDate;
  final String sourceLabel;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tint = _statusColor(context, compliance.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: tint),
              const SizedBox(width: 10),
              Expanded(
                child: LText(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              _StatusPill(compliance: compliance),
            ],
          ),
          const SizedBox(height: 12),
          if (issueDate != null) _InfoRow('Issue Date', formatDate(issueDate!)),
          _InfoRow(
            'Expiry Date',
            compliance.expiryDate == null
                ? 'Not available'
                : formatDate(compliance.expiryDate!),
          ),
          _InfoRow('Days Remaining', _daysLabel(compliance.daysRemaining)),
          _InfoRow('Source', sourceLabel),
          if (extra != null) _InfoRow('Details', extra!),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 110, child: LText(label)),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
}

class _MiniStatus extends StatelessWidget {
  const _MiniStatus({
    required this.label,
    required this.compliance,
    required this.icon,
  });
  final String label;
  final DocumentCompliance compliance;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tint = _statusColor(context, compliance.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tint),
          const SizedBox(width: 6),
          Text(
            '$label: ${compliance.status.label}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.compliance});
  final DocumentCompliance compliance;
  @override
  Widget build(BuildContext context) {
    final tint = _statusColor(context, compliance.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        compliance.status.label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: tint),
      ),
    );
  }
}

class _OverallBadge extends StatelessWidget {
  const _OverallBadge({required this.summary});
  final VehicleComplianceSummary summary;
  @override
  Widget build(BuildContext context) {
    final status = summary.overallStatus;
    final scheme = Theme.of(context).colorScheme;
    final tint = switch (status) {
      OverallComplianceStatus.allDocumentsValid => const Color(0xFF239B72),
      OverallComplianceStatus.attentionRequired => const Color(0xFFC58A00),
      OverallComplianceStatus.urgentActionRequired => const Color(0xFFE06D24),
      OverallComplianceStatus.documentExpired => scheme.error,
      OverallComplianceStatus.unknown => scheme.outline,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: LText(
        status.label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: tint),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(label: LText(label)),
        ),
      );
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onPressed,
  });
  final String label;
  final DateTime date;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: LText(label),
        subtitle: Text(formatDate(date)),
        trailing: const Icon(Icons.calendar_month_rounded),
        onTap: onPressed,
      );
}

class _EmptyCompliance extends StatelessWidget {
  const _EmptyCompliance();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(
              Icons.fact_check_outlined,
              size: 44,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 10),
            const LText('No vehicle compliance records found.'),
          ],
        ),
      );
}

Color _statusColor(BuildContext context, ComplianceStatus status) {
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

String _daysLabel(int? days) {
  if (days == null) return 'Not available';
  if (days < 0) return '${days.abs()} day(s) overdue';
  if (days == 0) return 'Expires today';
  return '$days day(s) remaining';
}
