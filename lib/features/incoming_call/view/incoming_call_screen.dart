import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../call/bloc/call_cubit.dart';
import '../../call/bloc/call_state.dart';
import '../../call/bloc/in_call_ui_cubit.dart';
import '../../call/widgets/call_bubbles.dart';
import '../helpers/caller_display.dart';
import '../widgets/caller_header.dart';
import '../widgets/quick_reply_sheet.dart';
import '../widgets/round_call_button.dart';
import '../widgets/swipe_to_answer.dart';

/// Full-screen incoming call (phone or WhatsApp): swipe, tap Answer or press Volume Up to answer.
/// Hide puts the screen away while the call keeps ringing; Silence stops the ringtone only;
/// Message declines a phone call with a text.
class IncomingCallScreen extends StatelessWidget {
  const IncomingCallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CallCubit, CallState>(
      builder: (context, state) {
        final phoneCall = state.ringingCall;
        final whatsApp = phoneCall == null ? state.whatsAppCall : null;
        if (phoneCall == null && whatsApp == null) return const SizedBox.shrink();

        final isWhatsApp = whatsApp != null;
        final display = isWhatsApp ? CallerDisplay.forWhatsApp(whatsApp) : CallerDisplay.forPhoneCall(phoneCall!);
        final waiting = state.isCallWaiting;
        final label = isWhatsApp
            ? (whatsApp.isVideo ? AppStrings.incomingWhatsAppVideoCall : AppStrings.incomingWhatsAppCall)
            : (waiting ? AppStrings.callWaiting : AppStrings.incomingPhoneCall);
        final cubit = context.read<CallCubit>();
        final canReply = phoneCall != null && !phoneCall.isPrivate && phoneCall.number.isNotEmpty;

        return CallBackdrop(
          colors: isWhatsApp
              ? const [AppColors.whatsAppBackgroundTop, AppColors.whatsAppBackgroundBottom]
              : const [AppColors.callBackgroundTop, AppColors.callBackgroundBottom],
          child: SafeArea(
            // Fills the screen; scrolls only if a small screen or very large text cannot fit everything.
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
                      child: Column(
                        children: [
                          SizedBox(height: AppSpacing.xxl),
                          CallerHeader(
                            display: display,
                            status: _CallKindLabel(label: label, isWhatsApp: isWhatsApp),
                            pulse: CallerPulse.ripple,
                            pulseColor: isWhatsApp ? AppColors.whatsApp : AppColors.textOnDark,
                          ),
                          const Spacer(),
                          // Low on the screen: Android's own call banner can cover the top of it.
                          _SecondaryActions(
                            canHide: InCallUiCubit.canHideRinging(state),
                            silence: phoneCall == null
                                ? _SilenceState.unavailable
                                : (phoneCall.isSilenced ? _SilenceState.silenced : _SilenceState.ringing),
                            onReply: canReply ? () => _replyWithMessage(context, phoneCall.id) : null,
                          ),
                          SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            height: SwipeToAnswer.trackHeight,
                            child: SwipeToAnswer(
                              key: ValueKey('swipe-${phoneCall?.id ?? whatsApp?.id}'),
                              onAnswered: cubit.answerRinging,
                            ),
                          ),
                          SizedBox(height: AppSpacing.sm),
                          Text(AppStrings.volumeUpHint, style: context.text.callStatus),
                          SizedBox(height: AppSpacing.xl),
                          if (waiting) _WaitingActions(cubit: cubit) else _StandardActions(cubit: cubit),
                          SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Picks a text, then declines the call and sends it.
  Future<void> _replyWithMessage(BuildContext context, String callId) async {
    final cubit = context.read<CallCubit>();
    final message = await showQuickReplySheet(context, callId: callId);
    if (message != null && cubit.state.ringingCall?.id == callId) await cubit.rejectRingingWithMessage(message);
  }
}

/// Whether the Silence pill is shown, and whether the ringtone was already stopped.
enum _SilenceState { unavailable, ringing, silenced }

/// Hide (put the screen away, the call keeps ringing), Silence (stop the ringtone only) and
/// Message (decline with a text), as soft pills.
class _SecondaryActions extends StatelessWidget {
  const _SecondaryActions({required this.canHide, required this.silence, required this.onReply});

  final bool canHide;
  final _SilenceState silence;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: AppColors.textOnDark,
      backgroundColor: AppColors.callButton,
      side: BorderSide.none,
      textStyle: context.text.button,
      disabledForegroundColor: AppColors.textOnDarkSoft,
      disabledBackgroundColor: AppColors.callButton,
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: [
        if (canHide)
          OutlinedButton.icon(
            style: style,
            onPressed: context.read<InCallUiCubit>().hideIncoming,
            icon: Icon(Icons.keyboard_arrow_down_rounded, size: AppSpacing.iconMd),
            label: const Text(AppStrings.hideIncoming),
          ),
        if (silence != _SilenceState.unavailable)
          OutlinedButton.icon(
            style: style,
            onPressed: silence == _SilenceState.ringing ? context.read<CallCubit>().silenceRinging : null,
            icon: Icon(
              silence == _SilenceState.ringing ? Icons.notifications_off_outlined : Icons.volume_off_rounded,
              size: AppSpacing.iconSm,
            ),
            label: Text(silence == _SilenceState.ringing ? AppStrings.silenceRinging : AppStrings.silenced),
          ),
        if (onReply != null)
          OutlinedButton.icon(
            style: style,
            onPressed: onReply,
            icon: Icon(Icons.sms_outlined, size: AppSpacing.iconSm),
            label: const Text(AppStrings.replyWithMessage),
          ),
      ],
    );
  }
}

/// "Incoming phone call" / "Incoming WhatsApp call" with a matching icon.
class _CallKindLabel extends StatelessWidget {
  const _CallKindLabel({required this.label, required this.isWhatsApp});

  final String label;
  final bool isWhatsApp;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isWhatsApp ? Icons.chat_rounded : Icons.phone_in_talk_rounded,
          color: isWhatsApp ? AppColors.whatsApp : AppColors.textOnDarkSoft,
          size: AppSpacing.iconSm,
        ),
        SizedBox(width: AppSpacing.sm),
        Text(label, style: context.text.callStatus),
      ],
    );
  }
}

/// Reject and Answer buttons.
class _StandardActions extends StatelessWidget {
  const _StandardActions({required this.cubit});

  final CallCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        RoundCallButton(
          icon: Icons.call_end_rounded,
          color: AppColors.reject,
          label: AppStrings.reject,
          onPressed: cubit.rejectRinging,
        ),
        RoundCallButton(
          icon: Icons.call_rounded,
          color: AppColors.accept,
          label: AppStrings.answer,
          onPressed: cubit.answerRinging,
        ),
      ],
    );
  }
}

/// Call waiting: Reject, End & Answer, Hold & Answer.
class _WaitingActions extends StatelessWidget {
  const _WaitingActions({required this.cubit});

  final CallCubit cubit;

  @override
  Widget build(BuildContext context) {
    // Equal thirds, so long labels wrap onto two lines instead of running off a narrow screen.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: RoundCallButton(
            icon: Icons.call_end_rounded,
            color: AppColors.reject,
            label: AppStrings.reject,
            onPressed: cubit.rejectRinging,
          ),
        ),
        Expanded(
          child: RoundCallButton(
            icon: Icons.swap_calls_rounded,
            color: AppColors.warning,
            label: AppStrings.endAndAnswer,
            onPressed: cubit.endCurrentAndAnswer,
          ),
        ),
        Expanded(
          child: RoundCallButton(
            icon: Icons.phone_paused_rounded,
            color: AppColors.accept,
            label: AppStrings.holdAndAnswer,
            onPressed: cubit.answerRinging,
          ),
        ),
      ],
    );
  }
}
