import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/app_user.dart';
import '../state/insurance_controller.dart';

Future<AppUser?> showVehicleOwnerPicker(
  BuildContext context,
  InsuranceController controller, {
  AppUser? currentOwner,
}) {
  return showModalBottomSheet<AppUser>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.86,
      child: _VehicleOwnerPicker(
        controller: controller,
        currentOwner: currentOwner,
      ),
    ),
  );
}

class _VehicleOwnerPicker extends StatefulWidget {
  const _VehicleOwnerPicker({
    required this.controller,
    this.currentOwner,
  });

  final InsuranceController controller;
  final AppUser? currentOwner;

  @override
  State<_VehicleOwnerPicker> createState() => _VehicleOwnerPickerState();
}

class _VehicleOwnerPickerState extends State<_VehicleOwnerPicker> {
  static const int _pageSize = 20;

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  List<AppUser> _owners = const <AppUser>[];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String _query = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    if (!mounted) return;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final next = await widget.controller.searchActiveVehicleOwners(
        query: _query,
        offset: reset ? 0 : _owners.length,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _owners = reset ? next : <AppUser>[..._owners, ...next];
        _hasMore = next.length == _pageSize;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load Vehicle Owners.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _query = value.trim();
      _load(reset: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LText(
            widget.currentOwner == null ? 'Select Vehicle Owner' : 'Change Vehicle Owner',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const LText('Search by full name, NIC, mobile number or email.'),
          const SizedBox(height: 14),
          TextField(
            controller: _searchController,
            autofocus: false,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              labelText: context.tr('Search Vehicle Owner'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.tr('Clear'),
                      onPressed: () {
                        _searchController.clear();
                        _query = '';
                        _load(reset: true);
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_rounded, color: scheme.error, size: 38),
                    const SizedBox(height: 10),
                    LText(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _load(reset: true),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const LText('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_owners.isEmpty)
            const Expanded(
              child: Center(
                child: LText(
                  'No active vehicle owners found.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: _owners.length + (_hasMore ? 1 : 0),
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == _owners.length) {
                    return Center(
                      child: OutlinedButton.icon(
                        onPressed: _loadingMore ? null : () => _load(reset: false),
                        icon: _loadingMore
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.expand_more_rounded),
                        label: const LText('Load more owners'),
                      ),
                    );
                  }

                  final owner = _owners[index];
                  final selected = widget.currentOwner?.id == owner.id;
                  return Card(
                    elevation: 0,
                    color: selected ? scheme.primaryContainer : null,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        child: Text(
                          owner.fullName.trim().isEmpty
                              ? '?'
                              : String.fromCharCode(owner.fullName.trim().runes.first).toUpperCase(),
                        ),
                      ),
                      title: LText(
                        owner.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if ((owner.nicNumber ?? '').isNotEmpty)
                            LText('NIC: ${owner.nicNumber}'),
                          if (owner.phone.isNotEmpty) LText(owner.phone),
                          if (owner.email.isNotEmpty) LText(owner.email),
                        ],
                      ),
                      trailing: selected
                          ? const Icon(Icons.check_circle_rounded)
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: selected ? null : () => Navigator.pop(context, owner),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
