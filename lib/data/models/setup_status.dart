import 'package:equatable/equatable.dart';

import '../../core/utils/map_reader.dart';

/// What the app is currently allowed to do on this phone.
class SetupStatus extends Equatable {
  const SetupStatus({
    this.isDefaultDialer = false,
    this.phonePermission = false,
    this.callLogPermission = false,
    this.contactsPermission = false,
    this.notificationPermission = false,
    this.notificationAccess = false,
    this.overlayPermission = false,
    this.fullScreenIntent = false,
    this.manufacturer = '',
  });

  factory SetupStatus.fromMap(Map<String, dynamic> map) => SetupStatus(
    isDefaultDialer: MapReader.boolean(map, 'isDefaultDialer'),
    phonePermission: MapReader.boolean(map, 'phonePermission'),
    callLogPermission: MapReader.boolean(map, 'callLogPermission'),
    contactsPermission: MapReader.boolean(map, 'contactsPermission'),
    notificationPermission: MapReader.boolean(map, 'notificationPermission'),
    notificationAccess: MapReader.boolean(map, 'notificationAccess'),
    overlayPermission: MapReader.boolean(map, 'overlayPermission'),
    fullScreenIntent: MapReader.boolean(map, 'fullScreenIntent'),
    manufacturer: MapReader.string(map, 'manufacturer'),
  );

  final bool isDefaultDialer;
  final bool phonePermission;
  final bool callLogPermission;
  final bool contactsPermission;
  final bool notificationPermission;
  final bool notificationAccess;
  final bool overlayPermission;
  final bool fullScreenIntent;
  final String manufacturer;

  /// All normal pop-up permissions are granted.
  bool get runtimePermissionsGranted =>
      phonePermission && callLogPermission && contactsPermission && notificationPermission;

  /// The app cannot work without these.
  bool get requiredGranted => isDefaultDialer && runtimePermissionsGranted;

  /// Phone brands that add their own extra pop-up / lock-screen switches.
  bool get needsBrandHint {
    final brand = manufacturer.toLowerCase();
    return brand.contains('vivo') ||
        brand.contains('iqoo') ||
        brand.contains('oppo') ||
        brand.contains('realme') ||
        brand.contains('xiaomi') ||
        brand.contains('oneplus');
  }

  @override
  List<Object?> get props => [
    isDefaultDialer,
    phonePermission,
    callLogPermission,
    contactsPermission,
    notificationPermission,
    notificationAccess,
    overlayPermission,
    fullScreenIntent,
    manufacturer,
  ];
}
