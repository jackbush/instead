#!/bin/sh
# The Xcode project's script phases. Xcode runs them without your shell
# profile, so this looks for Node where Homebrew and nvm put it.
#   web               builds dist/ with the repo's build script
#   extension         copies dist/safari into the Safari extension
#   files <file>...   copies repo files (paths from the repo root) into the
#                     target's bundle
set -eu
root="$SRCROOT/.."
bundle() { echo "$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"; }

case "$1" in
  web)
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
    if ! command -v node >/dev/null && [ -s "$HOME/.nvm/nvm.sh" ]; then . "$HOME/.nvm/nvm.sh"; fi
    if ! command -v node >/dev/null; then
      echo "error: scripts/build.sh needs Node 22 or later on the PATH"
      exit 1
    fi
    sh "$root/scripts/build.sh"
    ;;
  extension)
    cp -R "$root/dist/safari/." "$(bundle)/"
    ;;
  files)
    shift
    for file in "$@"; do cp "$root/$file" "$(bundle)/"; done
    ;;
esac
