// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'link_source.dart';

part 'plugin_link.g.dart';

@JsonSerializable()
class PluginLink {
  const PluginLink({required this.source, this.name, this.size});

  factory PluginLink.fromJson(Map<String, Object?> json) =>
      _$PluginLinkFromJson(json);

  /// Suggested file name.
  final String? name;

  /// Size in bytes when the plugin knows it.
  final int? size;

  /// Pass it to create-task or in a batch to download this file.
  final LinkSource source;

  Map<String, Object?> toJson() => _$PluginLinkToJson(this);
}
