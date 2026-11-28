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
# Some firmwares leave DEVICE_ARCH empty (AmberELEC on the RG351P).
BINARY=as3d_game.${DEVICE_ARCH:-aarch64}

cd $GAMEDIR

> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

mkdir -p "$GAMEDIR/conf/airstrike3d" "$GAMEDIR/data" "$GAMEDIR/gamefiles"
bind_directories "$XDG_DATA_HOME/airstrike3d" "$GAMEDIR/conf/airstrike3d"

export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
export AS3D_PAK_ENTRIES="$GAMEDIR/pak_entries"

$ESUDO chmod +x "$GAMEDIR/$BINARY"

$GPTOKEYB2 "$BINARY" > /dev/null 2>&1 &

pm_platform_helper "$GAMEDIR/$BINARY"

./$BINARY --data "$GAMEDIR/data" --import-dir "$GAMEDIR/gamefiles" --fullscreen

pm_finish
