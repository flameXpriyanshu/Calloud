import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../data/models/contact.dart';
import '../../blocking/bloc/blocked_numbers_cubit.dart';
import '../../call_logs/bloc/call_logs_cubit.dart';
import '../helpers/number_actions.dart';
import '../helpers/number_history.dart';
import '../widgets/call_history_card.dart';
import '../widgets/number_action_bar.dart';

/// Everything about one person or number: who it is, quick actions, and every recent call with them.
class CallDetailsScreen extends StatelessWidget {
  const CallDetailsScreen({super.key, required this.number, this.name, this.phones = const []});

  /// Opens the page for a number from Recents, or for a contact (with all of their numbers).
  static Future<void> open(
    BuildContext context, {
    required String number,
    String? name,
    List<ContactPhone> phones = const [],
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: AppRoutes.callDetails),
      builder: (_) => CallDetailsScreen(number: number, name: name, phones: phones),
    ),
  );

  /// The number the action buttons use.
  final String number;

  /// Saved contact name, if any.
  final String? name;

  /// All of a contact's numbers; empty when the page is about a single number.
  final List<ContactPhone> phones;

  @override
  Widget build(BuildContext context) {
    final numbers = phones.isEmpty ? [number] : phones.map((p) => p.number).toList();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.callDetails)),
      body: BlocBuilder<CallLogsCubit, CallLogsState>(
        buildWhen: (before, after) => before.entries != after.entries,
        builder: (context, state) {
          final calls = NumberHistory.calls(state.entries, numbers);
          return ListView(
            padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xxl),
            children: [
              _DetailsHeader(number: number, name: name, label: phones.length == 1 ? phones.first.label : null),
              SizedBox(height: AppSpacing.md),
              NumberActionBar(number: number, name: name),
              if (phones.length > 1) _NumbersCard(phones: phones),
              CallHistoryCard(calls: calls),
            ],
          );
        },
      ),
    );
  }
}

/// Big avatar, the name (or number), the number with its label, and a "Blocked" label when blocked.
class _DetailsHeader extends StatelessWidget {
  const _DetailsHeader({required this.number, required this.name, required this.label});

  final String number;
  final String? name;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final isBlocked = context.select<BlockedNumbersCubit, bool>((c) => c.state.isBlocked(number));
    final formatted = PhoneNumberUtils.format(number);
    final hasName = name != null && name!.trim().isNotEmpty;
    final numberLine = label == null || label!.isEmpty ? formatted : '$label · $formatted';
    return Column(
      children: [
        SizedBox(height: AppSpacing.md),
        AppAvatar(name: name, size: AppSpacing.avatarDetails),
        SizedBox(height: AppSpacing.md),
        Text(
          hasName ? name! : formatted,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.headline,
        ),
        if (hasName) Text(numberLine, style: context.text.bodySecondary),
        if (isBlocked) ...[
          SizedBox(height: AppSpacing.sm),
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: context.palette.rejectSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Text(AppStrings.blockedBadge, style: context.text.tiny.copyWith(color: AppColors.reject)),
          ),
        ],
      ],
    );
  }
}

/// A contact's numbers, each with its own call and message buttons.
class _NumbersCard extends StatelessWidget {
  const _NumbersCard({required this.phones});

  final List<ContactPhone> phones;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xl, AppSpacing.xs, AppSpacing.sm),
          child: Text(AppStrings.numbersHeading.toUpperCase(), style: context.text.sectionLabel),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final phone in phones)
                ListTile(
                  // Small end padding so the call icon sits as far from the edge as the number does.
                  contentPadding: EdgeInsetsDirectional.only(start: AppSpacing.lg, end: AppSpacing.xs),
                  title: Text(PhoneNumberUtils.format(phone.number)),
                  subtitle: phone.label.isEmpty ? null : Text(phone.label),
                  onTap: () => NumberActions.call(context, phone.number),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: AppStrings.actionMessage,
                        onPressed: () => NumberActions.message(context, phone.number),
                        icon: Icon(Icons.sms_rounded, color: context.palette.accent, size: AppSpacing.iconMd),
                      ),
                      IconButton(
                        tooltip: AppStrings.actionCall,
                        onPressed: () => NumberActions.call(context, phone.number),
                        icon: Icon(Icons.call_rounded, color: AppColors.accept, size: AppSpacing.iconMd),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
