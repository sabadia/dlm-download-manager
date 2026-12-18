# Architecture decision records

The decisions behind the app that are written down, with their context and consequences. A record is not
rewritten when a decision changes: a new one supersedes it. The daemon's and extension's design is described in
their own repositories.

| Record | Decision |
|---|---|
| [ADR-001](0001-skin-architecture.md) | One UI kit with a skin per desktop; features never touch a skin |
| [ADR-002](0002-state-and-models.md) | Riverpod for state, plain Dart for models |
| [ADR-003](0003-api-client-generation.md) | The REST client is generated from the daemon's OpenAPI document |
| [ADR-004](0004-web-app.md) | The web version is the same app, served by the daemon |
