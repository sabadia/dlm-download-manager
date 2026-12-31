// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_field.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigField _$ConfigFieldFromJson(Map<String, dynamic> json) => ConfigField(
  key: json['key'] as String,
  type: ConfigFieldType.fromJson(json['type'] as String),
  defaultValue: json['default'],
  description: json['description'] as String?,
  fields: (json['fields'] as List<dynamic>?)
      ?.map((e) => ConfigColumn.fromJson(e as Map<String, dynamic>))
      .toList(),
  label: json['label'] as String?,
  requiredValue: json['required'] as bool?,
);

Map<String, dynamic> _$ConfigFieldToJson(ConfigField instance) =>
    <String, dynamic>{
      'default': ?instance.defaultValue,
      'description': ?instance.description,
      'fields': ?instance.fields,
      'key': instance.key,
      'label': ?instance.label,
      'required': ?instance.requiredValue,
      'type': _$ConfigFieldTypeEnumMap[instance.type]!,
    };

const _$ConfigFieldTypeEnumMap = {
  ConfigFieldType.string: 'string',
  ConfigFieldType.boolean: 'boolean',
  ConfigFieldType.integer: 'integer',
  ConfigFieldType.duration: 'duration',
  ConfigFieldType.stringList: 'stringList',
  ConfigFieldType.code: 'code',
  ConfigFieldType.list: 'list',
  ConfigFieldType.$unknown: r'$unknown',
};
