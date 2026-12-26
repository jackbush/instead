#!/bin/sh
# Builds everything into dist/, each output flat so its pages load their files
# by bare name:
#   dist/chrome, dist/firefox  the extension: src/shared, src/page and
#                              src/extension, each manifest keeping only its
#                              browser's keys, with the version from
#                              version.xcconfig, zipped as dist/instead-<browser>.zip
#   dist/safari                the same for Safari, unzipped: the Xcode project
#                              in apple/ builds the iOS and Mac app from it
#   dist/site                  the website: src/shared, src/page and website
#   dist/app.json              what the app shares with the pages
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
rm -rf dist/chrome dist/firefox dist/safari dist/site dist/app.json dist/instead-chrome.zip dist/instead-firefox.zip

# assemble <out> <dir>...: copies each dir's contents into <out>.
assemble() {
  out=$1
  shift
  mkdir -p "$out"
  for dir in "$@"; do cp -R "$dir/." "$out/"; done
  find "$out" -name .DS_Store -delete
}

for browser in chrome firefox safari; do
  out="dist/$browser"
  assemble "$out" src/shared src/page src/extension

  node -e '
    const fs = require("fs");
    const [file, browser] = process.argv.slice(1);
    const m = JSON.parse(fs.readFileSync(file, "utf8"));
    m.version = fs.readFileSync("version.xcconfig", "utf8").match(/^MARKETING_VERSION = (\S+)$/m)[1];
    if (browser !== "firefox") {
      delete m.background.scripts;
      delete m.browser_specific_settings;
    } else {
      delete m.background.service_worker;
      delete m.minimum_chrome_version;
    }
    // Safari asks the Instead app for the settings (syncFromApp in settings.js).
    // It asks for every website up front, because Safari only grants what the
    // manifest requires: an optional request resolves true without granting.
    if (browser === "safari") {
      delete m.minimum_chrome_version;
      m.permissions.push("nativeMessaging");
      m.host_permissions = m.optional_host_permissions;
      delete m.optional_host_permissions;
      // The app opens this page to have the extension report its access
      // (askExtensionToReport in AppModel.swift).
      m.content_scripts = [{
        matches: ["https://jackbush.github.io/instead/connect*"],
        js: ["report.js"],
        run_at: "document_end",
      }];
    }
    fs.writeFileSync(file, JSON.stringify(m, null, 2) + "\n");
  ' "$out/manifest.json" "$browser"

  [ "$browser" = safari ] || rm "$out/report.js"
  [ "$browser" = safari ] || (cd "$out" && zip -q -r -X "../instead-$browser.zip" .)
done

assemble dist/site src/shared src/page website
node scripts/app-data.mjs dist/app.json

echo "Built dist/chrome and dist/firefox (zipped beside them), dist/safari, dist/site and dist/app.json"
