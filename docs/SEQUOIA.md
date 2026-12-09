# Running on macOS 15 Sequoia

Bridgeplay for Sequoia lowers the minimum from macOS 26 to macOS 15. The app, the dylib and the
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
| WineCX 11.15 / 11.17 (msync, D3DMetal) | Yes, the default again | See below |
| WineHQ 11.15 (DXMT, DXVK) | Yes | Gcenx's build and DXMT target older macOS |
| CrossOver (Rosetta tools) | Yes, if your CrossOver version runs on Sequoia | Uses the CrossOver install on the Mac |
| CrossOver FEX (ARM64 Wine) | No, hidden | Needs macOS 26.5 |
| MetalFX frame interpolation, Metal 4 | No | macOS 26 APIs; games render through Metal 3 and the built-in optical flow still works |

### WineCX on Sequoia

The winecx-gptk runtimes carry minos 26.0 on 32 of their Mach-O files (`wineserver`, the
`x86_64-unix/wine` preloader and the unix `.so` halves), and so do Bridgeplay's `winemac`,
`winebus`, `win32u` and `winecoreaudio`. dyld does not refuse them on Sequoia. Tested on
macOS 15.8.3 (24H241), Apple Silicon, under Rosetta, with runtime 4.7.3 (Wine 11.17) as
downloaded, sha256 unchanged:

- every unix `.so` loads (`dlopen` under `arch -x86_64`), with no missing symbol;
- `wine --version`, `wineboot --init`, `wine cmd /c ver` and a Notepad window work, with and
  without Bridgeplay's own four `.so` files laid in;
- D3DMetal from GPTK 4.0 beta 3 (minos 14.0; only `libdxccontainer.dylib` says 26.4) loads.

The app itself was then run on the same Mac: the Setup Assistant downloaded and set up
WineCX 11.17, linked D3DMetal 4.0b3 into it and made it Steam's default, and Steam started
with Bridgeplay's hooks and listed the Windows library.

Age of Empires II: Definitive Edition (D3D11) then ran from Steam on WineCX 11.17 with
D3DMetal 4.0b3: first window 23 s and first frame 44 s after the game started. The first
launch of a new prefix takes longer; a launch stopped before that looks like a hang.

Not tested yet: a D3D12 game, msync under load, and the opt-in WineCX 11.23 release.

`FreeEngineWinecx.isSupported` is now `true`. Set it back to the macOS 26 check to fall back
to the WineHQ engine on Sequoia: Setup then installs WineHQ instead, Status doesn't offer
WineCX, Update Everything skips it and Steam isn't offered WineCX tools.

If a Tahoe-only API turns up at run time, rebuild the runtime with
`MACOSX_DEPLOYMENT_TARGET=15.0` in winecx-gptk's `build.yml` (its CI then flags every
unguarded API), and the four `.so` files the same way (`docs/WINECX.md`).

## Building

The build still needs Xcode 27 (its SDK has APIs the app uses behind `#available`) and runs
on Tahoe or Sequoia. `make mincheck` now fails on any binary that needs more than macOS 15.
