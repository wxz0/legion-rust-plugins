# Legion Rust plugin registry

Legion Rust installs plugins (game discovery scanners, declarative UI extensions,
and event automations) from signed GitHub Release assets using Lua Plugin SDK v3
(`host_version = 3`). The official `game-library-scanner` supports Steam, Epic
Games Store, EA app, Ubisoft Connect, WeGame, and user-selected library directories, and
renders its own configuration UI via declarative `game_scheduler.discovery`
controls and isolated `legion.storage`.

Plugins remain disabled until the user explicitly grants the declared permissions,
read-only registry hints, and well-known directories.

- `plugins/official` contains plugins maintained with Legion Rust.
- `plugins/community` accepts source contributions for review.
- `plugins/examples` contains local development examples (`quick-controls` v3 declarative UI + KV storage, and `battery-quiet` event script).
- `templates` contains starter templates for v3 discovery+UI plugins and event scripts.

## License

Repository-maintained code is licensed under GPL-3.0-only. See [LICENSE](LICENSE).
The official game-library scanner includes a copy in its downloadable package.

## Release configuration

Set the repository's finalized `LICENSE`. Create the protected
`plugins-release` environment with an independent Ed25519 public key in
`LEGION_PLUGIN_PUBLIC_KEY` (32 raw bytes encoded as 64 hex characters) and
its PEM private key in the `LEGION_PLUGIN_SIGNING_KEY` secret. Embed the
same public key when building Legion Rust.

The host is checked out from the `main` branch of the public `wxz0/Legion_Rust` repository. The host repository maintains the [Lua plugin SDK v3 documentation](https://github.com/wxz0/Legion_Rust/blob/main/docs/plugin-sdk/README.md).
To run the Windows host tests on reviewed pushes, set the repository variable
`LEGION_HOST_VALIDATION=enabled` and configure the `host-validation` environment.
Public pull requests run the source and Lua syntax checks.

Tag the reviewed source commit with `<plugin-id>-v<version>`, where the
version matches the manifest. The workflow validates and signs the package,
verifies draft assets after upload, then publishes the package and updates
the signed `catalog` release. The catalog and its signature are separate
GitHub attachments. Clients must accept the pair only after verifying the
exact catalog bytes against the signature.

Deploy the host mirror scripts to `wxz0/Legion_Rust` on `main` first.
After GitHub publication, two independent jobs mirror the package and catalog
to Gitee and optionally request an immediate R2 sync from the host. Set
`GITEE_TOKEN` in this repository or its `plugins-release` environment.
For immediate sync, add `LEGION_HOST_DISPATCH_TOKEN` there as well.
The dispatch token needs Contents read/write on the host
repository only. Keep R2 credentials in the host repository.

Check **Mirror published releases to Gitee and R2** in the host repository
for the upload result. The host also checks the catalog and signature every
30 minutes and backfills published plugins if the R2 catalog is stale or missing.

For local checks, build the current LegionCLI from the main repository and
run `scripts/pack-plugin.ps1` without `-Sign`, then
`scripts/verify-artifacts.ps1 -Unsigned` on the resulting directory.

From the host repository, set `LEGION_SCANNER_FIXTURE_DIR` to the absolute path
of `plugins/official/game-library-scanner` in this repository and run
`cargo test --locked -p legion-plugin discovery::tests -- --include-ignored`
to validate the official scanner against the host.
