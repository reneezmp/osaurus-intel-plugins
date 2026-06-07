#!/bin/bash
# Generate plugins.json from the PluginSpec files in plugins/ and the built
# dylibs in dist/. Run this after build.sh or after updating any manifest.
#
# The index is a denormalized cache of display metadata — the app fetches it
# in one HTTP request to render the Browse UI. Each plugin's canonical spec
# lives in plugins/<id>.json (PluginSpec format, for future Path B support).

set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"

/usr/bin/python3 - "$HERE" <<'PY'
import json, os, sys, hashlib

here = sys.argv[1]
dist_dir = os.path.join(here, "dist")
plugins_dir = os.path.join(here, "plugins")

entries = []

for fname in sorted(os.listdir(plugins_dir)):
    if not fname.endswith(".json"):
        continue
    with open(os.path.join(plugins_dir, fname)) as f:
        spec = json.load(f)

    pid = spec["plugin_id"]
    name = spec.get("name", pid)
    desc = spec.get("description", "")
    authors = spec.get("authors")
    caps = spec.get("capabilities", {})

    # Pick latest version
    versions = sorted(spec.get("versions", []), key=lambda v: v["version"], reverse=True)
    latest = versions[0] if versions else None
    version = latest["version"] if latest else "0.0.0"

    # Find x86_64 artifact
    artifact = None
    if latest:
        for a in latest.get("artifacts", []):
            if a.get("arch") == "x86_64" and a.get("os") == "macos":
                artifact = a
                break

    # Tools from capabilities
    tools = []
    for t in caps.get("tools", []):
        tools.append({
            "id": t["name"],
            "description": t.get("description", "")
        })

    # Read manifest.json from dist/ for instructions + secrets
    manifest_path = os.path.join(dist_dir, pid.rsplit("-", 1)[0], "manifest.json")
    # Fallback: try common directory name pattern
    if not os.path.exists(manifest_path):
        for sub in os.listdir(dist_dir):
            mp = os.path.join(dist_dir, sub, "manifest.json")
            if os.path.exists(mp):
                with open(mp) as f:
                    m = json.load(f)
                if m.get("plugin_id") == pid:
                    manifest_path = mp
                    break

    instructions = None
    secrets = []
    if os.path.exists(manifest_path):
        with open(manifest_path) as f:
            mf = json.load(f)
        instructions = mf.get("instructions")
        for s in mf.get("secrets", []):
            secrets.append({
                "id": s.get("id", ""),
                "label": s.get("label", ""),
                "description": s.get("description"),
                "required": s.get("required", False),
                "secret": s.get("secret", False),
                "url": s.get("url")
            })

    dl_url = artifact["url"] if artifact else ""
    sha = artifact["sha256"] if artifact else ""
    size = artifact.get("size") if artifact else None

    entries.append({
        "id": pid,
        "name": name,
        "version": version,
        "description": desc,
        "authors": authors,
        "tools": tools,
        "download_url": dl_url,
        "manifest_url": dl_url.replace("plugin.dylib", "manifest.json") if dl_url else "",
        "sha256": sha,
        "size": size,
        "instructions": instructions,
        "secrets": secrets
    })

index = {"version": 1, "plugins": entries}

out_path = os.path.join(here, "plugins.json")
with open(out_path, "w") as f:
    json.dump(index, f, indent=2)
    f.write("\n")

print(f"✅ Generated plugins.json with {len(entries)} plugins.")
PY
