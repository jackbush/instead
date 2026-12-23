# App copy

Claude's drafts of every new string in the app, for Jack to rewrite. Strings the app shares with the extension's settings page (section titles, help lines, placeholders, "Suggest something else") aren't listed: change them there and here together.

## Connect Safari

| Where | Draft |
| --- | --- |
| Title | Connect Safari |
| Intro, iPhone and iPad | To set up Instead, turn on its extension in Settings. |
| Step 1, iPhone and iPad | Turn on the switch at the top of Instead’s page. |
| Step 2, iPhone and iPad | Under Permissions, set All Websites to Allow, so Instead can see which sites you open. |
| Intro, Mac | To set up Instead, turn on its extension in Safari’s settings. |
| Step 1, Mac | Tick the box next to Instead in the left-hand column. |
| Step 2, Mac | Choose Always Allow on Every Website, so Instead can see which sites you open. |
| Primary button, iPhone and iPad | Open Settings |
| Primary button, Mac | Open Safari Settings |
| Secondary button (opens jackbush.github.io/instead/connect in Safari, which comes back to the app) | I’ve done this |
| Link at the bottom (opens jackbush.github.io/instead/privacy.html) | Read the privacy policy |

## Connect page (website/connect.html, opened by "I’ve done this")

| Where | Draft |
| --- | --- |
| Title | Connect Safari |
| Text | Go back to the app to finish setting up. |
| Button, if the app didn’t open by itself | Open Instead |

## Home

| Where | Draft |
| --- | --- |
| Settings button, for VoiceOver | Settings |
| Trends button, for VoiceOver | Trends |
| Added to it when the button has its black dot, for VoiceOver | Something isn’t working |
| Primary button | I’m on it |
| Button back to it from settings and trends, Mac | Home |

## Settings

| Where | Draft |
| --- | --- |
| Title | Settings |
| Last section’s title | Appearance |
| Its options | Auto, Light, Dark |

## Turn on trends (opened by the Trends button until Trends is on)

| Where | Draft |
| --- | --- |
| Title | Turn on trends |
| Intro | Instead is completely private, but you can opt in to tracking your own data. It’ll be stored in your iCloud, you’re in control of it, and we’ll never see it. |
| Primary button | Track my trends |
| Link at the bottom (the same as on Connect Safari) | Read the privacy policy |

## Trends

| Where | Draft |
| --- | --- |
| Title | Trends |
| First card, and its choices | Averages: Daily, Weekly |
| Second card, and its choices | History: Week, Month, All |
| Key beside each title | Impulses, Visits |
| Each chart, for VoiceOver | Chart |
| Each point, for VoiceOver | <time>: impulses <number>, visits <number> |
| Last section’s title | Manage data |
| Its text | You’re in control of this data. It’s all stored in your iCloud, and we never see it. |
| Round (i) button, for VoiceOver | How your data works |
| Buttons | Export and Reset side by side, then Stop tracking usage |
| The exported file | Instead trends 26-12-23.csv, with the day’s date |
| Its columns | time, event (interruption or allow), type (site or app), name, device |
| Reset alert | Reset all data? This deletes all your data, on every device, and starts again from now. It can’t be undone. |
| Its buttons | Reset, Cancel |
| Stop alert | Stop tracking usage? This deletes all your data, on every device. It can’t be undone. |
| Its buttons | Stop and delete, Cancel |

## Your data (opened by the round (i) beside Manage data)

| Where | Draft |
| --- | --- |
| Title | Your data |
| What’s saved | The site or app, and when you tried to open it / Whether you went there anyway / Which kind of device you were on |
| Under that | It never saves which page you were going to. |
| What’s counted | Sites in Safari / Apps you’ve blocked on iPhone and iPad / Every device that’s signed in to your iCloud and has Instead |
| What isn’t | Instead in Chrome, Firefox or any other browser / Private windows in Safari / Anything from before you turned on trends |
| Where it’s kept | On your devices and in your own iCloud, where we can’t see it. If you’re not signed in to iCloud, it stays on this device. |
| Under that | Each device sends its data when you open Instead on it, so the others can be a bit behind. |

## Sites to use less, when Safari isn’t connected

| Where | Draft |
| --- | --- |
| Button, before Safari is first connected | Connect Safari |
| Black button, Instead turned off in Safari | Instead is off in Safari |
| Black button, website access taken away | Instead can’t see every website |

## Apps to block (iPhone and iPad)

| Where | Draft |
| --- | --- |
| Section title | Apps to block |
| Button, before any apps are chosen | Connect apps |
| Button, after that | Choose apps |
| Remove button, for VoiceOver | Remove |
| Black button, Screen Time access turned off | Screen Time access is off |
| Screen Time refused, on Connect Screen Time | Screen Time didn’t let Instead in. Check Screen Time is on in Settings, then try again. |

## Connect Screen Time (iPhone and iPad, before choosing apps for the first time or once access is turned off)

| Where | Draft |
| --- | --- |
| Title | Connect Screen Time |
| Intro | To block apps, Instead needs access to Screen Time. |
| Primary button | Allow access |
| Link at the bottom (the same as on Connect Safari) | Read the privacy policy |

## Block screen

| Where | Draft |
| --- | --- |
| Title | <app name> is blocked |
| Title, if iOS doesn’t give a name | This app is blocked |
| Subtitle | Open Instead to turn the app on for 15 minutes. |
| Primary button | Close <app name> |
| Primary button, if iOS doesn’t give a name | Close the app |
| Secondary button | Open Instead |

## Home, for a blocked app (opened by "Open Instead")

| Where | Draft |
| --- | --- |
| Link, after five seconds | Allow <app or group name> for 15 minutes |
| The link without a name | Allow it for 15 minutes |
| Above the countdown, once let through | <app or group name> unblocked for the next |
| The same without a name | Unblocked for the next |

## Every suggestion

| Where | Draft |
| --- | --- |
| Under "Sleep better" (`NIGHT` in `src/shared/shared.js`, which the extension's list shows too) | Between 9pm and 5am, the first suggestion always comes from here. |

## Countdown (Dynamic Island and Lock Screen)

| Where | Draft |
| --- | --- |
| Label | Blocked again in |
| Label once time's up | Blocked again |

## Widget (Home Screen)

| Where | Draft |
| --- | --- |
| Name in the widget gallery | Suggestion |
| Name of the black and white one | Suggestion, black and white |
| Description in the widget gallery, both | Something to do instead. |

## Safari's settings page, when the app owns the settings

| Where | Draft |
| --- | --- |
| Lede | Your settings are in the Instead app. |
| Banner, when Safari hasn’t given access | Instead needs your permission to work |
| Banner button | Allow |
| Primary button | Open settings |
| Secondary button | Close this tab |
