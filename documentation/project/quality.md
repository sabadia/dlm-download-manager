# Quality and measurements

What is checked automatically, what was measured, and what nobody has checked yet.

## Checks on every pull request

The app's CI (`.github/workflows/ci.yml`):

| Check | What it does |
|---|---|
| Format and analysis | `dart format` and `dart analyze --fatal-infos` |
| Package boundaries | `dlm_tools:check_imports` against `tools/import_rules.yaml` |
| Translations | Placeholders and plurals agree; the pseudo-locale is current |
| Screenshots | The images of this site match the golden images |
| Tests | Every package, on Linux, macOS and Windows |
| Golden images | Each screen in four looks, light and dark, on a pinned Linux image |
| Builds | A debug build of the app on all three systems |
| End-to-end | The app against the real daemon release it bundles, on all three systems |
| Web app | The web build in a real browser (Playwright) against the real daemon |
| Licences and SBOM | Every dependency's licence is compatible with Apache-2.0 |
| Intent records | A large change carries a record of why |

A separate workflow builds this site and checks every link and anchor in it, and that the pinned daemon facts
it is generated from still match the daemon release.

## Measurements

- [Performance](quality/performance.md): what was measured, on which machine, and the budgets.
- [Accessibility](quality/accessibility.md): the automated pass and what it found.
- [Resilience](quality/resilience.md): what happens when the daemon or the network goes away.

These are dated notes of particular runs, not continuous monitoring.

## Not verified

The open items are in [Roadmap and known limits](roadmap.md#what-is-not-verified). The nightly contract job,
which checks the app against the daemon's `main` branch, was failing when this site was written
(December 2026); it does not test a released daemon.
