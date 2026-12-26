---
name: release
description: Release a version of Instead. Builds it for every platform, commits and pushes, sends the iOS and Mac apps to TestFlight, and posts the Chrome and Firefox zips in the chat. Use only when Jack asks to release, ship or put out a version, or to send a build to TestFlight.
argument-hint: <version>
---

`scripts/release.sh` does the release. The steps around it need judgement.

1. **Version.** Use the one Jack gives. The same version again makes its next build, like 1.3.0 (2). If he gives none, ask.
2. **What's in it.** Read `git status` and `git diff`. `git add` new files that belong in the release. The repo is public, so leave out drafts and anything whose owner isn't clear, and say so at the end.
3. **Notes.** Update the version in `store/app-store.md`, and "What to test" if testers would notice the change. Point out anything open on the Trello cards in `AGENTS.md` that was meant for this version, but don't do it unasked.
4. **Message.** One line on what changed, in lower case like the ones in `git log`. Load `jack-voice` first. The script puts the version in front. Add the co-author line after a blank one.
5. **Run it in the background** (with `--dry-run` first if Jack only wants it tested), since it takes a few minutes:

   ```bash
   sh scripts/release.sh 1.3.0 "what changed"
   ```

   If it fails before the commit, nothing has been sent: fix it and run the same command. If only an upload fails, use the command it prints rather than running it again, which would make another build.
6. **Post the zips.** Send `dist/instead-chrome.zip` and `dist/instead-firefox.zip` with SendUserFile, and link the [Chrome dashboard](https://chrome.google.com/webstore/devconsole) and [Firefox's](https://addons.mozilla.org/developers/addons). Jack uploads them.
7. **Report** the commit, both uploads and what was left out. Apple takes a while to process a build before TestFlight has it.
