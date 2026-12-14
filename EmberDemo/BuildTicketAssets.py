"""Compile the project and create/verify the four ticket assets with a local UE 5.9."""
from pathlib import Path
import argparse
import platform
import subprocess
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine", type=Path, help="UE_5.9 installation directory")
    args = parser.parse_args()
    base = Path(__file__).resolve().parent
    project = base / "EmberDemo.uproject"
    engine = args.engine.resolve() / "Engine"
    if sys.platform == "win32":
        target, script, binary = "Win64", "Build.bat", "UnrealEditor-Cmd.exe"
    elif sys.platform == "linux":
        target, script, binary = "Linux", "Linux/Build.sh", "UnrealEditor"
    else:
        parser.error(f"Unsupported build host: {platform.system()}")
    build = engine / "Build/BatchFiles" / script
    editor = engine / "Binaries" / target / binary
    for tool in (build, editor):
        if not tool.is_file():
            parser.error(f"UE 5.9 tool missing: {tool}")
    data = base / "Content/EmberData"
    if not all((data / filename).is_file() for filename in ("park.bin", "Terminal.bin")):
        subprocess.run(["node", "build.cjs"], cwd=base.parent, check=True)
    subprocess.run([str(build), "EmberDemoEditor", target, "Development",
                    f"-Project={project}", "-WaitMutex", "-NoHotReloadFromIDE"], check=True)
    subprocess.run([str(editor), str(project), "-unattended", "-nop4", "-nullrhi",
                    "-EnablePlugins=PythonScriptPlugin,EditorScriptingUtilities",
                    "-run=pythonscript", f"-script={base / 'CreateTicketAssets.py'}"], check=True)
    for name in ("BP_ArenaTicket", "BP_ArenaTurnstile", "BP_TicketTerminal", "WBP_TicketTerminal"):
        asset = base / "Content/Long/Tickets" / f"{name}.uasset"
        if not asset.is_file() or asset.stat().st_size == 0:
            raise RuntimeError(f"Missing generated package: {asset}")
    print("EmberDemoEditor built and all four asset packages found.")


if __name__ == "__main__":
    main()
