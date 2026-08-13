import 'dart:convert';

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../models/security_activity.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../utils/formatters.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key, required this.controller});
  final InsuranceController controller;

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  String _query = '';
  String? _action;
  String? _entityType;
  DateTimeRange? _dateRange;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.controller.auditLogs.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.loadAuditLogs();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.can(AppPermission.viewAuditLogs)) {
      return const Center(
        child: LText('You do not have permission to view audit logs.'),
      );
    }

    final logs = c.auditLogs.where((item) {
      if (_action != null && item.action != _action) return false;
      if (_entityType != null && item.entityType != _entityType) return false;
      if (_dateRange != null && !_withinRange(item.createdAt, _dateRange!)) {
        return false;
      }
      if (_query.isEmpty) return true;
      final text = '${item.actorEmail ?? ''} ${item.actorUserId ?? ''} '
              '${item.targetEmail ?? ''} ${item.targetUserId ?? ''} ${item.action} '
              '${item.entityType ?? ''} ${item.entityId ?? ''}'
          .toLowerCase();
      return text.contains(_query);
    }).toList();

    final actions = c.auditLogs.map((e) => e.action).toSet().toList()..sort();
    final entityTypes = c.auditLogs
        .map((e) => e.entityType)
        .whereType<String>()
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return RefreshIndicator(
      onRefresh: () => c.loadAuditLogs(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: context.tr('Search user, action or entity'),
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                DropdownButton<String?>(
                  value: _action,
                  hint: const LText('Action'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: LText('All actions'),
                    ),
                    for (final action in actions)
                      DropdownMenuItem<String?>(
                        value: action,
                        child: LText(_humanize(action)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _action = value),
                ),
                const SizedBox(width: 14),
                DropdownButton<String?>(
                  value: _entityType,
                  hint: const LText('Entity'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: LText('All entities'),
                    ),
                    for (final type in entityTypes)
                      DropdownMenuItem<String?>(
                        value: type,
                        child: LText(_humanize(type)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _entityType = value),
                ),
                const SizedBox(width: 14),
                OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range_rounded),
                  label: LText(
                    _dateRange == null
                        ? 'Date Range'
                        : '${formatDate(_dateRange!.start)} – ${formatDate(_dateRange!.end)}',
                  ),
                ),
                if (_hasFilters) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_rounded),
                    label: const LText('Clear'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (c.actionLoading && c.auditLogs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: CircularProgressIndicator(),
              ),
            )
          else if (logs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: LText('No audit records match the selected filters.'),
              ),
            )
          else
            for (final log in logs) ...[
              _AuditCard(log: log),
              const SizedBox(height: 10),
            ],
          if (c.hasMoreAuditLogs)
            Center(
              child: OutlinedButton.icon(
                onPressed: c.actionLoading
                    ? null
                    : () => c.loadAuditLogs(reset: false),
                icon: const Icon(Icons.expand_more_rounded),
                label: const LText('Load more audit logs'),
              ),
            ),
        ],
      ),
    );
  }

  bool get _hasFilters =>
      _query.isNotEmpty ||
      _action != null ||
      _entityType != null ||
      _dateRange != null;

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _dateRange,
    );
    if (picked != null && mounted) {
      setState(() => _dateRange = picked);
    }
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _action = null;
      _entityType = null;
      _dateRange = null;
    });
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.log});
  final AuditLogEntry log;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: LText(log.displayAction),
          content: SingleChildScrollView(
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert({
                'actor': log.actorEmail ?? log.actorUserId,
                'target': log.targetEmail ?? log.targetUserId,
                'entity_type': log.entityType,
                'entity_id': log.entityId,
                'metadata': log.metadata,
                'created_at': log.createdAt.toIso8601String(),
              }),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const LText('Close'),
            ),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: scheme.secondaryContainer,
              child: Icon(
                Icons.receipt_long_rounded,
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    log.displayAction,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 3),
                  LText('Actor: ${log.actorEmail ?? log.actorUserId ?? 'System'}'),
                  if (log.targetEmail != null || log.targetUserId != null)
                    LText('Target: ${log.targetEmail ?? log.targetUserId}'),
                  if (log.entityType != null && log.entityType!.isNotEmpty)
                    LText(
                      'Entity: ${_humanize(log.entityType!)}'
                      '${log.entityId == null ? '' : ' • ${log.entityId}'}',
                    ),
                  const SizedBox(height: 4),
                  LText(
                    '${formatDate(log.createdAt)} • ${_clock(log.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

bool _withinRange(DateTime value, DateTimeRange range) {
  final day = DateUtils.dateOnly(value);
  final start = DateUtils.dateOnly(range.start);
  final end = DateUtils.dateOnly(range.end);
  return !day.isBefore(start) && !day.isAfter(end);
}

String _humanize(String value) => value
    .split('_')
    .map((e) => e.isEmpty ? e : '${e[0].toUpperCase()}${e.substring(1)}')
    .join(' ');

String _clock(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
