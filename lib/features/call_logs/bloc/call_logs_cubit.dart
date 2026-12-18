import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_queue.dart';
import '../../../core/utils/load_status.dart';
import '../../../data/models/call_log_entry.dart';
import '../../../data/models/whatsapp_call_entry.dart';
import '../../../data/repositories/phone_data_repositories.dart';
import '../helpers/call_log_filters.dart';

export '../helpers/call_log_filters.dart' show CallLogFilter;

/// Which history the Recents tab shows: regular phone calls or WhatsApp calls.
enum CallHistorySource { phone, whatsApp }

/// The call history (phone and WhatsApp, kept apart) and how far loading got.
class CallLogsState extends Equatable {
  const CallLogsState({
    this.status = LoadStatus.initial,
    this.entries = const [],
    this.whatsAppEntries = const [],
    this.source = CallHistorySource.phone,
    this.filter = CallLogFilter.all,
    this.whatsAppFilter = CallLogFilter.all,
  });

  final LoadStatus status;

  /// Regular phone calls from Android's call history.
  final List<CallLogEntry> entries;

  /// WhatsApp calls the app saw ring.
  final List<WhatsAppCallEntry> whatsAppEntries;

  /// The list currently on screen.
  final CallHistorySource source;

  /// Which phone calls are listed (all, missed, incoming or outgoing).
  final CallLogFilter filter;

  /// Which WhatsApp calls are listed, with the same choices as phone calls.
  final CallLogFilter whatsAppFilter;

  /// The phone calls that match the chosen filter.
  List<CallLogEntry> get visibleEntries => CallLogFilters.apply(entries, filter);

  /// The WhatsApp calls that match the chosen WhatsApp filter.
  List<WhatsAppCallEntry> get visibleWhatsAppEntries => WhatsAppCallFilters.apply(whatsAppEntries, whatsAppFilter);

  CallLogsState copyWith({
    LoadStatus? status,
    List<CallLogEntry>? entries,
    List<WhatsAppCallEntry>? whatsAppEntries,
    CallHistorySource? source,
    CallLogFilter? filter,
    CallLogFilter? whatsAppFilter,
  }) => CallLogsState(
    status: status ?? this.status,
    entries: entries ?? this.entries,
    whatsAppEntries: whatsAppEntries ?? this.whatsAppEntries,
    source: source ?? this.source,
    filter: filter ?? this.filter,
    whatsAppFilter: whatsAppFilter ?? this.whatsAppFilter,
  );

  @override
  List<Object?> get props => [status, entries, whatsAppEntries, source, filter, whatsAppFilter];
}

/// Loads the phone's call history and the app's WhatsApp call history, and switches between them.
class CallLogsCubit extends Cubit<CallLogsState> {
  CallLogsCubit(this._repository) : super(const CallLogsState());

  final CallLogRepository _repository;
  final LoadQueue _loads = LoadQueue();

  /// Reloads both lists; old entries stay on screen while new ones load. A reload asked for meanwhile
  /// (e.g. a call just ended) runs right after, so the newest call always shows up.
  Future<void> load() => _loads.run(_loadOnce);

  Future<void> _loadOnce() async {
    if (isClosed) return;
    if (state.entries.isEmpty) emit(state.copyWith(status: LoadStatus.loading));
    final whatsApp = await _loadWhatsApp();
    try {
      final entries = await _repository.fetch();
      if (!isClosed) emit(state.copyWith(status: LoadStatus.ready, entries: entries, whatsAppEntries: whatsApp));
    } on PermissionDeniedException {
      if (!isClosed) {
        emit(state.copyWith(status: LoadStatus.permissionDenied, entries: const [], whatsAppEntries: whatsApp));
      }
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: LoadStatus.failure, whatsAppEntries: whatsApp));
    }
  }

  /// Shows the phone or the WhatsApp history.
  void showSource(CallHistorySource source) {
    if (source != state.source) emit(state.copyWith(source: source));
  }

  /// Lists only missed, incoming or outgoing phone calls, or all of them again.
  void showFilter(CallLogFilter filter) {
    if (filter != state.filter) emit(state.copyWith(filter: filter));
  }

  /// Lists only missed, incoming or outgoing WhatsApp calls, or all of them again.
  void showWhatsAppFilter(CallLogFilter filter) {
    if (filter != state.whatsAppFilter) emit(state.copyWith(whatsAppFilter: filter));
  }

  /// Opens the WhatsApp chat with the caller of this entry.
  Future<WhatsAppOpenResult> openWhatsAppChat(WhatsAppCallEntry entry) => _repository.openWhatsAppChat(entry);

  // The WhatsApp list never blocks the phone list: on any problem the previous WhatsApp entries are kept.
  Future<List<WhatsAppCallEntry>> _loadWhatsApp() async {
    try {
      return await _repository.fetchWhatsApp();
    } catch (_) {
      return state.whatsAppEntries;
    }
  }
}
