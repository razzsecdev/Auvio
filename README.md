<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/auvio-white.png">
  <img src=".github/assets/auvio-black.png" alt="Auvio" width="120">
</picture>

# Auvio 1.0.0 for iOS

Auvio is a SwiftUI music player for iPhone and iPad running iOS 16.0 or later. Browse YouTube Music, follow synced lyrics, share a lyric card or video, and save a Replay poster of your listening history.

[Telegram @RAZZiPA](https://t.me/RAZZiPA) · [Releases](https://github.com/razzsecdev/Auvio/releases) · [Report an issue](https://github.com/razzsecdev/Auvio/issues)

Maintained by [razzsecdev](https://github.com/razzsecdev), Auvio is a fork of [BitChord for iOS](https://github.com/maanya145/BitChord-iOS), based on [BitChord for Android](https://github.com/kushagrasinghx/BitChord). The Auvio changes are available on the [iOS 16 development branch](https://github.com/razzsecdev/Auvio/tree/design/auvio-glass).


## Version 1.0.0 (build 22)

[Release notes](docs/releases/1.0.0.md) | [Builds](https://github.com/razzsecdev/Auvio/actions/workflows/ipa.yml)

The floating player and navigation adapt to the space on your screen. Scroll down a long feed during playback to tuck the glass tabs into a single button beside the player. Tap that button or return to the top to see all five tabs. Scroll to the end to bring the last row above the controls. Turn **Liquid Glass** on or off in Settings, or adjust its strength. On iOS 16 through 18, live blur lets artwork show through the controls. iOS 26 and later can use native Liquid Glass.

## Features

### Listening and discovery

- On Home the Auvio wordmark scrolls with your music. Tap the floating profile photo to switch accounts, open Listen Together, or find Replay, History, Downloads and Settings.
- Slide across the glass dock to preview destinations. Lift your finger to switch. In Home's Recents, choose a two-row grid for quick access or a detailed list.
- During playback, colours from the cover move slowly behind the active tab and tint the seek bar. The background stops moving when you pause or turn on Reduce Motion or Low Power Mode. Energy Saver turns the effect off.
- Full-cover recommendations on Home put the title on glass. Explore pairs coloured categories with circular covers. Radio centres the starting track on a station dial.
- Library puts Downloads above a grid of device and network shortcuts. Search has a dedicated colour for recent items, filters and the highlighted result.
- Now Playing groups the transport controls on glass, with separate buttons for lyrics, audio output and the queue. The artwork and controls sit side by side in landscape.
- When the mini player has room, its output button opens the system audio picker. On narrower screens it is available in Now Playing.
- In Now Playing, tap a linked artist to open their profile. The track menu lists all available artist profiles. Tap the output name to see the system audio picker.
- Save a public playlist from its page or the card menu while signed in. Find it under **Playlists** in Library. Removing it from your library leaves the original playlist intact.

### Playback

- Search, browse and play the YouTube Music catalogue: Home, Explore, moods and genres, artist, album and playlist pages.
- Separate streaming quality for Wi-Fi and mobile data, plus a Dolby Atmos option.
- Optional add-on sources for lossless and Atmos streams, with YouTube Music as the fallback. Sources can be added, tested and reordered.
- Crossfade from 0 to 12 seconds, and Automix, which plans each transition from the beat grid and vocal activity of both tracks.
- Loudness normalization, skip silence, stereo widening and a built-in equalizer.
- A sleep timer: 15, 30, 45 or 60 minutes, or the end of the current track.
- An on-device song cache with an adjustable size limit.
- Stats for nerds on the now playing screen: codec, bitrate and the audio pipeline.

### Lyrics

- Synced lyrics with line and word highlighting, gathered from several providers: LRCLIB, Musixmatch, Genius, KuGou, PaxSenix, BetterLyrics, BiniLyrics, LyricsPlus, SimpMusic, Unison, Megalobiz and YouTube Music.
- Choose and reorder providers, adjust the timing offset, and translate lyrics into another language.
- Share selected lines as a still image or video with an optional Auvio logo.
- Lyrics are kept on the device per track.

### Library and offline

- Sign in with a Google account for your YouTube Music library, playlists and history. You can add several accounts and switch between personal and brand profiles.
- Download tracks for offline play, with metadata and lyrics written into the file.
- Import your own audio files from the Files app.
- Play music from SMB and WebDAV shares on your network.
- Export and import settings and listening history as a JSON file.

### Look and feel

- Animated cover art from Apple Music, Tidal, Spotify and a community index, on the player and on the lock screen.
- Player colours and background taken from the album artwork.
- A landscape player layout and iPad support.
- Optional floating navigation with native glass on iOS 26 and later and a material effect on earlier systems. Reduce Motion and Reduce Transparency are respected.
- Five app icons to choose from in Settings.
- The interface is available in 16 languages.

### Social and integrations

- Host a Listen Together session from your profile and invite others with a code, a link or a QR code.
- Review your listening statistics by period in Replay and share a poster.
- Scrobbling to Last.fm and ListenBrainz.
- Discord Rich Presence with in-app Discord sign-in, showing the track, artist, progress and audio quality.

### System

- Lock screen and Control Center controls.
- Three Home Screen widgets, in small and medium sizes.
- A Share extension that opens YouTube and YouTube Music links in Auvio.
- App Intents for playback.
- A CarPlay interface. It needs Apple's CarPlay audio entitlement, which the project does not carry.

## Requirements

- iPhone or iPad running iOS 16.0 or later. An earlier build was tested on an iPhone 8 Plus running iOS 16.7.16. The deployment target alone does not verify every OS and device combination.
- A sideloading tool such as AltStore or SideStore. Auvio is not on the App Store.

## Install

Choose one IPA from [Releases](https://github.com/razzsecdev/Auvio/releases) when available, or download the matching artifact from a successful [Unsigned IPA run](https://github.com/razzsecdev/Auvio/actions/workflows/ipa.yml):

- `Auvio-1.0.0.ipa` (**Auvio-iOS16-WithPlugins**) includes widgets and the Share extension. Your signing setup needs to support a shared App Group.
- `Auvio-1.0.0-NoPlugins.ipa` (**Auvio-iOS16-NoPlugins**) contains only the main app. It uses one App ID and does not require an App Group.

If you downloaded a GitHub Actions ZIP, extract it once and select the `.ipa` inside. Install the IPA using your sideloading tool. Both variants use `com.music.auvio` and require signing for ordinary device installation.

**Moving from a preview?** The version label changes from 1.0.3 (build 16) to 1.0.0 (build 22). Back up your settings and history before switching builds. Removing the app can delete its local data.

## Building from source

### What you need

- A Mac with Xcode 26.2 or later.
- An Apple ID if you want to run the app on a device. The simulator needs no signing setup.

### Open the project

```sh
git clone --branch design/auvio-glass https://github.com/razzsecdev/Auvio.git auvio-ios
cd auvio-ios
open Auvio.xcworkspace
```

Open `Auvio.xcworkspace` and pick the `Auvio` scheme. The workspace includes the app project and the `AuvioKit` package. Xcode resolves the dependencies listed in `AuvioKit/Package.swift` on first open.

### Signing for a device

The project uses automatic signing with no team set, and the maintainer's identifiers. To run on your own device:

1. Select your team under Signing & Capabilities for the `Auvio`, `AuvioWidgetExtension` and `AuvioShareExtension` targets.
2. Change the bundle identifiers to a prefix you own. The app is `com.music.auvio`, the widget is `com.music.auvio.widget` and the Share extension is `com.music.auvio.share`. The extensions must keep the app's identifier as their prefix.
3. Change the app group `group.com.music.auvio` in the three files under `App/Config/*.entitlements` and in `App/Shared/SharedConstants.swift`. The widget and the Share extension read the app's data through this group.

Do not commit these changes in a pull request.

### Optional keys

The app reads two optional build settings, `LASTFM_API_KEY` and `LASTFM_API_SECRET`, into its `Info.plist`. Without them the app builds and runs, but Last.fm sign-in and scrobbling and the genre chart in Replay stay unavailable. To use them, get a key from [Last.fm](https://www.last.fm/api/account/create) and pass both on the command line:

```sh
xcodebuild -workspace Auvio.xcworkspace -scheme Auvio \
  -destination 'generic/platform=iOS Simulator' \
  LASTFM_API_KEY=your_key LASTFM_API_SECRET=your_secret build
```

In Xcode, add them as user-defined build settings on the `Auvio` target, and keep them out of commits. No `.xcconfig` file is attached to the project.

The PaxSenix lyrics key is entered in the app under the lyrics sources, not at build time.

### Command line

Run these commands from the repository root. After changing an alternate icon in Icon Composer, run `bash scripts/render-icon-previews.sh` to refresh the Settings previews and the icon files used for iOS 16 packaging.

```sh
scripts/kit-test.sh                      # AuvioKit tests on the Mac, no simulator
scripts/kit-test.sh --filter LyricsTests # one module's tests
scripts/kit-build-ios.sh                 # compile AuvioKit for the iOS Simulator
scripts/app-build.sh                     # compile the app, extensions and test bundles
scripts/sim-test.sh                      # run the Auvio test plan on the "iPhone 16" simulator
scripts/make-ipa.sh                      # build both Release IPAs in build/ (requires ldid)
bash scripts/verify-ipa.sh build/Auvio-1.0.0.ipa   # also accepts the NoPlugins IPA
```

The scripts use `/Applications/Xcode.app` unless `DEVELOPER_DIR` is set. `JOBS=n` sets the number of parallel compile jobs. `AUVIO_SIM_NAME` picks a different simulator for `sim-test.sh`, `AUVIO_SIM_LOCK` sets the simulator lock path, and extra arguments go to `xcodebuild`, for example `scripts/sim-test.sh -only-testing:AuvioTests`.

The default test plan runs offline. To opt into tests that call real services, use `AUVIO_LIVE_TESTS=1` with SwiftPM or pass `TEST_RUNNER_AUVIO_LIVE_TESTS=1` to the simulator test process through Xcode. The **Tests** workflow uses Xcode 26.2 for simulator checks. Pull requests also run iPhone and iPad layout checks and save the screenshots in the `listening-xcresult` and `tablet-xcresult` artifacts.

The **Compatibility** workflow builds one arm64 Release simulator app and checks startup on iOS 16.0, 16.4, 17.5, 18.5, 18.6 and 26.2. It runs on demand and after changes to the launch check, iOS 16 compatibility layer, package manifest, dependency pins, icons or their previews. Each job starts with a fresh simulator and captures the same app in light and dark mode. The iOS 18.5 simulator uses the [WebKit library lookup workaround](https://bugs.webkit.org/show_bug.cgi?id=293831) when the Swift overlay exists only in its OS cryptex. The same iPad model runs on 18.6 with normal library lookup. This change is confined to the simulator process. If an Apple runtime cannot be installed, its job reports the missing version. To try a locally installed runtime, use `scripts/test-ios-compatibility.sh /path/to/Auvio.app 16.4 "iPhone 8 Plus" /tmp/auvio-launch` with a simulator build. Add `--download` to let Xcode install that runtime.

## Project layout

```
Auvio.xcworkspace      open this
App/
  Auvio.xcodeproj      app, widget, Share extension and app-hosted test targets
  Auvio/               the SwiftUI app: screens, navigation, CarPlay, App Intents
  AuvioWidget/         Home Screen widgets
  AuvioShare/          Share extension
  Shared/                 code compiled into the app and both extensions
  AuvioTests/          app-hosted unit and view model tests
  AuvioUITests/        UI and end-to-end tests
  Config/                 Info.plists and entitlements
  Auvio.xctestplan     the scheme's test plan: AuvioTests and every AuvioKit test target
  AuvioE2E.xctestplan  the UI tests, some of which need the network
AuvioKit/              Swift package with all non-UI logic, one module per subsystem
  Sources/
    AuvioCore          shared models, settings, HTTP and logging
    InnerTube             YouTube Music API client, parser and Google sign-in
    StreamResolution      turns a video id into a playable audio stream
    Sources               add-on and JioSaavn sources, matching and fallback to YouTube
    PlaybackQueue         queue, shuffle, autoplay, history and sleep timer
    PlaybackPolicy        quality choice, upgrades, fallbacks and stats for nerds
    Playback              the AVPlayer engine, crossfade and system media controls
    AudioCache            on-disk cache for streamed audio
    AudioDSP              equalizer, loudness, skip silence and spatial audio
    Automix               transition planning with the beat and vocal models
    AutomixAnalyzer       C++ audio analyzer behind a C header
    Lyrics                lyrics providers, parsing, storage and translation
    Downloads             offline downloads, tagging and Files imports
    NetworkLibrary        SMB and WebDAV libraries
    ListenTogether        Listen Together client and invite links
    Integrations          Last.fm, ListenBrainz and Discord
    Replay                listening statistics and backup
    Canvas                animated cover art lookups
    Theming               colours taken from artwork
    AuvioTestSupport   test helpers, never shipped
  Tests/                  one test target per module
scripts/                  build, test and packaging scripts
docs/PORTING.md           feature checklist and porting decisions
```

The top of `AuvioKit/Package.swift` lists the Android source each module ports. Android paths in code comments are relative to `app/src/main/java/com/music/bitchord/` in the [upstream repository](https://github.com/kushagrasinghx/BitChord).

## Contributing

Contributions are welcome. Read the [contributing guide](CONTRIBUTING.md) and the [code of conduct](CODE_OF_CONDUCT.md) before you open a pull request. Pull requests target `main`. For anything larger than a bug fix, open an issue first.

## Credits

### BitChord for Android

This app is a port of [BitChord](https://github.com/kushagrasinghx/BitChord) by [Kushagra Singh](https://github.com/kushagrasinghx), licensed under GPL-3.0. The design, the features and most of the behaviour come from that project, and the Android source is the reference for every module here. If you like the app, support the [upstream project](https://github.com/kushagrasinghx/BitChord).

Thanks also to the [contributors to BitChord for Android](https://github.com/kushagrasinghx/BitChord/graphs/contributors).

### Credited by the Android project

- [binimum](https://github.com/binimum/am-lyrics) for the Apple-style lyrics animation, which the iOS lyrics view ports from Android. binimum also runs the BiniLyrics and LyricsPlus services the app reads lyrics from.

### Third-party code and models

[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) lists every third-party work in this repository or linked into the app, with its licence. In short:

- [AMSMB2](https://github.com/amosavian/AMSMB2), which wraps libsmb2 (LGPL-2.1), for SMB shares.
- [ONNX Runtime](https://github.com/microsoft/onnxruntime-swift-package-manager) (MIT) to run the Automix models.
- [Orchard](https://github.com/SFG5453/Orchard) by SFG545. The Automix analyzer and several Automix files are ported from Orchard through BitChord for Android and stay under AGPL-3.0.
- The Beat This! beat model by CPJKU and the Open-Unmix vocals model by Inria and SigSep.
- Stream resolution follows NewPipe Extractor, InnerTubeX and zemer-cipher; the Discord integration ports Kizzy; the artwork colours port AndroidX Palette and ColorUtils.

### Services

Lyrics come from LRCLIB, Musixmatch, Genius, KuGou, PaxSenix, BetterLyrics, BiniLyrics, LyricsPlus, SimpMusic, Unison, Megalobiz and YouTube Music. Animated covers come from Apple Music, Tidal, Spotify and a community canvas index. Listen Together uses the BitChord Listen Together backend from the Android project. Thanks to the people who run these services.

## Disclaimer and legal notice

Auvio is an independent, community-driven third-party audio player and client. It is not associated with Google LLC, YouTube, YouTube Music, Apple Inc. or any of their parent companies.

- **No media hosting.** Auvio does not host, upload or store copyrighted music. It plays files you import, files on your own network shares, and streams from public or user-authenticated APIs.
- **Fair use and API usage.** This software is made for personal research, education and fair use. You are responsible for making sure your use complies with your local copyright laws and the YouTube Terms of Service.
- **No guarantee of service.** Auvio does not guarantee that any third-party platform will keep working with it.
- **Copyleft.** Auvio is free software under GPL-3.0. Anyone may sell or redistribute copies, but every distribution must come with the corresponding source under the same license.

## License

Auvio is licensed under the [GNU General Public License v3.0](LICENSE). It is a port of BitChord for Android, which is GPL-3.0, so the port carries the same license. The files ported from Orchard remain under the [GNU Affero General Public License v3.0](LICENSES/AGPL-3.0.txt), as their headers state. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for the full list.
