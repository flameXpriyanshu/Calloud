import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../data/models/contact.dart';
import '../../../data/repositories/call_repository.dart';
import '../../../data/repositories/system_repositories.dart';
import '../../call_details/helpers/number_actions.dart';
import '../../call_logs/bloc/call_logs_cubit.dart';
import '../../contacts/bloc/contacts_cubit.dart';
import '../bloc/dialer_cubit.dart';
import '../helpers/dialer_suggestions.dart';
import '../widgets/dial_pad.dart';

/// Keypad tab: type a number and call it. Matching contacts appear under the number as you type;
/// a long press on the number area pastes a copied number.
class DialerScreen extends StatelessWidget {
  const DialerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPress: () => _paste(context),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: BlocBuilder<DialerCubit, String>(
                    builder: (context, number) => number.isEmpty
                        ? const Center(
                            child: FittedBox(fit: BoxFit.scaleDown, child: _DialerWelcome()),
                          )
                        : _TypedNumber(number: number),
                  ),
                ),
              ),
            ),
            DialPad(onKey: context.read<DialerCubit>().press),
            SizedBox(height: AppSpacing.lg),
            const _DialerActions(),
            SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  // Puts a copied phone number on the keypad, ready to call.
  Future<void> _paste(BuildContext context) async {
    final number = await context.read<PhoneActionsRepository>().pastedNumber();
    if (!context.mounted) return;
    if (number.isEmpty) {
      AppSnackBar.show(context, AppStrings.nothingToPaste);
      return;
    }
    HapticFeedback.selectionClick();
    context.read<DialerCubit>().setNumber(number);
  }
}

/// Shown while nothing is typed: the app logo, its name and a hint.
class _DialerWelcome extends StatelessWidget {
  const _DialerWelcome();

  @override
  Widget build(BuildContext context) {
    final canRedial = context.select<CallLogsCubit, bool>((c) => DialerSuggestions.lastDialed(c.state.entries) != null);
    final hintStyle = context.text.bodySecondary.copyWith(color: context.palette.textMuted);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(size: 88.r),
        SizedBox(height: AppSpacing.md),
        Text(AppStrings.appName, style: context.text.title),
        SizedBox(height: AppSpacing.xxs),
        Text(AppStrings.dialerHint, style: hintStyle),
        if (canRedial) Text(AppStrings.dialerRedialHint, style: context.text.caption),
      ],
    );
  }
}

/// The typed number, the saved name when it belongs to a contact, otherwise contacts that match.
class _TypedNumber extends StatelessWidget {
  const _TypedNumber({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    final contacts = context.select<ContactsCubit, List<Contact>>((c) => c.state.all);
    final savedName = DialerSuggestions.exactName(contacts, number);
    final suggestions = savedName == null ? DialerSuggestions.find(contacts, number) : const <DialerSuggestion>[];
    final canSave = savedName == null && PhoneNumberUtils.digits(number).length >= 3;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(number, style: context.text.dialNumber),
        ),
        if (savedName != null)
          Text(
            savedName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.subtitle.copyWith(color: context.palette.accent),
          ),
        if (canSave)
          TextButton.icon(
            onPressed: () => NumberActions.openContact(context, number),
            icon: Icon(Icons.person_add_alt_1_rounded, size: AppSpacing.iconSm),
            label: const Text(AppStrings.addToContacts),
          ),
        if (suggestions.isNotEmpty)
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.only(top: AppSpacing.sm),
              children: [for (final s in suggestions) _SuggestionRow(suggestion: s)],
            ),
          ),
      ],
    );
  }
}

/// A matching contact; tapping it puts their number on the keypad, ready to call.
class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion});

  final DialerSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: () => context.read<DialerCubit>().setNumber(suggestion.number),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          child: Row(
            children: [
              AppAvatar(name: suggestion.name, size: AppSpacing.avatarXs),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(suggestion.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodyMedium),
                    Text(PhoneNumberUtils.format(suggestion.number), style: context.text.listSubtitle),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Green call button with a delete key beside it.
class _DialerActions extends StatelessWidget {
  const _DialerActions();

  @override
  Widget build(BuildContext context) {
    final hasNumber = context.select<DialerCubit, bool>((c) => c.state.isNotEmpty);
    final lastDialed = context.select<CallLogsCubit, String?>((c) => DialerSuggestions.lastDialed(c.state.entries));
    final side = 74.r;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SizedBox(width: side),
        SizedBox(
          width: side,
          height: side,
          child: FloatingActionButton(
            heroTag: 'dial',
            elevation: 0,
            backgroundColor: AppColors.accept,
            shape: const CircleBorder(),
            // With nothing typed, Call brings back the last number called (tap again to call it).
            onPressed: hasNumber
                ? () => _call(context)
                : (lastDialed == null ? null : () => context.read<DialerCubit>().setNumber(lastDialed)),
            child: Icon(Icons.call_rounded, color: Colors.white, size: AppSpacing.iconLg),
          ),
        ),
        SizedBox(
          width: side,
          child: hasNumber
              ? GestureDetector(
                  onLongPress: context.read<DialerCubit>().clear,
                  child: IconButton(
                    onPressed: context.read<DialerCubit>().backspace,
                    icon: Icon(
                      Icons.backspace_outlined,
                      size: AppSpacing.iconMd,
                      semanticLabel: AppStrings.deleteDigit,
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  Future<void> _call(BuildContext context) async {
    final result = await context.read<DialerCubit>().call();
    if (!context.mounted || result == null || result == PlaceCallResult.success) return;
    AppSnackBar.show(
      context,
      result == PlaceCallResult.permissionDenied ? AppStrings.permissionMissing : AppStrings.somethingWentWrong,
      isError: true,
    );
  }
}
