import 'dart:io';

import 'package:dlm_tools/docs_links.dart';

/// Usage: dart run dlm_tools:check_docs_links [site-dir], after
/// `zensical build`. Fails when a link, anchor or image inside the built site
/// does not resolve.
void main(List<String> args) {
  final site = Directory(args.isEmpty ? 'site' : args.first);
  if (!site.existsSync()) {
    stderr.writeln('${site.path} does not exist: build the site first');
    exit(64);
  }
  final report = checkSite(site);
  for (final problem in report.problems) {
    stderr.writeln('BROKEN $problem');
  }
  stdout.writeln(
    'checked ${report.pages} pages, ${report.links} internal links: '
    '${report.problems.length} problems',
  );
  if (report.problems.isNotEmpty) exit(1);
}
