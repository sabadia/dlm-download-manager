// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'config_column.dart';
import 'config_field_type.dart';

part 'config_field.g.dart';

@JsonSerializable()
class ConfigField {
  const ConfigField({
    required this.key,
    required this.type,
    this.defaultValue,
    this.description,
    this.fields,
    this.label,
    this.requiredValue,
  });

  factory ConfigField.fromJson(Map<String, Object?> json) =>
      _$ConfigFieldFromJson(json);

  /// Value used when none is stored.
  /// The name has been replaced because it contains a keyword. Original name: `default`.
  @JsonKey(name: 'default')
  final dynamic defaultValue;

  /// Help text.
  final String? description;

  /// The fields of each item of a list.
  final List<ConfigColumn>? fields;

  /// Name of the value in the settings object.
  final String key;

  /// Shown next to the editor; the key when empty.
  final String? label;

  /// The value must be set and not empty.
  /// The name has been replaced because it contains a keyword. Original name: `required`.
  @JsonKey(name: 'required')
  final bool? requiredValue;

  /// Kind of value, which also picks the editor.
  final ConfigFieldType type;

  Map<String, Object?> toJson() => _$ConfigFieldToJson(this);
}
