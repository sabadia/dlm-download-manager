// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginConfig _$PluginConfigFromJson(Map<String, dynamic> json) => PluginConfig(
  form: ConfigSchema.fromJson(json['form'] as Map<String, dynamic>),
  values: json['values'] as Map<String, dynamic>,
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$PluginConfigToJson(PluginConfig instance) =>
    <String, dynamic>{
      r'$schema': ?instance.schema,
      'form': instance.form,
      'values': instance.values,
    };
