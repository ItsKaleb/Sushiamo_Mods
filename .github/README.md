# ItsKaleb.SushiamoMods

Various mods created for [Sushiamo](TODO: Link to game on Steam).

## Project structure

```text
ItsKaleb.SushiamoMods/
├── .github/
│   ├── workflows/
│   ├── README.md             # This file.
│   ├── LICENSE.md            # Generic license that can apply to any mod in this repo.
│   ├── CONTRIBUTE.md         # Concise instructions for contributing to this repo, including dependencies (like an installed copy of the game, `Task` tooling use), generic instructions about adding tests, etc.
│   └── CODEOWNERS
├── build/                    # Contains generic bash scripts that can be used to build any mod, based on the mod name, as long as it follows the structure below.
├── mod_name/                 # Document the generic structure of a mod once, will be replicated multiple times in practice.
│   ├── src/
│   │   ├── mod_main.gd       # Entrypoint for the mod.
│   │   ├── scripts/          # Additional `.gd` scripts for the mod.
│   │   ├── assets/           # Visual assets (eg. sprites) for the mod.
│   │   └── strings.csv       # Contains localisation keys for in-game strings
│   ├── tests/
│   │   ├── unit/             # Unit tests for the scripts in src/, must be runnable without a copy of Sushiamo available.
│   │   └── integration/      # Tests that confirm the mod integrates with the game properly, may require an available installation of Sushiamo.
│   ├── README.md             # README for the mod, will be bundled in release artifact and displayed on Thunderstore page.
│   ├── icon.png              # Icon for the mod, displayed in-game and on Thunderstore
│   ├── manifest.json
│   └── Taskfile.yaml         # Per-mod Taskfile.
└── Taskfile.yaml             # Root Taskfile.
```

## Versioning

This repo uses [`release-please`](https://github.com/googleapis/release-please) with [*conventional commits*](https://www.conventionalcommits.org/en/v1.0.0/).

Releases are prefixed with the mod name.
> Eg. tacoamo-v1.0.0

## Output structure

Mods are published as `.zip` files, uploaded to [Thunderstore.io](https://thunderstore.io/c/sushiamo/).

```text
ItsKaleb-ModName-x.x.x.zip/
├── README.md
├── LICENSE.md
├── manifest.json
├── icon.png
└── mods-unpacked/
    └── ItsKaleb-ModName/
        ├── mod_main.gd
        ├── manifest.json
        ├── strings.csv
        ├── scripts/
        └── assets/
```

### Where each file comes from

| Destination in `.zip` | Source from repo root | Notes |
| --- | --- | --- |
| README.md | mod_name/README.md | Required by Thunderstore, rendered as the mod home-page |
| LICENSE.md | .github/LICENSE.md | |
| manifest.json | mod_name/manifest.json | Required by Thunderstore, not used by mod loader |
| icon.png | mod_name/icon.png | Required by Thunderstore |
| mods-unpacked/ItsKaleb-ModName/mod_main.gd | mod_name/src/mod_main.gd | Entrypoint for mod loader |
| mods-unpacked/ItsKaleb-ModName/manifest.json | mod_name/manifest.json | Required by mod loader, should be identical to `manifest.json` from `.zip` root |
| mods-unpacked/ItsKaleb-ModName/strings.csv | mod_name/src/strings.csv | |
| mods-unpacked/ItsKaleb-ModName/scripts/ | mod_name/src/scripts/ | |
| mods-unpacked/ItsKaleb-ModName/assets/ | mod_name/src/assets/ | |
