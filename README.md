# Web & Games for Messages

An iMessage app with a web browser, Spotify and turn-based games, all inside the chat drawer.

## Browser (main screen)

- Address bar that takes a website or a search (DuckDuckGo).
- Back, forward, bookmarks, share page to chat, and a menu for reload, start page, add bookmark, desktop/mobile site, and clearing cookies.
- Start page with your bookmarks.

## Spotify

Tap the music note. It opens the Spotify web player with Home, Search and Library tabs, **Play here** (compact player), **Send to chat**, and **Open in Spotify app** (falls back to the web player if the app isn't installed). Log in once and it stays logged in.

## Games

Tap the game controller. Twenty-two games, played turn by turn like GamePigeon: Tic-Tac-Toe, Connect Four, Five in a Row, Reversi, Checkers, Dots and Boxes, Filler, Darts, Archery, Basketball, Rock Paper Scissors, Sticks, Pig, Memory Match and Mancala, 8 Ball, Mini Golf, Cup Pong, Chess, Sea Battle, Word Hunt and Anagrams. Your move sends to the chat automatically, and your friend taps the bubble to play theirs.

## Build

Pushing to `main` (or running the workflow by hand) builds an unsigned `SpotifyiMessage.ipa` with GitHub Actions. Download it from the run's **Artifacts** and sideload it.

```
brew install xcodegen
xcodegen generate
open SpotifyiMessage.xcodeproj
```

## Good to know

- Messages apps can't run other apps, so the Spotify app can't play *inside* Messages. "Open in Spotify" leaves Messages for the app.
- Spotify's web player can be limited to previews on iOS. Use the arrow to open the Spotify app for full songs.
- Your friend needs the app installed to play a game bubble you send.
