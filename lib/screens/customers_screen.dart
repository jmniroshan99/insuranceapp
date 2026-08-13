import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../security/permissions.dart';
import '../state/insurance_controller.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  @override
  Widget build(BuildContext context) {
    final allowed = widget.controller.can(AppPermission.viewCustomerOwners);
    if (!allowed) return const Center(child: LText('You do not have permission to perform this action.'));
    final owners = widget.controller.customerOwners.where((user) {
      if (_query.isEmpty) return true;
      final text = '${user.fullName} ${user.email} ${user.phone} ${user.district} ${user.province}'.toLowerCase();
      return text.contains(_query);
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.controller.refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          TextField(
            controller: _search,
            onChanged: _onSearch,
            decoration: InputDecoration(
              labelText: context.tr('Search vehicle owners'),
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 16),
          LText(
            '${owners.length} visible vehicle owner${owners.length == 1 ? '' : 's'}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (owners.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: LText('No matching customers found.')),
            ),
          for (final owner in owners) ...[
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(child: Icon(Icons.person_rounded)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LText(owner.fullName, style: const TextStyle(fontWeight: FontWeight.w900)),
                          if (owner.email.isNotEmpty) LText(owner.email),
                          if (owner.phone.isNotEmpty) LText(owner.phone),
                          const SizedBox(height: 4),
                          LText('${owner.district}, ${owner.province}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    LText(
                      '${widget.controller.vehicles.where((v) => v.ownerId == owner.id).length} vehicles',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (widget.controller.hasMoreUsers)
            Center(
              child: OutlinedButton.icon(
                onPressed: widget.controller.actionLoading ? null : widget.controller.loadMoreUsers,
                icon: const Icon(Icons.expand_more_rounded),
                label: const LText('Load more customers'),
              ),
            ),
        ],
      ),
    );
  }
}
