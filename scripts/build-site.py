#!/usr/bin/env python3
"""Builds Kistulentz's public site: the front page, the privacy policy and support.

    python3 scripts/build-site.py <output-dir>

The output goes in the kistulentz/ folder of the beauregardhenry/software repository, which
GitHub Pages serves at https://software.withsasquatch.com/kistulentz/. The policy and support
pages are rendered from PRIVACY.md and docs/support.md, so edit those files and rebuild rather
than editing the HTML. The front page is docs/site; its screenshot is a capture of the app's window.
Everything already in <output-dir> except .git is replaced.

Needs macOS: the icon is resized with sips.
"""
import html
import re
import shutil
import subprocess
import sys
from pathlib import Path

if len(sys.argv) != 2:
    sys.exit("usage: python3 scripts/build-site.py <output-dir>")

ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]).resolve()
if OUT == ROOT or OUT in ROOT.parents:
    sys.exit(f"{OUT} contains this repository, and building there would erase it.")

ICON = ROOT / "AppSources/Kistulentz/Assets.xcassets/AppIcon.appiconset/icon_512x512.png"

# The icon's navy and orange, with the orange darkened on white so links stay readable.
STYLE = """
:root{--bg:#fff;--fg:#14284b;--muted:#52617d;--accent:#b84300;--card:#f2f5fa}
@media (prefers-color-scheme:dark){:root{--bg:#0b1730;--fg:#e9eef8;--muted:#aab8d2;--accent:#ff9a57;--card:#15264a}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.65 system-ui,-apple-system,"Segoe UI",sans-serif}
main{max-width:42rem;margin:0 auto;padding:2rem 1.25rem 4rem}
h1,h2{font-family:ui-serif,"New York",Georgia,serif}
h1{font-size:2rem;line-height:1.2;text-wrap:balance;margin:.2rem 0 .4rem}
h2{font-size:1.35rem;line-height:1.3;margin:2rem 0 .4rem}
p,li{color:var(--fg);overflow-wrap:break-word}
ul,ol{padding-left:1.4rem}
li{margin:.3rem 0}
a{color:var(--accent);overflow-wrap:anywhere}
code{font:.88em ui-monospace,Menlo,monospace;background:var(--card);border-radius:4px;padding:.1em .3em;overflow-wrap:anywhere}
.muted{color:var(--muted)}
.brand{display:flex;align-items:center;gap:.75rem;margin-bottom:1.5rem}
.brand img{width:56px;height:56px}
.brand a{font-weight:700;text-decoration:none;color:var(--fg);font-size:1.15rem}
.card{background:var(--card);border-radius:12px;padding:.4rem 1.4rem;margin:1.5rem 0}
footer{margin-top:3rem;color:var(--muted);font-size:.9rem}
"""


def page(title, body, description, depth=0):
    root = "../" * depth
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title>
<meta name="description" content="{html.escape(description)}">
<link rel="icon" href="{root}icon.png">
<style>{STYLE}</style></head>
<body><main>
<div class="brand"><img src="{root}icon.png" alt=""><a href="{root or './'}">Kistulentz</a></div>
{body}
<footer>Kistulentz, from <a href="https://software.withsasquatch.com/">WithSasquatch.com</a></footer>
</main></body></html>
"""


def inline(text):
    def prose(part):
        part = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", part)
        return re.sub(r"\[(.+?)\]\(((?:https?://|mailto:)[^)\s]+)\)", r'<a href="\2">\1</a>', part)

    # Odd pieces were between backticks, and nothing inside those is formatted.
    pieces = html.escape(text).split("`")
    return "".join(f"<code>{p}</code>" if i % 2 else prose(p) for i, p in enumerate(pieces))


def markdown(source):
    """Handles only what the two pages use: # and ## headings, lists, paragraphs, inline marks."""
    out, items, para = [], [], []
    kind = "ul"

    def flush():
        nonlocal items, para
        if items:
            out.append(f"<{kind}>" + "".join(f"<li>{inline(i)}</li>" for i in items) + f"</{kind}>")
            items = []
        if para:
            out.append("<p>" + inline(" ".join(para)) + "</p>")
            para = []

    for line in source.splitlines():
        item = re.match(r"(-|\d+\.) (.+)", line)
        if line.startswith("# "):
            flush()
            out.append(f"<h1>{inline(line[2:])}</h1>")
        elif line.startswith("## "):
            flush()
            out.append(f"<h2>{inline(line[3:])}</h2>")
        elif item:
            new_kind = "ul" if item[1] == "-" else "ol"
            if para or new_kind != kind:
                flush()
            kind = new_kind
            items.append(item[2])
        elif not line.strip():
            flush()
        elif items and line.startswith("  "):
            items[-1] += " " + line.strip()
        else:
            if items:
                flush()
            para.append(line.strip())
    flush()
    return "\n".join(out)


policy = (ROOT / "PRIVACY.md").read_text(encoding="utf-8")
support = (ROOT / "docs/support.md").read_text(encoding="utf-8")

if OUT.exists():
    for child in OUT.iterdir():
        if child.name != ".git":
            shutil.rmtree(child) if child.is_dir() else child.unlink()
(OUT / "privacy").mkdir(parents=True, exist_ok=True)
(OUT / "support").mkdir(parents=True, exist_ok=True)
subprocess.run(["sips", "-z", "256", "256", str(ICON), "--out", str(OUT / "icon.png")],
               check=True, stdout=subprocess.DEVNULL)

(OUT / "privacy/index.html").write_text(page(
    "Kistulentz privacy policy", markdown(policy),
    "What Kistulentz keeps on your Mac, when it uses the network, and what the optional AI features send.",
    depth=1), encoding="utf-8")

(OUT / "support/index.html").write_text(page(
    "Kistulentz support", markdown(support),
    "How to get help with Kistulentz, install it, set up or turn off AI, and find your documents.",
    depth=1), encoding="utf-8")

# The front page is docs/site. Its buttons go to the Mac App Store once APP_ID is set; until then they
# say it's coming soon and open an email to ask for word when it's out.
PRICE = "$19.99"
APP_ID = None   # the Mac App Store app's Apple ID, as a string, from App Store Connect > App Information
# Apple's number for this developer, from App Store Connect > Analytics > Campaigns. With it, Campaigns tells
# downloads from each button apart ("site-hero", "site-demo"...), once five people have come through one.
PROVIDER = "129715574"
NOTIFY = "mailto:kistulentz@withsasquatch.com?subject=Tell%20me%20when%20Kistulentz%20is%20out"


def cta(match):
    if APP_ID:
        url = f"https://apps.apple.com/app/apple-store/id{APP_ID}?pt={PROVIDER}&ct=site-{match[1]}&mt=8"
        label = "Get Kistulentz" if match[1] == "bar" else "Get it on the Mac App Store"
    else:
        url, label = NOTIFY, "Tell me when it’s out"
    return f'<a class="buy" href="{html.escape(url)}">{label}</a>'


shutil.copytree(ROOT / "docs/site", OUT, dirs_exist_ok=True, ignore=shutil.ignore_patterns(".*"))
landing = (ROOT / "docs/site/index.html").read_text(encoding="utf-8")
landing = re.sub(r"\{\{CTA:(\w+)\}\}", cta, landing).replace("{{PRICE}}", PRICE)
landing = landing.replace("{{AVAIL}}", "On the Mac App Store" if APP_ID else "Coming soon to the Mac App Store")
(OUT / "index.html").write_text(landing, encoding="utf-8")
print("Built", OUT)
