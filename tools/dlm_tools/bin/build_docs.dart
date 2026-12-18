import 'dart:io';

import 'package:dlm_tools/docs_build.dart';

/// Usage: dart run dlm_tools:build_docs, from the repository root. Deletes and
/// writes the git-ignored docs/ that `zensical build` turns into site/.
void main() {
  buildSite(Directory.current);
  stdout.writeln('wrote docs/');
}
