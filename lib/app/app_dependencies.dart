import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/tts_service.dart';
import '../data/platform/native_calls_api.dart';
import '../data/platform/native_data_api.dart';
import '../data/platform/native_system_api.dart';
import '../data/repositories/call_repository.dart';
import '../data/repositories/phone_data_repositories.dart';
import '../data/repositories/system_repositories.dart';

/// Creates every service and repository once, so the whole app shares the same instances.
class AppDependencies {
  AppDependencies._({
    required this.callRepository,
    required this.callLogRepository,
    required this.phoneDataChanges,
    required this.contactsRepository,
    required this.blockRepository,
    required this.missedCallRepository,
    required this.setupRepository,
    required this.announcementAudioRepository,
    required this.navigationRepository,
    required this.phoneActionsRepository,
    required this.settingsRepository,
    required this.ttsService,
  });

  /// Builds the real (Android-backed) dependencies.
  factory AppDependencies.create(SharedPreferences prefs) {
    final calls = NativeCallsApi();
    final data = NativeDataApi();
    final system = NativeSystemApi();
    return AppDependencies._(
      callRepository: CallRepository(calls),
      callLogRepository: CallLogRepository(data),
      phoneDataChanges: PhoneDataChanges(data),
      contactsRepository: ContactsRepository(data),
      blockRepository: BlockRepository(data),
      missedCallRepository: MissedCallRepository(data),
      setupRepository: SetupRepository(system),
      announcementAudioRepository: AnnouncementAudioRepository(system),
      navigationRepository: NavigationRepository(system),
      phoneActionsRepository: PhoneActionsRepository(system, data),
      settingsRepository: SettingsRepository(prefs),
      ttsService: TtsService()..warmUp(),
    );
  }

  final CallRepository callRepository;
  final CallLogRepository callLogRepository;
  final PhoneDataChanges phoneDataChanges;
  final ContactsRepository contactsRepository;
  final BlockRepository blockRepository;
  final MissedCallRepository missedCallRepository;
  final SetupRepository setupRepository;
  final AnnouncementAudioRepository announcementAudioRepository;
  final NavigationRepository navigationRepository;
  final PhoneActionsRepository phoneActionsRepository;
  final SettingsRepository settingsRepository;
  final TtsService ttsService;
}
