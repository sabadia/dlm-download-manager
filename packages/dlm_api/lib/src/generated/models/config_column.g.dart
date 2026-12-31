// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_column.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigColumn _$ConfigColumnFromJson(Map<String, dynamic> json) => ConfigColumn(
  key: json['key'] as String,
  type: ConfigColumnType.fromJson(json['type'] as String),
  defaultValue: json['default'],
  description: json['description'] as String?,
  label: json['label'] as String?,
  requiredValue: json['required'] as bool?,
);

Map<String, dynamic> _$ConfigColumnToJson(ConfigColumn instance) =>
    <String, dynamic>{
      'default': ?instance.defaultValue,
      'description': ?instance.description,
      'key': instance.key,
      'label': ?instance.label,
      'required': ?instance.requiredValue,
      'type': _$ConfigColumnTypeEnumMap[instance.type]!,
    };

const _$ConfigColumnTypeEnumMap = {
  ConfigColumnType.string: 'string',
  ConfigColumnType.boolean: 'boolean',
  ConfigColumnType.integer: 'integer',
  ConfigColumnType.duration: 'duration',
  ConfigColumnType.stringList: 'stringList',
  ConfigColumnType.code: 'code',
  ConfigColumnType.list: 'list',
  ConfigColumnType.$unknown: r'$unknown',
};
