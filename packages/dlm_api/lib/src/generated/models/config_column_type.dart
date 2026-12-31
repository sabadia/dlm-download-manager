// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

/// Kind of value, which also picks the editor.
@JsonEnum()
enum ConfigColumnType {
  @JsonValue('string')
  string('string'),
  @JsonValue('boolean')
  boolean('boolean'),
  @JsonValue('integer')
  integer('integer'),
  @JsonValue('duration')
  duration('duration'),
  @JsonValue('stringList')
  stringList('stringList'),
  @JsonValue('code')
  code('code'),
  @JsonValue('list')
  list('list'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const ConfigColumnType(this.json);

  factory ConfigColumnType.fromJson(String json) =>
      values.firstWhere((e) => e.json == json, orElse: () => $unknown);

  final String? json;

  @override
  String toString() => json?.toString() ?? super.toString();

  /// Returns all defined enum values excluding the $unknown value.
  static List<ConfigColumnType> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
