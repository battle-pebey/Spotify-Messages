# Spotify for Messages

An iMessage app that puts Spotify inside Messages.

## What it does

- **Browse and play in the chat drawer.** The Spotify web player runs inside Messages. Log in once and it stays logged in.
- **Play here.** On a song, album or playlist, tap the play button to switch to Spotify's compact player.
- **Send to chat.** Tap the paper plane to drop a clean Spotify link into the message box. iMessage shows it as a rich preview, and friends with the Spotify app open it right there.
- **Open in Spotify.** Tap the arrow to jump to the same item in the Spotify app. If the app isn't installed, it keeps playing in the web player instead.

## Build it

Pushing to `main` (or running the workflow by hand) builds an unsigned `SpotifyiMessage.ipa` using GitHub Actions. Download it from the run's **Artifacts** and sideload it with your usual tool (AltStore, Sideloadly and so on).

To build locally on a Mac:

```
brew install xcodegen
xcodegen generate
open SpotifyiMessage.xcodeproj
```

## Good to know

- Messages apps can't run other apps, so the Spotify app can't play *inside* Messages. "Open in Spotify" leaves Messages for the app.
- Spotify Jam sessions have to be started in the Spotify app. Share the Jam link into the chat with the paper plane once you have it.
- iOS web views don't support Spotify's full-track DRM everywhere, so playback in the web player can be limited to previews for some accounts and songs. If a song only plays a snippet, use the arrow to open it in the app.
