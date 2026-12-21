"""Compile, run offline regressions, and verify the contents of both Studio artifacts."""
from pathlib import Path
from hashlib import sha256
import subprocess
import sys
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"


def content(path):
    return path.read_text("utf-8-sig").strip()


def name(item):
    return item.findtext("./Properties/*[@name='Name']")


def verify_studio(path, place):
    root = ET.parse(path).getroot()
    children = {name(i): i for i in root.findall("./Item")}
    if place:
        storage = children["ReplicatedStorage"]
        items = {name(i): i for i in storage.findall("./Item")}
        clients = {name(i): i for i in root.iter("Item") if i.get("class") == "LocalScript"}
        assert set(clients) == {"Eclipse", "Showroom"}
        for key, filename in [("Eclipse", "Example"), ("Showroom", "Showroom")]:
            expected = content(ROOT / "examples" / (filename + ".client.luau"))
            assert clients[key].findtext("./Properties/*[@name='Source']").strip() == expected
        assert not any(i.get("class") == "Script" for i in root.iter("Item"))
    else:
        items = children
    lib = items["Vesper"]
    modules = {name(i): i for i in lib.iter("Item") if i.get("class") == "ModuleScript"}
    sources = list((ROOT / "src").glob("*.luau"))
    assert len(modules) == len(sources)
    for source in sources:
        key = "Vesper" if source.stem == "init" else source.stem
        assert modules[key].findtext("./Properties/*[@name='Source']").strip() == content(source), key
    print(f"{path.name} verified against all {len(sources)} library modules", flush=True)


def run(*args):
    subprocess.run(args, cwd=ROOT, check=True)


def verify_preview():
    original = (ROOT / "docs/eclipse-preview.png").read_bytes()
    version = sha256(original).hexdigest()[:16]
    path = f"docs/generated/eclipse-{version}.png"
    readme = content(ROOT / "README.md")
    assert (ROOT / path).read_bytes() == original
    assert f'href="{path}"' in readme and f'src="{path}"' in readme
    print(f"README preview and full-size link match {path}", flush=True)


verify_preview()
folders = ["src", "tests", "examples", "server", "dist", "licenses", "tools", "docs"]
files = sorted(p for folder in folders for p in (ROOT / folder).rglob("*")
               if p.is_file() and "__pycache__" not in p.parts)
files += sorted(ROOT.glob("*.md")) + sorted(ROOT.glob("*.project.json"))
files.append(ROOT / ".github/workflows/preview.yml")
run("luau-compile", "--null", *(str(p) for p in files if p.suffix == ".luau"))
for test in ["smoke", "controls", "navigation", "storage", "latest"]:
    run("lune", "run", f"tests/{test}.luau")
verify_studio(DIST / "Vesper.rbxmx", False)
verify_studio(DIST / "Eclipse.rbxlx", True)
if "--zip" in sys.argv:
    target = ROOT / "VesperUI-V2-Eclipse.zip"
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        for file in files:
            archive.write(file, file.relative_to(ROOT))
    with zipfile.ZipFile(target) as archive:
        assert archive.testzip() is None
        for file in files:
            assert archive.read(file.relative_to(ROOT).as_posix()) == file.read_bytes()
    print(f"{target.name} verified with {len(files)} files")
