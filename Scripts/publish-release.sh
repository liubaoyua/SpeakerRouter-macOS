#!/bin/zsh
# Explicitly publishes main and its version tag after a successful local build.
set -euo pipefail
cd "${0:A:h:h}"
version=$(plutil -extract CFBundleShortVersionString raw Packaging/SpeakerRouter-Info.plist)
tag="v$version"
notes="Packaging/ReleaseNotes/$tag.md"
image="DerivedData/Releases/SpeakerRouter-$version.dmg"
repo="liubaoyua/SpeakerRouter-macOS"
commit=$(git rev-parse HEAD)

check_source() {
  [[ $(git branch --show-current) == main && $(git rev-parse HEAD) == "$commit" &&
     -z $(git status --porcelain --untracked-files=all --ignore-submodules=none) ]] ||
    { echo "Commit reviewed release changes on a clean main first." >&2; exit 1; }
}
check_source
[[ -s "$notes" ]] || { echo "Missing $notes" >&2; exit 1; }
[[ $(gh repo view --json nameWithOwner --jq .nameWithOwner) == "$repo" ]] ||
  { echo "Unexpected GitHub repository" >&2; exit 1; }
case $(git remote get-url --push origin) in
  "git@github.com:$repo.git"|"https://github.com/$repo"|"https://github.com/$repo.git") ;;
  *) echo "Unexpected origin push URL" >&2; exit 1 ;;
esac
git fetch origin main --tags
git merge-base --is-ancestor FETCH_HEAD "$commit" || { echo "Remote main has diverged" >&2; exit 1; }
if git show-ref --verify --quiet "refs/tags/$tag"; then
  echo "$tag already exists. Do not replace a published build." >&2
  exit 1
fi
git diff --check FETCH_HEAD "$commit"
swift test
./Scripts/test-driver.sh
./Scripts/package-dmg.sh
check_source
git tag -a "$tag" -m "SpeakerRouter $tag" "$commit"
git push --atomic origin "${commit}:refs/heads/main" "refs/tags/$tag"
{
  cat "$notes"
  printf '\n## SHA256\n\n```text\n'
  cat "$image.sha256"
  printf '```\n'
} | gh release create "$tag" "$image" "$image.sha256" --repo "$repo" \
      --verify-tag --latest --title "SpeakerRouter $tag" --notes-file -
