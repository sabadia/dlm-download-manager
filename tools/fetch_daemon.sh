#!/usr/bin/env bash
# Downloads a dlm release for this machine, checks it against the release's
# checksums and unpacks it. Prints the path of the dlm binary.
#
#   tools/fetch_daemon.sh <tag|latest> <outdir>
#
# DLM_OS (linux, darwin, windows) and DLM_ARCH (amd64, arm64) fetch another
# platform's build than the machine's own, for packaging.
#
# Needs the GitHub CLI (`gh`) with access to sabadia/dlm-server.
set -euo pipefail
tag="${1:?release tag or latest}"
out="${2:?output directory}"
repo="sabadia/dlm-server"

if [ "$tag" = "latest" ]; then
  tag="$(gh release view -R "$repo" --json tagName -q .tagName)"
fi
version="${tag#v}"

if [ -n "${DLM_OS:-}" ]; then
  os="$DLM_OS"
else
  case "$(uname -s)" in
    Linux*) os=linux ;;
    Darwin*) os=darwin ;;
    MINGW*|MSYS*|CYGWIN*) os=windows ;;
    *) echo "unsupported system $(uname -s)" >&2; exit 1 ;;
  esac
fi
if [ "$os" = windows ]; then ext=zip; else ext=tar.gz; fi
if [ -n "${DLM_ARCH:-}" ]; then
  arch="$DLM_ARCH"
else
  case "$(uname -m)" in
    x86_64|amd64) arch=amd64 ;;
    arm64|aarch64) arch=arm64 ;;
    *) echo "unsupported architecture $(uname -m)" >&2; exit 1 ;;
  esac
fi

asset="dlm_${version}_${os}_${arch}.${ext}"
mkdir -p "$out"
cd "$out"
gh release download "$tag" -R "$repo" -p "$asset" -p "dlm_${version}_checksums.txt" --clobber

if command -v sha256sum >/dev/null 2>&1; then
  grep " ${asset}\$" "dlm_${version}_checksums.txt" | sha256sum -c - >&2
else
  grep " ${asset}\$" "dlm_${version}_checksums.txt" | shasum -a 256 -c - >&2
fi

# Windows releases are zip files. Git Bash on a runner does not always ship
# unzip, and its `tar` may be GNU tar, which cannot read a zip. Use whichever
# tool can: unzip, 7-Zip, Windows' own bsdtar (System32\tar.exe, which reads
# zip files), any tar that reads zips, then PowerShell.
unpack_zip() {
  windows_tar=""
  if [ -n "${SYSTEMROOT:-}" ] && command -v cygpath >/dev/null 2>&1; then
    windows_tar="$(cygpath -u "$SYSTEMROOT")/System32/tar.exe"
  fi
  if command -v unzip >/dev/null 2>&1; then
    unzip -oq "$1"
  elif command -v 7z >/dev/null 2>&1; then
    7z x -y -bso0 "$1"
  elif [ -n "$windows_tar" ] && [ -x "$windows_tar" ]; then
    "$windows_tar" -xf "$1"
  elif tar -xf "$1"; then
    :
  elif command -v powershell.exe >/dev/null 2>&1; then
    powershell.exe -NoProfile -Command "Expand-Archive -Force -LiteralPath '$1' -DestinationPath '.'"
  else
    echo "cannot unpack $1: install unzip or 7-Zip" >&2
    return 1
  fi
}
if [ "$ext" = zip ]; then unpack_zip "$asset"; else tar -xzf "$asset"; fi
bin="$(find . -type f \( -name dlm -o -name dlm.exe \) | head -n 1)"
test -n "$bin" || { echo "no dlm binary in $asset" >&2; exit 1; }
chmod +x "$bin"
path="$(cd "$(dirname "$bin")" && pwd)/$(basename "$bin")"
# Git Bash prints /c/... paths that Windows programs do not understand.
if command -v cygpath >/dev/null 2>&1; then path="$(cygpath -m "$path")"; fi
echo "$path"
echo "dlm $version" >&2
