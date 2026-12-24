# Game Library Scanner

## 2.1.0

- Mark explicit Epic, EA, Ubisoft Connect and WeGame launch paths as verified for host classification.
- Discover Steam games from libraryfolders.vdf and app manifests, including the Hunt: Showdown executable hint. Steam, directory scans and custom folders submit unverified candidates.

## 2.0.0

- Migrate to Lua Plugin SDK v3 (`host_version = 3`) with declarative `[[providers]]`, `registry_hints`, `registry_enum_hints`, and `well_known_roots`.
- Move Steam registry discovery, Epic `.item` JSON parsing (`legion.parse.json`), EA `installerdata.xml` XML parsing (`legion.parse.xml`), Ubisoft Connect registry enumeration (`legion.registry.enum_subkeys`), and WeGame library scanning (`WeGameApps/rail_apps`, `rail_game_identify.json`, and `HKCU\Software\Rail`) into the plugin.
- Render platform toggles and custom directory settings directly in `game_scheduler.discovery` using declarative UI controls and isolated plugin storage (`legion.storage`).

## 1.0.0

- Scan Steam manifests, Epic Games Store, EA app, Ubisoft Connect and user-approved directories.
- Resolve the `594650` AppID to the official Hunt: Showdown executable.
