import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../core/widgets/call_source.dart';
import '../bloc/missed_calls_cubit.dart';
import '../helpers/missed_call_grouper.dart';
import '../widgets/missed_call_tile.dart';
import '../widgets/missed_call_times_sheet.dart';

/// Full-screen missed-call summary shown after unlocking: phone and WhatsApp calls listed separately,
/// each marked with its own colour and icon so the two are never confused.
class MissedCallsScreen extends StatelessWidget {
  const MissedCallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MissedCallsCubit>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) cubit.hide();
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<MissedCallsCubit, MissedCallsState>(
            builder: (context, state) {
              final phoneCount = _count(state.phoneGroups);
              final whatsAppCount = _count(state.whatsAppGroups);
              return Column(
                children: [
                  _SummaryHeader(total: state.total, phoneCount: phoneCount, whatsAppCount: whatsAppCount),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.only(bottom: AppSpacing.lg),
                      children: [
                        if (state.phoneGroups.isNotEmpty) ...[
                          _SourceSectionHeader(
                            source: CallSource.phone,
                            title: AppStrings.phoneCallsSection,
                            count: phoneCount,
                          ),
                          ..._tiles(context, state, state.phoneGroups),
                        ],
                        if (state.whatsAppGroups.isNotEmpty) ...[
                          _SourceSectionHeader(
                            source: CallSource.whatsApp,
                            title: AppStrings.whatsAppCallsSection,
                            count: whatsAppCount,
                          ),
                          ..._tiles(context, state, state.whatsAppGroups),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: FilledButton(onPressed: cubit.dismissAndClear, child: const Text(AppStrings.ok)),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static int _count(List<MissedCallGroup> groups) => groups.fold(0, (sum, g) => sum + g.count);

  // One card per section with a thin line between callers, so even many callers stay tidy.
  List<Widget> _tiles(BuildContext context, MissedCallsState state, List<MissedCallGroup> groups) => [
    Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < groups.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: AppSpacing.lg + AppSpacing.avatarMd + AppSpacing.md),
              _tile(context, state, groups[i]),
            ],
          ],
        ),
      ),
    ),
  ];

  Widget _tile(BuildContext context, MissedCallsState state, MissedCallGroup group) {
    final calledBack = state.calledBackKeys.contains(group.key);
    return MissedCallTile(
      group: group,
      calledBack: calledBack,
      onCallBack: () => _callBack(context, group),
      onShowCalls: () => showMissedCallTimesSheet(
        context,
        group: group,
        calledBack: calledBack,
        onCallBack: () => _callBack(context, group),
      ),
    );
  }

  Future<void> _callBack(BuildContext context, MissedCallGroup group) async {
    final result = await context.read<MissedCallsCubit>().callBack(group);
    if (!context.mounted) return;
    switch (result) {
      case CallBackResult.whatsAppOpenedWithoutChat:
        AppSnackBar.show(context, AppStrings.whatsAppOpenedWithoutChat);
      case CallBackResult.whatsAppMissing:
        AppSnackBar.show(context, AppStrings.whatsAppNotInstalled, isError: true);
      case CallBackResult.failed:
        AppSnackBar.show(context, AppStrings.somethingWentWrong, isError: true);
      case CallBackResult.calling:
      case CallBackResult.whatsAppOpened:
        break;
    }
  }
}

/// Red header with the big total, e.g. "3 missed calls", and how many were phone and WhatsApp calls.
class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.total, required this.phoneCount, required this.whatsAppCount});

  final int total;
  final int phoneCount;
  final int whatsAppCount;

  @override
  Widget build(BuildContext context) {
    final circle = AppSpacing.avatarMd * 1.15;
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
      decoration: BoxDecoration(color: AppColors.reject, borderRadius: BorderRadius.circular(AppSpacing.radiusXl)),
      child: Row(
        children: [
          Container(
            width: circle,
            height: circle,
            decoration: const BoxDecoration(color: AppColors.callButton, shape: BoxShape.circle),
            child: Icon(Icons.phone_missed_rounded, color: AppColors.textOnDark, size: AppSpacing.iconLg),
          ),
          SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.missedCallsTotal(total),
                  style: context.text.headline.copyWith(color: AppColors.textOnDark),
                ),
                SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (phoneCount > 0)
                      _HeaderCount(
                        icon: CallSource.phone.icon,
                        text: AppStrings.sourceCount(phoneCount, whatsApp: false),
                      ),
                    if (whatsAppCount > 0)
                      _HeaderCount(
                        icon: CallSource.whatsApp.icon,
                        text: AppStrings.sourceCount(whatsAppCount, whatsApp: true),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "📞 2 Phone" on the red header (white on a see-through white pill).
class _HeaderCount extends StatelessWidget {
  const _HeaderCount({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(color: AppColors.callButton, borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.iconXs, color: AppColors.textOnDark),
          SizedBox(width: AppSpacing.xs),
          Text(text, style: context.text.tiny.copyWith(color: AppColors.textOnDark)),
        ],
      ),
    );
  }
}

/// Section title with the source's icon and colour, e.g. a green chat icon and "WHATSAPP CALLS  2".
class _SourceSectionHeader extends StatelessWidget {
  const _SourceSectionHeader({required this.source, required this.title, required this.count});

  final CallSource source;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final circle = AppSpacing.avatarXs * 0.85;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: circle,
            height: circle,
            decoration: BoxDecoration(color: source.softColor(context), shape: BoxShape.circle),
            child: Icon(source.icon, size: AppSpacing.iconSm, color: source.color(context)),
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(title.toUpperCase(), style: context.text.sectionLabel.copyWith(color: source.color(context))),
          ),
          _CountChip(count: count, color: source.color(context)),
        ],
      ),
    );
  }
}

/// Small coloured count next to a section title.
class _CountChip extends StatelessWidget {
  const _CountChip({required this.count, required this.color});

  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
      child: Text('$count', style: context.text.tiny.copyWith(color: AppColors.textOnDark)),
    );
  }
}
