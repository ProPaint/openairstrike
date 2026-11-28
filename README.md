# AirStrike 3D engine reimplementation

A new, from-scratch C++17 engine that loads the data of the helicopter shooters made by
DivoGames and plays them: **AirStrike 3D** (v1.70, 2002), **AirStrike 2** (v2.51) and
**AirStrike II: Gulf Thunder** (v2.71). It runs on Linux desktop (SDL2 and OpenGL ES),
Android and the web (Emscripten and WebGL 2).

The original games were created by DivoGames. This project is not affiliated with them.

## Legal position

The engine is released under the MIT licence (`LICENSE`).

Third-party code, downloaded with a pinned checksum or commit by `tools/fetch_third_party.sh`
and built from source, not part of this repository: SDL2 (zlib licence), libopenmpt (BSD
3-clause), libarchive (BSD 2-clause; the archive module, not in the 3DS build), xz's liblzma
(0BSD / public domain; the same), and for online co-op (not in the 3DS build) libdatachannel
(MPL-2.0, unmodified; source at github.com/paullouisageneau/libdatachannel) with its libjuice
(MPL-2.0), usrsctp (BSD 3-clause) and plog (MIT), Mbed TLS (Apache-2.0) and, on the web,
datachannel-wasm (MIT); libogg and libvorbis (BSD 3-clause; the Ogg encoder of the 3DS music,
in the web page's music worker and audio_tool only). The repository itself vendors doctest (MIT) and stb (public domain or
MIT) under `third_party/`.

The engine in this repository is original code, written from reverse-engineering
specifications (`docs/spec/`). The game data (pak archives, art, sound, music, texts) is
copyrighted, is not included here and must come from your own copy of each game; builds that
bundle that data (the Android APK, the bundled web site) are for personal use only and must
never be shared or published.

## Status

- AirStrike 3D: all shipped files load, all 20 missions can be played to the end, with the
  original front end (intro, menus, high scores, options, two players, saved profile).
  Two players share one keyboard (player 2 on W A S D) or play with game controllers, on the
  desktop, the web and Android; a Players screen shows who flies with what and lets each
  pad be given to a player. See `docs/missions-status.md` and `docs/web.md` "Two players".
- AirStrike 2: all 18 missions play to the end, with its own HUD and front end.
  Two players (co-op) on the desktop, the web and Android. See `docs/missions-status-as2.md`.
- Gulf Thunder: all 24 operations play to the end, with its own loadouts, HUD and front end.
  Two players (co-op) on the desktop, the web and Android. See `docs/missions-status-gulf.md`.
- The web version is online at https://propaint.github.io/openairstrike/ (it asks for your
  own game files). It plays one or two players and
  was tested in Chromium and on Android Chrome and Edge; Safari, iPhone and Firefox are
  untested.
- Nintendo 3DS: the three games play on a New 3DS (an Old 3DS runs a 30 Hz profile) with
  stereoscopic 3D, the HUD and the menus on the touch screen, and the game's own font at
  readable sizes. One player; no keyboard, so no cheat codes. See `docs/3ds-port.md`.
- The original cheat codes work on the desktop and the web (typed during play).
- Online co-op: two players over the internet, in all three games, on the desktop, Android and
  the web, with no server: the players swap two codes through any chat. See "Online co-op"
  below.

The detailed table is "Implementation status" in `docs/spec/README.md`.

## Setup

### Game data you need

You need your own copy of each game you want to play. For every game the engine reads:

| Game | Key | Executable | Pak files in `data/` |
|---|---|---|---|
| AirStrike 3D 1.70 | `as3d` | `AirStrike3D.exe` | `pak0.apk`, `pak1.apk`, `pak2.apk`; `pak3.apk` when a patch added it |
| AirStrike 2 2.51 | `as2` | `AirStrike3D II.exe` | `pak0.apk`, `pak1.apk`, `pak2.apk` |
| AirStrike II: Gulf Thunder 2.71 | `gulf` | `AirStrike3D II - Gulf.exe` | `pak0.apk`, `pak1.apk`, `pak2.apk`, `pak4.apk` |

The Android app, the web page and `build/apps/game/as3d_game --import FILE_OR_DIR` also take
the game as you downloaded it: a zip, RAR, 7z or CAB archive, an Inno Setup installer, or a zip
holding one of those, opened by the engine's archive module (libarchive and xz, fetched and
built from source; docs/spec/archive.md) and installed by content; NSIS and Gentee installers
are refused with a note (install those on a PC first). On the desktop the files go into the
layout below under `--data ROOT`.

Also used when present: `data/Settings.xml` and `data/gfx/logo2s.tga` (intro pages, version
line and menu logo). The executable is needed once, to extract the front-end texts that the
original keeps inside it (`tools/extract_exe_texts.py`).

Any build of a game is accepted, not only the versions above (`docs/spec/issues/170`): a pak
is recognised by the names in its file table, compared with the lists of the owner's paks in
`tools/pak_entries/` (a pak of another build with a few files more or less passes; one that
came out of a download truncated is refused with the number of bytes missing), the texts are
read out of any build of the executable by a hash dictionary (`tools/exe_texts/*.hashes.json`),
and a copy that keeps `pak0.apk`'s content as loose files under `data/` (the "Full RIP" and
"Desert Hawk" downloads) gets a `pak0.apk` built from them: the desktop tools do it through
`--paks DIR` (the file is kept under `third_party_local/built/<key>/`), the Android import and
the web page as they take the files. AirStrike 3D's `pak3.apk` is the override pak of one
patch: mounted last when it is there, never required.

Everything goes into gitignored directories:

| | AirStrike 3D | AirStrike 2 and Gulf Thunder |
|---|---|---|
| Game install directory | `third_party_local/original/` | `third_party_local/games/<key>/` |
| Extracted files | `assets_extracted/` | `assets_extracted_games/<key>/` |

Set `AS3D_DATA_ROOT` to use another directory instead of the repository root (for example,
from a git worktree).

If you have the archive `binaries/AirStrike.zip` laid out as `tools/setup_data.sh` expects (see
`tools/games.json`, `zip_member`), the script unpacks a game for you. Otherwise copy the game's
install directory to the location above by hand.

```
# AirStrike 3D (needs unzip; or copy the install directory into third_party_local/original/)
tools/setup_data.sh as3d path/to/AirStrike.zip
P=third_party_local/original/data
python3 tools/paktool.py extract assets_extracted $P/pak0.apk $P/pak1.apk $P/pak2.apk
python3 tools/extract_exe_texts.py --game as3d

# AirStrike 2 and Gulf Thunder (setup_data.sh also extracts the paks)
tools/setup_data.sh as2 path/to/AirStrike.zip
python3 tools/extract_exe_texts.py --game as2
tools/setup_data.sh gulf path/to/AirStrike.zip
python3 tools/extract_exe_texts.py --game gulf
```

### Build and run on desktop

Needs a C++17 compiler, CMake 3.22 or newer, and the SDL2, OpenGL ES 2 and EGL development
packages. On Debian or Ubuntu: `sudo apt install build-essential cmake pkg-config curl python3
libsdl2-dev libgles-dev libegl-dev`. The first configure downloads libopenmpt 0.8.9 into
`third_party_local/` (`tools/fetch_third_party.sh`, checksum pinned).

```
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build -j
build/apps/game/as3d_game --data .
```

With the data of more than one game the window opens on a game selector. Useful flags (the
full list is at the top of `apps/game/main.cpp`):

- `--game as3d|as2|gulf` picks the game; `--list-games` shows the games found.
- `--data ROOT` is where the extracted data is (default `$AS3D_DATA_ROOT`); `--paks DIR`
  reads the paks straight from a game's `data/` directory.
- `--level N` starts directly in a mission, `--difficulty 0..4`, `--seed S`.
- `--size WxH`, `--fullscreen`, `--touch` (touch controls, mouse as finger), `--fps`.
- `--import-dir DIR` installs what is new in DIR (game folders, archives, installers) into the
  data root before it starts, and says on screen where the files go when there is no game.
- `--headless` with `--frames N`, `--screenshot-every K` and `--out-dir DIR` runs without a
  window, for tests and screenshots.

Without `--level`, the game opens on the original front end; Esc opens the in-game menu.

### Android

Needs the Android SDK 36, NDK 28.2.13676358, CMake 3.31.6 and JDK 17 (see `docs/android.md`).

```
tools/android_build.sh
```

This builds `android/app/build/outputs/apk/debug/app-debug.apk` and bundles the paks from
`third_party_local/` into it, so the APK contains copyrighted data: keep it to yourself.
`AS3D_ANDROID_GAMES` chooses the bundled games and `AS3D_ANDROID_ABIS` the ABIs.

### Web

The bring-your-own-data site is published at https://propaint.github.io/openairstrike/ (from
`main`) and https://propaint.github.io/openairstrike/beta/ (from `dev`) on every push
(`.github/workflows/pages.yml`). To build it yourself: needs Emscripten (`docs/web.md` names the version and how to install it).

```
tools/web_build.sh byo      # engine only, into out/web/site-byo/
AS3D_WEB_SITE=$PWD/out/web/site-byo tools/web_serve.sh   # http://127.0.0.1:8080/
```

The bring-your-own site contains no game data: on first start the page asks you to pick the
files of your own copy and keeps them in the browser's storage. `tools/web_build.sh bundled`
copies your data into the site instead; never host that build publicly. Details in
`docs/web.md`.

The same page prepares the files for the Nintendo 3DS version: once a game's files are stored,
"Files for the 3DS" (under the games) renders its music as the Ogg files the 3DS plays, in the
browser (a few minutes per game, nothing to install, nothing uploaded), and gives one zip of
`3ds/openairstrike/<game>/` with the music, the texts file and, when ticked, the paks and
`Settings.xml`: unzip it at the root of the SD card. `docs/web.md` "Files for the 3DS".

### Online co-op

Two players can fly the campaign together over the internet (or a local network) on the desktop,
Android and the web, in any mix of the three, in AirStrike 3D, AirStrike 2 and Gulf Thunder.
There is no server to run or to trust: the game connects the two machines directly, and the
players introduce them to each other by sending two short codes through any chat.

1. **Host**: Start Game, set Game mode to **Online**, Start, **Host a game**. The game makes an
   *invite code* and shows it with a Copy button (on the web, in a dialog over the page). Send it
   to the other player.
2. **Guest**: Start Game, Game mode **Online**, Start, **Join a game**, paste the invite code,
   Next. The game makes a *reply code*; send it back to the host. (On the web the host can send a
   `?join=` link instead: opening it joins by itself, and the page shows the reply code.)
3. **Host**: paste the reply code, Connect. The lobby opens: the host picks the mission and
   difficulty, each player picks a helicopter, the guest presses Ready and the host Starts.

Both machines run the same simulation and exchange only the players' inputs (lockstep), so a
game needs the same game files and the same build on both sides; the game checks that and says
what differs. The host's choices of the campaign (Next, Restart, Continue) are followed by the
guest. The profile and saves of each player stay local.

**Privacy.** A code holds the network addresses of the machine that made it, and, when the game
asked a public STUN server (by default Google's and Cloudflare's), your public IP address.
Send it only to the person you play with. Nothing else leaves your machine. To keep the STUN
servers out of it, start the desktop game with `--stun none` (or `AS3D_STUN=none`), or the web
page with `?stun=none`; then the two machines connect only when they can reach each other
directly (the same network, a virtual LAN, or a port-forwarded address).

**If it cannot connect** (the game says so after 20 seconds): most home routers work with the
STUN servers. Two phones on mobile networks, or a strict corporate network, often do not. Try
one of these: play on the same Wi-Fi; join the same virtual LAN with a tool such as Tailscale or
ZeroTier (both players install it, and the codes then carry the virtual addresses); or forward
a UDP port on the host's router to the host's machine. A code expires after ten minutes: make a fresh one for each try.

### Nintendo 3DS

Needs a console with custom firmware (Luma3DS) and the Homebrew Launcher, or FBI for the CIA.
The build runs in the pinned devkitPro Docker image, so only Docker is needed on your machine:

```
tools/3ds_build.sh            # -> build-3ds/apps/3ds/openairstrike.3dsx
tools/3ds_package.sh          # the .3dsx, the CIA, run.ini and INSTALL.txt as a zip
```

Copy the package's `3ds/` folder to the SD card's root and your game files under
`sdmc:/3ds/openairstrike/<game>/` as `INSTALL.txt` says (the web page's "Files for the 3DS"
makes that folder from your files, with the pre-rendered music; see "Web"); the DSP firmware dump
(`sdmc:/3ds/dspfirm.cdc`) is needed for sound. Details in `apps/3ds/README.md` and
`docs/3ds-port.md`.

### Steam Deck

1. In Desktop Mode, download `openairstrike-<version>-x86_64.AppImage` from the releases page
   (into `~/Applications` or `~/Downloads`), then in Dolphin: right-click it, Properties,
   Permissions, tick "Is executable".
2. Start it once (double-click). It opens a screen "No game files yet" and creates the folder
   `OpenAirStrike-games` beside the AppImage. Copy your own copy of each game into that folder:
   the game's install folder from a Windows PC (the `.exe` with its `data` folder), or the game
   as you downloaded it (zip, RAR, 7z or its Inno Setup installer). At its next start the game
   installs them (`--import-dir`: the same importer as the Android app and the web page) into
   `~/.local/share/airstrike3d/games/` and opens; you can then delete the copies.
3. Right-click the AppImage, "Add to Steam". In Game Mode it is under Non-Steam games; it starts
   full screen at 1280x800 and plays with the Deck's controls (the menus and the game follow the
   pad: D-pad or stick, A, B, Start; the layout is in `docs/web.md`, "Controllers").

Profiles and saves are in `~/.local/share/airstrike3d/`. `--windowed` (or `--size WxH`) on the
AppImage's command line opens a window instead; other options go to the game (`--fps`, ...).
`AS3D_IMPORT_DIR` and `AS3D_DATA_ROOT` move the two folders. The AppImage runs on other
x86_64 Linux desktops too (glibc 2.35 or newer, an OpenGL ES 3.0 driver: Mesa or NVIDIA); it
carries SDL 2.30 and uses the system's GL ES, EGL and zlib. It is built by
`tools/appimage/build.sh` (on Ubuntu 22.04: see the `appimage` job of
`.github/workflows/release.yml` for the packages).

### Linux handhelds (PortMaster)

`openairstrike-<version>-portmaster.zip` is a port for PortMaster (aarch64 firmwares such as
ArkOS, ROCKNIX, AmberELEC, muOS, Knulli; glibc 2.31 or newer). The device's GPU must do OpenGL
ES 3.0: Mali-G31 (RK3326, H700) and Mali-G52 (RK3566) do; Mali-400/450 devices cannot run it.
A player reported it working on an Anbernic RG351P (RK3326); older PortMaster versions, as
some firmwares still ship, work too.
Copy `OpenAirStrike.sh` and the `openairstrike/` folder into the device's `ports/` folder,
then your game files into `ports/openairstrike/gamefiles/` (a game folder, zip or installer, as
for the Steam Deck); the next start imports them. The launcher writes
`ports/openairstrike/log.txt`. The package is made by `tools/portmaster/package.sh` from an
aarch64 build; `tools/portmaster/testing_thread.txt` is the text of PortMaster's testing thread.

## Releases

A version tag (`v1.2.3`) builds a draft GitHub release (`.github/workflows/release.yml`) with
data-free artifacts and notes made by `tools/release_notes.sh` from `CHANGELOG.md`:

- `openairstrike-<version>-linux-x86_64.tar.gz`: `as3d_game` and `as3d_sim` built on Ubuntu
  22.04 (needs `libsdl2-2.0-0`, `libgles2` and `libegl1`); point them at your data with
  `--data`.
- `openairstrike-<version>-x86_64.AppImage`: the game for the Steam Deck and other x86_64
  Linux desktops, with SDL bundled ("Steam Deck" above).
- `openairstrike-<version>-linux-aarch64.tar.gz`: `as3d_game` and `as3d_sim` for 64-bit ARM
  Linux, built on Ubuntu 20.04 (glibc 2.31; needs `libsdl2-2.0-0`, `libgles2` and `libegl1`).
- `openairstrike-<version>-portmaster.zip`: the PortMaster port of the same aarch64 build
  ("Linux handhelds (PortMaster)" above).
- `openairstrike-<version>-web.zip`: the bring-your-own-data site, to serve from any static
  web server; the page asks for your game files on first start.
- `openairstrike-<version>-android.apk`: the signed APK without any game data; the app asks
  for your game files on first start (`docs/android.md`). Its application id is
  `io.github.propaint.openairstrike`, so it installs beside a personal build with bundled data
  (`org.as3dport.game`).
- `openairstrike-<version>-3ds.zip`: the Nintendo 3DS package (`.3dsx`, CIA, `run.ini`,
  `INSTALL.txt`); the game files go on the SD card as `INSTALL.txt` says.

## Tests

```
tools/ci.sh
```

builds the desktop tree, runs the C++ tests (`as3d_tests`) under a memory cap and the Python
reference tests in `tools/ref/`, once per game whose data is present. Without data the tests
that compare against the game files are skipped and say so. `AS3D_CI_GAMES` selects games and
`AS3D_TEST_MEM_KB=0` removes the cap (needed for sanitizer builds).

## Documentation

- `docs/spec/`: the reverse-engineering specifications (file formats, script VM, simulation,
  rendering, front end), the design reference for the engine; per-game differences are in
  `docs/spec/as2/` and `docs/spec/gulf/`. Start with `docs/spec/README.md`.
- `docs/android.md`, `docs/web.md`, `docs/graphics.md`, `docs/running-originals.md`.
- Layout: `engine/include/as3d/` public headers, `engine/src/<module>/` the engine, `apps/`
  the game, viewer and tools, `android/`, `tools/`, `testdata/golden/` committed test goldens.
