// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

part 'link_source.g.dart';

@JsonSerializable()
class LinkSource {
  const LinkSource({
    required this.currentUrl,
    this.body,
    this.cookieDomains,
    this.headers,
    this.mediaHint,
    this.method,
    this.mirrors,
    this.originalUrl,
    this.pageUrl,
    this.referrer,
    this.resolverKind,
    this.streamKind,
    this.userAgent,
  });

  factory LinkSource.fromJson(Map<String, Object?> json) =>
      _$LinkSourceFromJson(json);

  final String? body;
  final List<String>? cookieDomains;
  final String currentUrl;
  final Map<String, String>? headers;
  final String? mediaHint;
  final String? method;
  final List<String>? mirrors;
  final String? originalUrl;
  final String? pageUrl;
  final String? referrer;
  final String? resolverKind;
  final String? streamKind;
  final String? userAgent;

  Map<String, Object?> toJson() => _$LinkSourceToJson(this);
}
