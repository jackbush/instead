# Notes for agents

[README.md](README.md) covers how it works and how to run it. `.claude/todo.md` is what's left to do and `.claude/lessons.md` is what's been learned.

- In `suggestions.txt`, a pack's name is what's saved in people's settings and its label is what they see. Change the label, never the name.
- Patterns, the screen with the charts, is called Trends in the code and in what's saved on the device and in iCloud. Change what people see, never the saved names.
- The app opens on settings until Safari or an app is set up, and settings only list the sites once Safari is connected. To see the sites in the simulator without that, build a copy with `safari` changed to return `.connected` in `apple/Instead/AppModel.swift`.
- Any new wording in the app goes in `apple/COPY.md`, for Jack to rewrite.
