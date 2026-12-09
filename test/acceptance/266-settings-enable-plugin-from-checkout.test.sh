#!/usr/bin/env bash
# #266: Given this repo's .claude/settings.json, then it makes the checkout a known marketplace and enables the plugin
# agent-factory from it, with the keys that Claude Code reads.
# The keys: extraKnownMarketplaces (or its alias additionalMarketplaces) maps a marketplace name to a source, and
# enabledPlugins maps "<plugin>@<marketplace name>" to true. "The checkout" is a local source that names this
# checkout wherever it's cloned: a "directory" source whose path is the checkout's root, or a "file" source whose path
# is its .claude-plugin/marketplace.json, given relative to the root. An absolute path names one machine's copy.
source "$(dirname "$0")/../lib/factory.sh"
settings="$ROOT/.claude/settings.json"
[ -f "$settings" ] || fail "no .claude/settings.json"
python3 - "$ROOT" <<'EOF' || fail "the settings don't enable agent-factory from the checkout's marketplace"
import json, os, sys

root = os.path.realpath(sys.argv[1])
try:
    with open(os.path.join(root, ".claude", "settings.json"), encoding="utf-8") as f:
        settings = json.load(f)
except (OSError, ValueError) as e:
    sys.exit(f"can't read .claude/settings.json as JSON: {e}")
if not isinstance(settings, dict):
    sys.exit(".claude/settings.json isn't a JSON object")


def at_root(path):
    """The real path that a relative path in the settings names, from the checkout's root, or None."""
    if not isinstance(path, str) or path == "" or os.path.isabs(path) or path.startswith("~"):
        return None
    return os.path.realpath(os.path.join(root, path))


def names_checkout(entry):
    """The checkout's marketplace.json, if this marketplace entry names the checkout, or None."""
    source = entry.get("source") if isinstance(entry, dict) else None
    if not isinstance(source, dict):
        return None
    path = at_root(source.get("path"))
    if path is None:
        return None
    manifest = os.path.join(root, ".claude-plugin", "marketplace.json")
    if source.get("source") == "directory" and path == root:
        return manifest
    if source.get("source") == "file" and path == os.path.realpath(manifest):
        return manifest
    return None


marketplaces = {}
for key in ("extraKnownMarketplaces", "additionalMarketplaces"):
    value = settings.get(key)
    if isinstance(value, dict):
        marketplaces.update(value)
ours = {name: names_checkout(entry) for name, entry in marketplaces.items()}
ours = {name: manifest for name, manifest in ours.items() if manifest}
if not ours:
    sys.exit(f"no marketplace names the checkout by a relative path; marketplaces: {json.dumps(marketplaces)}")

enabled = settings.get("enabledPlugins")
if not isinstance(enabled, dict):
    sys.exit(f"enabledPlugins isn't an object: {json.dumps(enabled)}")
for name, manifest in ours.items():
    if enabled.get(f"agent-factory@{name}") is not True:
        continue
    with open(manifest, encoding="utf-8") as f:
        listed = [p.get("name") for p in json.load(f).get("plugins", []) if isinstance(p, dict)]
    if "agent-factory" in listed:
        sys.exit(0)
    sys.exit(f"the checkout's marketplace lists no plugin agent-factory: {listed}")
sys.exit(f"enabledPlugins doesn't set agent-factory@<{'|'.join(ours)}> to true: {json.dumps(enabled)}")
EOF
exit 0
