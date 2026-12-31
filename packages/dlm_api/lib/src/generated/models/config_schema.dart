// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'config_field.dart';

part 'config_schema.g.dart';

@JsonSerializable()
class ConfigSchema {
  const ConfigSchema({required this.fields});

  factory ConfigSchema.fromJson(Map<String, Object?> json) =>
      _$ConfigSchemaFromJson(json);

  /// The settings, in the order to show them.
  final List<ConfigField>? fields;

  Map<String, Object?> toJson() => _$ConfigSchemaToJson(this);
}
