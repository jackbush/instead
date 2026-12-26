# Notes for agents

[README.md](README.md) covers how it works and how to run it. `.claude/todo.md` is what's left to do and `.claude/lessons.md` is what's been learned.

- In `suggestions.txt`, a pack's name is what's saved in people's settings and its label is what they see. Change the label, never the name.
- Patterns, the screen with the charts, is called Trends in the code and in what's saved on the device and in iCloud. Change what people see, never the saved names.
- The app opens on settings until Safari or an app is set up, and settings only list the sites once Safari is connected. To see the sites in the simulator without that, build a copy with `safari` changed to return `.connected` in `apple/Instead/AppModel.swift`.
- `/design/icons` and `/design/gradients` copy out JSON for Jack to paste in the chat. Save icons JSON to a temporary file and run `npm run icon -- <file>`, which updates `website/design/icons.json`, the app icon and the website's touch icon. In gradients JSON, `params` are the starting values in `src/shared/params.js` and `dark` is its `DARK`. Leave out `h` and `guide`, which are only what he was looking at.
- Any new wording in the app goes in `apple/COPY.md`, for Jack to rewrite.
