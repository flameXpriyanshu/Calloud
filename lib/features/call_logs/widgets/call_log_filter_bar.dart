import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/call_logs_cubit.dart';
import '../helpers/call_log_filters.dart';

/// Filter chips above the history: "All | Missed | Incoming | Outgoing", the same for phone and WhatsApp
/// calls. Each list remembers its own choice.
class CallLogFilterBar extends StatelessWidget {
  const CallLogFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final whatsApp = context.select<CallLogsCubit, bool>((c) => c.state.source == CallHistorySource.whatsApp);
    final selected = context.select<CallLogsCubit, CallLogFilter>(
      (c) => whatsApp ? c.state.whatsAppFilter : c.state.filter,
    );
    final cubit = context.read<CallLogsCubit>();
    return _ChipRow(
      chips: [
        for (final filter in CallLogFilter.values)
          _FilterChip(
            label: CallLogFilters.label(filter),
            selected: filter == selected,
            isMissed: filter == CallLogFilter.missed,
            onTap: () => whatsApp ? cubit.showWhatsAppFilter(filter) : cubit.showFilter(filter),
          ),
      ],
    );
  }
}

/// The chips in one row that scrolls sideways if the screen is narrow.
class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.chips});

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    // Full width and starting at the left edge, so the first chip lines up with the cards below.
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
        child: Row(
          children: [
            for (final chip in chips)
              Padding(
                padding: EdgeInsets.only(right: AppSpacing.sm),
                child: chip,
              ),
          ],
        ),
      ),
    );
  }
}

/// One rounded chip; the chosen one is tinted (red for Missed, the brand colour for the others).
class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.isMissed, required this.onTap});

  final String label;
  final bool selected;
  final bool isMissed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isMissed ? AppColors.reject : context.palette.accent;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      backgroundColor: context.palette.surface,
      selectedColor: isMissed ? context.palette.rejectSoft : context.palette.primarySoft,
      side: BorderSide(color: selected ? color : context.palette.divider),
      shape: const StadiumBorder(),
      labelStyle: context.text.buttonSmall.copyWith(color: selected ? color : context.palette.textSecondary),
    );
  }
}
