# OmniRoute Portable

Run [OmniRoute](https://www.npmjs.com/package/omniroute) — a local-first
AI gateway/router — from a single folder or USB drive. No system-wide
Node.js install, no admin rights, no files written outside this folder.

## How it works

Three tricks make an ordinary npm package portable:

1. **Bundled runtime** — the launcher downloads a pinned Node.js LTS
   build into `runtime/` on first run, instead of relying on whatever
   (if anything) is installed on the host.
2. **Local, non-global install** — `npm install omniroute --prefix app`
   puts OmniRoute and its `node_modules` inside `app/`, not the global
   npm directory.
3. **Redirected config/data** — `HOME` (and `APPDATA` / `XDG_*` on
   Windows/Linux respectively) are pointed at `data/` before launch, so
   OmniRoute's encryption key, SQLite database, and settings are written
   inside this folder instead of your OS user profile.

The result: copy the whole folder to a new machine or a USB drive, and
everything — app, config, and provider keys — moves with it.

## Folder structure

```
omniroute-portable/
├── launch.bat              # Windows entry point — double-click to run
├── launch.sh                # Linux/macOS entry point — thin, calls scripts/setup.sh
├── .gitignore
├── README.md
├── scripts/
│   ├── bootstrap.ps1         # Windows "mind" — all setup + launch logic
│   └── setup.sh               # Linux/macOS "mind" — all setup + launch logic
├── runtime/                 # (generated) portable Node.js binaries
│   ├── win64/                 #   created by scripts/bootstrap.ps1
│   └── linux/                  #   created by scripts/setup.sh
├── app/                     # (generated) OmniRoute install
│   └── node_modules/
│       └── omniroute/
│           └── bin/omniroute.mjs   # actual entry point launched directly
└── data/                    # (generated) all persistent state
    └── .omniroute/
        ├── .env              # STORAGE_ENCRYPTION_KEY, provider keys
        └── storage.sqlite    # database (settings, logs, usage)
```

`launch.bat` / `launch.sh` are intentionally thin — they just hand off
to the real logic in `scripts/`. This keeps one "mind" per OS and one
thin entry point per OS.

`runtime/`, `app/`, and `data/` are not tracked in git — see
[`.gitignore`](.gitignore). They're created automatically the first
time you run the launcher.

## Requirements

- Windows 10/11 (for `launch.bat`) or Linux/macOS (for `launch.sh`)
- Internet access on first run only, to download Node.js and OmniRoute
- ~3 GB free disk space (OmniRoute's install is ~2 GB unpacked)
- Windows: PowerShell available (bundled with Windows since Vista) for
  `scripts/bootstrap.ps1`
- Linux/macOS: `curl` and `tar` (present on virtually all distributions)

## Usage

**Windows**
```
Double-click launch.bat
```

**Linux / macOS**
```bash
bash launch.sh
```

This repository was published via GitHub's web upload rather than
`git push`, which does not preserve Unix executable bits. `bash
launch.sh` works regardless of the executable bit and is the
recommended way to run it. If you clone this repo and want `./launch.sh`
to work directly instead, run `chmod +x launch.sh scripts/setup.sh`
once after cloning.

On first run, expect this sequence:

| Step | What happens | Approx. time |
|---|---|---|
| 1 | Portable Node.js downloaded into `runtime/` | ~30s |
| 2 | `npm install omniroute` into `app/` | 2–5 min |
| 3 | OmniRoute boots, generates encryption key in `data/` | up to 60s |
| 4 | Dashboard available | — |

Every subsequent run skips steps 1–2 and starts in a few seconds.

Once running, open:

- **Dashboard:** http://localhost:20128
- **OpenAI-compatible API base URL:** http://localhost:20128/v1

## Configuration

Environment variables are set near the top of `scripts/bootstrap.ps1`
(Windows) / `scripts/setup.sh` (Linux/macOS) before OmniRoute starts.
Notable ones:

| Variable | Purpose | Notes |
|---|---|---|
| `REQUIRE_API_KEY` | Require an API key on `/v1/*` requests | **On by default in this launcher.** Generate a key from the dashboard's Quick Start before pointing an IDE/client at the API |
| ~~`OMNIROUTE_SERVER_HOST`~~ | Bind to a specific host | **Do not set to `127.0.0.1`** — see Known Issues below |

## Updating Node.js

The Node.js version is pinned (not auto-detected) for reproducibility:

- Windows: edit `$nodeVersion` in `scripts/bootstrap.ps1`
- Linux/macOS: edit `NODE_VERSION` in `launch.sh`

After bumping the version, delete the `runtime/` folder so it
re-downloads the new build on next launch.

## Known issues

- **"Server did not respond within 60s" on first boot.** This is
  OmniRoute's own CLI watchdog, not a launcher failure — first boot
  does cold SQLite setup and route compilation. Check the dashboard
  anyway; it's usually already up. Later launches boot in a few seconds.
- **Setting `OMNIROUTE_SERVER_HOST=127.0.0.1` breaks the server** — the
  app becomes unreachable at `localhost:20128` if this is set. Leave it
  unset and use `REQUIRE_API_KEY=true` to restrict access instead.
- **Security default:** OmniRoute listens on `0.0.0.0` with no API key
  required unless `REQUIRE_API_KEY=true` is set — anything on the same
  network can reach `/v1/*` and spend your configured provider credits.
- **`.bin/omniroute` is not directly executable on Windows** — npm
  generates a POSIX shell shim there. The launcher calls
  `app/node_modules/omniroute/bin/omniroute.mjs` directly instead.

## License

This launcher (the scripts and structure in this repository) is
released under the MIT License — see [`LICENSE`](LICENSE).

OmniRoute itself is a separate, third-party project installed from
[npm](https://www.npmjs.com/package/omniroute); it is not included in
this repository and is governed by its own license.
