import 'dart:convert';
import 'dart:io';

import 'package:dlm_tools/docs_pin.dart';
import 'package:path/path.dart' as p;

const _usage = '''
Usage: dart run dlm_tools:pin_docs_data --dlm <binary> --source <dlm-server> [--check]

Writes documentation/_daemon/ from a released dlm binary and the source of the
same release. Both must be the version in packaging/daemon-version. With --check
nothing is written and the exit status is 1 when the pinned data is out of date.
''';

Future<void> main(List<String> args) async {
  String? option(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final binary = option('--dlm');
  final sourcePath = option('--source');
  if (binary == null || sourcePath == null) {
    stderr.write(_usage);
    exit(64);
  }
  final root = Directory.current.path;
  final dlmPath = File(binary).absolute.path;
  final source = Directory(sourcePath);
  final version = File(p.join(root, 'packaging/daemon-version'))
      .readAsStringSync()
      .trim();

  final temp = Directory.systemTemp.createTempSync('dlm-docs-');
  Process? daemon;
  try {
    // A throwaway home, and nothing of the user's DLM_* settings.
    final port = await _freePort();
    final environment = {
      for (final e in Platform.environment.entries)
        if (!e.key.startsWith('DLM_')) e.key: e.value,
      'HOME': temp.path,
      'USERPROFILE': temp.path,
      'DLM_HOME': p.join(temp.path, 'home'),
      'DLM_SERVER_ADDRESS': '127.0.0.1:$port',
    };

    Future<String> dlm(List<String> args) async {
      final result = await Process.run(
        dlmPath,
        args,
        environment: environment,
        includeParentEnvironment: false,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      if (result.exitCode != 0) {
        throw StateError('dlm ${args.join(' ')}: ${result.stderr}');
      }
      return result.stdout as String;
    }

    final reported = (await dlm(['--version'])).trim().split(' ').last;
    if ('v$reported' != version) {
      throw StateError('the binary is v$reported, the app bundles $version');
    }
    final tag = await Process.run('git', [
      '-C',
      source.path,
      'describe',
      '--tags',
      '--exact-match',
    ]);
    if ((tag.stdout as String).trim() != version) {
      throw StateError('${source.path} is not checked out at $version');
    }

    daemon = await Process.start(
      dlmPath,
      ['serve'],
      environment: environment,
      includeParentEnvironment: false,
    );
    daemon.stdout.drain<void>().ignore();
    daemon.stderr.drain<void>().ignore();
    await _waitForPort(port);

    Object? json(String text) => jsonDecode(text);
    final schema =
        json(await dlm(['settings', 'schema', '-o', 'json']))!
            as Map<String, Object?>;
    final defaults =
        json(await dlm(['settings', 'defaults', '-o', 'json']))!
            as Map<String, Object?>;
    defaults['downloadDir'] = "<the user's Downloads folder>";
    final config =
        json(await dlm(['config', 'get', '-o', 'json']))!
            as Map<String, Object?>;
    final meanings = extractConfigMeanings(source);
    final entries = [
      for (final e in (config['entries']! as List).cast<Map<String, Object?>>())
        {
          'key': e['key'],
          'type': e['type'],
          if (e['secret'] != true) 'default': e['default'],
          'secret': e['secret'],
          'readOnly': e['readOnly'],
          'meaning': meanings[e['key']] ?? '',
        },
    ];

    final files = <String, String>{
      'VERSION': '$version\n',
      'cli.md': await dlm(['docs']),
      'openapi.json': _pretty(json(await dlm(['openapi']))),
      'settings.json': _pretty({
        'fields': schema['fields'],
        'defaults': defaults,
      }),
      'config.json': _pretty({'entries': entries}),
      'source.json': _pretty({
        'commands': await walkCommands(dlm),
        'errorCodes': extractErrorCodes(source),
        'taskErrorCodes': extractTaskErrorCodes(source),
        'events': extractEvents(source),
        'extensionRoutes': extractExtensionRoutes(source),
        'limits': extractLimits(source),
      }),
    };

    final dir = p.join(root, daemonDataDir);
    if (args.contains('--check')) {
      final stale = [
        for (final e in files.entries)
          if (!File(p.join(dir, e.key)).existsSync() ||
              File(p.join(dir, e.key)).readAsStringSync() != e.value)
            e.key,
      ];
      if (stale.isNotEmpty) {
        stderr.writeln(
          'out of date in $daemonDataDir: ${stale.join(', ')}\n'
          'run dart run dlm_tools:pin_docs_data without --check',
        );
        exitCode = 1;
      } else {
        stdout.writeln('$daemonDataDir matches dlm $version');
      }
      return;
    }
    Directory(dir).createSync(recursive: true);
    for (final e in files.entries) {
      File(p.join(dir, e.key)).writeAsStringSync(e.value);
    }
    stdout.writeln('wrote ${files.length} files for dlm $version to $dir');
  } finally {
    daemon?.kill();
    await daemon?.exitCode;
    temp.deleteSync(recursive: true);
  }
}

String _pretty(Object? value) =>
    '${const JsonEncoder.withIndent('  ').convert(value)}\n';

Future<int> _freePort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

Future<void> _waitForPort(int port) async {
  for (var i = 0; i < 100; i++) {
    try {
      final s = await Socket.connect(InternetAddress.loopbackIPv4, port);
      s.destroy();
      return;
    } on SocketException {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
  throw StateError('the daemon did not start listening');
}
