import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../data/sri_lanka_defaults.dart';
import '../models/insurance_policy.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../widgets/policy_card.dart';

class PoliciesScreen extends StatefulWidget {
  const PoliciesScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  State<PoliciesScreen> createState() => _PoliciesScreenState();
}

class _PoliciesScreenState extends State<PoliciesScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String _filter = 'All';
  String? _provider;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final canView = c.can(c.isOwner ? AppPermission.viewOwnPolicies : AppPermission.viewAllPolicies);
    if (!canView) return const Center(child: LText('You do not have permission to perform this action.'));

    final now = DateTime.now();
    final filtered = c.policies.where((p) {
      final status = p.status(now);
      final statusMatch = switch (_filter) {
        'Active' => status == PolicyStatus.active,
        'Expiring' => status == PolicyStatus.expiringSoon,
        'Expired' => status == PolicyStatus.expired,
        'Renewed' => status == PolicyStatus.renewed,
        'Void' => status == PolicyStatus.voided,
        _ => true,
      };
      if (!statusMatch) return false;
      if (_provider != null && p.provider != _provider) return false;
      if (_query.isEmpty) return true;
      final vehicle = c.vehicleForOrNull(p.vehicleId);
      final text = '${p.policyNumber} ${p.provider} ${p.insuranceType} ${vehicle?.registrationNumber ?? ''} ${vehicle?.ownerName ?? ''}'.toLowerCase();
      return text.contains(_query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 280), () {
                      if (mounted) setState(() => _query = value.trim().toLowerCase());
                    });
                  },
                  decoration: InputDecoration(labelText: context.tr('Search policy, vehicle or owner'), prefixIcon: Icon(Icons.search_rounded)),
                ),
              ),
              const SizedBox(width: 10),
              if (c.can(AppPermission.createPolicies))
                FilledButton.icon(
                  onPressed: c.vehicles.isEmpty ? null : () => _showPolicyForm(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const LText('Issue'),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 54,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            children: [
              for (final item in const ['All', 'Active', 'Expiring', 'Expired', 'Renewed', 'Void']) ...[
                ChoiceChip(label: LText(item), selected: _filter == item, onSelected: (_) => setState(() => _filter = item)),
                const SizedBox(width: 8),
              ],
              DropdownButton<String?>(
                value: _provider,
                hint: const LText('Provider'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: LText('All providers')),
                  for (final item in SriLankaDefaults.generalInsurers) DropdownMenuItem<String?>(value: item, child: LText(item)),
                ],
                onChanged: (value) => setState(() => _provider = value),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: LText('No $_filter policies found.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                  itemCount: filtered.length + (c.hasMorePolicies ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == filtered.length) {
                      return Center(
                        child: OutlinedButton.icon(
                          onPressed: c.actionLoading ? null : c.loadMorePolicies,
                          icon: const Icon(Icons.expand_more_rounded),
                          label: const LText('Load more policies'),
                        ),
                      );
                    }
                    final policy = filtered[index];
                    final vehicle = c.vehicleForOrNull(policy.vehicleId);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!c.isOwner && vehicle != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                              child: LText('${vehicle.ownerName} • ${vehicle.registrationNumber}', style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                            ),
                          PolicyCard(policy: policy, vehicle: vehicle, compact: c.compactMode),
                          Align(alignment: Alignment.centerRight, child: _actions(context, policy)),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context, InsurancePolicy policy) {
    final c = widget.controller;
    return Wrap(
      spacing: 4,
      children: [
        if (c.can(AppPermission.requestRenewal) && policy.state == PolicyState.active)
          TextButton.icon(
            onPressed: () async {
              final ok = await c.requestRenewal(policy);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LText(ok ? 'Renewal request submitted.' : (c.actionError ?? 'Unable to request renewal.'))));
            },
            icon: const Icon(Icons.autorenew_rounded, size: 18),
            label: const LText('Request renewal'),
          ),
        if (c.can(AppPermission.editPolicies) && policy.state == PolicyState.active)
          TextButton.icon(onPressed: () => _showPolicyForm(context, existing: policy), icon: const Icon(Icons.edit_outlined, size: 18), label: const LText('Edit')),
        if (c.can(AppPermission.renewPolicies) && policy.state == PolicyState.active)
          TextButton.icon(onPressed: () => _showRenew(context, policy), icon: const Icon(Icons.autorenew_rounded, size: 18), label: const LText('Renew')),
        if (c.can(AppPermission.voidPolicies) && policy.state != PolicyState.voided)
          TextButton.icon(onPressed: () => _confirmVoid(context, policy), icon: const Icon(Icons.block_rounded, size: 18), label: const LText('Void')),
      ],
    );
  }

  Future<void> _confirmVoid(BuildContext context, InsurancePolicy policy) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LText('Void policy?'),
        content: LText('Void policy ${policy.policyNumber}? This is an administrator-only action.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const LText('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const LText('Void policy')),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await widget.controller.voidPolicy(policy.id);
    if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LText(widget.controller.actionError ?? 'Unable to void policy.')));
  }

  void _showPolicyForm(BuildContext context, {InsurancePolicy? existing}) {
    final c = widget.controller;
    final vehicles = c.vehicles.where((v) => v.isActive).toList();
    if (vehicles.isEmpty) return;
    var vehicleId = existing?.vehicleId ?? vehicles.first.id;
    var provider = existing?.provider ?? SriLankaDefaults.generalInsurers.first;
    var insuranceType = existing?.insuranceType ?? SriLankaDefaults.insuranceTypes.first;
    var startDate = existing?.startDate ?? DateTime.now();
    var expiryDate = existing?.expiryDate ?? DateTime(DateTime.now().year + 1, DateTime.now().month, DateTime.now().day);
    final policyNumber = TextEditingController(text: existing?.policyNumber ?? '');
    final premium = TextEditingController(text: existing == null ? '' : existing.premium.toStringAsFixed(2));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Future<void> pickDate(bool start) async {
            final current = start ? startDate : expiryDate;
            final picked = await showDatePicker(context: context, initialDate: current, firstDate: DateTime(2020), lastDate: DateTime(DateTime.now().year + 8));
            if (picked == null) return;
            setSheetState(() {
              if (start) {
                startDate = picked;
              } else {
                expiryDate = picked;
              }
            });
          }
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(existing == null ? 'Issue motor policy' : 'Edit policy', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  const LText('Sri Lankan Rupee (LKR) is used for all premiums.'),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: vehicleId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.tr('Vehicle')),
                    items: vehicles.map((v) => DropdownMenuItem(value: v.id, child: LText('${v.registrationNumber} • ${v.ownerName}', overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: existing == null ? (v) => setSheetState(() => vehicleId = v ?? vehicleId) : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(initialValue: provider, isExpanded: true, decoration: InputDecoration(labelText: context.tr('Insurance provider')), items: SriLankaDefaults.generalInsurers.map((e) => DropdownMenuItem(value: e, child: LText(e, overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) => setSheetState(() => provider = v ?? provider)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(initialValue: insuranceType, decoration: InputDecoration(labelText: context.tr('Cover type')), items: SriLankaDefaults.insuranceTypes.map((e) => DropdownMenuItem(value: e, child: LText(e))).toList(), onChanged: (v) => setSheetState(() => insuranceType = v ?? insuranceType)),
                  const SizedBox(height: 12),
                  Row(children: [Expanded(child: TextField(controller: policyNumber, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: context.tr('Policy number')))), const SizedBox(width: 10), Expanded(child: TextField(controller: premium, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: context.tr('Premium'), prefixText: 'LKR ')))]),
                  const SizedBox(height: 12),
                  Row(children: [Expanded(child: _DateButton(label: 'Start date', date: startDate, onTap: () => pickDate(true))), const SizedBox(width: 10), Expanded(child: _DateButton(label: 'Expiry date', date: expiryDate, onTap: () => pickDate(false)))]),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: c.actionLoading ? null : () async {
                        if (policyNumber.text.trim().isEmpty || premium.text.trim().isEmpty || expiryDate.isBefore(startDate)) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: LText('Enter a valid policy number, premium and date range.')));
                          return;
                        }
                        final draft = InsurancePolicy(
                          id: existing?.id ?? '',
                          vehicleId: vehicleId,
                          provider: provider,
                          policyNumber: policyNumber.text.trim().toUpperCase(),
                          insuranceType: insuranceType,
                          startDate: startDate,
                          expiryDate: expiryDate,
                          premium: double.tryParse(premium.text.replaceAll(',', '')) ?? 0,
                          documentName: existing?.documentName,
                          ownerId: existing?.ownerId,
                          state: existing?.state ?? PolicyState.active,
                          renewedFrom: existing?.renewedFrom,
                          createdAt: existing?.createdAt,
                        );
                        final ok = existing == null ? await c.addPolicy(draft) : await c.updatePolicy(draft);
                        if (ok && sheetContext.mounted) Navigator.pop(sheetContext);
                        if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LText(c.actionError ?? 'Unable to save policy.')));
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Padding(padding: EdgeInsets.symmetric(vertical: 13), child: LText('Save policy')),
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

  void _showRenew(BuildContext context, InsurancePolicy policy) {
    final policyNumber = TextEditingController();
    final premium = TextEditingController(text: policy.premium.toStringAsFixed(2));
    var start = DateTime(policy.expiryDate.year, policy.expiryDate.month, policy.expiryDate.day + 1);
    var expiry = DateTime(start.year + 1, start.month, start.day);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText('Renew ${policy.policyNumber}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 18),
                TextField(controller: policyNumber, decoration: InputDecoration(labelText: context.tr('New policy number'))),
                const SizedBox(height: 12),
                TextField(controller: premium, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: context.tr('New premium'), prefixText: 'LKR ')),
                const SizedBox(height: 12),
                Row(children: [Expanded(child: _DateButton(label: 'Start', date: start, onTap: () async { final d = await showDatePicker(context: context, initialDate: start, firstDate: DateTime.now(), lastDate: DateTime(DateTime.now().year + 8)); if (d != null) setSheetState(() => start = d); })), const SizedBox(width: 10), Expanded(child: _DateButton(label: 'Expiry', date: expiry, onTap: () async { final d = await showDatePicker(context: context, initialDate: expiry, firstDate: start, lastDate: DateTime(DateTime.now().year + 10)); if (d != null) setSheetState(() => expiry = d); }))]),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      if (policyNumber.text.trim().isEmpty || expiry.isBefore(start)) return;
                      final ok = await widget.controller.renewPolicy(policy, newPolicyNumber: policyNumber.text.trim().toUpperCase(), startDate: start, expiryDate: expiry, premium: double.tryParse(premium.text) ?? policy.premium);
                      if (ok && sheetContext.mounted) Navigator.pop(sheetContext);
                      if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LText(widget.controller.actionError ?? 'Unable to renew policy.')));
                    },
                    icon: const Icon(Icons.autorenew_rounded),
                    label: const Padding(padding: EdgeInsets.symmetric(vertical: 13), child: LText('Create renewal')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({required this.label, required this.date, required this.onTap});
  final String label;
  final DateTime date;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [LText(label, style: Theme.of(context).textTheme.labelSmall), const SizedBox(height: 4), LText('${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}', style: const TextStyle(fontWeight: FontWeight.w800))]),
          ),
        ),
      );
}
