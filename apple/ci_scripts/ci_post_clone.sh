#!/bin/sh
# Xcode Cloud images don't come with Node, and the web build phase needs it.
set -eu
brew install node
