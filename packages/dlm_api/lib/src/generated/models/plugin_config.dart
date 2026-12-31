// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'config_schema.dart';

part 'plugin_config.g.dart';

@JsonSerializable()
class PluginConfig {
  const PluginConfig({required this.form, required this.values, this.schema});

  factory PluginConfig.fromJson(Map<String, Object?> json) =>
      _$PluginConfigFromJson(json);

  /// A URL to the JSON Schema for this object.
  /// Incorrect name has been replaced. Original name: `$schema`.
  @JsonKey(name: '\$schema')
  final String? schema;

  /// The settings the plugin declares; no fields when it has none.
  final ConfigSchema form;

  /// The current values, with defaults filled in.
  final Map<String, dynamic> values;

  Map<String, Object?> toJson() => _$PluginConfigToJson(this);
}
