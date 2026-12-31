// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_schema.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigSchema _$ConfigSchemaFromJson(Map<String, dynamic> json) => ConfigSchema(
  fields: (json['fields'] as List<dynamic>?)
      ?.map((e) => ConfigField.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ConfigSchemaToJson(ConfigSchema instance) =>
    <String, dynamic>{'fields': ?instance.fields};
