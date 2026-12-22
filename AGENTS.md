# Notes for agents

[README.md](README.md) covers how it works and how to run it. `.claude/todo.md` is what's left to do and `.claude/lessons.md` is what's been learned.

- In `suggestions.txt`, a pack's name is what's saved in people's settings and its label is what they see. Change the label, never the name.
- The app only shows home and settings once Safari has Instead turned on. To see them in the simulator without that, build a copy with `if model.ready` changed to `if true` in `apple/Instead/InsteadApp.swift`.
- Any new wording in the app goes in `apple/COPY.md`, for Jack to rewrite.
