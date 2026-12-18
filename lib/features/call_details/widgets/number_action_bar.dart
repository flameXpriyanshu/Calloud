import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_spacing.dart';
import '../../blocking/bloc/blocked_numbers_cubit.dart';
import '../../blocking/helpers/block_flow.dart';
import '../helpers/number_actions.dart';

/// Round buttons in two rows of three: Call, Message, WhatsApp, then Copy, Contact and Block / Unblock.
/// Colours follow one rule across the app: green calls, red blocks, theme purple for everything else.
class NumberActionBar extends StatelessWidget {
  const NumberActionBar({super.key, required this.number, this.name});

  final String number;

  /// Saved contact name; without one the Contact button offers to save the number.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final isBlocked = context.select<BlockedNumbersCubit, bool>((c) => c.state.isBlocked(number));
    final saved = name != null && name!.trim().isNotEmpty;
    final buttons = <Widget>[
      _ActionButton(
        icon: Icons.call_rounded,
        label: AppStrings.actionCall,
        color: AppColors.accept,
        background: context.palette.acceptSoft,
        onTap: () => NumberActions.call(context, number),
      ),
      _ActionButton(
        icon: Icons.sms_rounded,
        label: AppStrings.actionMessage,
        color: context.palette.accent,
        background: context.palette.primarySoft,
        onTap: () => NumberActions.message(context, number),
      ),
      _ActionButton(
        icon: Icons.chat_rounded,
        label: AppStrings.actionWhatsApp,
        color: context.palette.accent,
        background: context.palette.primarySoft,
        onTap: () => NumberActions.whatsApp(context, number, name: name),
      ),
      _ActionButton(
        icon: Icons.copy_rounded,
        label: AppStrings.actionCopy,
        color: context.palette.accent,
        background: context.palette.primarySoft,
        onTap: () => NumberActions.copy(context, number),
      ),
      _ActionButton(
        icon: saved ? Icons.person_rounded : Icons.person_add_alt_1_rounded,
        label: saved ? AppStrings.actionOpenContact : AppStrings.actionAddContact,
        color: context.palette.accent,
        background: context.palette.primarySoft,
        onTap: () => NumberActions.openContact(context, number),
      ),
      _ActionButton(
        icon: isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
        label: isBlocked ? AppStrings.unblock : AppStrings.block,
        color: isBlocked ? context.palette.accent : AppColors.reject,
        background: isBlocked ? context.palette.primarySoft : context.palette.rejectSoft,
        onTap: () => isBlocked
            ? BlockFlow.unblock(context, number: number, name: name)
            : BlockFlow.block(context, number: number, name: name),
      ),
    ];
    // Two rows of three, so every label fits on one line on any phone.
    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
        child: Column(
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: buttons.sublist(0, 3)),
            SizedBox(height: AppSpacing.md),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: buttons.sublist(3)),
          ],
        ),
      ),
    );
  }
}

/// One round coloured button with its label underneath.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                Container(
                  width: AppSpacing.actionCircle,
                  height: AppSpacing.actionCircle,
                  decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                  child: Icon(icon, color: color, size: AppSpacing.iconMd),
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.text.caption.copyWith(color: context.palette.textPrimary, fontWeight: AppFonts.medium),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
