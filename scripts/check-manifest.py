"""Validate the reviewed SDK v3 source manifest without credentials for the host."""

import json
import re
import sys
import tomllib
from pathlib import Path

VALID_KINDS = {"plugin", "event", "game_discovery"}
VALID_PERMISSIONS = {
    "read_state",
    "set_performance",
    "set_conservation",
    "game_discovery_read",
}
VALID_SLOTS = {
    "sidebar",
    "dashboard",
    "performance",
    "gpu",
    "battery",
    "keyboard",
    "automation",
    "game_scheduler.discovery",
}
VALID_HIVES = {"HKCU", "HKLM"}
VALID_WOW64 = {"default", "view32", "view64", "both"}
VERSION_RE = re.compile(r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)")
PLUGIN_ID_RE = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
PROVIDER_ID_RE = re.compile(r"[a-z][a-z0-9_-]{0,31}")
EXT_RE = re.compile(r"[a-z0-9]{1,16}")


def validate_hint(hint: dict) -> None:
    hive = str(hint.get("hive", "")).upper()
    path = str(hint.get("path", "")).strip().replace("/", "\\").strip("\\")
    values = hint.get("values", [])
    wow64 = str(hint.get("wow64", "default")).lower()
    segments = path.split("\\") if path else []
    if (
        hive not in VALID_HIVES
        or wow64 not in VALID_WOW64
        or len(segments) < 2
        or segments[0].lower() != "software"
        or any(seg in ("", ".", "..") for seg in segments)
        or not isinstance(values, list)
        or not (1 <= len(values) <= 16)
        or any(not isinstance(v, str) or not v for v in values)
    ):
        raise ValueError(f"Invalid registry hint: {hint!r}")


def validate(directory: Path, tier: str) -> None:
    with (directory / "manifest.toml").open("rb") as manifest:
        plugin = tomllib.load(manifest)
    descriptor = json.loads((directory / "tests" / "registry.json").read_text("utf-8"))

    kind = plugin.get("kind", "plugin")
    permissions = plugin.get("permissions", [])
    events = plugin.get("events", [])
    ui_slots = plugin.get("ui_slots", [])
    providers = plugin.get("providers", [])

    if (
        plugin.get("id") != directory.name
        or not PLUGIN_ID_RE.fullmatch(directory.name)
        or not VERSION_RE.fullmatch(plugin.get("version", ""))
        or plugin.get("trust_tier") != tier
        or kind not in VALID_KINDS
        or plugin.get("host_version") != 3
        or not (events or ui_slots or providers)
        or not isinstance(permissions, list)
        or len(set(permissions)) != len(permissions)
        or not set(permissions) <= VALID_PERMISSIONS
        or not isinstance(ui_slots, list)
        or not set(ui_slots) <= VALID_SLOTS
        or not VERSION_RE.fullmatch(descriptor.get("min_app_version", ""))
        or any(not descriptor.get(key) for key in ("name", "author", "summary"))
    ):
        raise ValueError(f"Invalid plugin manifest or registry metadata in {directory}")

    provider_ids: list[str] = []
    if providers:
        if "game_discovery_read" not in permissions or len(providers) > 16:
            raise ValueError(f"Invalid discovery providers or permissions in {directory}")
        for provider in providers:
            pid = provider.get("id", "")
            label = provider.get("label", "")
            if not PROVIDER_ID_RE.fullmatch(pid) or not isinstance(label, str) or not label.strip():
                raise ValueError(f"Invalid provider identity in {directory}: {provider!r}")
            provider_ids.append(pid)
            for ext in provider.get("file_extensions", []):
                if not isinstance(ext, str) or not EXT_RE.fullmatch(ext):
                    raise ValueError(f"Invalid provider file extension in {directory}: {ext!r}")
            for root in provider.get("well_known_roots", []):
                if not isinstance(root, str) or not root.strip() or ".." in root:
                    raise ValueError(f"Invalid provider well_known_root in {directory}: {root!r}")
            for hint in provider.get("registry_hints", []):
                validate_hint(hint)
            for hint in provider.get("registry_enum_hints", []):
                validate_hint(hint)
        if len(set(provider_ids)) != len(provider_ids):
            raise ValueError(f"Duplicate provider id in {directory}")

    if descriptor.get("platforms", []) != provider_ids:
        raise ValueError(f"Registry platforms do not match manifest providers in {directory}")


if __name__ == "__main__":
    validate(Path(sys.argv[1]), sys.argv[2])
