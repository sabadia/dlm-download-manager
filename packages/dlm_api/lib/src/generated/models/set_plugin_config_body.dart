// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'set_plugin_config_body.g.dart';

@JsonSerializable()
class SetPluginConfigBody {
  const SetPluginConfigBody({required this.values, this.schema});

  factory SetPluginConfigBody.fromJson(Map<String, Object?> json) =>
      _$SetPluginConfigBodyFromJson(json);

  /// A URL to the JSON Schema for this object.
  /// Incorrect name has been replaced. Original name: `$schema`.
  @JsonKey(name: '\$schema')
  final String? schema;

  /// Every setting; one left out goes back to its default.
  final Map<String, dynamic> values;

  Map<String, Object?> toJson() => _$SetPluginConfigBodyToJson(this);
}
