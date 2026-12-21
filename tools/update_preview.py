"""Publish the README screenshot under a URL that changes with the PNG bytes."""
from hashlib import sha256
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path("docs/eclipse-preview.png")
PREVIEW = re.compile(r'docs/generated/eclipse-[0-9a-f]{16}\.png')


def update_preview(root=ROOT):
    image = (root / SOURCE).read_bytes()
    if not image.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError(f"{SOURCE} must be a PNG")

    digest = sha256(image).hexdigest()[:16]
    link = f"docs/generated/eclipse-{digest}.png"
    target = root / link
    readme = root / "README.md"
    text = readme.read_text(encoding="utf-8")
    updated, count = PREVIEW.subn(link, text)
    if count != 2:
        raise ValueError("Expected the preview link and image in README.md")

    target.parent.mkdir(exist_ok=True)
    if not target.exists() or target.read_bytes() != image:
        target.write_bytes(image)
    if text != updated:
        readme.write_text(updated, encoding="utf-8", newline="\n")
    # Only retire copies created by this script. Leave other documentation alone.
    for old in target.parent.glob("eclipse-*.png"):
        if old != target and PREVIEW.fullmatch(old.relative_to(root).as_posix()):
            old.unlink()
    return link


if __name__ == "__main__":
    print(update_preview())
