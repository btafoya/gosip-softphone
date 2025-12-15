import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../services/api/cdrs_api.dart';
import '../../../../services/sip/sip_service.dart';
import '../../../../shared/models/call_record.dart';

/// Call history provider
final callHistoryProvider =
    FutureProvider.autoDispose<List<CallRecord>>((ref) async {
  final api = ref.watch(cdrsApiProvider);
  final response = await api.getCallHistory();
  return response.items;
});

/// Filter mode for call history
enum CallHistoryFilter { all, missed, inbound, outbound }

/// Current filter provider
final callHistoryFilterProvider =
    StateProvider<CallHistoryFilter>((ref) => CallHistoryFilter.all);

/// Call history screen
class CallHistoryScreen extends ConsumerWidget {
  const CallHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final callHistoryAsync = ref.watch(callHistoryProvider);
    final currentFilter = ref.watch(callHistoryFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recent'),
        actions: [
          PopupMenuButton<CallHistoryFilter>(
            icon: const Icon(Icons.filter_list),
            onSelected: (filter) {
              ref.read(callHistoryFilterProvider.notifier).state = filter;
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: CallHistoryFilter.all,
                child: Text('All Calls'),
              ),
              const PopupMenuItem(
                value: CallHistoryFilter.missed,
                child: Text('Missed'),
              ),
              const PopupMenuItem(
                value: CallHistoryFilter.inbound,
                child: Text('Inbound'),
              ),
              const PopupMenuItem(
                value: CallHistoryFilter.outbound,
                child: Text('Outbound'),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: CallHistoryFilter.values.map((filter) {
                final isSelected = currentFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(_getFilterLabel(filter)),
                    selected: isSelected,
                    onSelected: (selected) {
                      ref.read(callHistoryFilterProvider.notifier).state =
                          filter;
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
      body: callHistoryAsync.when(
        data: (calls) {
          final filteredCalls = _filterCalls(calls, currentFilter);

          if (filteredCalls.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_outlined,
                    size: 64,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No calls yet',
                    style: context.textTheme.titleMedium?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(callHistoryProvider.future),
            child: ListView.builder(
              itemCount: filteredCalls.length,
              itemBuilder: (context, index) {
                final call = filteredCalls[index];
                final showDate = index == 0 ||
                    !call.timestamp
                        .isSameDay(filteredCalls[index - 1].timestamp);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showDate)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(
                          _getDateHeader(call.timestamp),
                          style: context.textTheme.titleSmall?.copyWith(
                            color: context.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    _CallHistoryTile(call: call),
                  ],
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Failed to load call history\n$error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(callHistoryProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getFilterLabel(CallHistoryFilter filter) {
    switch (filter) {
      case CallHistoryFilter.all:
        return 'All';
      case CallHistoryFilter.missed:
        return 'Missed';
      case CallHistoryFilter.inbound:
        return 'Inbound';
      case CallHistoryFilter.outbound:
        return 'Outbound';
    }
  }

  List<CallRecord> _filterCalls(
    List<CallRecord> calls,
    CallHistoryFilter filter,
  ) {
    switch (filter) {
      case CallHistoryFilter.all:
        return calls;
      case CallHistoryFilter.missed:
        return calls.where((c) => c.wasMissed).toList();
      case CallHistoryFilter.inbound:
        return calls
            .where((c) => c.direction == CallRecordDirection.inbound)
            .toList();
      case CallHistoryFilter.outbound:
        return calls
            .where((c) => c.direction == CallRecordDirection.outbound)
            .toList();
    }
  }

  String _getDateHeader(DateTime date) {
    if (date.isToday) {
      return 'Today';
    } else if (date.isYesterday) {
      return 'Yesterday';
    } else {
      return date.formatFullDate();
    }
  }
}

/// Call history tile
class _CallHistoryTile extends ConsumerWidget {
  const _CallHistoryTile({required this.call});

  final CallRecord call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      onTap: () => _showCallDetails(context, ref),
      leading: _buildDirectionIcon(context),
      title: Text(
        call.displayName.formatPhoneNumber(),
        style: TextStyle(
          color: call.wasMissed ? Colors.red : null,
          fontWeight: call.wasMissed ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Row(
        children: [
          Icon(
            _getDirectionIcon(),
            size: 14,
            color: _getDirectionColor(),
          ),
          const SizedBox(width: 4),
          Text(
            _getSubtitle(),
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            call.timestamp.formatTime(),
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () => _initiateCall(ref),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectionIcon(BuildContext context) {
    IconData icon;
    Color color;

    if (call.wasMissed) {
      icon = Icons.phone_missed;
      color = Colors.red;
    } else if (call.direction == CallRecordDirection.inbound) {
      icon = Icons.call_received;
      color = AppColors.callAnswer;
    } else {
      icon = Icons.call_made;
      color = AppColors.primary;
    }

    return CircleAvatar(
      backgroundColor: color.withOpacity(0.1),
      child: Icon(icon, color: color, size: 20),
    );
  }

  IconData _getDirectionIcon() {
    if (call.wasMissed) return Icons.phone_missed;
    if (call.direction == CallRecordDirection.inbound) return Icons.call_received;
    return Icons.call_made;
  }

  Color _getDirectionColor() {
    if (call.wasMissed) return Colors.red;
    if (call.direction == CallRecordDirection.inbound) return AppColors.callAnswer;
    return AppColors.primary;
  }

  String _getSubtitle() {
    final parts = <String>[];

    if (call.direction == CallRecordDirection.inbound) {
      parts.add('Incoming');
    } else {
      parts.add('Outgoing');
    }

    if (call.duration > 0) {
      parts.add(call.formattedDuration);
    } else if (call.wasMissed) {
      parts.add('Missed');
    }

    return parts.join(' • ');
  }

  Future<void> _initiateCall(WidgetRef ref) async {
    final sipService = ref.read(sipServiceProvider);
    if (!sipService.isRegistered) return;

    await sipService.makeCall(call.phoneNumber);
  }

  void _showCallDetails(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.colorScheme.onSurfaceVariant.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                call.displayName.formatPhoneNumber(),
                style: context.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '${call.timestamp.formatFullDate()} at ${call.timestamp.formatTime()}',
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _DetailAction(
                    icon: Icons.call,
                    label: 'Call',
                    onTap: () {
                      Navigator.pop(context);
                      _initiateCall(ref);
                    },
                  ),
                  _DetailAction(
                    icon: Icons.message,
                    label: 'Message',
                    onTap: () {
                      Navigator.pop(context);
                      context.push(Routes.chat(call.phoneNumber));
                    },
                  ),
                  if (call.hasRecording)
                    _DetailAction(
                      icon: Icons.play_circle,
                      label: 'Recording',
                      onTap: () {
                        // TODO: Play recording
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailAction extends StatelessWidget {
  const _DetailAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 8),
            Text(label, style: context.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
