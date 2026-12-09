# Running on macOS 15 Sequoia

This branch lowers the minimum from macOS 26 to macOS 15. The app, the dylib and the
helpers were already compiled for 15.0; what held them at 26 were the version gates and
a few prebuilt Wine files.

## What changed

| Where | Before | Now |
|---|---|---|
| `app/Info.plist` `LSMinimumSystemVersion` | 26.0 | 15.0 |
| `SetupChecks.minimumMacOS` | 26 | 15 |
| `Makefile` `MINCHECK_VER` (every Mach-O in the bundle) | 26.0 | 15.0 |
| `scripts/package-native-installer.sh`, `scripts/release-local.sh` | 26.0 | 15.0 |
| `Resources/winemac-winehq-11.15.so` | minos 26.0 | minos 15.0 (only the `LC_BUILD_VERSION` field rewritten, re-signed ad hoc; pins updated) |

## Engines on Sequoia

| Engine | Sequoia | Why |
|---|---|---|
| WineHQ 11.15 (DXMT, DXVK) | Yes | Gcenx's build and DXMT target older macOS. Setup installs it and makes it Steam's default |
| CrossOver (Rosetta tools) | Yes, if your CrossOver version runs on Sequoia | Uses the CrossOver install on the Mac |
| WineCX 11.15 / 11.17 | No, hidden | The winecx-gptk runtime is built with minos 26.0, so dyld refuses it |
| CrossOver FEX (ARM64 Wine) | No, hidden | Needs macOS 26.5 |
| MetalFX frame interpolation, Metal 4 | No | macOS 26 APIs; the built-in optical flow still works |

`FreeEngineWinecx.isSupported` decides it: on Sequoia, Setup installs the WineHQ engine
instead of WineCX, Status doesn't offer WineCX, Update Everything skips it, and WineCX tools
copied over from a Tahoe install are not listed in Steam.

## Bringing WineCX to Sequoia

Rebuild the winecx-gptk runtime and the `winemac`, `winebus`, `win32u` and `winecoreaudio`
files in `Resources/` with `MACOSX_DEPLOYMENT_TARGET=15.0` (see `docs/WINECX.md` and
`winemac-patch/README.md`), update their pins in `FreeEngineWinecx.swift` and
`SignedPin.swift`, then drop the `isSupported` gate.

## Building

The build still needs Xcode 27 (its SDK has APIs the app uses behind `#available`) and runs
on Tahoe or Sequoia. `make mincheck` now fails on any binary that needs more than macOS 15.
