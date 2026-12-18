import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_queue.dart';
import '../../../core/utils/load_status.dart';
import '../../../core/utils/phone_number_utils.dart';
import '../../../data/models/blocked_number.dart';
import '../../../data/repositories/phone_data_repositories.dart';

/// Result of a block or unblock action.
enum BlockActionResult { success, notDefaultApp, failed }

/// The block list, shared by the call history and the Settings screen.
class BlockedNumbersState extends Equatable {
  BlockedNumbersState({this.status = LoadStatus.initial, this.items = const []})
    : _keys = {for (final item in items) PhoneNumberUtils.matchKey(item.e164 ?? item.number)}
        ..addAll(items.map((i) => PhoneNumberUtils.matchKey(i.number)));

  final LoadStatus status;
  final List<BlockedNumber> items;

  // Comparison keys so "+91 98765 43210" and "09876543210" count as the same number.
  final Set<String> _keys;

  /// True if this number is on the block list.
  bool isBlocked(String number) {
    final key = PhoneNumberUtils.matchKey(number);
    return key.isNotEmpty && _keys.contains(key);
  }

  @override
  List<Object?> get props => [status, items];
}

/// Single source of truth for blocked numbers; every change reloads the list from Android.
class BlockedNumbersCubit extends Cubit<BlockedNumbersState> {
  BlockedNumbersCubit(this._repository) : super(BlockedNumbersState());

  final BlockRepository _repository;
  final LoadQueue _loads = LoadQueue();

  /// Reloads the list; a reload asked for meanwhile runs right after, so the newest list always shows.
  Future<void> load() => _loads.run(_loadOnce);

  Future<void> _loadOnce() async {
    if (isClosed) return;
    if (state.items.isEmpty) emit(BlockedNumbersState(status: LoadStatus.loading));
    try {
      final items = await _repository.fetch();
      if (!isClosed) emit(BlockedNumbersState(status: LoadStatus.ready, items: items));
    } on PermissionDeniedException {
      if (!isClosed) emit(BlockedNumbersState(status: LoadStatus.permissionDenied));
    } catch (_) {
      if (!isClosed) emit(BlockedNumbersState(status: LoadStatus.failure, items: state.items));
    }
  }

  Future<BlockActionResult> block(String number) => _change(() => _repository.block(number));

  Future<BlockActionResult> unblock(String number) => _change(() => _repository.unblock(number));

  // Runs the change, then reloads so every screen shows the real list straight away.
  Future<BlockActionResult> _change(Future<bool> Function() action) async {
    try {
      final ok = await action();
      await load();
      return ok ? BlockActionResult.success : BlockActionResult.failed;
    } on PermissionDeniedException {
      return BlockActionResult.notDefaultApp;
    } catch (_) {
      return BlockActionResult.failed;
    }
  }
}
