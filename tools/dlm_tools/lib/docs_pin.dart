/// Facts about the daemon the app bundles, read from the released `dlm` binary
/// and its source, and pinned in `documentation/_daemon/` so the site builds and
/// is tested without either.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Where the pinned data lives, relative to the repository root.
const daemonDataDir = 'documentation/_daemon';

/// A limit of the daemon: the constant that sets it and what it limits.
class LimitSpec {
  /// Creates the description of one constant.
  const LimitSpec(this.area, this.file, this.constant, this.meaning);

  /// The heading the limit is listed under.
  final String area;

  /// The source file, relative to the daemon repository.
  final String file;

  /// The constant's name.
  final String constant;

  /// What it limits.
  final String meaning;
}

const _api = 'internal/api';
const _auth = 'internal/auth';

/// The daemon constants the limits page lists. Renaming or removing one makes
/// the pin fail, so the page cannot keep a limit the code no longer has.
const limitSpecs = <LimitSpec>[
  LimitSpec(
    'Requests',
    '$_api/server.go',
    'MaxBodyBytes',
    'Size of an ordinary request body',
  ),
  LimitSpec(
    'Requests',
    'internal/portable/portable.go',
    'MaxBytes',
    'Size of an imported list',
  ),
  LimitSpec(
    'Requests',
    'internal/portable/portable.go',
    'MaxEntries',
    'Entries in an imported list',
  ),
  LimitSpec(
    'Requests',
    'internal/storage/storage.go',
    'DefaultTaskLimit',
    'Tasks in one page of a list, when no limit is given',
  ),
  LimitSpec(
    'Requests',
    'internal/storage/storage.go',
    'MaxTaskLimit',
    'Most tasks one page can hold',
  ),
  LimitSpec(
    'Adding downloads',
    '$_api/extension_limits.go',
    'MaxBatchTasks',
    'Tasks one batch creates, after patterns are expanded',
  ),
  LimitSpec(
    'Adding downloads',
    '$_api/add_flow.go',
    'MaxExpandPreview',
    'Addresses a pattern preview returns',
  ),
  LimitSpec(
    'Adding downloads',
    'internal/urlpattern/urlpattern.go',
    'DefaultMax',
    'Addresses one pattern may expand to',
  ),
  LimitSpec(
    'Adding downloads',
    'internal/netclient/factory.go',
    'MaxRedirects',
    'Redirects followed',
  ),
  LimitSpec(
    'Adding downloads',
    'internal/service/capture.go',
    'MaxCaptureBody',
    'Request body a captured browser request may carry',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/settings/validate.go',
    'MaxWaitDuration',
    'Longest retry wait or seeding time',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/settings/validate.go',
    'MaxQuotaPeriod',
    'Longest quota period',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/settings/settings.go',
    'MaxQueueActionDelay',
    'Longest delay before an after-queue action',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/scheduler/actions.go',
    'CommandTimeout',
    'Time an after-queue command may run',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/service/limits_service.go',
    'MinOverride',
    'Shortest temporary speed limit',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/service/limits_service.go',
    'MaxOverride',
    'Longest temporary speed limit',
  ),
  LimitSpec(
    'Scheduling and settings',
    'internal/service/timeline.go',
    'MaxTimelineBuckets',
    'Hours or days in one statistics timeline',
  ),
  LimitSpec(
    'After a download',
    'internal/postproc/extract.go',
    'MaxExtractBytes',
    'Total size an archive may unpack to',
  ),
  LimitSpec(
    'After a download',
    'internal/postproc/extract.go',
    'MaxExtractEntries',
    'Entries an archive may hold',
  ),
  LimitSpec(
    'After a download',
    'internal/postproc/command.go',
    'DefaultCommandTimeout',
    'Time a post-download command may run by default',
  ),
  LimitSpec(
    'After a download',
    'internal/postproc/torrent.go',
    'maxTorrentFile',
    'Size of a downloaded `.torrent` file that is followed',
  ),
  LimitSpec(
    'Access',
    '$_auth/registry.go',
    'MaxNameLength',
    'Characters in an API token name',
  ),
  LimitSpec(
    'Access',
    'internal/webauth/password.go',
    'MinPasswordLength',
    'Fewest characters in a web password',
  ),
  LimitSpec(
    'Access',
    'internal/webauth/password.go',
    'MaxPasswordBytes',
    'Longest web password, in bytes',
  ),
  LimitSpec(
    'Access',
    'internal/webauth/password.go',
    'MaxUsernameLength',
    'Characters in a web user name',
  ),
  LimitSpec(
    'Access',
    '$_auth/sessions.go',
    'SessionMax',
    'Longest life of a browser sign-in',
  ),
  LimitSpec(
    'Access',
    '$_auth/sessions.go',
    'MaxSessions',
    'Browser sign-ins kept at once',
  ),
  LimitSpec(
    'Extension pairing',
    '$_auth/pairing.go',
    'PairingTTL',
    'Time a pairing request waits for an answer',
  ),
  LimitSpec(
    'Extension pairing',
    '$_auth/pairing.go',
    'PairingClaimTTL',
    'Time an approved pairing waits to be collected',
  ),
  LimitSpec(
    'Extension pairing',
    '$_auth/pairing.go',
    'MaxPendingPairings',
    'Pairing requests waiting at once',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'ExtensionWriteRate',
    'Changing requests per second, sustained',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'ExtensionWriteBurst',
    'Changing requests at once',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'ExtensionReadRate',
    'Reading requests per second, sustained',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'ExtensionReadBurst',
    'Reading requests at once',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionCookies',
    'Cookies in one capture',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionCookieBytes',
    'Size of one cookie (name and value)',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionCookiesTotal',
    'Size of all cookies of one capture',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionHeaders',
    'Headers in one capture',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionHeadersTotal',
    'Size of all headers of one capture',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionMediaCandidates',
    'Media addresses in one capture',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionBatchItems',
    'Items in one batch request',
  ),
  LimitSpec(
    'Extension tokens',
    '$_api/extension_limits.go',
    'MaxExtensionBatchTasks',
    'Tasks one batch creates',
  ),
  LimitSpec(
    'Events',
    'internal/events/bus.go',
    'DefaultReplaySize',
    'Past events kept for a client that reconnects',
  ),
  LimitSpec(
    'Events',
    'internal/events/bus.go',
    'DefaultSubscriberBuffer',
    'Events buffered for a slow listener',
  ),
  LimitSpec(
    'Events',
    'internal/events/bus.go',
    'DefaultProgressInterval',
    'Shortest time between progress events of a task',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/manifest.go',
    'DefaultTimeout',
    'Time a plugin hook may run by default',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/manifest.go',
    'MaxTimeout',
    'Longest hook time a plugin may ask for',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/runtime.go',
    'maxScriptBytes',
    'Size of a plugin script',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/runtime.go',
    'maxHTTPBody',
    'Size of a response a plugin may read',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/install.go',
    'maxPluginBytes',
    'Size of an installed plugin',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/install.go',
    'maxPluginFiles',
    'Files in an installed plugin',
  ),
  LimitSpec(
    'Plugins',
    'internal/plugin/kv.go',
    'maxKVBytes',
    'Data one plugin may store',
  ),
  LimitSpec(
    'Browser and tools',
    'internal/browser/manager.go',
    'DefaultMaxBrowsers',
    'Headless browsers at once, by default',
  ),
  LimitSpec(
    'Browser and tools',
    'internal/browser/manager.go',
    'DefaultIdleTimeout',
    'Idle time before a headless browser closes',
  ),
  LimitSpec(
    'MCP',
    'internal/mcp/tasks.go',
    'maxList',
    'Tasks one MCP list call returns',
  ),
  LimitSpec(
    'MCP',
    'internal/mcp/tasks.go',
    'maxWait',
    'Longest wait of an MCP call, in seconds',
  ),
];

const _units = {
  'time.Millisecond': 1,
  'time.Second': 1000,
  'time.Minute': 60000,
  'time.Hour': 3600000,
};

/// The value of a Go constant expression made of integers, `<<`, `*` and time
/// units, as the text the documentation prints.
String formatGoConstant(String expression, String name) {
  var text = expression.replaceAll('_', '').trim();
  text = text.replaceFirst(RegExp(r'\.0$'), '');
  var isDuration = false;
  num value = 1;
  for (final factor in text.split('*')) {
    final f = factor.trim();
    if (_units.containsKey(f)) {
      isDuration = true;
      value *= _units[f]!;
    } else if (f.contains('<<')) {
      final parts = f.split('<<').map((s) => int.parse(s.trim())).toList();
      value *= parts[0] << parts[1];
    } else {
      value *= int.parse(f);
    }
  }
  if (isDuration) return formatMillis(value.toInt());
  final byteSized =
      text.contains('<<') &&
      (name.contains('Bytes') ||
          name.contains('Body') ||
          name.contains('TorrentFile') ||
          name.contains('TorrentBytes') ||
          name.contains('CookiesTotal') ||
          name.contains('HeadersTotal'));
  return byteSized ? formatBytes(value.toInt()) : '${value.toInt()}';
}

/// 5 MiB, 256 KiB, 64 GiB.
String formatBytes(int bytes) {
  const names = ['bytes', 'KiB', 'MiB', 'GiB'];
  var value = bytes;
  var unit = 0;
  while (unit < names.length - 1 && value >= 1024 && value % 1024 == 0) {
    value ~/= 1024;
    unit++;
  }
  return '$value ${names[unit]}';
}

/// 30 days, 2 minutes, 500 ms.
String formatMillis(int millis) {
  String plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';
  if (millis % 86400000 == 0 && millis > 86400000) {
    return plural(millis ~/ 86400000, 'day');
  }
  if (millis % 3600000 == 0) return plural(millis ~/ 3600000, 'hour');
  if (millis % 60000 == 0) return plural(millis ~/ 60000, 'minute');
  if (millis % 1000 == 0) return plural(millis ~/ 1000, 'second');
  return '$millis ms';
}

/// Reads each of [limitSpecs] from the daemon source in [source].
List<Map<String, String>> extractLimits(Directory source) => [
  for (final spec in limitSpecs)
    {
      'area': spec.area,
      'name': spec.constant,
      'meaning': spec.meaning,
      'value': formatGoConstant(
        _constantExpression(source, spec),
        spec.constant,
      ),
      'file': spec.file,
    },
];

String _constantExpression(Directory source, LimitSpec spec) {
  final text = File(p.join(source.path, spec.file)).readAsStringSync();
  final match = RegExp(
    '^\\s*(?:const\\s+)?${spec.constant}'
    r'(?:\s+[a-z0-9]+)?\s*=\s*([^\n/]+)',
    multiLine: true,
  ).firstMatch(text);
  if (match == null) {
    throw StateError('${spec.constant} is no longer in ${spec.file}');
  }
  return match.group(1)!;
}

Iterable<File> _goFiles(Directory source) =>
    Directory(p.join(source.path, 'internal'))
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.go') && !f.path.endsWith('_test.go'));

/// The statuses `codeForStatus` and the domain errors can answer with when an
/// error has nothing more specific to say.
final _statusCode = RegExp('return "([a-z_]+)"');

/// Every stable `code` a problem response of the daemon can carry.
List<String> extractErrorCodes(Directory source) {
  final codes = <String>{};
  final literal = RegExp(
    '(?:withCode|ConflictCode|InvalidArgumentCode|NotFoundCode|'
    r'PreconditionFailed)\(\s*"([a-z0-9_.]+)"|'
    r'writeCodedProblem\([^"\n]*"([a-z0-9_.]+)"|'
    r'Code:\s*"([a-z0-9_]+\.[a-z0-9_]+)"',
  );
  final entity = RegExp(r'domain\.(NotFound|AlreadyExists)\("([a-z ]+)"');
  for (final file in _goFiles(source)) {
    final text = file.readAsStringSync();
    for (final m in literal.allMatches(text)) {
      codes.add(m.group(1) ?? m.group(2) ?? m.group(3)!);
    }
    for (final m in entity.allMatches(text)) {
      var what = m.group(2)!;
      final of = what.indexOf(' of ');
      if (of > 0) what = what.substring(0, of);
      if (m.group(1) == 'NotFound') {
        codes.add('${what.replaceAll(' ', '_')}.not_found');
      } else if (what.endsWith(' name')) {
        final base = what.substring(0, what.length - ' name'.length);
        codes.add('${base.replaceAll(' ', '_')}.name_taken');
      } else {
        codes.add('${what.replaceAll(' ', '_')}.already_exists');
      }
    }
  }
  final problem = File(p.join(source.path, '$_api/problem.go'))
      .readAsStringSync();
  final start = problem.indexOf('func codeForStatus');
  final end = problem.indexOf('\n}', start);
  for (final m in _statusCode.allMatches(problem.substring(start, end))) {
    codes.add(m.group(1)!);
  }
  // Set where the code is not a literal at the call (domain.Describe and the
  // password checks); each is asserted to exist in the source.
  const indirect = {
    'internal/domain/errors.go': [
      'task.invalid_transition',
      'already_exists',
      'invalid_argument',
    ],
  };
  for (final e in indirect.entries) {
    final text = File(p.join(source.path, e.key)).readAsStringSync();
    for (final code in e.value) {
      if (!text.contains('"$code"')) {
        throw StateError('$code is no longer in ${e.key}');
      }
      codes.add(code);
    }
  }
  return codes.toList()..sort();
}

/// The `error.code` values of a failed task.
List<String> extractTaskErrorCodes(Directory source) {
  final text = File(p.join(source.path, 'internal/domain/task.go'))
      .readAsStringSync();
  return [
    for (final m in RegExp(r'ErrorCode\w+\s*=\s*"([a-z_]+)"').allMatches(text))
      m.group(1)!,
  ]..sort();
}

/// The event types of the live stream.
List<String> extractEvents(Directory source) {
  final text = File(p.join(source.path, 'internal/events/event.go'))
      .readAsStringSync();
  return [
    for (final m in RegExp(
      r'Type\w+\s+Type\s*=\s*"([a-z_.]+)"',
    ).allMatches(text))
      m.group(1)!,
  ]..sort();
}

/// A key of the boot configuration as the source declares it.
class ConfigKey {
  /// Creates a key with the comment above its field.
  const ConfigKey(this.key, this.meaning);

  /// `section.name`.
  final String key;

  /// The field's doc comment on one line.
  final String meaning;
}

/// The doc comment of every boot configuration key, from the `koanf` tags of
/// `internal/config/config.go`.
Map<String, String> extractConfigMeanings(Directory source) {
  final text = File(p.join(source.path, 'internal/config/config.go'))
      .readAsStringSync();
  final structs = <String, List<(String, String, String)>>{};
  String? current;
  var comment = <String>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    final open = RegExp(r'^type (\w+) struct \{').firstMatch(line);
    if (open != null) {
      current = open.group(1);
      structs[current!] = [];
      comment = [];
      continue;
    }
    if (line == '}') current = null;
    if (current == null) continue;
    if (line.startsWith('//')) {
      comment.add(line.substring(2).trim());
      continue;
    }
    final field = RegExp(
      r'^\w+\s+([\w.\[\]]+)\s+`koanf:"(\w+)"`(?:\s*//\s*(.*))?',
    ).firstMatch(line);
    if (field != null) {
      final meaning = [...comment, field.group(3) ?? ''].join(' ').trim();
      structs[current]!.add((field.group(2)!, field.group(1)!, meaning));
    }
    comment = [];
  }
  final out = <String, String>{};
  void walk(String struct, String prefix) {
    for (final (name, type, meaning) in structs[struct]!) {
      if (structs.containsKey(type)) {
        walk(type, '$prefix$name.');
      } else {
        out['$prefix$name'] = meaning;
      }
    }
  }

  walk('Config', '');
  return out;
}

/// Every command of the binary, from the "Available Commands" lists of
/// `dlm help`, walked from the root.
Future<List<String>> walkCommands(
  Future<String> Function(List<String> args) dlm,
) async {
  final found = <String>[];
  Future<void> walk(List<String> path) async {
    final help = await dlm([...path, '--help']);
    var inList = false;
    for (final line in const LineSplitter().convert(help)) {
      if (line == 'Available Commands:') {
        inList = true;
        continue;
      }
      if (!inList) continue;
      final match = RegExp(r'^  ([a-z][a-z-]*)\s').firstMatch(line);
      if (match == null) break;
      final name = match.group(1)!;
      // cobra's own commands are not part of dlm's surface.
      if (path.isEmpty && (name == 'help' || name == 'completion')) continue;
      found.add(['dlm', ...path, name].join(' '));
      await walk([...path, name]);
    }
  }

  await walk([]);
  return found..sort();
}

/// The operations a browser extension's token may call, as `METHOD /path`.
List<String> extractExtensionRoutes(Directory source) {
  final text = File(p.join(source.path, '$_api/middleware.go'))
      .readAsStringSync();
  final start = text.indexOf('var extensionRoutes');
  final end = text.indexOf('\n}\n', start);
  return [
    for (final m in RegExp(
      r'\{http\.Method(\w+), "([^"]+)"\}',
    ).allMatches(text.substring(start, end)))
      '${m.group(1)!.toUpperCase()} ${m.group(2)}',
  ];
}
