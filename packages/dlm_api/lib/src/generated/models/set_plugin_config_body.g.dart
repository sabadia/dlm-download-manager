// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_plugin_config_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetPluginConfigBody _$SetPluginConfigBodyFromJson(Map<String, dynamic> json) =>
    SetPluginConfigBody(
      values: json['values'] as Map<String, dynamic>,
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$SetPluginConfigBodyToJson(
  SetPluginConfigBody instance,
) => <String, dynamic>{r'$schema': ?instance.schema, 'values': instance.values};
