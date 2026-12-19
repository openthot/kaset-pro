<p align="center">
  <img src="docs/logo.png" width="128" height="128" alt="Kaset Pro logo">
</p>

<h1 align="center">Kaset Pro</h1>

<p align="center">A native macOS YouTube Music and YouTube client with offline downloads, AutoMix crossfading, and an Apple Music style interface, built with Swift and SwiftUI.</p>

<table>
  <tr>
    <th>YouTube Music</th>
    <th>YouTube</th>
  </tr>
  <tr>
    <td><img src="docs/screenshot-ytm.png" alt="Kaset Pro YouTube Music screenshot"></td>
    <td><img src="docs/screenshot-yt.png" alt="Kaset Pro YouTube screenshot"></td>
  </tr>
</table>

## Highlights

- **Offline music downloads.** Save songs, albums, and playlists as local M4A files from any track menu, playlist header, or the player bar.
- **Offline playback.** Play downloaded music with `AVAudioPlayer` when you have no internet connection or no active sign-in, while preserving Equalizer, media keys, Control Center Now Playing, queue controls, and lyrics.
- **AutoMix crossfade.** Smoothly blend between queued tracks using dual-deck equal-power crossfading (`2s` to `12s`), toggled from the full-screen player or Settings under Music.
- **Apple Music style player and lyrics.** Left-aligned `32pt` synced lyrics with hover seeking and edge fade masks, a saturated blurred artwork backdrop, and a crimson (`#FA233B`) palette and app icon.
- **Downloads manager and storage controls.** Browse, search, shuffle, play, and delete offline tracks in the Downloads sidebar section and monitor disk usage in Settings.

## Core capabilities

### Music and video

- **Native macOS layout.** Liquid Glass player bar, sidebar navigation, and a toggle between YouTube Music and regular YouTube.
- **YouTube Music playback.** Streams YouTube Music content using your signed-in account.
- **[YouTube support](docs/youtube.md).** Browse recommendations, search, subscriptions, Shorts, Watch Later, history, and comments, with native controls, captions, quality selection, and picture in picture.

### Playback and audio

- **Equalizer.** System-wide 6-band parametric EQ with presets applied to both streamed and offline audio output.
- **Lyrics.** Plain and synced line-by-line lyrics, with on-device explanations and mood analysis on macOS 26 or later.
- **Queue and Smart Shuffle.** Reorder, shuffle, or clear the queue, or enable Smart Shuffle to interleave recommended tracks.
- **Background audio and notifications.** Playback continues when you close the window and sends track notifications with cover art.

### Library, discovery, and automation

- **Library and discovery.** Browse playlists, liked songs, subscribed podcasts, Explore, Charts, Moods and Genres, Search, and History, and create or edit playlists.
- **System integration.** Control Center Now Playing, media keys, Dock menu controls, Force Touch haptics, native share sheet, and 18 languages.
- **Apple Intelligence.** Natural language commands, lyrics explanations, and playlist refinement on macOS 26 or later.
- **Extensions and scripting.** WebKit extensions ([Extensions](docs/extensions.md)), [Open in Kaset](docs/browser-extension.md) for Chrome and Safari, `kaset://` [URL scheme](docs/url-scheme.md), [Shortcuts and Siri](docs/shortcuts.md), [AppleScript](docs/applescript.md), and [keyboard shortcuts](docs/keyboard-shortcuts.md).

## Requirements

- macOS 15.4 or later
- macOS 26.0 or later for Apple Intelligence
- Google account for personalized YouTube Music and YouTube content (downloaded music plays offline without sign-in)

## Installation

1. Open the [Actions](https://github.com/openthot/kaset-pro/actions) tab and open the latest **Dev Build** workflow run.
2. Download the `kaset-dev` artifact and open `kaset-dev.dmg`.
3. Drag `Kaset.app` into your `Applications` folder.

### First launch

Dev builds are ad-hoc signed rather than notarized by Apple, so macOS warns on first launch. Use either step once:

1. Try to open Kaset, click **Done**, open **System Settings**, go to **Privacy & Security**, and click **Open Anyway**.
2. Or run this command in Terminal:

   ```bash
   xattr -dr com.apple.quarantine /Applications/Kaset.app
   ```

## Building from source

Building Kaset Pro requires Xcode on macOS 15.4 or later:

```bash
swift test --skip KasetUITests --no-parallel
./Scripts/build-app.sh release
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for project structure and coding rules.

## Credits

Kaset Pro is built on top of [sozercan/kaset](https://github.com/sozercan/kaset). Thank you to [Sertaç Özercan](https://github.com/sozercan) and the [Kaset contributors](https://github.com/sozercan/kaset/graphs/contributors) for creating the original macOS client, InnerTube API layer, equalizer, lyrics engine, and system integrations.

## Disclaimer

Kaset Pro is an unofficial application and is not affiliated with YouTube or Google Inc. "YouTube", "YouTube Music", and the "YouTube Logo" are registered trademarks of Google Inc.
