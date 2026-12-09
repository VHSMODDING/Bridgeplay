# DXMT build

Bridgeplay for Sequoia ships the official DXMT v0.81 release, downloaded as 3Shain
publishes it. Earlier builds used a master commit (`e94c312`) built by
`scripts/build-dxmt.sh`; v0.81 is an upstream release built with a macOS 15 target, so no
self-built tarball is needed any more.

| | |
| - | - |
| Release | [v0.81](https://github.com/3Shain/dxmt/releases/tag/v0.81) |
| Tarball | `dxmt-v0.81.tar.gz`, top-level directory `v0.81/` |
| Target | `winemetal.so` has `minos 15.0`; the metallib inside `d3d11.dll` targets `apple-macosx15.0.0`, so it loads on Sequoia |
| License | LGPL-2.1-or-later (v0.80 was the last MIT release) |
| Source | the upstream tag, public at https://github.com/3Shain/dxmt/tree/v0.81 |

## In Bridgeplay

Both free engines download this tarball from
`https://github.com/3Shain/dxmt/releases/download/v0.81/` into the
engine cache (`FreeEngine.dxmt`, also `FreeEngineWinecx.current.renderer`). `winemetal.so`
and both `winemetal.dll` go into `lib/wine` as shipped. `d3d10core`, `d3d11` and `dxgi` go to
`lib/notproton-backends/dxmt/` with the 16 bytes of the Wine builtin marker at 0x40
overwritten with a DOS stub (the bytes winecx-gptk uses), because the launcher copies them
into a prefix as natives and Wine swaps a marked DLL found there for the `lib/wine` builtin
of the same name (`load_builtin` in `dlls/ntdll/unix/loader.c`). They are pinned both as
shipped (table below) and as installed:

| Installed file | sha256 |
| - | - |
| `x86_64-windows/d3d10core.dll` | `0dd47c391e2cac1b63583289aa1bddf0331b556c0aabcc82de8c703cc38f865b` |
| `x86_64-windows/d3d11.dll` | `9ebeadde088faab46ec2f8d50e881a306b139e3b576febabd0d567268523db6f` |
| `x86_64-windows/dxgi.dll` | `737ef957561c3d233f1e6c35d908c434dbdf5621fc6a1134b8299cca37d9c122` |
| `i386-windows/d3d10core.dll` | `14dde64ac7dbe208a793e34496eded24dbb13cb61b66cdff821a827f64899164` |
| `i386-windows/d3d11.dll` | `e81197ee0b5d685f1e81d7f129a75f9b66a9db887ac2d420cc7ad4e2013d7200` |
| `i386-windows/dxgi.dll` | `4971bd649d7a8a0ec67d8023e444e35a4fb72b64e5ca1bdb10ff0e284164d03a` |

The same stripping applied to v0.80 reproduces the hashes of the frontends in the WineCX
archive exactly. `nvapi64`, `nvngx` and the `aarch64-*` directories are not installed.
`FreeEngineTests.downloadsAndUnpacksRealDxmt` downloads the real tarball and checks all of
this.

## Rebuilding

Not needed for v0.81, which is used as published. `scripts/build-dxmt.sh` stays for building
a master commit when a fix lands before the next release:

    DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer \
        scripts/build-dxmt.sh <commit>

Add `--publish` to also create the `dxmt-<shortsha>` GitHub release once the build and its
checks pass. Needs Xcode with its Metal toolchain (`xcodebuild -downloadComponent
MetalToolchain`), Homebrew `cmake bison flex mingw-w64`, and python3; the script installs
meson 1.10.0 and ninja into a venv. Work goes to `scratch/dxmt-build/`, output to
`scratch/dxmt-out/`: the binary tarball with `COPYING.LIB`, `LICENSE` and
`LICENSE-0.80-and-earlier.txt` inside it, `dxmt-<shortsha>-source.tar.gz` (the Corresponding
Source: the exact worktree the build ran from, submodules included), and a `.sha256`
manifest covering both. Finished stages are reused. A cold run on an M5 Max
takes about 6 minutes plus clones: LLVM about 3, Wine configure about 1, DXMT about 1.

It follows the gcc-release jobs of DXMT's `ci.yml` (LLVM 15.0.7 for x86_64-apple-darwin,
Homebrew mingw-w64, meson 1.10.0), with these differences:

- **Wine.** CI links against 3Shain's prebuilt Wine 8.16. Here `winebuild` and the PE
  import libraries (`libwinecrt0.a`, `libntdll.a`, `libdbghelp.a`) come from wine-11.15
  (`2df1ee28`, the same pin as `bridge/setup-wine-tree.sh`). `winemac.so` and `ntdll.so`
  come from the pinned Gcenx 11.15 archive, with their install names set to
  `@rpath/<name>` so `winemetal.so` records the same load commands as the release.
- **Deployment target.** `MACOSX_DEPLOYMENT_TARGET=15.0`, matching the release's
  `minos 15.0`. Without it, Xcode 27 produces a `winemetal.so` with `minos 27.0` and a
  metallib inside `d3d11.dll`/`d3d12.dll` targeting `air64_v29-apple-macosx27.0.0`, and
  neither loads on macOS 26. The script checks both before packaging.
- **D3D12.** Built with gcc (CI builds it only with llvm-mingw and leaves it out of its
  package). It goes to `x86_64-windows-d3d12/`, outside the directories the engine copies.

The DLLs are not bit-reproducible, because the PE headers carry link timestamps. A rebuild
gives new hashes, so publish the tarball whose hashes are pinned and not a rebuild.

## ABI against winemac-patch

No change is needed. The `macdrv_functions` lookup in `src/winemetal/unix/winemetal_unix.c`
is the same as in v0.80. DXMT reads slots 1, 2, 6, 7 and 8 of the nine
`dxmt_export.c` exports. It also declares a tenth slot, `on_main_thread`, but never reads it. It reads
only `client_cocoa_view` from `get_win_data`, at offset 24, which matches `dxmt_win_data`.
The only symbol `winemetal.so` binds from Wine is `NtSetEvent` from `ntdll.so`.

A Rosetta `dlopen` of the built `winemetal.so` next to Gcenx's `ntdll.so` and `win32u.so`
and the shipped `winemac-winehq-11.15.so` resolves every dependency and finds
`macdrv_functions` with all nine slots set.

`winemetal.so` and both `winemetal.dll` files share one unix-call table. Replace them
together with the other DLLs, and never mix them with v0.80 files.

## D3D12

The engine does not install DXMT's `d3d12.dll`. Under DXMT on an engine with D3DMetal the
run script stages `d3d12-stub/`'s `d3d12.dll`, which creates no device, so games that try
D3D12 first fall back to D3D11, and a game that imports `d3d12.dll` runs on D3DMetal (see
[GAMEFIXES.md](GAMEFIXES.md)).

The v0.81 release does not ship a `d3d12.dll` at all; upstream still marks its D3D12
backend unfinished.

## Files (`dxmt-v0.81.tar.gz`)

| File | sha256 |
| - | - |
| `x86_64-unix/winemetal.so` | `e45f6c936ac61e241c40b86a49f1ac59706de68bb392b32d5be5b8e1ed585ca0` |
| `x86_64-windows/d3d10core.dll` | `b1ae6d474e8dacae443d3d1ce66e8750238dcb2ff941f19876e9904f2ca63664` |
| `x86_64-windows/d3d11.dll` | `f7a88e0c970063bc5919966e6831ae24a000242c0e4591a2770a07c69ae72dbe` |
| `x86_64-windows/dxgi.dll` | `92ed6ac27f7c8de575aae0f947df63c7b006b8530ea6cec325f31711af5c21a2` |
| `x86_64-windows/winemetal.dll` | `41b5e68aaed2b8625e096faefa6e10aa8a9461b31747232be9cfe968442dbb77` |
| `x86_64-windows/nvapi64.dll` | `f8000da59564dfba5f38e72c919728e66eeb37e8ed8482e8b4005e2e24072ef5` |
| `x86_64-windows/nvngx.dll` | `fe7fbe6ce39b145039fc4da078958205d6909b2adda5cb0174bf5c8e65d4497c` |
| `i386-windows/d3d10core.dll` | `766898c9b753f1a6954acbb0214b1148f22ec17e4c677864ed1e6067938d39b0` |
| `i386-windows/d3d11.dll` | `fe3e53aa41229a83e3d7bbc731d1daf66567f54d9aaa0d010e42f140ece2df39` |
| `i386-windows/dxgi.dll` | `d684a8a3f5f42e97a02fa20edf683b2d89cce6a51178cd9b78e127373d1238f6` |
| `i386-windows/winemetal.dll` | `de86739f50bf29788bdfc276810369caf3bfe16d0453985d2191500c3e3ebc4a` |
| tarball | `476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3` |

The tarball also carries `aarch64-unix/` and `aarch64-windows/` builds, which the engine
does not use and does not pin.
