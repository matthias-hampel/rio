#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=matthias-hampel/rio
case "$*" in
  ""|--dry-run) ;;
  *) echo "Usage: $0 [--dry-run]" >&2; exit 2 ;;
esac
sha=$(git rev-parse HEAD)
check_source() {
  [[ $(git branch --show-current) == custom && -z $(git status --porcelain) &&
     $(git rev-parse HEAD) == "$sha" &&
     $(gh api "repos/$repo/git/ref/heads/custom" --jq .object.sha) == "$sha" ]] ||
    { echo "Release requires a clean custom matching $repo on GitHub." >&2; exit 1; }
}
check_source
dmg=$(scripts/fork-build.sh | tail -n 1)
[[ -s "$dmg" ]]
check_source
version=${dmg#release/Rio-}
version=${version%-arm64.dmg}
tag="fork-$version-$(date +%Y%m%d)-${sha:0:8}"
echo "$repo: $tag ($dmg)"
if [[ ${1:-} != --dry-run ]]; then
  gh release create "$tag" "$dmg" --repo "$repo" --target "$sha" --title "Rio $version (Apple Silicon)" \
    --notes "Personal fork build for Apple Silicon. Ad-hoc signed, not notarized."
fi
