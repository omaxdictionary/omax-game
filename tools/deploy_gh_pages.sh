#!/usr/bin/env bash
# Publish the built PWA to the repo's gh-pages branch.
# Usage: tools/deploy_gh_pages.sh <path-to-built-pwa> <remote-url-with-token>
# Example remote: https://<token>@github.com/omaxgames/omax-game.git
set -euo pipefail
SRC="${1:?built PWA directory}"
REMOTE="${2:?remote url}"
WORK="$(mktemp -d)"
cp -a "$SRC"/. "$WORK"/
touch "$WORK"/.nojekyll
cd "$WORK"
git init -q -b gh-pages
git add -A
git -c user.email=build@omaxgames -c user.name="OMAX Game Build" commit -qm "PWA build $(date -u +%Y-%m-%dT%H:%MZ)"
git push -f "$REMOTE" gh-pages
echo "pushed gh-pages"
