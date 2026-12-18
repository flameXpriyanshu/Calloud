import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/load_status.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/app_loader.dart';
import '../../blocking/bloc/blocked_numbers_cubit.dart';
import '../../blocking/helpers/block_flow.dart';
import '../widgets/add_blocked_number_dialog.dart';
import '../widgets/blocked_number_tile.dart';

/// Dedicated list of blocked contacts and numbers, each with an Unblock button.
class BlockedNumbersScreen extends StatelessWidget {
  const BlockedNumbersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.blockedNumbersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addNumber(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text(AppStrings.blockANumber),
      ),
      body: BlocBuilder<BlockedNumbersCubit, BlockedNumbersState>(
        builder: (context, state) {
          if (state.status == LoadStatus.loading || state.status == LoadStatus.initial) {
            return const AppLoader();
          }
          if (state.status == LoadStatus.permissionDenied) {
            return const EmptyStateView(icon: Icons.lock_outline_rounded, title: AppStrings.blockNotDefaultApp);
          }
          if (state.items.isEmpty) {
            return const EmptyStateView(
              icon: Icons.verified_user_outlined,
              title: AppStrings.noBlockedNumbers,
              message: AppStrings.noBlockedNumbersHint,
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<BlockedNumbersCubit>().load(),
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 96.h),
              itemCount: state.items.length,
              separatorBuilder: (_, _) => SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = state.items[index];
                return BlockedNumberTile(
                  item: item,
                  onUnblock: () => BlockFlow.unblock(context, number: item.number, name: item.name),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _addNumber(BuildContext context) async {
    final number = await showAddBlockedNumberDialog(context);
    if (number == null || !context.mounted) return;
    await BlockFlow.block(context, number: number);
  }
}
