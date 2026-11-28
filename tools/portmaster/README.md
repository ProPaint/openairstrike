## Notes

Thanks to DivoGames for creating AirStrike 3D, AirStrike 2 and AirStrike II: Gulf Thunder, fast
top-down helicopter shooters with destructible bases and a big arsenal of missiles and power-ups.
This port runs [OpenAirStrike](https://github.com/ProPaint/openairstrike), an open-source (MIT)
reimplementation of their engine.

No game data is included. Copy the install folder of your own Windows copy of each game you want
to play (the folder with the `.exe` and the `data` folder) into `ports/openairstrike/gamefiles/`.
The next start imports it into `ports/openairstrike/data/`; after that the files in `gamefiles/`
can be deleted. Two players: a second controller flies player 2.

## Controls

| Button | Action |
|--|--|
| D-Pad / Left stick | Fly; move in the menus |
| A | Fire; confirm |
| B | Missile; back |
| X | Use the power-up |
| Y | Switch weapon |
| L1 / R1 | Switch missile |
| L2 / R2 | Switch power-up |
| Start / Select | In-game menu |
| Select + Start | Quit |

## Compile

Built on Ubuntu 20.04 arm64 (glibc 2.31), as the linux-arm64 job of the repository's
`.github/workflows/release.yml`; Ubuntu 20.04's CMake is too old, so it uses Kitware's 3.31.6.

```bash
apt-get install -y build-essential pkg-config curl ca-certificates git python3 \
  libsdl2-dev libgles-dev libegl-dev zlib1g-dev
curl -fL -o cmake.tar.gz https://github.com/Kitware/CMake/releases/download/v3.31.6/cmake-3.31.6-linux-aarch64.tar.gz
mkdir -p /opt/cmake && tar xzf cmake.tar.gz -C /opt/cmake --strip-components=1
export PATH=/opt/cmake/bin:$PATH
git clone --branch v0.5.0 https://github.com/ProPaint/openairstrike.git
cd openairstrike
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DAS3D_BUILD_TESTS=OFF \
  -DCMAKE_EXE_LINKER_FLAGS="-static-libstdc++ -static-libgcc"
cmake --build build -j"$(nproc)" --target as3d_game_app
```
