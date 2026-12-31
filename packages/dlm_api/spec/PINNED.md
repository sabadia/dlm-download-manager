`openapi-3.0.json` is the release asset `dlm_0.9.0_openapi-3.0.json` of dlm-server v0.9.0 (v0.8.1's contract plus the web
version: `get-auth-session`, `web-login`, `web-logout`, `set-web-password`, `clear-web-password`, `list-web-sessions`,
`delete-web-session` and `download-task-file`; the `server.web_*` config keys; the `task.not_completed`,
`task.file_missing` and `task.file_required` problems). To update, replace it with the asset of a newer release and run
`tool/generate.sh`.

Until dlm-server 0.10.0 is released, the file is the contract of its plugin settings and multi-link branches.
