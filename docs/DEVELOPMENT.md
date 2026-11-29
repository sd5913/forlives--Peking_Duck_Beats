# Development baseline

I am preparing the repository for shared implementation while my teammates and I discuss the design. This baseline checks repository files and the [interaction input contract](INPUT-ARCHITECTURE.md); the [game engine decision](ENGINE-DECISION.md) is separate from the Python development tooling.

## Run the checks

Install Git and Python 3.9 or later. No Python packages are required. From the repository root:

```sh
# macOS / Linux
python3 tools/check_repository.py
python3 -m unittest discover -s tests -v
```

```powershell
# Windows with the Python launcher
py -3 tools/check_repository.py
py -3 -m unittest discover -s tests -v
```

The script reads Git-tracked and non-ignored untracked Markdown, Python, JSON, YAML and Godot text files. It reports unresolved conflict markers, UTF-8 decoding errors, invalid Python/JSON syntax and missing or case-mismatched simple inline Markdown file links. Exit code 0 means these checks passed, 1 means a file check failed, and 2 means Git could not list the checkout.

The file checker does not execute the game, validate YAML/Godot syntax, visit external links, inspect Markdown reference links/anchors or scan for secrets. GitHub Actions runs the file checker and interaction contract tests on Linux, Windows and macOS for pushes and pull requests. These checks do not establish that a teammate can play.

CI uses Python 3.13 on all three operating systems. On 16 November, the PR #7 Ubuntu log showed that installation of Python 3.9 failed on the new Ubuntu 26.04 runner before any project check ran. The actions/python-versions manifest lists Python 3.13 builds for that runner, so the workflow now selects 3.13; no checks or operating systems were removed. This CI choice does not itself verify compatibility with every older Python version.

## Shared files

- `.editorconfig` suggests UTF-8 and LF text, with tabs for GDScript.
- `.gitattributes` normalises selected text formats and preserves binary assets.
- `.gitignore` excludes local environment files, Python/Godot caches and root export folders. Keep source assets, `project.godot` and Godot UID files in version control when they exist.

These rules do not remove files already tracked by Git. I will review changes before committing, especially new assets and configuration.

## Game development

I selected Godot 4.7.2 Standard with GDScript and Compatibility rendering. Install the pinned [official build](https://godotengine.org/download/archive/4.7.2-stable/) for your OS. Import [game/project.godot](../game/project.godot) and run the project to open the workbench scaffold. See the [technical module](technical/README.md) for the input check and scene ownership. Python remains development tooling only.

The game viewport is 1440×900. To inspect an individual order, roasting or cooking station, open its corresponding `game/scenes/shift/*_preview.tscn` and use **Run Current Scene** (F6). The underlying station scenes are integration components and require the shared game session, so running those source scenes directly will not initialize their UI.

See [shared status and handoff](PROJECT-STATUS.md) before working from another computer.
