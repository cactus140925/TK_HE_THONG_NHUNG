"""Run with vitis -s vitis/build.py from the extracted project."""
from pathlib import Path
import vitis

root = Path(__file__).resolve().parents[1]
xsa = root / "build" / "stopwatch.xsa"
workspace = root / "build" / "workspace"
if not xsa.is_file():
    raise SystemExit("Run vivado/build.tcl first")
if workspace.exists() and any(workspace.iterdir()):
    raise SystemExit("Existing workspace: reopen it in Vitis or rename it before rebuilding.")

client = vitis.create_client()
try:
    client.set_workspace(path=str(workspace))
    platform = client.create_platform_component(
        name="arty_platform", hw_design=str(xsa), cpu="microblaze_0",
        os="standalone", domain_name="standalone_mb"
    )
    platform.build()
    xpfm = workspace / "arty_platform" / "export" / "arty_platform" / "arty_platform.xpfm"
    if not xpfm.is_file():
        raise RuntimeError("Platform export missing: " + str(xpfm))
    app = client.create_app_component(
        name="stopwatch_app", platform=str(xpfm), domain="standalone_mb", template="empty"
    )
    app.import_files(from_loc=str(root / "vitis"), files=["main.c"], dest_dir_in_cmp="src")
    app.build()
    images = list((workspace / "stopwatch_app").rglob("*.elf"))
    if not images:
        raise RuntimeError("ELF missing. Check Vitis build log and linker script.")
    for image in images:
        print("ELF:", image)
finally:
    vitis.dispose()
