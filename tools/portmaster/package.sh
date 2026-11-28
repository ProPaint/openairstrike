#!/usr/bin/env bash
# Makes the PortMaster package of the game (README.md "Linux handhelds (PortMaster)") from an
# aarch64 build of as3d_game: out/portmaster/openairstrike-<version>-portmaster.zip. No game data.
#
# The zip is laid out as a port folder of the PortMaster-New repository (ports/openairstrike/):
#   OpenAirStrike.sh           the launcher (control.txt, get_controls, $GPTOKEYB2, log.txt)
#   openairstrike/             the port directory a player copies into ports/:
#     port.json, gameinfo.xml  PortMaster's metadata
#     README.md                the port's page (notes, controls, how it is built)
#     testing_thread.txt       the Discord testing thread's text (not part of a submission)
#     as3d_game.aarch64        the game (libstdc++ static; needs the device's SDL2, GL ES 3 and EGL)
#     pak_entries/             the paks' reference name lists (names only) for the importer
#     gamefiles/README.txt     where the player's own game files go
#     licenses/                OpenAirStrike's licence and the third-party code's
#     VERSION
# This is the installed layout (metadata inside the port directory), which harbourmaster and a
# manual copy both take. For a PortMaster-New pull request, move port.json, gameinfo.xml and
# README.md up next to OpenAirStrike.sh, drop testing_thread.txt, and add screenshot.jpg
# (640x480, at most 100 KB): it shows game art, so it is never made or committed here.
#
# Usage: tools/portmaster/package.sh BINARY [VERSION]   (VERSION default: dev)
# Env:   AS3D_DATA_ROOT (where third_party_local/ is, for the licence texts)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
BINARY="${1:?usage: package.sh BINARY [VERSION]}"
VERSION="${2:-dev}"
OUT="${REPO_ROOT}/out/portmaster"
STAGE="${OUT}/stage"

machine="$(readelf -h "${BINARY}" | sed -n 's/^ *Machine: *//p')"
case "${machine}" in
    *AArch64*) ;;
    *) echo "package.sh: ${BINARY} is not an aarch64 binary (${machine})" >&2; exit 1 ;;
esac

rm -rf "${STAGE}"
PORT="${STAGE}/openairstrike"
mkdir -p "${PORT}/pak_entries" "${PORT}/gamefiles"
install -m 755 "${SCRIPT_DIR}/OpenAirStrike.sh" "${STAGE}/OpenAirStrike.sh"
cp "${SCRIPT_DIR}/port.json" "${SCRIPT_DIR}/gameinfo.xml" "${SCRIPT_DIR}/README.md" "${SCRIPT_DIR}/testing_thread.txt" "${PORT}/"
install -m 755 "${BINARY}" "${PORT}/as3d_game.aarch64"
"${STRIP:-strip}" "${PORT}/as3d_game.aarch64" 2>/dev/null || echo "package.sh: binary not stripped (no aarch64 strip)"
cp "${REPO_ROOT}"/tools/pak_entries/*.txt "${PORT}/pak_entries/"
cp "${SCRIPT_DIR}/gamefiles-README.txt" "${PORT}/gamefiles/README.txt"
echo "${VERSION}" > "${PORT}/VERSION"
"${REPO_ROOT}/tools/collect_licenses.sh" "${PORT}/licenses"
# libstdc++ and libgcc are linked statically: GCC's licence with its runtime library exception.
gcc_copyright="$(ls /usr/share/doc/gcc-*-base/copyright 2>/dev/null | sort -V | head -1)"
if [ -z "${gcc_copyright}" ]; then
    echo "package.sh: no /usr/share/doc/gcc-*-base/copyright for the libstdc++ licence" >&2
    exit 1
fi
cp "${gcc_copyright}" "${PORT}/licenses/LICENSE.libstdc++.txt"

# Nothing from a game may be in there.
if find "${STAGE}" -iname '*.apk' -o -iname 'texts_*.txt' -o -iname '*.exe' -o -iname 'Settings.xml' | grep -q .; then
    echo "package.sh: game files in the package" >&2
    exit 1
fi
python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "${PORT}/port.json"
python3 -c 'import sys, xml.dom.minidom as m; m.parse(sys.argv[1])' "${PORT}/gameinfo.xml"
# port.json's min_glibc must cover what the binary needs (PortMaster hides the port below it).
need="$(readelf -W --dyn-syms "${PORT}/as3d_game.aarch64" | grep -o 'GLIBC_[0-9.]*' | sed 's/GLIBC_//' | sort -uV | tail -1)"
have="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["attr"]["min_glibc"])' "${PORT}/port.json")"
if [ "$(printf '%s\n%s\n' "${need}" "${have}" | sort -V | tail -1)" != "${have}" ]; then
    echo "package.sh: the binary needs glibc ${need}, port.json says min_glibc ${have}" >&2
    exit 1
fi

ZIP="${OUT}/openairstrike-${VERSION}-portmaster.zip"
rm -f "${ZIP}"
# Python's zipfile keeps the files' modes (the launcher and the binary stay executable).
(cd "${STAGE}" && python3 -m zipfile -c "${ZIP}" OpenAirStrike.sh openairstrike)
echo "package.sh: ${ZIP}"
echo "package.sh: highest glibc symbol version: $(readelf -W --dyn-syms "${PORT}/as3d_game.aarch64" | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1)"
