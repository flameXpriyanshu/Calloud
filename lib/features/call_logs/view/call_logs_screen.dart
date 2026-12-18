import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/load_status.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../data/models/call_log_entry.dart';
import '../../../data/models/whatsapp_call_entry.dart';
import '../../../data/repositories/call_repository.dart';
import '../../../data/repositories/phone_data_repositories.dart';
import '../../blocking/bloc/blocked_numbers_cubit.dart';
import '../../blocking/helpers/block_flow.dart';
import '../../call/bloc/call_cubit.dart';
import '../../call_details/view/call_details_screen.dart';
import '../../missed_calls/widgets/missed_calls_waiting_card.dart';
import '../bloc/call_logs_cubit.dart';
import '../helpers/call_log_filters.dart';
import '../helpers/day_sections.dart';
import '../widgets/call_history_switch.dart';
import '../widgets/call_log_filter_bar.dart';
import '../widgets/call_log_tile.dart';
import '../widgets/whatsapp_call_log_tile.dart';

/// Recents tab: a Phone | WhatsApp switch, filter chips, then that call history split by day.
class CallLogsScreen extends StatelessWidget {
  const CallLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final source = context.select<CallLogsCubit, CallHistorySource>((c) => c.state.source);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.recentsTitle)),
      body: Column(
        children: [
          const CallHistorySwitch(),
          const MissedCallsWaitingCard(),
          const CallLogFilterBar(),
          Expanded(child: source == CallHistorySource.phone ? const _PhoneHistory() : const _WhatsAppHistory()),
        ],
      ),
    );
  }
}

/// Regular phone calls with Call Back and Block on every entry.
class _PhoneHistory extends StatelessWidget {
  const _PhoneHistory();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CallLogsCubit, CallLogsState>(
      buildWhen: (before, after) =>
          before.status != after.status || before.entries != after.entries || before.filter != after.filter,
      builder: (context, state) {
        if (state.status == LoadStatus.loading || state.status == LoadStatus.initial) {
          return const AppLoader();
        }
        if (state.status == LoadStatus.permissionDenied) {
          return const EmptyStateView(icon: Icons.lock_outline_rounded, title: AppStrings.permissionMissing);
        }
        if (state.entries.isEmpty) {
          return EmptyStateView(
            icon: Icons.history_rounded,
            title: AppStrings.noCallHistory,
            message: AppStrings.noCallHistoryHint,
            actionLabel: state.status == LoadStatus.failure ? AppStrings.tryAgain : null,
            onAction: () => context.read<CallLogsCubit>().load(),
          );
        }
        final visible = state.visibleEntries;
        if (visible.isEmpty) {
          return EmptyStateView(
            icon: Icons.filter_list_off_rounded,
            title: CallLogFilters.emptyTitle(state.filter),
            message: AppStrings.filteredEmptyHint,
            actionLabel: AppStrings.filterAll,
            onAction: () => context.read<CallLogsCubit>().showFilter(CallLogFilter.all),
          );
        }
        final rows = DaySections.build(visible, (entry) => entry.date);
        return RefreshIndicator(
          onRefresh: () => context.read<CallLogsCubit>().load(),
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final row = rows[index];
              if (row.isHeading) return DayHeading(label: row.heading!, first: index == 0);
              return Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: _CallLogItem(entry: row.item!),
              );
            },
          ),
        );
      },
    );
  }
}

/// WhatsApp calls the app saw ring; Call Back opens the chat in WhatsApp.
class _WhatsAppHistory extends StatelessWidget {
  const _WhatsAppHistory();

  @override
  Widget build(BuildContext context) {
    final all = context.select<CallLogsCubit, List<WhatsAppCallEntry>>((c) => c.state.whatsAppEntries);
    final filter = context.select<CallLogsCubit, CallLogFilter>((c) => c.state.whatsAppFilter);
    if (all.isEmpty) {
      return const EmptyStateView(
        icon: Icons.chat_outlined,
        title: AppStrings.noWhatsAppHistory,
        message: AppStrings.noWhatsAppHistoryHint,
      );
    }
    final entries = WhatsAppCallFilters.apply(all, filter);
    if (entries.isEmpty) {
      return EmptyStateView(
        icon: Icons.filter_list_off_rounded,
        title: WhatsAppCallFilters.emptyTitle(filter),
        message: AppStrings.filteredEmptyHint,
        actionLabel: AppStrings.filterAll,
        onAction: () => context.read<CallLogsCubit>().showWhatsAppFilter(CallLogFilter.all),
      );
    }
    final rows = DaySections.build(entries, (entry) => entry.time);
    return RefreshIndicator(
      onRefresh: () => context.read<CallLogsCubit>().load(),
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          if (row.isHeading) return DayHeading(label: row.heading!, first: index == 0);
          final entry = row.item!;
          return Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: WhatsAppCallLogTile(entry: entry, onCallBack: () => _openChat(context, entry)),
          );
        },
      ),
    );
  }

  Future<void> _openChat(BuildContext context, WhatsAppCallEntry entry) async {
    final result = await context.read<CallLogsCubit>().openWhatsAppChat(entry);
    if (!context.mounted) return;
    switch (result) {
      case WhatsAppOpenResult.appOpened:
        AppSnackBar.show(context, AppStrings.whatsAppOpenedWithoutChat);
      case WhatsAppOpenResult.notInstalled:
        AppSnackBar.show(context, AppStrings.whatsAppNotInstalled, isError: true);
      case WhatsAppOpenResult.failed:
        AppSnackBar.show(context, AppStrings.somethingWentWrong, isError: true);
      case WhatsAppOpenResult.chatOpened:
        break;
    }
  }
}

/// One row; rebuilds only when this number's blocked status changes.
class _CallLogItem extends StatelessWidget {
  const _CallLogItem({required this.entry});

  final CallLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final isBlocked = context.select<BlockedNumbersCubit, bool>((c) => c.state.isBlocked(entry.number));
    return CallLogTile(
      entry: entry,
      isBlocked: isBlocked,
      onCallBack: () => _callBack(context),
      onOpenDetails: entry.canCallBack
          ? () => CallDetailsScreen.open(context, number: entry.number, name: entry.name)
          : null,
      onBlockToggle: () => isBlocked
          ? BlockFlow.unblock(context, number: entry.number, name: entry.name)
          : BlockFlow.block(context, number: entry.number, name: entry.name),
    );
  }

  Future<void> _callBack(BuildContext context) async {
    final result = await context.read<CallCubit>().placeCall(entry.number);
    if (!context.mounted || result == PlaceCallResult.success) return;
    AppSnackBar.show(
      context,
      result == PlaceCallResult.permissionDenied ? AppStrings.permissionMissing : AppStrings.somethingWentWrong,
      isError: true,
    );
  }
}

/// Grey day label ("TODAY", "YESTERDAY", "MON, 7 DEC") above that day's calls.
class DayHeading extends StatelessWidget {
  const DayHeading({super.key, required this.label, required this.first});

  final String label;

  /// The first heading sits closer to the top of the list.
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.xs, first ? AppSpacing.sm : AppSpacing.lg, AppSpacing.xs, AppSpacing.sm),
      child: Text(label.toUpperCase(), style: context.text.sectionLabel),
    );
  }
}
