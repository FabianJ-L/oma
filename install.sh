#!/bin/bash
# Install Oma apps on Omarchy / Arch Linux.
#
#   curl -fsSL https://raw.githubusercontent.com/FabianJ-L/oma/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/FabianJ-L/oma/main/install.sh | bash -s omasql omatask
#
# Without names it installs every Oma app. Each one is built from its latest
# commit and installed as a package, with oma-update for later updates.
set -euo pipefail

OWNER="https://github.com/FabianJ-L"
ALL=(omasql omatask omatokens)

apps=("$@")
[ ${#apps[@]} -gt 0 ] || apps=("${ALL[@]}")
for app in "${apps[@]}"; do
  [[ " ${ALL[*]} " == *" $app "* ]] || { echo "Unknown Oma app: $app (there are: ${ALL[*]})" >&2; exit 1; }
done

if ! command -v pacman >/dev/null 2>&1; then
  echo "Oma apps install with pacman (Omarchy / Arch Linux)." >&2
  exit 1
fi
if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as your normal user, not root. It asks for sudo when it needs it." >&2
  exit 1
fi

echo "Installing the build tools..."
sudo pacman -S --needed --noconfirm base-devel git

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
packages=()

for app in "${apps[@]}"; do
  echo
  echo "==> $app"
  git clone --quiet --depth 1 "$OWNER/$app" "$WORK/$app"
  # -s installs the app's dependencies (Qt 6 and so on) first.
  (cd "$WORK/$app/pkgbuild" && makepkg -fs --noconfirm)
  while IFS= read -r file; do
    [[ "$file" == *-debug-* ]] || packages+=("$file")
  done < <(cd "$WORK/$app/pkgbuild" && makepkg --packagelist)
done

echo
echo "==> Installing ${apps[*]}"
sudo pacman -U --noconfirm "${packages[@]}"

# Token Tally is called OmaTokens now.
if [[ " ${apps[*]} " == *" omatokens "* ]] && pacman -Q tokentally >/dev/null 2>&1; then
  sudo pacman -R --noconfirm tokentally
fi

echo
echo "Done. Open the apps from the launcher (Super + Space)."
echo "Update them all later with: oma-update"
