# Contributing plugins

Submit readable UTF-8 Lua targeting Lua Plugin SDK v3 (`host_version = 3`) and a
unified `manifest.toml` declaring only the permissions, `ui_slots`, `events`,
`[[providers]]`, `registry_hints`, and `well_known_roots` the plugin actually uses.
Add a sanitized fixture for every new provider or parsing rule. Use fictional
account names and redact machine-specific paths and credentials from fixtures.

Plugins run in the Legion Rust Lua sandbox without unrestricted I/O, network, or
`os` access. Use the host's bounded APIs (`legion.roots`, `legion.approve_root`,
`legion.read_text`, `legion.list_files`, `legion.parse.json`, `legion.parse.xml`,
`legion.registry`, `legion.storage`, and `legion.candidate`). Directory and
registry access require user approval. Keep each provider independent and handle
malformed inputs (via `legion.metadata_error`) without discarding other results.

Pull-request CI checks package paths, text, deterministic archive creation,
the host sandbox, and sample regressions. Reviewers also check the source and
data files for hidden, obfuscated, or undeclared behavior before signing.
