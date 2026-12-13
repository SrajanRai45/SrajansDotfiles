#!/usr/bin/env bash
# ==============================================================================
# installVoxtype.sh - Install voxtype and disable its built-in hotkey so the
# Hyprland SUPER+SHIFT+V push-to-talk bind owns the shortcut.
#
# Usage:
#   ./installVoxtype.sh              # install package (AUR) + write config
#   ./installVoxtype.sh --config-only
#   ./installVoxtype.sh --force      # overwrite an existing config
# ==============================================================================

set -Eeuo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/voxtype"
CONFIG="$CONFIG_DIR/config.toml"
CONFIG_ONLY=0
FORCE=0

for arg in "$@"; do
	case "$arg" in
	--config-only) CONFIG_ONLY=1 ;;
	--force) FORCE=1 ;;
	-h | --help)
		sed -n '2,12p' "$0"
		exit 0
		;;
	*)
		echo "Unknown option: $arg" >&2
		exit 2
		;;
	esac
done

log() { printf '\033[0;34m[voxtype]\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m[voxtype]\033[0m %s\n' "$*" >&2; }
die() { printf '\033[0;31m[voxtype]\033[0m %s\n' "$*" >&2; exit 1; }

install_package() {
	if command -v voxtype >/dev/null 2>&1; then
		log "voxtype is already installed"
		return 0
	fi

	local helper=""
	if command -v yay >/dev/null 2>&1; then
		helper="yay"
	elif command -v paru >/dev/null 2>&1; then
		helper="paru"
	else
		die "voxtype-bin is an AUR package. Install yay or paru first, then rerun."
	fi

	log "Installing voxtype-bin and runtime helpers via $helper"
	"$helper" -S --needed --noconfirm voxtype-bin wtype ydotool wl-clipboard libnotify
}

write_config() {
	mkdir -p "$CONFIG_DIR"

	if [[ -L "$CONFIG" ]]; then
		# A symlink (for example into an older dotfiles checkout) is safe to
		# replace: the target file is not owned by this repository.
		log "Replacing symlinked config at $CONFIG"
		rm -f "$CONFIG"
	elif [[ -e "$CONFIG" ]]; then
		if ((FORCE)); then
			rm -f "$CONFIG"
		else
			log "Keeping existing $CONFIG (use --force to replace it)"
			return 0
		fi
	fi

	cat >"$CONFIG" <<'EOF'
[whisper]
model = "large-v3-turbo"
# Lock to English if you don't need auto-language detection.
language = "en"

# Unload weights from VRAM after transcription so games/apps get the GPU back.
gpu_isolation = true

# Hyprland owns the shortcut (SUPER+SHIFT+V). Keep voxtype's internal
# press-to-talk hotkey disabled to avoid a double trigger.
[hotkey]
enabled = false
EOF

	log "Wrote $CONFIG"
}

((CONFIG_ONLY)) || install_package
write_config

if ((!CONFIG_ONLY)) && systemctl --user show-environment >/dev/null 2>&1; then
	systemctl --user enable --now voxtype.service >/dev/null 2>&1 ||
		warn "Could not enable voxtype.service; start it manually after logging in."
fi

log "Done. Start dictation with SUPER+SHIFT+V in Hyprland."

if ! voxtype info models 2>/dev/null | grep -q 'installed'; then
	warn "No speech model is installed yet."
	warn "Download one with: voxtype setup --download --model large-v3-turbo"
fi
if ((!CONFIG_ONLY)) && ! systemctl --user is-enabled voxtype.service >/dev/null 2>&1; then
	warn "Enable the daemon with: systemctl --user enable --now voxtype.service"
fi
