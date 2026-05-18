#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-}"
NOTES="${2:-}"

if [[ -z "$VERSION" || -z "$NOTES" ]]; then
  echo "Usage: ./scripts/release.sh <version> <notes>"
  echo "  e.g: ./scripts/release.sh 0.1 \"it's mvp\""
  exit 1
fi

# normalize to semver (0.1 → 0.1.0)
if [[ "$VERSION" =~ ^[0-9]+\.[0-9]+$ ]]; then
  VERSION="${VERSION}.0"
fi
TAG="v${VERSION}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$ROOT"

DIRTY=$(git status --porcelain | grep -v "^ M SKILL.md" | grep -v "^ M package" || true)
if [[ -n "$DIRTY" ]]; then
  echo "Error: working tree is dirty — commit or stash changes first"
  git status --short
  exit 1
fi

echo "→ building..."
npm run build

echo "→ running tests..."
npm test

echo "→ computing SHA256..."
HASH="$(sha256sum metricool.js | awk '{print $1}')"
echo "  $HASH"

echo "→ resolving GitHub repo..."
REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
DOWNLOAD_URL="https://github.com/${REPO}/releases/download/${TAG}/metricool.js"
echo "  $DOWNLOAD_URL"

echo "→ updating SKILL.md placeholders..."
sed -i "s|METRICOOL_SHA256|${HASH}|g" SKILL.md
sed -i "s|METRICOOL_DOWNLOAD_URL|${DOWNLOAD_URL}|g" SKILL.md

echo "→ updating package.json version..."
npm version "$VERSION" --no-git-tag-version --allow-same-version

echo "→ committing..."
git add metricool.js SKILL.md package.json package-lock.json
git commit -m "release: $TAG

$NOTES"

echo "→ tagging $TAG..."
git tag -a "$TAG" -m "$NOTES"

echo "→ pushing..."
git push && git push --tags

echo "→ creating GitHub release..."
gh release create "$TAG" \
  --title "$TAG" \
  --notes "$NOTES" \
  metricool.js \
  SKILL.md

echo "✓ released $TAG"
echo "  binary:  $DOWNLOAD_URL"
echo "  skill:   https://github.com/${REPO}/releases/download/${TAG}/SKILL.md"
