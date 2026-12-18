import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_queue.dart';
import '../../../core/utils/load_status.dart';
import '../../../data/models/contact.dart';
import '../../../data/repositories/phone_data_repositories.dart';
import '../helpers/contact_search.dart';

/// All contacts, the search text, and the contacts that match it.
class ContactsState extends Equatable {
  const ContactsState({this.status = LoadStatus.initial, this.all = const [], this.query = ''});

  final LoadStatus status;
  final List<Contact> all;
  final String query;

  /// Contacts that match the search box.
  List<Contact> get visible => ContactSearch.filter(all, query);

  /// Starred contacts, shown at the top while nothing is being searched.
  List<Contact> get favourites => query.trim().isEmpty ? all.where((c) => c.starred).toList() : const [];

  ContactsState copyWith({LoadStatus? status, List<Contact>? all, String? query}) =>
      ContactsState(status: status ?? this.status, all: all ?? this.all, query: query ?? this.query);

  @override
  List<Object?> get props => [status, all, query];
}

/// Loads contacts and filters them as the user types.
class ContactsCubit extends Cubit<ContactsState> {
  ContactsCubit(this._repository) : super(const ContactsState());

  final ContactsRepository _repository;
  final LoadQueue _loads = LoadQueue();

  /// Reloads the contacts; a reload asked for meanwhile runs right after, so a saved contact always shows up.
  Future<void> load() => _loads.run(_loadOnce);

  Future<void> _loadOnce() async {
    if (isClosed) return;
    if (state.all.isEmpty) emit(state.copyWith(status: LoadStatus.loading));
    try {
      final contacts = await _repository.fetch();
      if (!isClosed) emit(state.copyWith(status: LoadStatus.ready, all: contacts));
    } on PermissionDeniedException {
      if (!isClosed) emit(state.copyWith(status: LoadStatus.permissionDenied));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: LoadStatus.failure));
    }
  }

  void search(String query) => emit(state.copyWith(query: query));
}
