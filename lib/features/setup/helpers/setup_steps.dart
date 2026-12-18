import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../bloc/setup_cubit.dart';

/// One row of the setup checklist.
class SetupStep {
  const SetupStep({
    required this.icon,
    required this.title,
    required this.hint,
    required this.done,
    required this.required,
    required this.onAction,
    this.extraHint,
    this.onOpenAppInfo,
  });

  final IconData icon;
  final String title;
  final String hint;
  final String? extraHint;
  final bool done;
  final bool required;
  final VoidCallback onAction;

  /// Shown as an "Open App info" button when Android may have blocked this step.
  final VoidCallback? onOpenAppInfo;
}

/// Builds the setup checklist from the current permission status.
class SetupSteps {
  SetupSteps._();

  static List<SetupStep> build(SetupState state, SetupCubit cubit) {
    final status = state.status;
    // Order: phone, contacts, call history & notification permissions first, then the default Phone app,
    // then display over other apps, full-screen alerts and WhatsApp.
    return [
      SetupStep(
        icon: Icons.contacts_rounded,
        title: AppStrings.stepPermissions,
        hint: AppStrings.stepPermissionsHint,
        done: status.runtimePermissionsGranted,
        required: true,
        onAction: cubit.requestPermissions,
      ),
      SetupStep(
        icon: Icons.phone_android_rounded,
        title: AppStrings.stepDefaultApp,
        hint: AppStrings.stepDefaultAppHint,
        extraHint: AppStrings.restrictedSettingsHint,
        onOpenAppInfo: cubit.openAppSettings,
        done: status.isDefaultDialer,
        required: true,
        onAction: cubit.requestDefaultDialer,
      ),
      SetupStep(
        icon: Icons.layers_rounded,
        title: AppStrings.stepOverlay,
        hint: AppStrings.stepOverlayHint,
        extraHint: status.needsBrandHint ? AppStrings.vivoHint : null,
        done: status.overlayPermission,
        required: false,
        onAction: cubit.openOverlaySettings,
      ),
      SetupStep(
        icon: Icons.fullscreen_rounded,
        title: AppStrings.stepFullScreen,
        hint: AppStrings.stepFullScreenHint,
        done: status.fullScreenIntent,
        required: false,
        onAction: cubit.openFullScreenSettings,
      ),
      // Last, because Android may block it for apps not installed from an app store (see its hint).
      SetupStep(
        icon: Icons.chat_rounded,
        title: AppStrings.stepWhatsApp,
        hint: AppStrings.stepWhatsAppHint,
        extraHint: AppStrings.restrictedSettingsHint,
        onOpenAppInfo: cubit.openAppSettings,
        done: status.notificationAccess,
        required: false,
        onAction: cubit.openNotificationAccess,
      ),
    ];
  }
}
