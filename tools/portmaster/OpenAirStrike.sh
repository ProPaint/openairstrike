#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR=/$directory/ports/openairstrike
cd "$GAMEDIR"
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

# Some firmwares' control.txt leave DEVICE_ARCH empty (AmberELEC on the RG351P).
export DEVICE_ARCH="${DEVICE_ARCH:-aarch64}"
echo "OpenAirStrike $(cat VERSION) on ${CFW_NAME} ${CFW_VERSION} ${DEVICE_NAME} ${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}"

# The player's game files go in gamefiles/; the game imports them into data/ at start.
# Profiles and saves stay in conf/.
mkdir -p conf data gamefiles
export XDG_DATA_HOME="$GAMEDIR/conf"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
export AS3D_PAK_ENTRIES="$GAMEDIR/pak_entries"

$ESUDO chmod +x "as3d_game.${DEVICE_ARCH}"

# The game reads the pad itself; gptokeyb only gives the Select + Start hotkey.
$GPTOKEYB "as3d_game.${DEVICE_ARCH}" &
pm_platform_helper "$GAMEDIR/as3d_game.${DEVICE_ARCH}"
./as3d_game.${DEVICE_ARCH} --data "$GAMEDIR/data" --import-dir "$GAMEDIR/gamefiles" --fullscreen \
  --size "${DISPLAY_WIDTH:-640}x${DISPLAY_HEIGHT:-480}"

pm_finish
