import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/call_models.dart';
import '../../incoming_call/helpers/caller_display.dart';
import '../helpers/call_status_text.dart';

/// Small bar for each other call, showing its real state ("On hold: Rahul" only when it really is on hold).
class HeldCallsStrip extends StatelessWidget {
  const HeldCallsStrip({super.key, required this.calls, required this.onTap});

  final List<PhoneCall> calls;
  final ValueChanged<PhoneCall> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final call in calls)
          Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: AppColors.callButton,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                onTap: () => onTap(call),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(
                        call.isOnHold ? Icons.phone_paused_rounded : Icons.phone_in_talk_rounded,
                        color: call.isOnHold ? AppColors.warning : AppColors.accept,
                        size: AppSpacing.iconMd,
                      ),
                      SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          _label(call),
                          style: context.text.callButtonLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(Icons.swap_vert_rounded, color: AppColors.textOnDarkSoft, size: AppSpacing.iconMd),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// "On hold: Rahul" for a held call, otherwise the name with its real state, e.g. "Rahul · Calling…".
  static String _label(PhoneCall call) {
    final who = CallerDisplay.forPhoneCall(call).title;
    if (call.isOnHold) return AppStrings.onHoldWith(who);
    return AppStrings.otherCallWith(who, CallStatusText.of(call) ?? AppStrings.statusInCall);
  }
}
