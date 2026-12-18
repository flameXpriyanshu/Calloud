import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/setup_status.dart';
import '../../../data/repositories/system_repositories.dart';

/// Permission status plus whether the user has finished the setup screen once.
class SetupState extends Equatable {
  const SetupState({this.status = const SetupStatus(), this.isLoading = true, this.setupSeen = false});

  final SetupStatus status;
  final bool isLoading;
  final bool setupSeen;

  /// Show the main app only when the required permissions are in place and setup was seen.
  bool get canUseApp => status.requiredGranted && setupSeen;

  SetupState copyWith({SetupStatus? status, bool? isLoading, bool? setupSeen}) => SetupState(
    status: status ?? this.status,
    isLoading: isLoading ?? this.isLoading,
    setupSeen: setupSeen ?? this.setupSeen,
  );

  @override
  List<Object?> get props => [status, isLoading, setupSeen];
}

/// Checks and asks for everything the dialer needs to work.
class SetupCubit extends Cubit<SetupState> {
  SetupCubit({required SetupRepository repository, required SettingsRepository settings})
    : _repository = repository,
      _settings = settings,
      super(SetupState(setupSeen: settings.setupSeen));

  final SetupRepository _repository;
  final SettingsRepository _settings;

  /// Reads the latest status (called at start-up and every time the app comes back to front).
  Future<void> refresh() async {
    try {
      final status = await _repository.status();
      if (!isClosed) emit(state.copyWith(status: status, isLoading: false));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> requestDefaultDialer() async {
    await _repository.requestDefaultDialer();
    await refresh();
  }

  Future<void> requestPermissions() async {
    final status = await _repository.requestPermissions();
    if (!isClosed) emit(state.copyWith(status: status));
  }

  Future<void> openNotificationAccess() => _repository.openNotificationAccess();

  Future<void> openOverlaySettings() => _repository.openOverlaySettings();
  Future<void> openFullScreenSettings() => _repository.openFullScreenSettings();
  Future<void> openAppSettings() => _repository.openAppSettings();

  /// The user pressed Continue on the setup screen.
  Future<void> finishSetup() async {
    if (!state.status.requiredGranted) return;
    await _settings.markSetupSeen();
    emit(state.copyWith(setupSeen: true));
  }
}
