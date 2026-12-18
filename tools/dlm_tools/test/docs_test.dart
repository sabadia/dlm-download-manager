/// The documentation site cannot drift from the code without failing here.
///
/// The daemon facts are read from `documentation/_daemon/`, which the docs
/// workflow compares with the released daemon (`pin_docs_data --check`).
library;

import 'dart:convert';
import 'dart:io';

import 'package:dlm_tools/docs_build.dart';
import 'package:dlm_tools/docs_links.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

final Directory _root = Directory(p.normalize(p.absolute('../..')));

String _read(String path) => File(p.join(_root.path, path)).readAsStringSync();

Map<String, Object?> _json(String path) =>
    jsonDecode(_read(path)) as Map<String, Object?>;

List<String> _list(String key) =>
    (_json('documentation/_daemon/source.json')[key]! as List).cast<String>();

/// The backticked words in one table cell.
Iterable<String> _ticked(String cell) =>
    RegExp('`([^`]+)`').allMatches(cell).map((m) => m.group(1)!);

/// The first cell of every row of the tables whose header row starts with
/// `| [header] |`.
Set<String> _firstColumn(String page, String header) {
  final out = <String>{};
  var inside = false;
  for (final line in const LineSplitter().convert(page)) {
    if (line.startsWith('| $header |')) {
      inside = true;
    } else if (!line.startsWith('|')) {
      inside = false;
    } else if (inside) {
      out.addAll(_ticked(line.split('|')[1]));
    }
  }
  return out;
}

/// Every published hand-written page.
Iterable<String> _pages() => Directory(p.join(_root.path, 'documentation'))
    .listSync(recursive: true)
    .whereType<File>()
    .map(
      (f) => p.posix.joinAll(
        p.split(p.relative(f.path, from: p.join(_root.path, 'documentation'))),
      ),
    )
    .where(
      (path) =>
          path.endsWith('.md') &&
          !path.startsWith('internal/') &&
          !path.startsWith('_daemon/') &&
          !p.posix.basename(path).startsWith('_') &&
          p.posix.basename(path) != 'README.md',
    );

void main() {
  test('the pinned daemon data is the release the app bundles', () {
    expect(
      _read('documentation/_daemon/VERSION').trim(),
      _read('packaging/daemon-version').trim(),
      reason: 'run dart run dlm_tools:pin_docs_data (documentation/README.md)',
    );
  });

  group('the reference lists', () {
    final configuration = configurationPage(_root);

    test('every download setting', () {
      final fields =
          _json('documentation/_daemon/settings.json')['fields']! as List;
      expect(fields, isNotEmpty);
      for (final f in fields.cast<Map<String, Object?>>()) {
        expect(configuration, contains('| `${f['path']}` |'));
      }
    });

    test('every boot configuration key, with a meaning', () {
      final entries =
          (_json('documentation/_daemon/config.json')['entries']! as List)
              .cast<Map<String, Object?>>();
      expect(entries, isNotEmpty);
      for (final e in entries) {
        expect(configuration, contains('| `${e['key']}` |'));
        expect(
          configMeanings[e['key']] ?? e['meaning'],
          isNotEmpty,
          reason: 'describe ${e['key']} in configMeanings (docs_build.dart)',
        );
      }
    });

    test('every app preference', () {
      final declared = RegExp(r"'((?:ui|list|connection)\.[A-Za-z]+)'")
          .allMatches(_read('packages/dlm_core/lib/src/prefs/ui_prefs.dart'))
          .map((m) => m.group(1)!)
          .toSet();
      expect(declared, hasLength(greaterThan(15)));
      for (final key in declared) {
        expect(configuration, contains('| `$key` |'));
      }
    });

    test('every command', () {
      final commands = _list('commands');
      expect(commands.length, greaterThan(100));
      final page = cliPage(_root);
      for (final command in commands) {
        expect(page, contains('\n## $command\n'));
      }
    });

    test('every API operation, also of the spec the app is generated from', () {
      final page = apiPage(_root);
      for (final spec in [
        'documentation/_daemon/openapi.json',
        'packages/dlm_api/spec/openapi-3.0.json',
      ]) {
        final paths = _json(spec)['paths']! as Map<String, Object?>;
        for (final item in paths.values.cast<Map<String, Object?>>()) {
          for (final operation in item.values) {
            if (operation is! Map<String, Object?>) continue;
            final id = operation['operationId'];
            if (id == null) continue;
            expect(page, contains('### $id { #op-$id }'), reason: spec);
          }
        }
      }
    });

    test('every limit of the daemon', () {
      final page = limitsPage(_root);
      final limits =
          _json('documentation/_daemon/source.json')['limits']! as List;
      for (final l in limits.cast<Map<String, Object?>>()) {
        expect(page, contains('| ${l['value']} | `${l['name']}` |'));
      }
    });
  });

  group('the hand-written references agree with the daemon', () {
    final errors = _read('documentation/reference/errors.md');
    final generic = <String>{};
    for (final line in const LineSplitter().convert(errors)) {
      final row = RegExp(r'^\| `\d{3}`[^|]*\|[^|]*\|([^|]*)\|$')
          .firstMatch(line);
      if (row != null) generic.addAll(_ticked(row.group(1)!));
    }
    final documented = {..._firstColumn(errors, 'Code'), ...generic};

    test('every documented error code exists', () {
      expect(documented.difference(_list('errorCodes').toSet()), isEmpty);
    });

    test('every error code is documented', () {
      expect(_list('errorCodes').toSet().difference(documented), isEmpty);
    });

    test('the task error codes are exactly those of the daemon', () {
      expect(
        _firstColumn(errors, '`error.code`'),
        _list('taskErrorCodes').toSet(),
      );
    });

    test('the events are exactly those of the daemon', () {
      final page = _read('documentation/reference/events.md');
      final documented = {
        ..._firstColumn(page, 'Event'),
        ..._firstColumn(page, 'Type'),
      };
      expect(documented, _list('events').toSet());
    });

    test('every operation an extension token may call is listed', () {
      final page = _read('documentation/reference/roles.md');
      final listed = <String>{};
      for (final line in const LineSplitter().convert(page)) {
        final row = RegExp(r'^\| (GET|POST|DELETE|POST, DELETE) \|(.*)\|$')
            .firstMatch(line);
        if (row == null) continue;
        for (final method in row.group(1)!.split(', ')) {
          listed.addAll(_ticked(row.group(2)!).map((path) => '$method $path'));
        }
      }
      expect(listed, _list('extensionRoutes').toSet());
    });
  });

  group('the site', () {
    final nav = RegExp(r'"([\w/.-]+\.md)"')
        .allMatches(_read('zensical.toml'))
        .map((m) => m.group(1)!)
        .toSet();

    test('every page in nav exists', () {
      expect(nav.length, greaterThan(50));
      for (final page in nav) {
        expect(
          generatedPages.contains(page) ||
              File(p.join(_root.path, 'documentation', page)).existsSync(),
          isTrue,
          reason: '$page is in zensical.toml but has no source',
        );
      }
    });

    test('every page is in nav', () {
      expect(_pages().toSet().difference(nav), isEmpty);
    });
  });

  group('nothing secret or personal is published', () {
    test('a secret key has no default, pinned or printed', () {
      final entries =
          (_json('documentation/_daemon/config.json')['entries']! as List)
              .cast<Map<String, Object?>>();
      final secrets = entries.where((e) => e['secret'] == true).toList();
      expect(secrets, isNotEmpty);
      final page = configurationPage(_root);
      for (final e in secrets) {
        expect(e.containsKey('default'), isFalse, reason: '${e['key']}');
        final row = const LineSplitter()
            .convert(page)
            .singleWhere((l) => l.startsWith('| `${e['key']}` |'));
        expect(row.split('|')[4].trim(), '*(secret)*');
      }
    });

    test('no token, password hash or home directory in any page', () {
      final leak = RegExp(
        r'dlmt_[A-Za-z0-9_-]{20,}|\$argon2id?\$v=|/Users/(?!me\b|you\b)\w+|'
        r'C:\\Users\\(?!me\b|you\b)\w+',
      );
      final texts = {
        for (final page in _pages()) page: _read('documentation/$page'),
        'reference/configuration.md': configurationPage(_root),
        'reference/api.md': apiPage(_root),
        'reference/cli.md': cliPage(_root),
      };
      for (final e in texts.entries) {
        expect(leak.firstMatch(e.value)?.group(0), isNull, reason: e.key);
      }
    });
  });

  group('rewriteLinks', () {
    String at(String link, String source, String page) =>
        rewriteLinks(_root, '[x]($link)', source, page);

    test('keeps a link between published pages relative', () {
      expect(
        at(
          '../concepts/glossary.md#task',
          'documentation/guides/api.md',
          'guides/api.md',
        ),
        '[x](../concepts/glossary.md#task)',
      );
    });

    test('sends a link to a repository file to GitHub', () {
      expect(
        at(
          '../internal/PLAN.md',
          'documentation/project/beta.md',
          'project/beta.md',
        ),
        '[x]($repositoryUrl/blob/main/documentation/internal/PLAN.md)',
      );
    });

    test('turns a root file into its page', () {
      expect(
        at('SECURITY.md', 'CONTRIBUTING.md', 'project/contributing.md'),
        '[x](security.md)',
      );
    });

    test('leaves a link to nothing for the strict build', () {
      expect(
        at('nowhere.md', 'CONTRIBUTING.md', 'project/contributing.md'),
        anyOf('[x](nowhere.md)', '[x](../../nowhere.md)'),
      );
    });
  });

  group('checkSite', () {
    late Directory site;
    setUp(() => site = Directory.systemTemp.createTempSync('site'));
    tearDown(() => site.deleteSync(recursive: true));

    void write(String name, String html) {
      final file = File(p.join(site.path, name));
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(html);
    }

    test('passes links, anchors and images that resolve', () {
      write('index.html', '<a href="a/#top">a</a><img src=/i.png>');
      write('a/index.html', '<h1 id="top">t</h1><a href="../">home</a>');
      write('i.png', '');
      expect(checkSite(site).problems, isEmpty);
    });

    test('reports a missing page, anchor and image', () {
      write('index.html', '<a href="gone/">a</a><img src="i.png">');
      write('a/index.html', '<a href="#nope">x</a>');
      expect(checkSite(site).problems, hasLength(3));
    });
  });
}
