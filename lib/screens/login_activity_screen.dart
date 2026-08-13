import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

import '../models/security_activity.dart';
import '../security/permissions.dart';
import '../state/insurance_controller.dart';
import '../utils/formatters.dart';

class LoginActivityScreen extends StatefulWidget {
  const LoginActivityScreen({
    super.key,
    required this.controller,
    this.initialQuery,
  });

  final InsuranceController controller;
  final String? initialQuery;

  @override
  State<LoginActivityScreen> createState() => _LoginActivityScreenState();
}

class _LoginActivityScreenState extends State<LoginActivityScreen> {
  late String _query;
  late final TextEditingController _searchController;
  String? _eventType;
  bool? _success;
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _query = (widget.initialQuery ?? '').trim().toLowerCase();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    if (widget.controller.loginActivities.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.loadLoginActivities();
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
    if (!c.can(AppPermission.viewLoginActivities)) {
      return const Center(
        child: LText('You do not have permission to view login activity.'),
      );
    }

    final activities = c.loginActivities.where((item) {
      if (_eventType != null && item.eventType != _eventType) return false;
      if (_success != null && item.success != _success) return false;
      if (_dateRange != null && !_withinRange(item.occurredAt, _dateRange!)) {
        return false;
      }
      if (_query.isEmpty) return true;
      final text = '${item.email ?? ''} ${item.userId ?? ''} ${item.eventType} '
              '${item.platform ?? ''} ${item.browser ?? ''} ${item.deviceType ?? ''}'
          .toLowerCase();
      return text.contains(_query);
    }).toList();

    final eventTypes = c.loginActivities.map((e) => e.eventType).toSet().toList()
      ..sort();

    return RefreshIndicator(
      onRefresh: () => c.loadLoginActivities(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: context.tr('Search user or email'),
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
                  value: _eventType,
                  hint: const LText('Event Type'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: LText('All events'),
                    ),
                    for (final event in eventTypes)
                      DropdownMenuItem<String?>(
                        value: event,
                        child: LText(_humanize(event)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _eventType = value),
                ),
                const SizedBox(width: 14),
                DropdownButton<bool?>(
                  value: _success,
                  hint: const LText('Result'),
                  items: const [
                    DropdownMenuItem<bool?>(
                      value: null,
                      child: LText('All results'),
                    ),
                    DropdownMenuItem<bool?>(
                      value: true,
                      child: LText('Successful'),
                    ),
                    DropdownMenuItem<bool?>(
                      value: false,
                      child: LText('Failed'),
                    ),
                  ],
                  onChanged: (value) => setState(() => _success = value),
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
          if (c.actionLoading && c.loginActivities.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: CircularProgressIndicator(),
              ),
            )
          else if (activities.isEmpty)
            const _EmptySecurity(
              message: 'No login activity matches the selected filters.',
            )
          else
            for (final activity in activities) ...[
              _LoginActivityCard(activity: activity),
              const SizedBox(height: 10),
            ],
          if (c.hasMoreLoginActivities)
            Center(
              child: OutlinedButton.icon(
                onPressed: c.actionLoading
                    ? null
                    : () => c.loadLoginActivities(reset: false),
                icon: const Icon(Icons.expand_more_rounded),
                label: const LText('Load more activity'),
              ),
            ),
        ],
      ),
    );
  }

  bool get _hasFilters =>
      _query.isNotEmpty ||
      _eventType != null ||
      _success != null ||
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
      _eventType = null;
      _success = null;
      _dateRange = null;
    });
  }
}

class _LoginActivityCard extends StatelessWidget {
  const _LoginActivityCard({required this.activity});
  final LoginActivity activity;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ok = activity.success;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor:
                ok ? scheme.primaryContainer : scheme.errorContainer,
            child: Icon(
              ok ? Icons.login_rounded : Icons.warning_amber_rounded,
              color:
                  ok ? scheme.onPrimaryContainer : scheme.onErrorContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LText(
                  activity.email ?? 'Unknown user',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                LText(activity.title),
                const SizedBox(height: 5),
                LText(
                  '${formatDate(activity.occurredAt)} • ${_clock(activity.occurredAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (activity.platform != null || activity.browser != null) ...[
                  const SizedBox(height: 3),
                  LText(
                    [activity.browser, activity.platform, activity.deviceType]
                        .whereType<String>()
                        .where((e) => e.isNotEmpty)
                        .join(' • '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (activity.ipAddress != null && activity.ipAddress!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  LText(
                    'IP: ${activity.ipAddress}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (!ok && activity.failureReason != null) ...[
                  const SizedBox(height: 5),
                  LText(
                    activity.failureReason!,
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySecurity extends StatelessWidget {
  const _EmptySecurity({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Center(child: LText(message, textAlign: TextAlign.center)),
      );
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
