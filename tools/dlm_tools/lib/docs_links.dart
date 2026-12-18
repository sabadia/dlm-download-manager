/// Checks the built documentation site: every internal link, `#anchor` and
/// image must resolve. Zensical's strict mode checks the Markdown; this checks
/// what was actually published.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

/// What [checkSite] found.
class LinkReport {
  /// Creates a report.
  const LinkReport(this.pages, this.links, this.problems);

  /// HTML files read.
  final int pages;

  /// Internal links and images checked.
  final int links;

  /// One line per thing that does not resolve.
  final List<String> problems;
}

final _comment = RegExp(r'<!--[\s\S]*?-->|<script\b[\s\S]*?</script>');
final _id = RegExp(r'''\s(?:id|name)=(?:"([^"]*)"|'([^']*)'|([^\s>]+))''');
final _ref = RegExp(
  r'''<(?:a|img|link|script|source)\b[^>]*?\s(href|src|srcset)=(?:"([^"]*)"|'([^']*)'|([^\s>]+))''',
);

String _unescape(String value) => value
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>');

/// Reads every HTML file under [site]. [base] is the path the site is served
/// at, which root-relative links start with.
LinkReport checkSite(Directory site, {String base = '/'}) {
  final root = p.normalize(site.absolute.path);
  final html = <String, String>{
    for (final file in site.listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.html'))
        p.normalize(file.absolute.path): file.readAsStringSync(),
  };
  final ids = <String, Set<String>>{
    for (final e in html.entries)
      e.key: {
        for (final m in _id.allMatches(e.value.replaceAll(_comment, '')))
          _unescape(m.group(1) ?? m.group(2) ?? m.group(3)!),
      },
  };
  final problems = <String>[];
  var links = 0;
  for (final e in html.entries) {
    final page = p.relative(e.key, from: root);
    // Script tags keep their src for the existence check.
    final body = e.value.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    for (final m in _ref.allMatches(body)) {
      final url = _unescape(m.group(2) ?? m.group(3) ?? m.group(4)!);
      if (url.isEmpty ||
          RegExp(
            '^(?:[a-z][a-z0-9+.-]*:|//)',
            caseSensitive: false,
          ).hasMatch(url)) {
        continue;
      }
      links++;
      final hash = url.indexOf('#');
      var path = hash < 0 ? url : url.substring(0, hash);
      final anchor = hash < 0 ? '' : url.substring(hash + 1);
      path = Uri.decodeFull(path.split('?').first);
      String target;
      if (path.isEmpty) {
        target = e.key;
      } else if (path.startsWith('/')) {
        if (!path.startsWith(base)) {
          problems.add('$page: outside the site: $url');
          continue;
        }
        target = p.normalize(p.join(root, path.substring(base.length)));
      } else {
        target = p.normalize(p.join(p.dirname(e.key), path));
      }
      if (target != root && !p.isWithin(root, target)) {
        problems.add('$page: leaves the site: $url');
        continue;
      }
      if (FileSystemEntity.isDirectorySync(target)) {
        target = p.join(target, 'index.html');
      }
      if (!File(target).existsSync()) {
        problems.add('$page: no such file: $url');
      } else if (anchor.isNotEmpty &&
          ids.containsKey(target) &&
          !ids[target]!.contains(Uri.decodeComponent(anchor))) {
        problems.add('$page: no such anchor: $url');
      }
    }
  }
  return LinkReport(html.length, links, problems);
}
