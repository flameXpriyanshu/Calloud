import 'package:equatable/equatable.dart';

import '../../core/utils/map_reader.dart';

/// A number on the phone's block list.
class BlockedNumber extends Equatable {
  const BlockedNumber({required this.id, required this.number, this.e164, this.name});

  factory BlockedNumber.fromMap(Map<String, dynamic> map) => BlockedNumber(
    id: MapReader.string(map, 'id'),
    number: MapReader.string(map, 'number'),
    e164: MapReader.nullableString(map, 'e164'),
    name: MapReader.nullableString(map, 'name'),
  );

  final String id;
  final String number;

  /// The same number in international format (e.g. +919876543210), when Android knows it.
  final String? e164;

  /// Saved contact name for this number, if any.
  final String? name;

  @override
  List<Object?> get props => [id, number, e164, name];
}
