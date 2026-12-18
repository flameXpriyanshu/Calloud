import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../incoming_call/helpers/caller_display.dart';
import '../../incoming_call/view/incoming_call_screen.dart';
import '../bloc/call_cubit.dart';
import '../bloc/in_call_ui_cubit.dart';
import 'ongoing_call_screen.dart';

/// The single full-screen call page: shows the incoming screen while ringing, otherwise the in-call screen.
class CallSurfaceScreen extends StatelessWidget {
  const CallSurfaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ringing = context.select<CallCubit, bool>((c) => c.state.hasRingingCall);
    return PopScope(
      canPop: false,
      // Back button: leave an ongoing call running in the background; while ringing, hide the incoming screen
      // (the call keeps ringing). During call waiting it is ignored.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final calls = context.read<CallCubit>().state;
        if (InCallUiCubit.canHideRinging(calls)) {
          context.read<InCallUiCubit>().hideIncoming();
        } else if (!calls.hasRingingCall && calls.hasPhoneCalls) {
          context.read<InCallUiCubit>().minimize();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: ringing
              ? const IncomingCallScreen(key: ValueKey('incoming'))
              : const OngoingCallScreen(key: ValueKey('ongoing')),
        ),
      ),
    );
  }
}

/// Green bar at the top of the app while a call continues in the background, or while a hidden call still rings.
class ReturnToCallBanner extends StatelessWidget {
  const ReturnToCallBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ui = context.watch<InCallUiCubit>().state;
    final calls = context.watch<CallCubit>().state;
    if (!InCallUiCubit.shouldShowReturnBanner(calls, ui)) return const SizedBox.shrink();
    if (!InCallUiCubit.isRingingHidden(calls, ui)) return const _BannerBody(text: AppStrings.returnToCall);
    final phone = calls.ringingCall;
    final whatsApp = phone == null ? calls.whatsAppCall : null;
    final display = whatsApp != null ? CallerDisplay.forWhatsApp(whatsApp) : CallerDisplay.forPhoneCall(phone!);
    return _BannerBody(text: AppStrings.returnToIncomingCall(display.title), ringing: true);
  }
}

class _BannerBody extends StatelessWidget {
  const _BannerBody({required this.text, this.ringing = false});

  final String text;

  /// A hidden incoming call (still ringing) rather than a call in progress.
  final bool ringing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accept,
      child: InkWell(
        onTap: context.read<InCallUiCubit>().restore,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  ringing ? Icons.ring_volume_rounded : Icons.phone_in_talk_rounded,
                  color: AppColors.textOnDark,
                  size: AppSpacing.iconSm,
                ),
                SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.button.copyWith(color: AppColors.textOnDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
