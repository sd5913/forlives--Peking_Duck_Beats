"""Export and smoke-test a Godot project pack for review; standard library only."""
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import platform
import shutil
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
REPOSITORY = "https://github.com/sd5913/forlives--magic_kitchen"
ERROR_MARKERS = ("SCRIPT ERROR:", "ERROR:", "Assertion failed")


def run(arguments, log_path, timeout=180):
    result = subprocess.run(arguments, cwd=ROOT, capture_output=True, text=True,
                            timeout=timeout)
    output = result.stdout + result.stderr
    log_path.write_text(output, encoding="utf-8")
    if result.returncode or any(marker in output for marker in ERROR_MARKERS):
        raise RuntimeError("Command failed; see " + str(log_path))
    return output.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, help="Godot 4.7.2 executable")
    parser.add_argument("--output", default=str(ROOT / "build" / "review_candidate"))
    args = parser.parse_args()
    output = Path(args.output).expanduser().resolve()
    # Exported files are deliberately ignored and must never overwrite source files.
    if output == ROOT or output == ROOT / "game" or ROOT / "game" in output.parents:
        parser.error("Choose an output directory outside game/ and the repository root itself.")
    output.mkdir(parents=True, exist_ok=True)
    logs = output / "checks"
    logs.mkdir(exist_ok=True)
    try:
        engine = run([args.godot, "--version"], logs / "engine.txt")
        if not engine.startswith("4.7.2."):
            raise RuntimeError("Use the project's Godot 4.7.2 Standard version.")
        run([args.godot, "--headless", "--path", str(ROOT / "game"),
             "--editor", "--import", "--quit"], logs / "import.log")
        pack = output / "magic_kitchen.pck"
        run([args.godot, "--headless", "--path", str(ROOT / "game"),
             "--export-pack", "Project Pack", str(pack)], logs / "export.log")
        if not pack.is_file() or pack.stat().st_size == 0:
            raise RuntimeError("Export did not produce a non-empty project pack.")
        run([args.godot, "--headless", "--main-pack", str(pack), "--quit-after", "10"],
            logs / "launch.log")
    except (OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        print(str(error), file=sys.stderr)
        return 1
    commit = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT,
                            capture_output=True, text=True, check=True).stdout.strip()
    dirty = bool(subprocess.run(["git", "status", "--porcelain"], cwd=ROOT,
                               capture_output=True, text=True, check=True).stdout)
    metadata = {
        "repository": REPOSITORY, "source_commit": commit,
        "working_tree_has_changes": dirty, "godot": engine,
        "built_at_utc": datetime.now(timezone.utc).isoformat(),
        "verified_host": platform.system(),
        "checks": ["source_import", "project_pack_export", "headless_pack_startup"],
        "not_verified_by_this_tool": ["human_playtest", "camera_accuracy", "other_operating_systems"],
        "distribution_status": "development_review_candidate",
    }
    (output / "build_info.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    (output / "CANVAS-URL.txt").write_text(REPOSITORY + "\n", encoding="utf-8")
    for name in ("READINESS-2026-11-25.md", "PLAYTEST-RECORD.md", "FEEDBACK-AND-CHANGES.md"):
        shutil.copy2(ROOT / "docs" / "assessment" / name, output / name)
    shutil.copy2(ROOT / "CREDITS.md", output / "CREDITS.md")
    licenses = output / "licenses"
    licenses.mkdir(exist_ok=True)
    shutil.copy2(ROOT / "game" / "assets" / "fonts" / "bree_serif_license.txt", licenses)
    (output / "README.md").write_text("""# Peking Duck Beats review candidate / 候选试玩包

Install Godot 4.7.2 Standard, then run its executable with:

先安装 Godot 4.7.2 Standard，再使用对应可执行文件启动：

```sh
Godot --main-pack magic_kitchen.pck
```

Replace `Godot` with the executable's actual path; run from this folder.

请将 `Godot` 替换为实际可执行文件路径，在本目录运行。

Start from the cover and guide, read the guest dialogue and accept a ticket. Roast: 1/2/3 select each duck; first cue turns it, second takes it out. After all three are out, slice with 1 on the ring cue. Three cuts fill a plate; 2 sends it. Send all three plates before cooking. Later orders can use remaining prepared plates. Prepare: 1 duck,
2 hawthorn, 3 scallion, 4 cucumber, 5 sauce; Space rolls. Click Complete order,
wait three seconds, then return. Mouse cards work too. Esc pauses;
focus loss clears held input without pausing. M toggles mute.

从封面和引导进入，读完顾客对话并接单。烤炉：1／2／3 分别操作三只鸭的翻面和出炉。全部出炉后，按圆环提示用 1 切片，每只三刀，用 2 送出满盘。三盘送出后进入料理，后续订单可领取剩余备料。料理：1 鸭肉、2 山楂、3 葱、
4 黄瓜、5 酱，空格卷制。点击完成订单，三秒后返回；也可鼠标点击卡片。
Esc 暂停，失焦清除按住的输入但不停表；M 静音。

This is a project pack, not a standalone application. It needs no API key.
Camera launching requires the source checkout and its separate environment.
The tool checks import, export and headless startup on the recorded host;
it does not establish a human trial or verification on another OS.
Final language assets, audio and rule reconciliation remain open. The shared reference
was co-created by the team with AIGC; see the repository CREDITS.

这是需要 Godot 的资源包，不是独立应用，不需要 API 密钥。
摄像头启动需要源码和另外配置的环境。本工具检查记录平台的导入、导出及无窗口启动，
不能代表真人试玩或其他系统验证。中文评价素材、音效和规则统一仍待处理。
公共参考图由小组与 AIGC 协作生成，来源说明见仓库 CREDITS。

Source, full setup and credits / 源码、运行说明及致谢：
https://github.com/sd5913/forlives--magic_kitchen

Canvas takes the repository URL, not this local folder. Keep the same repository
accessible through the deadline. See the readiness document for the verified receipt.

Canvas 提交仓库 URL，不提交本机目录；截止前持续完善并保持同一仓库可访问。
已确认的提交回执见交付核对文件。
""", encoding="utf-8")
    archive = output.parent / (output.name + ".zip")
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as bundle:
        names = ["magic_kitchen.pck", "build_info.json", "CANVAS-URL.txt", "README.md",
                 "READINESS-2026-11-25.md", "PLAYTEST-RECORD.md", "FEEDBACK-AND-CHANGES.md",
                 "CREDITS.md", "licenses/bree_serif_license.txt", "checks/engine.txt", "checks/import.log",
                 "checks/export.log", "checks/launch.log"]
        for name in names:
            path = output / name
            bundle.write(path, path.relative_to(output.parent))
    with zipfile.ZipFile(archive) as bundle:
        if bundle.testzip() is not None:
            print("ZIP integrity check failed", file=sys.stderr)
            return 1
    print("Review pack exported and startup checked: " + str(archive))
    return 0


if __name__ == "__main__":
    sys.exit(main())
