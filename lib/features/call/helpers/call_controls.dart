import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../data/models/call_models.dart';
import '../bloc/call_cubit.dart';
import '../bloc/call_state.dart';
import '../bloc/in_call_ui_cubit.dart';

/// Description of one in-call button (icon, label, on/off look and what it does).
class CallControl {
  const CallControl({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool enabled;
}

/// Builds the list of in-call buttons for the current call situation.
class CallControlsBuilder {
  CallControlsBuilder._();

  static List<CallControl> build({
    required CallState calls,
    required PhoneCall call,
    required CallCubit callCubit,
    required InCallUiCubit uiCubit,
    required VoidCallback onAddCall,
    required bool keypadVisible,
  }) {
    final connected = call.isActive || call.isOnHold;
    // Keypad also works while the call is still ringing out, e.g. to press # and skip an operator's pre-call message.
    final canUseKeypad = connected || call.status == CallStatus.dialing || call.status == CallStatus.connecting;
    final hasSecondCall = calls.secondaryCalls.isNotEmpty;
    final audio = calls.audio;
    return [
      CallControl(
        icon: audio.muted ? Icons.mic_off_rounded : Icons.mic_none_rounded,
        label: AppStrings.mute,
        active: audio.muted,
        onTap: callCubit.toggleMute,
      ),
      CallControl(
        icon: Icons.dialpad_rounded,
        label: AppStrings.keypad,
        active: keypadVisible,
        enabled: canUseKeypad,
        onTap: uiCubit.toggleKeypad,
      ),
      CallControl(
        icon: Icons.volume_up_rounded,
        label: AppStrings.speaker,
        active: audio.isSpeakerOn,
        onTap: callCubit.toggleSpeaker,
      ),
      if (audio.supportsBluetooth)
        CallControl(
          icon: Icons.bluetooth_audio_rounded,
          label: AppStrings.bluetooth,
          active: audio.route == AudioRoute.bluetooth,
          onTap: callCubit.toggleBluetooth,
        ),
      // Works like Mute/Speaker: lit up and reading "On hold" while held (tap again to resume). It answers the tap
      // at once ("Holding…"/"Resuming…") and settles when the network confirms.
      CallControl(
        icon: Icons.pause_rounded,
        label: _holdLabel(calls, call),
        active: calls.showsHeld(call),
        enabled: connected && call.canHold,
        onTap: () => callCubit.toggleHold(call),
      ),
      CallControl(icon: Icons.add_call, label: AppStrings.addCall, enabled: connected, onTap: onAddCall),
      if (hasSecondCall) CallControl(icon: Icons.swap_vert_rounded, label: AppStrings.swap, onTap: callCubit.swap),
      // While the network joins the calls (it can take several seconds) the button reads "Merging…" and is paused.
      if (hasSecondCall)
        CallControl(
          icon: Icons.call_merge_rounded,
          label: call.isMerging ? AppStrings.merging : AppStrings.merge,
          active: call.isMerging,
          enabled: !call.isMerging && (call.canMerge || calls.secondaryCalls.any((c) => c.canMerge)),
          onTap: callCubit.merge,
        ),
    ];
  }

  static String _holdLabel(CallState calls, PhoneCall call) {
    if (calls.isHoldPending(call)) return calls.showsHeld(call) ? AppStrings.holding : AppStrings.resuming;
    return call.isOnHold ? AppStrings.statusOnHold : AppStrings.hold;
  }
}
