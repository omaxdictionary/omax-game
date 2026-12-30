#!/usr/bin/env python3
"""Export the Godot web build and turn it into an installable PWA.

Usage: python3 tools/build_web.py <godot-binary> <out-dir>
Godot must have the 4.5 web export templates installed.
"""
import json, os, shutil, subprocess, sys

godot, out = sys.argv[1], sys.argv[2]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

if os.path.isdir(out):
    shutil.rmtree(out)
os.makedirs(out)
subprocess.run([godot, "--headless", "--path", root, "--export-release", "Web",
                os.path.join(out, "index.html")], check=True)

src512 = os.path.join(out, "index.512x512.png")
shutil.copyfile(src512, os.path.join(out, "icon-512.png"))
try:
    from PIL import Image
    Image.open(src512).resize((192, 192)).save(os.path.join(out, "icon-192.png"))
    Image.open(src512).resize((512, 512)).save(os.path.join(out, "icon-maskable-512.png"))
except ImportError:
    shutil.copyfile(src512, os.path.join(out, "icon-192.png"))
    shutil.copyfile(src512, os.path.join(out, "icon-maskable-512.png"))

manifest = {
    "name": "OMAX Game",
    "short_name": "OMAX",
    "description": "OMAX 3D open-world game - first playable slice.",
    "start_url": "./index.html",
    "scope": "./",
    "display": "standalone",
    "display_override": ["fullscreen", "standalone"],
    "orientation": "landscape",
    "background_color": "#171c29",
    "theme_color": "#171c29",
    "icons": [
        {"src": "icon-192.png", "sizes": "192x192", "type": "image/png"},
        {"src": "icon-512.png", "sizes": "512x512", "type": "image/png"},
        {"src": "icon-maskable-512.png", "sizes": "512x512", "type": "image/png", "purpose": "maskable"},
    ],
}
with open(os.path.join(out, "index.manifest.json"), "w") as f:
    json.dump(manifest, f, indent=2)

html_path = os.path.join(out, "index.html")
html = open(html_path).read()
inject = ('<meta name="theme-color" content="#171c29">\n'
          '<meta name="mobile-web-app-capable" content="yes">\n'
          '<meta name="apple-mobile-web-app-capable" content="yes">\n'
          '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">\n'
          '<link rel="apple-touch-icon" href="index.apple-touch-icon.png">\n')
if 'name="theme-color"' not in html:
    html = html.replace('</head>', inject + '</head>')
open(html_path, "w").write(html)
print("PWA written to", out)
