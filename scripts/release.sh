#!/bin/sh
# Releases a version: tests it, builds it for every platform, commits and pushes
# it, sends the iOS and Mac apps to TestFlight and leaves the Chrome and Firefox
# zips in dist/ to upload by hand.
#
#   sh scripts/release.sh [--dry-run] <version> <message>
#
# A dry run builds and signs everything, then puts the version back instead of
# committing, pushing or sending anything.
#
# The same version again is its next build. The commit is every change to files
# git knows about, so `git add` new ones first. Everything is built from what's
# staged, so the stores get what's in the commit even if files change meanwhile.
# If anything fails before the commit, the version goes back to what it was.
#
# Uploads use the Apple account signed in to Xcode.
set -eu

die() { echo "error: $*" >&2; exit 1; }
dry=
[ "${1:-}" != --dry-run ] || { dry=1; shift; }
[ $# -eq 2 ] && [ -n "$2" ] || die "usage: sh scripts/release.sh [--dry-run] <version> <message>"
version=$1
message=$2
cd "$(dirname "$0")/.."
config=version.xcconfig
project=apple/Instead.xcodeproj/project.pbxproj

echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "$version isn't a version like 1.3.0"
current=$(sed -n 's/^MARKETING_VERSION = //p' $config)
[ "$(printf '%s\n' "$current" "$version" | sort -V | tail -1)" = "$version" ] || die "$version is older than $current"
[ "$(git branch --show-current)" = main ] || die "not on main"
git fetch -q origin main
[ "$(git rev-list --count HEAD..origin/main)" = 0 ] || die "origin/main has commits this doesn't, so pull first"
new=$(git ls-files --others --exclude-standard)
unbuilt=$(git ls-files --others --exclude-standard -- apple src website scripts test)
[ -z "$unbuilt" ] || die "these would be left out of the build, so git add or delete them:
$unbuilt"

build=1
[ "$version" != "$current" ] || build=$(($(sed -n 's/.*CURRENT_PROJECT_VERSION = \([0-9]*\);/\1/p' $project | head -1) + 1))
label=$version
[ $build = 1 ] || label="$version ($build)"

work=$(mktemp -d)
cp $config "$work/config"
cp $project "$work/project"
index=$(git rev-parse --git-path index)
cp "$index" "$work/index"
undo() {
  status=$?
  cp "$work/config" $config
  cp "$work/project" $project
  cp "$work/index" "$index"
  echo "Nothing was committed or sent"
  if [ $status = 0 ]; then rm -rf "${work:?}"; else echo "The logs are in $work"; fi
}
trap undo EXIT
trap 'exit 1' INT TERM

echo "Releasing $label"
sed -i '' "s/^MARKETING_VERSION = .*/MARKETING_VERSION = $version/" $config
sed -i '' "s/CURRENT_PROJECT_VERSION = [0-9]*;/CURRENT_PROJECT_VERSION = $build;/" $project
git add -u

# Each builds in a copy of its own, because they all write to dist/.
for copy in web iOS macOS; do git checkout-index -a --prefix="$work/$copy/"; done
archives=~/Library/Developer/Xcode/Archives/$(date +%F)
[ -z "$dry" ] || archives="$work/archives"
mkdir -p "$archives"

web() {
  cd "$work/web"
  npm test
  npm run lint
}

archive() {
  out="$archives/Instead $label $1.xcarchive"
  xcodebuild archive -project "$work/$1/apple/Instead.xcodeproj" -scheme Instead -configuration Release \
    -destination "generic/platform=$1" -derivedDataPath "$work/derived-$1" -archivePath "$out" -allowProvisioningUpdates
  app="$out/Products/Applications/Instead.app"
  codesign --verify --deep --strict "$app"
  # App Store Connect turns away an app whose extensions have another version.
  find "$app" -path '*.appex/*' -name '*.bundle' -prune -o -name Info.plist -print | while read -r plist; do
    has="$(plutil -extract CFBundleShortVersionString raw "$plist") $(plutil -extract CFBundleVersion raw "$plist")"
    [ "$has" = "$version $build" ] || { echo "error: $plist is $has"; exit 1; }
  done
}

export_app() {
  xcodebuild -exportArchive -archivePath "$archives/Instead $label $1.xcarchive" \
    -exportOptionsPlist "$2" -exportPath "$work/export-$1" -allowProvisioningUpdates
}

# together <name>:<command>...: runs them at once, each with a log, and fails if
# any did.
together() {
  jobs=
  for job in "$@"; do
    log="$work/$(echo "${job%%:*}" | tr ' ' '-').log"
    (set -e; ${job#*:}) > "$log" 2>&1 &
    jobs="$jobs $!:$log"
  done
  failed=
  for job in "$@"; do
    set -- $jobs
    if wait "${1%%:*}"; then
      echo "✓ ${job%%:*}"
    else
      echo "✗ ${job%%:*}" >&2
      grep -E 'error:|not ok|ERROR' "${1#*:}" | sort -u | head -20 >&2 || true
      failed=1
    fi
    shift
    jobs=$*
  done
  [ -z "$failed" ]
}

together "web tests and lint:web" "iOS archive:archive iOS" "Mac archive:archive macOS"
if [ -n "$dry" ]; then
  # The same export as an upload, but kept here.
  options="$work/ExportOptions.plist"
  cp apple/ExportOptions.plist "$options"
  plutil -replace destination -string export "$options"
  together "iOS export:export_app iOS $options" "Mac export:export_app macOS $options"
  exit 0
fi
mkdir -p dist
cp "$work"/web/dist/instead-chrome.zip "$work"/web/dist/instead-firefox.zip dist/

git commit -q -m "$label: $message"
trap - EXIT
git push -q origin main
echo "✓ pushed $(git log -1 --format=%h)"
[ -z "$new" ] || echo "Not committed, because git doesn't know about them:
$new"

if ! together "iOS to TestFlight:export_app iOS apple/ExportOptions.plist" "Mac to TestFlight:export_app macOS apple/ExportOptions.plist"; then
  echo "The commit is pushed. To send one again, with <platform> as iOS or macOS:
  xcodebuild -exportArchive -archivePath \"$archives/Instead $label <platform>.xcarchive\" -exportOptionsPlist apple/ExportOptions.plist -exportPath /tmp/instead-export -allowProvisioningUpdates
The logs are in $work" >&2
  exit 1
fi

rm -rf "${work:?}"
echo "Released $label. To upload by hand: dist/instead-chrome.zip and dist/instead-firefox.zip"
