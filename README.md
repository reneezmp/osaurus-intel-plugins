# Osaurus Intel Plugins

Native **x86_64** plugins for [Osaurus Intel](https://github.com/reneezmp/osaurus-intel) — the
fork that runs on pre-Apple-Silicon Macs (2012–2020 Intel, macOS Sequoia via OCLP).

These are **not** arm64 binaries. They are compiled with `clang -arch x86_64` and loaded via
`dlopen` by the Intel fork's native plugin host.

## Available Plugins

| Plugin | Tools | Description |
|---|---|---|
| **Time** | `get_current_time` | System clock — local/UTC ISO-8601, timezone, epoch |
| **Fetch** | `fetch` | HTTP GET any URL — returns status, headers, body |
| **Search** | `web_search` | DuckDuckGo web search — no API key needed |
| **Memo** | `memo_save`, `memo_list`, `memo_clear`, `ask_model` | Persistent notes (SQLite) + LLM queries |
| **Hello Intel** | `hello` | Proof-of-concept — confirms the dlopen pipeline works |

## How It Works

The app fetches [`plugins.json`](plugins.json) on the Plugins tab open, renders the Browse list,
and offers one-click Install. Installation downloads the pre-built `.dylib` and manifest, places
them in `~/.osaurus/Tools/<plugin_id>/`, and calls `PluginManager.loadAll()`.

## Repo Structure

```
├── plugins.json           # Index fetched by the app (one HTTP request)
├── plugins/               # PluginSpec-compatible JSONs (Path B forward compat)
├── dist/                  # Pre-built x86_64 dylibs + runtime manifests
├── src/                   # C source code
├── ABI/                   # Plugin ABI headers (from osaurus/Tools/PluginABI)
├── build.sh               # Build all from source → dist/
└── generate-index.sh      # Rebuild plugins.json from plugins/*.json
```

## Building from Source

```bash
# Install Xcode CLI tools first, then:
./build.sh           # Compile all plugins → dist/
./generate-index.sh   # Rebuild plugins.json
./build.sh install   # Build + install into ~/.osaurus/Tools/
```

Each plugin is a single `.c` file + the ABI header. No build system needed.

## Plugin Specs

`plugins/*.json` files follow the [PluginSpec](https://github.com/osaurus-ai/osaurus-tools) format
with `"arch": "x86_64"` artifacts — compatible with `CentralRepositoryManager` for future
Path B support (direct registry integration).

## License

MIT — same as the main Osaurus Intel fork.
