<p align="center">
  <a href="https://bridgeplay.dev"><img src="docs/readme/banner-v6.png" alt="Bridgeplay: Windows games, in your Mac's Steam" width="100%"></a>
</p>

<p align="center">
  <b>Bridgeplay for Sequoia: Windows-only Steam games on Apple Silicon Macs running macOS 15.</b><br>
  Same library. Same Play button. No bottles, no second launcher. No need to move to macOS 26.
</p>

<p align="center">
  <a href="https://bridgeplay.dev"><img alt="Website" src="https://img.shields.io/badge/bridgeplay.dev-000?style=for-the-badge&logo=safari&logoColor=white"></a>
  <a href="https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/VHSMODDING/Bridgeplay-for-Sequoia?style=for-the-badge&logo=github&color=000&labelColor=1c1c1e"></a>
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple_Silicon-M1_or_later-000?style=for-the-badge&logo=apple&logoColor=white">
  <img alt="macOS 15+" src="https://img.shields.io/badge/macOS-15%2B-000?style=for-the-badge">
  <a href="LICENSE"><img alt="License GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-000?style=for-the-badge"></a>
</p>

## About this fork

[Bridgeplay](https://github.com/raymondchins/Bridgeplay) by Raymond Chin needs macOS 26 Tahoe. **Bridgeplay for Sequoia** is the same app, kept in step with the original, that installs and runs on **macOS 15 Sequoia**.

Most of Bridgeplay never needed macOS 26: the app, its Steam library and its tools were already built for macOS 15, and the features that do need Tahoe were already switched off on older systems. What held it back were version checks and the belief that the free WineCX engine could not start on Sequoia. It can: the engine downloads, sets up and runs on macOS 15.8.3 exactly as published, and Apple's D3DMetal from Game Porting Toolkit 4.0 beta 3 runs games with it.

What this fork changes:

- The minimum system is macOS 15.0 everywhere: the app, the Setup Assistant, the build checks and the installer scripts.
- The Setup Assistant installs the free WineCX engine with D3DMetal on Sequoia, as it does on Tahoe, and makes it Steam's default.
- DXMT moves to the official 0.81 release from 3Shain, built for macOS 15.
- The DXVK choice on the WineCX engine is now DXVK 3.2.1 (from MetalVulkan), which also runs DirectX 8 and 9 games, with the MoltenVK it needs. Older engines keep DXVK 1.10.3.
- dgVoodoo2 for old DirectX 8 and 9, DirectDraw and Glide games: Bridgeplay does not include it (its author does not allow that), but Settings has a link to the official download and installs the zip from your Downloads folder by itself. Pick it per game in the **Graphics** list of the game's Bridgeplay settings in Steam, beside D3DMetal, DXMT, DXVK and WineD3D, or add `BRIDGEPLAY_DGVOODOO=1` to its launch options.
- Updates come from this repository's releases, signed with its own key, and the in-app game reports and bug reports open on its GitHub.
- Nothing else. Every other file is the original's, and the fork follows its releases.

| On macOS 15 Sequoia | |
|---|---|
| WineCX engine with D3DMetal (DirectX 11 and 12) | Works, with Game Porting Toolkit 4.0 beta 3 as the Setup Assistant downloads it |
| WineCX engine with DXMT 0.81 (DirectX 10 and 11) | Works, per game, for games that prefer it over D3DMetal |
| WineCX engine with DXVK 3.2.1 (DirectX 8, 9, 10 and 11) | Per game, new in this fork: tell us which games work |
| WineHQ engine with DXMT and DXVK | Works |
| Your own CrossOver, through its Rosetta tools | Works if your CrossOver version runs on Sequoia |
| Built-in frame generation (optical flow) | Works |
| Metal 4 and MetalFX frame interpolation | Not used: they exist only on macOS 26. On Sequoia games render through Metal 3, which D3DMetal and DXMT both use, so nothing is lost for running games |
| CrossOver FEX (ARM64 Wine) | Not available: needs macOS 26.5 |

### Choosing the graphics per game

Each game can use its own graphics layer. In Steam, right-click the game, choose **Properties** › **Bridgeplay**, and pick one in the **Graphics** list: Automatic, D3DMetal, DXMT, DXVK, WineD3D or dgVoodoo2. They are all in that one list, so you can try each one until the game runs well.

After a Bridgeplay update that changes this menu, quit Steam completely (⌘Q) and open Bridgeplay once: it updates its part of Steam only while Steam is closed.

The same choices also work as **Launch Options** (keep `%command%` at the end):

| Launch option | What it does |
|---|---|
| `BRIDGEPLAY_BACKEND=d3dmetal %command%` | Apple's D3DMetal, DirectX 11 and 12 (the default on WineCX) |
| `BRIDGEPLAY_BACKEND=dxmt %command%` | DXMT 0.81, DirectX 10 and 11 on Metal |
| `BRIDGEPLAY_BACKEND=dxvk %command%` | DXVK 3.2.1, DirectX 8, 9, 10 and 11 |
| `BRIDGEPLAY_DGVOODOO=1 %command%` | dgVoodoo2 for old DirectX 8 and 9, DirectDraw and Glide games, on top of D3DMetal or DXMT |

The engine itself (WineCX, WineHQ or your CrossOver) is picked in **Properties › Compatibility**.

**Setting up dgVoodoo2.** Bridgeplay does not include dgVoodoo2, because its author does not allow launchers to bundle it. Bridgeplay installs it for you from the official download:

1. Open Bridgeplay, then the **Bridgeplay** menu › **Settings…** (⌘,).
2. In the **dgVoodoo2** section, click **Download dgVoodoo2…**. The official release page opens: download the zip (for example `dgVoodoo2_87_6.zip`, not the `dbg` or `dev64` ones).
3. Leave it in your Downloads folder. Bridgeplay sees it, checks that it is the official release and installs it by itself; the section then shows "Installed". If it does not, click **Install from Downloads**.
4. In Steam, open the game's Bridgeplay settings and pick **dgVoodoo2** in the **Graphics** list (it runs on D3DMetal), or add `BRIDGEPLAY_DGVOODOO=1 %command%` to the game's launch options. Every choice is in that one list, so you can try each one on a game.

Tested on macOS 15.8.3: the Setup Assistant installs the engine and links D3DMetal, Steam lists the Windows library, and Age of Empires II: Definitive Edition runs on D3DMetal. A first launch can take a minute before the window shows, while the prefix and shaders are prepared. Game reports on Sequoia are welcome in [Issues](https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/issues). The technical details are in [docs/SEQUOIA.md](docs/SEQUOIA.md). Everything this fork changed, and how to build and release it, is in [docs/FORK-JOURNAL.md](docs/FORK-JOURNAL.md) (in French).

The rest of this page is the original Bridgeplay description, adjusted where Sequoia differs. Download Bridgeplay for Sequoia from [Releases](https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/releases/latest), not from bridgeplay.dev: that download is the Tahoe build.

> **Bridgeplay is a fork of [NotProton](https://github.com/NotProtonNot/NotProton)** by NotProtonNot. Games run on CodeWeavers' open-source Wine, the engine behind [CrossOver](https://www.codeweavers.com/crossover), and Apple's Game Porting Toolkit. I'm not affiliated with either. If CrossOver works for you, buy it: that money is a big part of what keeps Wine on the Mac moving. Bridgeplay is a hobby project I maintain part-time, so support is best-effort. Full list in [Credits](#credits) and [Support Wine](#support-wine).

<br>

<p align="center">
  <img src="docs/readme/bento-v5.png" alt="What Bridgeplay does: plays inside Mac Steam, experimental frame generation, DLSS answered by MetalFX, DirectX 12 on Metal, any controller, full Retina one switch away, guided install" width="100%">
</p>

## What it does

| | |
|---|---|
| **Plays inside Mac Steam** | Windows games sit in your Mac Steam library and start with Play. They run in Wine under Rosetta 2. |
| **DirectX 12 on Metal** | Apple's D3DMetal runs DirectX 11 and 12 on your Mac's GPU. |
| **DLSS, answered by MetalFX** | Games on D3DMetal see an NVIDIA card by default, so DLSS shows up. Apple's toolkit runs it on MetalFX. |
| **Frame generation (experimental)** | Up to 3× displayed frames, with a little added latency. Off by default; turn it on per game. |
| **Any controller** | DualSense, Xbox, GameSir and more, with no mapping screen. |
| **Full Retina, one switch away** | Off by default because it's slower. Turn on High Resolution to draw at your display's real resolution. |
| **Guided install** | A Setup Assistant walks you through Rosetta, Steam and permissions. |

<p align="center">
  <img src="docs/readme/tour-v6.png" alt="Mac gaming, unleashed: 007 First Light running on Direct3D 12 through D3DMetal, with the Metal HUD at 90 fps" width="100%">
</p>
<p align="center"><sub>Illustrations of the real screens.</sub></p>

## Already playing

<p align="center">
  <img src="docs/readme/games-v6.png" alt="Games running with Bridgeplay: Resident Evil Requiem, Marvel's Spider-Man 2, 007 First Light and more" width="100%">
</p>

Developer's tests on an M5 Max MacBook Pro with Game Porting Toolkit 4.0 beta 3: 90+ fps, with MetalFX upscaling and frame generation where listed. Settings come from each game's launch log.

| Game | Launch settings |
|---|---|
| Resident Evil Requiem | D3DMetal · DLSS → MetalFX · DLSS Frame Gen (experimental) · Retina · V-Sync forced |
| Marvel's Spider-Man 2 | D3DMetal · Retina · MSync |
| 007 First Light | D3DMetal · DLSS → MetalFX · DLSS Frame Gen (experimental) · Retina |

Also running on the same setup: Mortal Kombat 1, The Last of Us Part I, Death Stranding Director's Cut, Horizon Zero Dawn, Split Fiction, It Takes Two, A Way Out, Batman: Arkham Knight, Sifu, Ghostrunner, Ravenswatch, Megabonk, PowerWash Simulator 2, The Witcher 3.

<sub>Most games with kernel-level anti-cheat won't run.</sub>

### Compatibility list

Every game tested so far, and the Mac it ran on, is at [bridgeplay.dev/compatibility](https://bridgeplay.dev/compatibility). It combines results a maintainer checked ([`compat/`](compat/)), one-tap reports from players, and CrossOver ratings from AppleGamingWiki for games nobody has tried with Bridgeplay yet.

To add yours from Bridgeplay for Sequoia: after you play, the app asks once per game *How did it run?* Your answer opens a game report on [this fork's Issues](https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/issues), filled in with your Mac and the end of the game's log, with your user, computer and Steam account details removed. You check it and post it with your GitHub account. **Report Your Games…** in the Prefix menu covers games you already played. Without the app, use the [Game report form](https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/issues/new?template=game-report.yml).

## Install

1. **Download `Bridgeplay-for-Sequoia.dmg`** from [Releases](https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/releases/latest). The `Bridgeplay.dmg` on bridgeplay.dev is the original build and does not open on Sequoia. To build it yourself instead, run `scripts/build-local.sh` ([docs/BUILD-LOCAL.md](docs/BUILD-LOCAL.md)).
2. **Drag Bridgeplay into Applications** and open it. This fork is not notarized by Apple: the first time, right-click Bridgeplay in Applications and choose **Open**, or run `xattr -dr com.apple.quarantine /Applications/Bridgeplay.app` in Terminal. It needs an admin account.
3. **Follow the Setup Assistant**: Rosetta, Apple's graphics (Download fetches them, and Steam from Valve if it's missing), Steam sign-in, App Management and a couple of other standard macOS prompts. Every download is verified: Bridgeplay's signature or pinned hashes for its own files and the engine, Apple's signature for the toolkit's files, Valve's for Steam. Setup modifies your Steam app; see [What Bridgeplay changes in Steam](#what-bridgeplay-changes-in-steam).
4. **Press Play** on any Windows game in Steam. The first time you use a controller, allow Steam's Input Monitoring request.

Each game's Bridgeplay settings (graphics backend, performance overlay, frame rate limit, scaling filter, DLSS, frame generation, controllers) are in Steam: right-click the game, **Properties… › Bridgeplay**.

Updates install themselves: Bridgeplay for Sequoia from this repository's releases, its patch in Steam and the engine. **Refresh** on the Status page checks on demand.

The Setup Assistant's graphics download carries Apple's Game Porting Toolkit redistributables, unmodified, under Apple's own license; [docs/GPTK-LICENSE.md](docs/GPTK-LICENSE.md) records how Bridgeplay handles it. You can use your own copy from Apple instead. Bridgeplay is free and non-commercial.

<p align="center">
  <img src="docs/readme/install-v6.png" alt="The Setup Assistant working through Your Mac, Rosetta, Graphics, Steam and Set Up" width="100%">
</p>

## Requirements

<p align="center">
  <a href="https://bridgeplay.dev/#specs"><img src="docs/readme/specs-v6.png" alt="Check your Mac in one click on bridgeplay.dev, next to the minimum requirements" width="100%"></a>
</p>

| | |
|---|---|
| Mac | Apple Silicon, M1 or later. Intel Macs are not supported. |
| macOS | 15 Sequoia or later. Sequoia has no Metal 4, so MetalFX frame interpolation and CrossOver FEX are missing; games still run on Metal 3, see [docs/SEQUOIA.md](docs/SEQUOIA.md) |
| Steam | A Steam account. Windows games install from Steam as usual. |
| Download | About 630 MB: a 22 MB disk image, then about 610 MB that the Setup Assistant fetches: the WineCX engine (461 MB), Valve's Steam files (101 MB) and Apple's graphics with DXMT and DXVK (47 MB). Installing Rosetta 2 and Steam, and signing in to Steam, need internet. |

## Guides and help

The [guides on bridgeplay.dev](https://bridgeplay.dev/guides) cover installing Bridgeplay, troubleshooting, DirectX 12, DLSS and frame generation, and anti-cheat. The [FAQ](https://bridgeplay.dev/faq) answers common questions, and the [compatibility list](https://bridgeplay.dev/compatibility) shows which games other players got running.

## How it works

Bridgeplay runs inside the native macOS Steam client and registers itself as a Steam Play compatibility tool. Under the hood:

- **Engine:** dappermint's prebuilt runtime ([winecx-gptk](https://github.com/dappermint/winecx-gptk)) of CodeWeavers' open-source WineCX 11.17 ([dappermint/winecx](https://github.com/dappermint/winecx)) with MSync, running under Rosetta 2. Bridgeplay does not include CrossOver. If you own CrossOver, Bridgeplay can run games on your copy instead.
- **Graphics:** Apple's Game Porting Toolkit 4.0 beta 3 (D3DMetal). It is not stored in this repository; the Setup Assistant downloads its redistributables, which stay under Apple's own license (see Install). DXMT 0.81 and DXVK 3.2.1 (with DirectX 8 and 9) are available for games that prefer them, chosen per game in Steam.
- **Extras:** NVAPI/NGX routing for DLSS on Apple's MetalFX, in-process frame generation on `CAMetalLayer`, per-game Game Mode, Retina back buffers and a controller layer for HID pads.

<p align="center">
  <img src="docs/readme/architecture-v5.png" alt="How a Windows game reaches the Mac's GPU: Steam, Bridgeplay, the WineCX and Wine engines, D3DMetal, DXMT, DXVK and MoltenVK, then Metal, with the open-source project behind each piece" width="100%">
</p>

Building from source: see [docs/DEVELOPING.md](docs/DEVELOPING.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/BUILD-LOCAL.md](docs/BUILD-LOCAL.md). The graphics download (`Bridgeplay-Installer.zip`) is built from [`installer/`](installer/) by `scripts/package-installer.sh`.

## What Bridgeplay changes in Steam

Bridgeplay modifies your Steam app. It copies a library (`notproton.dylib`) into `/Applications/Steam.app`, makes Steam load it at startup through `Info.plist`, and re-signs Steam on your Mac, replacing Valve's signature. The library hooks Steam's compatibility tool, shortcut and launch option code, and edits Steam's interface in memory to show Steam Play.

Also changed:

- Steam's default compatibility tool is set in `config.vdf`, and Bridgeplay's tools go in `compatibilitytools.d`.
- Steam's Accessibility and input permissions are reset (`tccutil`), so macOS asks again.
- Steam is signed with a local "NotProton Local Signing" keychain identity, or ad hoc, and loses Valve's hardened runtime.
- The quarantine flag is removed from the Wine engines once they match their pins, and from a CrossOver clone once its Wine loader and `ntdll.dll` match theirs (the rest of the clone isn't checked file by file). Wine loaders are re-signed ad hoc where needed. The older `Install.command` installer also removes it from Bridgeplay.app and Steam.app.
- Optional **Block Steam client updates** (`steam.cfg`) also blocks Steam's security fixes.
- The library loads for every macOS user of a shared `/Applications/Steam.app`.
- In games, Steam calls reach your Mac Steam through Proton's lsteamclient, via an in-memory redirect (`ntdll-patch/`).
- Games on D3DMetal see an NVIDIA GeForce RTX 4090 by default, so DLSS shows up. `NVAPI=0` turns that off.
- For Apple's MetalFX DLSS only, patched `crypt32` and `wintrust` pass NVIDIA's signature check on Apple's `nvngx.dll` (`ngx-signer-patch/`).
- Some gamefixes turn off a game's Wine check to unlock DLSS, for example in Resident Evil Requiem and The Witcher 3.

Valve doesn't support or endorse Bridgeplay, and modifying Steam may go against the [Steam Subscriber Agreement](https://store.steampowered.com/subscriber_agreement/). Use it at your own risk.

## Removing Bridgeplay

**Remove Everything** on the Status page first lists what it will remove, with paths and sizes. It quits Steam, puts back Valve's signed Steam (from the copy kept on your Mac, or downloaded from Valve when there is none), and removes this account's Bridgeplay files under both the `bridgeplay` and the old `notproton` names. Game prefixes, which hold saves that aren't in Steam Cloud, stay unless you tick them; ticked ones go to the Trash. It ends with a checklist of what was removed and what stays, and checks that Steam is signed by Valve with no Bridgeplay file left in it.

From Terminal:

```sh
/Applications/Bridgeplay.app/Contents/MacOS/BridgeplayApp --uninstall-plan       # what would go, changes nothing
/Applications/Bridgeplay.app/Contents/MacOS/BridgeplayApp --remove-everything    # add --trash-prefixes <appid,...|all> for prefixes
/Applications/Bridgeplay.app/Contents/MacOS/BridgeplayApp --verify-uninstall     # exit 0: Steam is Valve's and holds nothing of Bridgeplay's
codesign --verify -R '=anchor apple generic and certificate leaf[subject.OU] = "MXGJJ98X76"' /Applications/Steam.app
```

The last line is the same signature check without Bridgeplay. Every macOS account on a shared `/Applications/Steam.app` stops getting Bridgeplay, but other accounts keep their own Bridgeplay files until they remove them from their account. Then drag Bridgeplay.app to the Trash. Details: [docs/UNINSTALL.md](docs/UNINSTALL.md).

## Online games and anti-cheat

Online games with anti-cheat (Easy Anti-Cheat, BattlEye and others) often won't start, and Bridgeplay can't promise that anti-cheat, VAC included, won't flag it. Counter-Strike 2 and Dota 2 run, but VAC keeps them off its secure servers. Play online at your own risk. The [compatibility list](compat/README.md) shows what other players found.

## Credits

Bridgeplay is a fork of [NotProton](https://github.com/NotProtonNot/NotProton) by [NotProtonNot](https://github.com/NotProtonNot) and [its contributors](https://github.com/NotProtonNot/NotProton/graphs/contributors) (GPL-3.0), by way of [Leon Seemann](https://github.com/leonseemann)'s NotProton-WineHQ. The Steam hooks, the Steam Play interface patches, the run script and the steamclient bridge all started as their work. Copyright and license details are in [NOTICE](NOTICE).

- **Engine:** CodeWeavers' [WineCX](https://www.codeweavers.com/crossover) (LGPL-2.1-or-later), their branch of [Wine](https://www.winehq.org), as rebased by [dappermint](https://github.com/dappermint/winecx) and packaged with [winecx-gptk](https://github.com/dappermint/winecx-gptk).
- **Graphics:** Apple's [Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) (Apple's license), [DXMT](https://github.com/3Shain/dxmt) by 3Shain and [DXVK-macOS](https://github.com/Gcenx/DXVK-macOS) by Gcenx.
- **Steam bridge:** `lsteamclient` and `steam.exe` come from Valve's [Proton](https://github.com/ValveSoftware/Proton).
- **Controllers and Game Mode:** [sn0wst0rm](https://github.com/sn0wst0rm) wrote the DualSense Bluetooth bridge, Steam rumble forwarding and game-mode host that Bridgeplay 0.7.51 and earlier shipped. They are paused until NotProton merges the same work ([NotProton#90](https://github.com/NotProtonNot/NotProton/pull/90)).
- **Libraries:** [Dobby](https://github.com/jmpews/Dobby) (Apache-2.0), [Sparkle](https://sparkle-project.org) (MIT), [SDL](https://www.libsdl.org) (zlib), [cJSON](https://github.com/DaveGamble/cJSON) (MIT) and Orson Peters' [ed25519](https://github.com/orlp/ed25519) (zlib).
- **Bridgeplay:** [everyone who has contributed](https://github.com/raymondchins/Bridgeplay/graphs/contributors).
- **Bridgeplay for Sequoia:** the macOS 15 port is maintained by [VHSMODDING](https://github.com/VHSMODDING).

NotProton in turn thanks the people who came before it, among them Nat Brown's Kaon, mont127's Neutron and Gio's work on Steam Play in Mac Steam; see [docs/UPSTREAM.md](docs/UPSTREAM.md).

## Support Wine

Wine on the Mac exists largely because of [CodeWeavers](https://www.codeweavers.com), the biggest contributor to the Wine project. They fund that work by selling [CrossOver](https://www.codeweavers.com/crossover). Bridgeplay's free engine comes from the WineCX code CodeWeavers publishes, so every game it runs also stands on their work.

If you can, buy CrossOver.

## License

Bridgeplay is licensed under the [GPL-3.0](LICENSE). Third-party licenses, and the source for the patched Wine files the app ships (LGPL-2.1-or-later), are listed in [NOTICE](NOTICE).

<p>
  <a href="https://github.com/raymondchins"><img src="https://github.com/raymondchins.png?size=64" width="32" height="32" alt="" align="left" style="border-radius:50%"></a>
  &nbsp;Built by <a href="https://github.com/raymondchins"><b>Raymond Chin</b></a>, Jakarta.
</p>

<sub>Bridgeplay is built on NotProton and is not affiliated with or endorsed by Apple, Valve, Microsoft, NVIDIA, Sony, CodeWeavers or any game publisher. Steam is a trademark of Valve Corporation; Mac, macOS, Metal, MetalFX and Rosetta of Apple Inc.; Windows, DirectX and Xbox of Microsoft; CrossOver of CodeWeavers; DLSS and GeForce of NVIDIA; DualSense of Sony Interactive Entertainment. Game names, game art and other product names belong to their owners and are used only to identify them.</sub>
