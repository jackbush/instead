# App Store text

Claude's drafts for 1.3.0, for Jack to rewrite. Each block pastes into the field it's named after in App Store Connect. The name is "Instead: Do Something Real".

## Subtitle (30 characters)

```
Swap the feed for a suggestion
```

## Promotional text (170 characters)

```
Open a site you want to use less and get something fun, free and fulfilling to do instead. There's a Home Screen widget too, in colour or black and white.
```

## Keywords (100 characters)

```
safari,extension,screen,time,app,blocker,social,media,scrolling,distraction,widget,ideas,bored,habit
```

## Description (4,000 characters)

```
Instead swaps time-hole websites and apps for one thing to do instead.

The feed is built like a slot machine. Instagram, Facebook and YouTube borrow heavily from casinos. One trick is intermittent reward, where you get a mix of things you like and things you don't, so you keep scrolling for another hit. Thousands of smart people are paid to make this work on you.

You already know what feels good. It's probably a walk, or a chat with a friend, or making something with your hands.

How it works
Open a site on your list in Safari and you land on Instead before it loads. You get one big suggestion of something fun, free and fulfilling, like "Find a leaf and draw it". If you don't fancy it, ask for another. "I'm on it" closes the tab. Or wait five seconds, and "Take me to …" lets that tab through for 10 minutes.

Apps too
On iPhone and iPad, choose the apps to block, or a whole group like Social. When you open one, a screen says it's blocked and offers to open Instead, which gives you a suggestion. If you still want the app, wait five seconds and allow it for 10 minutes.

On your Home Screen
Add the widget on iPhone, iPad or Mac for a new suggestion each day. The shuffle button gives you another. It comes in colour, or in black and white to go with light and dark mode.

Make it work for you
• Choose the sites you want to use less. Facebook, Instagram, Reddit, TikTok, YouTube, Twitter/X and LinkedIn to begin with, or any site you add.
• Let your direct messages through.
• Make exceptions, like a single subreddit or group.
• Pick the kinds of suggestion you like, and add your own.

What about my data?
There's no account and no analytics. Safari asks you to allow every website, because it won't let Instead ask for one at a time, but Instead only acts on the sites on your list. Your settings are kept in your own iCloud account, so your devices have the same ones, and I can't see them. The list of apps you block stays on that device. Patterns is off until you turn it on, and what it saves goes in your iCloud too. The code is open source under the MIT licence.

You pay once. There's no subscription and no ads.
```

## What to test (TestFlight)

The first App Store release has no "What's New" field, so this is for TestFlight.

```
• The app has a new icon, with dark, clear and tinted versions. Hold down on the Home Screen, then tap Edit and Customise to see them.
• Widgets for the Home Screen and the Mac's desktop, in colour and in black and white. Try the shuffle button, and light and dark mode.
• Patterns, the button beside the cog. Turn it on, use your phone for a few days, then see when you get interrupted most.
• The app opens on settings the first time, and on a suggestion after that, with settings behind the cog.
• If Safari or Screen Time access gets turned off, the cog has a black dot and settings show how to fix it.
• "I'll do this" takes you to the Home Screen.
• Open a blocked app or site. Over the suggestion it says what you're there instead of, and after five seconds you can allow it for 10 minutes.
• After you allow an app, Instead shows a countdown. Tap it in the Dynamic Island to go back to it, and "I'm finished" to block the app again. Allowing another app blocks the first one again. Check the app is blocked after 10 minutes.
• The Patterns and Settings buttons at the top of the page in Safari open the app.
• Close Safari fully, then tap a link to a blocked site in Messages. You should get a suggestion, not an empty page.
• The block screen says which app is blocked. Its "Open Instead" button opens the app straight away.
• Connecting Safari brings you back to the app when you're done.
```

## Notes for App Review

```
Instead is a Safari extension with an app for its settings. To turn it on:

1. Open the app, tap Connect Safari, then Open Settings.
2. Turn on the switch at the top of Instead's page.
3. Under Permissions, set Other Websites to Allow.
4. Go back to the app and tap "I've done this". Safari opens a page that brings you back to the app.

To see it work, open reddit.com in Safari. Instead's suggestion page shows in its place.

To block apps on iPhone or iPad, open the app's settings, tap Connect apps, allow Screen Time and pick an app. Then open that app from the Home Screen.

Patterns, the chart button beside the cog, is off until you turn it on. What it saves stays on the device and in the user's private iCloud database, which we can't read.

There's no account or sign-in.
```
