import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/call_models.dart';
import '../../dialer/widgets/dial_pad.dart';
import '../../home/bloc/home_cubit.dart';
import '../../incoming_call/helpers/caller_display.dart';
import '../../incoming_call/widgets/caller_header.dart';
import '../../incoming_call/widgets/round_call_button.dart';
import '../bloc/call_cubit.dart';
import '../bloc/call_state.dart';
import '../bloc/in_call_ui_cubit.dart';
import '../helpers/call_controls.dart';
import '../helpers/call_status_text.dart';
import '../widgets/call_bubbles.dart';
import '../widgets/call_control_button.dart';
import '../widgets/call_status_line.dart';
import '../widgets/held_calls_strip.dart';
import '../widgets/sim_picker.dart';

/// Screen during a phone call: caller, timer, call controls and the red End button.
class OngoingCallScreen extends StatelessWidget {
  const OngoingCallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final callCubit = context.read<CallCubit>();
    final uiCubit = context.read<InCallUiCubit>();
    return BlocBuilder<CallCubit, CallState>(
      builder: (context, calls) {
        final call = calls.primaryCall;
        if (call == null) return const SizedBox.shrink();
        return BlocBuilder<InCallUiCubit, InCallUiState>(
          builder: (context, ui) {
            final controls = CallControlsBuilder.build(
              calls: calls,
              call: call,
              callCubit: callCubit,
              uiCubit: uiCubit,
              keypadVisible: ui.keypadVisible,
              onAddCall: () {
                // Leave the call screen and open the keypad to dial the second number.
                context.read<HomeCubit>().select(HomeTab.keypad);
                uiCubit.minimize();
              },
            );
            return CallBackdrop(
              colors: const [AppColors.callBackgroundTop, AppColors.callBackgroundBottom],
              child: SafeArea(
                // Same layout on every phone; scrolls instead of cutting off on very small screens or big text.
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight - AppSpacing.md * 2),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                onPressed: call.isEnded ? null : uiCubit.minimize,
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textOnDark,
                                  size: AppSpacing.iconLg,
                                ),
                              ),
                            ),
                            if (ui.keypadVisible)
                              _KeypadHeader(title: CallerDisplay.forPhoneCall(call).title, digits: ui.typedDigits)
                            else
                              CallerHeader(
                                display: CallerDisplay.forPhoneCall(call),
                                status: CallStatusLine(call: call),
                                pulse: _pulseFor(call.status),
                              ),
                            const Spacer(),
                            if (call.status == CallStatus.selectAccount && call.accounts.isNotEmpty)
                              SimPicker(
                                accounts: call.accounts,
                                onSelected: (account) => callCubit.selectSim(call, account),
                              )
                            else if (ui.keypadVisible)
                              // The tone plays while a key is held, like the phone's own keypad.
                              DialPad(
                                dark: true,
                                onKeyDown: (digit) {
                                  uiCubit.addDigit(digit);
                                  callCubit.startDtmf(digit);
                                },
                                onKeyUp: callCubit.stopDtmf,
                              )
                            else ...[
                              if (calls.secondaryCalls.isNotEmpty)
                                HeldCallsStrip(calls: calls.secondaryCalls, onTap: (_) => callCubit.swap()),
                              SizedBox(height: AppSpacing.md),
                              Wrap(
                                alignment: WrapAlignment.center,
                                runSpacing: AppSpacing.lg,
                                children: [for (final control in controls) CallControlButton(control: control)],
                              ),
                            ],
                            SizedBox(height: AppSpacing.xl),
                            if (ui.keypadVisible)
                              TextButton(
                                onPressed: uiCubit.toggleKeypad,
                                child: Text(AppStrings.hideKeypad, style: context.text.callButtonLabel),
                              ),
                            Opacity(
                              opacity: call.isEnded ? 0.4 : 1,
                              child: RoundCallButton(
                                icon: Icons.call_end_rounded,
                                color: AppColors.reject,
                                label: CallStatusText.of(call) == AppStrings.statusEnded ? AppStrings.statusEnded : '',
                                onPressed: () {
                                  if (!call.isEnded) callCubit.hangup(call);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Bubbles ripple while the call is being dialled, glow once connected and stay still on hold or at the end.
CallerPulse _pulseFor(CallStatus status) => switch (status) {
  CallStatus.dialing || CallStatus.connecting || CallStatus.ringing => CallerPulse.ripple,
  CallStatus.active => CallerPulse.glow,
  _ => CallerPulse.still,
};

/// While the keypad is open: caller name and the digits typed so far.
class _KeypadHeader extends StatelessWidget {
  const _KeypadHeader({required this.title, required this.digits});

  final String title;
  final String digits;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(title, style: context.text.callerDetail, maxLines: 1, overflow: TextOverflow.ellipsis),
        SizedBox(height: AppSpacing.md),
        SizedBox(
          height: AppSpacing.xxl,
          child: FittedBox(child: Text(digits, style: context.text.callerName)),
        ),
      ],
    );
  }
}
