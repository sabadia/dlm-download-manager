// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_link.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginLink _$PluginLinkFromJson(Map<String, dynamic> json) => PluginLink(
  source: LinkSource.fromJson(json['source'] as Map<String, dynamic>),
  name: json['name'] as String?,
  size: (json['size'] as num?)?.toInt(),
);

Map<String, dynamic> _$PluginLinkToJson(PluginLink instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'size': ?instance.size,
      'source': instance.source,
    };
