import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/call_source.dart';
import '../bloc/call_logs_cubit.dart';

/// The "Phone | WhatsApp" switch at the top of Recents that keeps the two kinds of calls apart:
/// a soft track with a white tab that slides under the chosen side.
class CallHistorySwitch extends StatelessWidget {
  const CallHistorySwitch({super.key});

  static const Duration _slide = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final source = context.select<CallLogsCubit, CallHistorySource>((c) => c.state.source);
    final isPhone = source == CallHistorySource.phone;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.md),
      child: Container(
        width: double.infinity,
        height: AppSpacing.buttonHeight + AppSpacing.sm,
        padding: EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: context.palette.segmentTrack,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: _slide,
                curve: Curves.easeOutCubic,
                alignment: isPhone ? Alignment.centerLeft : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.palette.segmentThumb,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      boxShadow: [
                        BoxShadow(
                          color: context.palette.softShadow,
                          blurRadius: AppSpacing.sm,
                          offset: Offset(0, AppSpacing.xxs),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _Segment(
                    label: AppStrings.historyPhone,
                    look: CallSource.phone,
                    selected: isPhone,
                    onTap: () => context.read<CallLogsCubit>().showSource(CallHistorySource.phone),
                  ),
                ),
                Expanded(
                  child: _Segment(
                    label: AppStrings.historyWhatsApp,
                    look: CallSource.whatsApp,
                    selected: !isPhone,
                    onTap: () => context.read<CallLogsCubit>().showSource(CallHistorySource.whatsApp),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One side of the switch: the source's icon (in its colour when chosen) and its name.
class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.look, required this.selected, required this.onTap});

  final String label;
  final CallSource look;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                look.icon,
                size: AppSpacing.iconSm,
                color: selected ? look.color(context) : context.palette.textMuted,
              ),
              SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: context.text.buttonSmall.copyWith(
                  color: selected ? context.palette.textPrimary : context.palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
