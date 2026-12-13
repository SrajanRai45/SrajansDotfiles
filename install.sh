#!/usr/bin/env bash
# ==============================================================================
# SrajansDotfiles installer
#
#   ./install.sh                 full setup (packages + stow + services)
#   ./install.sh packages        install/refresh dependencies only
#   ./install.sh stow            link the dotfiles only
#   ./install.sh doctor          diagnose the machine and the links
#   ./install.sh uninstall       remove only the stow symlinks
#
# Useful flags:
#   --dry-run                    show what would happen
#   -y, --yes                    do not prompt
#   --target DIR                 stow into DIR instead of $HOME (testing)
#   --adopt                      adopt existing files into the repo (review git diff!)
#   --with-gaming                mangohud, vulkan-tools, ryzenadj
#   --with-latex                 TeX Live + Zathura
#   --with-waydroid              Waydroid
#   --with-extras                cpupower-gui, imv, swaync, taskwarrior-tui, chromium
#   --skip-voxtype               do not install/configure voxtype
#   --no-services                do not enable user/system services
#
# Environment:
#   DOTFILES_GITHUB_MIRRORS      GitHub mirrors for AUR source downloads.
#                                Default: "https://gh-proxy.com https://ghfast.top".
#                                Set to "" to download from GitHub directly.
# ==============================================================================

set -Eeuo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${HOME}"
# uv-installed tools (pywal16, ...) live here; make them visible to this script.
export PATH="$HOME/.local/bin:$PATH"
MODE="full"
DRY_RUN=0
ASSUME_YES=0
ADOPT=0
WITH_GAMING=0
WITH_LATEX=0
WITH_WAYDROID=0
WITH_EXTRAS=0
SKIP_VOXTYPE=0
NO_SERVICES=0

if ((EUID == 0)); then
	SUDO=()
else
	SUDO=(sudo)
fi

AUR_HELPER=""

# GitHub releases are commonly throttled; AUR sources are fetched through these
# mirrors (checksums from the PKGBUILD are still verified). Empty disables it.
GITHUB_DL_MIRRORS="${DOTFILES_GITHUB_MIRRORS-https://gh-proxy.com https://ghfast.top}"
AUR_ACCEL_DIR=""
AUR_MAKEPKG_CONF=""

RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[0;33m'
BLUE=$'\033[0;34m'
BOLD=$'\033[1m'
NC=$'\033[0m'

log() { printf '%s==>%s %s\n' "$BLUE" "$NC" "$*"; }
ok() { printf '%s  ok%s  %s\n' "$GREEN" "$NC" "$*"; }
warn() { printf '%s warn%s %s\n' "$YELLOW" "$NC" "$*" >&2; }
fail() { printf '%s fail%s %s\n' "$RED" "$NC" "$*" >&2; }
die() {
	printf '%serror:%s %s\n' "$RED" "$NC" "$*" >&2
	exit 1
}

run() {
	if ((DRY_RUN)); then
		printf '  [dry-run] %s\n' "$*"
		return 0
	fi
	"$@"
}

cleanup_aur_accel() {
	if [[ -n "$AUR_ACCEL_DIR" ]]; then
		rm -rf -- "$AUR_ACCEL_DIR"
	fi
}
trap cleanup_aur_accel EXIT

usage() {
	sed -n '2,27p' "$0"
}

confirm() {
	((ASSUME_YES)) && return 0
	((DRY_RUN)) && return 0
	[[ -t 0 ]] || die "Non-interactive shell. Re-run with --yes when you are ready."
	local reply
	read -r -p "$1 [y/N] " reply
	[[ "$reply" =~ ^[Yy]$ ]]
}

stow_packages=(
	animations
	customeBashScripts
	fastfetch
	fish
	fuzzel
	ghostty
	hyprland
	kitty
	nvim
	pywal16
	quickshell
	repairKit
	swaync
)

core_packages=(
	git
	stow
	fish
	kitty
	ghostty
	fastfetch
	fzf
	chafa
	eza
	zoxide
	direnv
	mise
	zellij
	lazygit
	neovim
	fuzzel
	nautilus
	cliphist
	wl-clipboard
	grim
	slurp
	swappy
	wf-recorder
	brightnessctl
	pamixer
	playerctl
	ydotool
	wtype
	libnotify
	jq
	hyprland
	xdg-desktop-portal-hyprland
	xdg-desktop-portal-gtk
	polkit
	pipewire
	pipewire-pulse
	wireplumber
	networkmanager
	bluez
	bluez-utils
	upower
	quickshell
	awww
	hypridle
	hyprlock
	hyprpolkitagent
	qt6-declarative
	ttf-jetbrains-mono-nerd
	ttf-material-symbols-variable
	breeze
	imagemagick
	python-setuptools
	uv
	zen-browser-bin
	orbit-wifi
	oh-my-posh-bin
	voxtype-bin
)

gaming_packages=(mangohud vulkan-tools ryzenadj-git)
latex_packages=(
	texlive-basic
	texlive-latex
	texlive-latexextra
	texlive-binextra
	zathura
	zathura-pdf-mupdf
)
waydroid_packages=(waydroid)
extra_packages=(cpupower-gui imv swaync taskwarrior-tui chromium)

parse_args() {
	while (($#)); do
		case "$1" in
		full | packages | stow | doctor | uninstall)
			MODE="$1"
			;;
		--dry-run) DRY_RUN=1 ;;
		-y | --yes) ASSUME_YES=1 ;;
		--target)
			[[ $# -ge 2 ]] || die "--target needs a directory"
			TARGET="$2"
			shift
			;;
		--target=*) TARGET="${1#*=}" ;;
		--adopt) ADOPT=1 ;;
		--with-gaming) WITH_GAMING=1 ;;
		--with-latex) WITH_LATEX=1 ;;
		--with-waydroid) WITH_WAYDROID=1 ;;
		--with-extras) WITH_EXTRAS=1 ;;
		--skip-voxtype) SKIP_VOXTYPE=1 ;;
		--no-services) NO_SERVICES=1 ;;
		-h | --help)
			usage
			exit 0
			;;
		*) die "Unknown argument: $1 (try --help)" ;;
		esac
		shift
	done

	TARGET="$(realpath -m "$TARGET")"
}

require_arch() {
	((EUID == 0)) && die "Run this installer as your normal user; it calls sudo when needed."
	[[ -f /etc/arch-release ]] || die "This installer targets Arch Linux (pacman not found)."
	command -v pacman >/dev/null 2>&1 || die "pacman is missing."
	if ((EUID != 0)); then
		command -v sudo >/dev/null 2>&1 || die "sudo is missing."
	fi
}

# AUR packages that fetch GitHub releases (oh-my-posh, voxtype, ...) are limited
# by GitHub's asset CDN, which is often throttled to tens of KB/s. Give makepkg a
# curl wrapper that tries mirrors first and falls back to GitHub. PKGBUILD
# checksums are still validated, so a mirror cannot inject different content.
setup_aur_acceleration() {
	[[ -n "$AUR_MAKEPKG_CONF" ]] && return 0
	((DRY_RUN)) && return 1
	[[ -n "$GITHUB_DL_MIRRORS" ]] || return 1

	AUR_ACCEL_DIR="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-aur.XXXXXX")"
	AUR_MAKEPKG_CONF="$AUR_ACCEL_DIR/makepkg.conf"

	{
		printf '#!/usr/bin/env bash\nset -euo pipefail\nmirrors=('
		local mirror
		for mirror in $GITHUB_DL_MIRRORS; do
			printf '%q ' "$mirror"
		done
		printf ')\n'
		cat <<'EOF'
real_curl=/usr/bin/curl

needs_mirror=0
for arg in "$@"; do
	case "$arg" in
	https://github.com/* | https://raw.githubusercontent.com/* | https://codeload.github.com/* | https://objects.githubusercontent.com/*)
		needs_mirror=1
		;;
	esac
done

if ((needs_mirror == 0)); then
	exec "$real_curl" "$@"
fi

for mirror in "${mirrors[@]}"; do
	rewritten=(--connect-timeout 20)
	for arg in "$@"; do
		case "$arg" in
		https://github.com/* | https://raw.githubusercontent.com/* | https://codeload.github.com/* | https://objects.githubusercontent.com/*)
			rewritten+=("${mirror%/}/$arg")
			;;
		*) rewritten+=("$arg") ;;
		esac
	done
	if "$real_curl" "${rewritten[@]}"; then
		exit 0
	fi
done

# Every mirror failed; fetch the original GitHub URLs directly.
exec "$real_curl" "$@"
EOF
	} >"$AUR_ACCEL_DIR/curl"
	chmod +x "$AUR_ACCEL_DIR/curl"

	{
		cat <<'EOF'
source /etc/makepkg.conf
for c in /etc/makepkg.conf.d/*.conf; do [[ -r "$c" ]] && source "$c"; done
user_conf="${XDG_CONFIG_HOME:-$HOME/.config}/pacman/makepkg.conf"
[[ -r "$user_conf" ]] && source "$user_conf"
[[ -r "$HOME/.makepkg.conf" ]] && source "$HOME/.makepkg.conf"
EOF
		cat <<EOF

DLAGENTS=('file::/usr/bin/curl -qgC - -o %o %u'
          'ftp::/usr/bin/curl -qgfC - --ftp-pasv --retry 3 --retry-delay 3 -o %o %u'
          'http::$AUR_ACCEL_DIR/curl -qgb "" -fLC - --retry 3 --retry-delay 3 -o %o %u'
          'https::$AUR_ACCEL_DIR/curl -qgb "" -fLC - --retry 3 --retry-delay 3 -o %o %u'
          'rsync::/usr/bin/rsync --no-motd -z %u %o'
          'scp::/usr/bin/scp -C %u %o')
EOF
	} >"$AUR_MAKEPKG_CONF"

	log "AUR GitHub downloads will use mirrors (checksums still verified): $GITHUB_DL_MIRRORS"
	return 0
}

ensure_aur_helper() {
	[[ -n "$AUR_HELPER" ]] && return 0

	if command -v yay >/dev/null 2>&1; then
		AUR_HELPER="yay"
	elif command -v paru >/dev/null 2>&1; then
		AUR_HELPER="paru"
	else
		log "No AUR helper found; installing yay-bin"
		if ((DRY_RUN)); then
			printf '  [dry-run] %s\n' "${SUDO[*]} pacman -S --needed --noconfirm base-devel git"
			printf '  [dry-run] git clone https://aur.archlinux.org/yay-bin.git && makepkg -si --noconfirm'
			AUR_HELPER="yay"
			return 0
		fi
		((EUID == 0)) && die "Build the AUR helper as a normal user, not root."
		"${SUDO[@]}" pacman -S --needed --noconfirm base-devel git
		local tmp conf_args=()
		if setup_aur_acceleration; then
			conf_args=(--config "$AUR_MAKEPKG_CONF")
		fi
		tmp="$(mktemp -d)"
		git clone --depth=1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
		(cd "$tmp/yay-bin" && makepkg "${conf_args[@]}" -si --noconfirm)
		rm -rf "$tmp"
		AUR_HELPER="yay"
	fi
}

install_pkgs_any() {
	(($#)) || return 0

	local repo=() aur=() missing=() pkg available
	local -A official=()

	# One batch query beats one pacman invocation per package, and -T also
	# understands virtual provides (e.g. oh-my-posh provided by oh-my-posh-bin).
	mapfile -t missing < <(pacman -T -- "$@" 2>/dev/null || true)
	((${#missing[@]})) || return 0

	# Classify the whole batch with a single repo query; anything pacman cannot
	# describe is assumed to come from the AUR.
	available="$(LC_ALL=C pacman -Si -- "${missing[@]}" 2>/dev/null |
		sed -n 's/^Name[[:space:]]*: //p' || true)"
	while IFS= read -r pkg; do
		if [[ -n "$pkg" ]]; then
			official["$pkg"]=1
		fi
	done <<<"$available"

	for pkg in "${missing[@]}"; do
		if [[ -n "${official[$pkg]:-}" ]]; then
			repo+=("$pkg")
		else
			aur+=("$pkg")
		fi
	done

	if ((${#repo[@]})); then
		log "Installing official packages: ${repo[*]}"
		run "${SUDO[@]}" pacman -S --needed --noconfirm "${repo[@]}"
	fi

	if ((${#aur[@]})); then
		local mflags=()
		if setup_aur_acceleration; then
			mflags=(--mflags "--config $AUR_MAKEPKG_CONF")
		fi
		ensure_aur_helper

		local helper_args=(-S --needed --noconfirm)
		case "$AUR_HELPER" in
		yay) helper_args+=(--answerclean None --answerdiff None --answeredit None) ;;
		paru) helper_args+=(--skipreview) ;;
		esac
		helper_args+=("${mflags[@]}")

		log "Installing AUR packages ($AUR_HELPER): ${aur[*]}"
		run "$AUR_HELPER" "${helper_args[@]}" "${aur[@]}"
	fi
}

install_packages() {
	require_arch
	log "Installing base development tools"
	run "${SUDO[@]}" pacman -S --needed --noconfirm base-devel
	install_pkgs_any "${core_packages[@]}"

	if ((WITH_GAMING)); then install_pkgs_any "${gaming_packages[@]}"; fi
	if ((WITH_LATEX)); then install_pkgs_any "${latex_packages[@]}"; fi
	if ((WITH_WAYDROID)); then install_pkgs_any "${waydroid_packages[@]}"; fi
	if ((WITH_EXTRAS)); then install_pkgs_any "${extra_packages[@]}"; fi

	if ! command -v wal >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/wal" ]]; then
		log "Installing pywal16 with uv"
		run uv tool install --upgrade git+https://github.com/eylles/pywal16.git
	fi

	if ((!SKIP_VOXTYPE)); then
		log "Configuring voxtype"
		run bash "$REPO_DIR/quickInstall/installVoxtype/installVoxtype.sh" --config-only
	fi
}

create_env() {
	if [[ -f "$REPO_DIR/.env" ]]; then
		run chmod 600 "$REPO_DIR/.env"
		ok "Keeping existing .env"
		return 0
	fi
	log "Creating .env from .env.example"
	run cp "$REPO_DIR/.env.example" "$REPO_DIR/.env"
	run chmod 600 "$REPO_DIR/.env"
}

backup_path() {
	local src="$1"
	local rel="${src#"$TARGET"/}"
	local dst="$BACKUP_DIR/$rel"
	mkdir -p "$(dirname "$dst")"
	mv "$src" "$dst"
	ok "Backed up $rel"
}

# Names GNU Stow ignores by default. They are never linked, so the conflict
# scan and doctor must not expect them in $TARGET.
stow_ignored() {
	case "${1##*/}" in
	.git | .gitignore | .gitmodules | .stow-local-ignore | .cvsignore | .svn | .hg | .hgignore | .bzr | .bzrignore | _darcs | CVS | RCS)
		return 0
		;;
	esac
	return 1
}

stow_configs() {
	command -v stow >/dev/null 2>&1 || die "GNU Stow is not installed. Run ./install.sh packages first."
	mkdir -p "$TARGET"

	local pkg root resolved_root
	for pkg in "${stow_packages[@]}"; do
		[[ -d "$REPO_DIR/$pkg" ]] || die "Stow package missing: $pkg"
	done

	# A top-level .config/.local symlink outside the repo would make stow write
	# through it and hide the user's other configs. Require real directories.
	for root in .config .local; do
		if [[ -L "$TARGET/$root" ]]; then
			resolved_root="$(readlink -f "$TARGET/$root" 2>/dev/null || true)"
			if [[ "$resolved_root" != "$REPO_DIR"/* ]]; then
				die "$TARGET/$root points to ${resolved_root:-an unresolved path}. Merge it into a real directory or move it aside before stowing."
			fi
		fi
	done

	if ((DRY_RUN)); then
		log "Simulating stow into $TARGET"
		stow --no-folding -n -v -t "$TARGET" "${stow_packages[@]}"
		return 0
	fi

	local stamp
	stamp="$(date +%Y%m%d-%H%M%S)"
	BACKUP_DIR="$TARGET/.dotfiles-backup/$stamp"

	if ((ADOPT)); then
		warn "Adopting existing files into the repository. Review 'git diff' afterwards!"
		stow --no-folding --adopt -R -v -t "$TARGET" "${stow_packages[@]}"
	else
		log "Checking for conflicting files/symlinks before stowing"
		local pkg src rel dest probe resolved skip
		for pkg in "${stow_packages[@]}"; do
			while IFS= read -r -d '' src; do
				stow_ignored "$src" && continue
				rel="${src#"$REPO_DIR/$pkg/"}"
				dest="$TARGET/$rel"
				skip=0
				probe="$dest"

				# Is any component of the path already a symlink?
				while [[ "$probe" == "$TARGET"/* ]]; do
					if [[ -L "$probe" ]]; then
						resolved="$(readlink -f "$probe" 2>/dev/null || true)"
						if [[ "$resolved" == "$REPO_DIR"/* ]]; then
							skip=1
						elif [[ "$probe" == "$dest" ]]; then
							# A conflicting file symlink; handled just below.
							:
						else
							backup_path "$probe"
							mkdir -p "$probe"
						fi
						break
					fi
					probe="$(dirname "$probe")"
				done
				((skip)) && continue

				if [[ -L "$dest" ]]; then
					resolved="$(readlink -f "$dest" 2>/dev/null || true)"
					[[ "$resolved" == "$REPO_DIR"/* ]] || backup_path "$dest"
				elif [[ -e "$dest" ]]; then
					backup_path "$dest"
				fi
			done < <(find "$REPO_DIR/$pkg" -mindepth 1 \( -type f -o -type l \) -print0)
		done
		log "Stowing packages into $TARGET"
		stow --no-folding -R -v -t "$TARGET" "${stow_packages[@]}"
	fi
}

unstow_configs() {
	command -v stow >/dev/null 2>&1 || die "GNU Stow is not installed."
	log "Removing stow symlinks from $TARGET"
	if ((DRY_RUN)); then
		stow --no-folding -D -n -v -t "$TARGET" "${stow_packages[@]}"
	else
		stow --no-folding -D -v -t "$TARGET" "${stow_packages[@]}"
	fi
}

enable_services() {
	if ! systemctl --user show-environment >/dev/null 2>&1; then
		warn "systemd user session unavailable; skipping user services"
		return 0
	fi
	run systemctl --user daemon-reload
	run systemctl --user enable --now orbit.service
	run systemctl --user enable --now ydotool.service
	if command -v voxtype >/dev/null 2>&1; then
		run systemctl --user enable --now voxtype.service
	fi

	if command -v systemctl >/dev/null 2>&1; then
		run "${SUDO[@]}" systemctl enable --now NetworkManager.service
		run "${SUDO[@]}" systemctl enable --now bluetooth.service
	fi
}

doctor() {
	local failures=0

	check_cmd() {
		local name="$1" cmd="${2:-$1}"
		if command -v "$cmd" >/dev/null 2>&1; then
			ok "command: $name"
		else
			fail "missing command: $name ($cmd)"
			failures=$((failures + 1))
		fi
	}

	check_optional_cmd() {
		local name="$1"
		if command -v "$name" >/dev/null 2>&1; then
			ok "optional command: $name"
		else
			warn "optional command missing: $name"
		fi
	}

	log "Checking commands"
	local required=(
		Hyprland qs kitty fish stow hypridle hyprlock ydotool jq
		orbit voxtype awww fuzzel cliphist grim slurp swappy
		nautilus zen-browser
	)
	local cmd
	for cmd in "${required[@]}"; do check_cmd "$cmd"; done
	check_cmd wal
	check_cmd oh-my-posh
	check_optional_cmd chafa
	check_optional_cmd fastfetch
	check_optional_cmd wtype

	if [[ -x "$TARGET/.local/bin/batteryNotify" ]]; then ok "batteryNotify"; else fail "batteryNotify is not stowed"; failures=$((failures + 1)); fi
	if [[ -x "$TARGET/.local/bin/themeSwitcher.fish" ]]; then ok "themeSwitcher.fish"; else fail "themeSwitcher.fish is not stowed"; failures=$((failures + 1)); fi

	log "Checking stow links"
	local pkg src rel dest resolved
	for pkg in "${stow_packages[@]}"; do
		while IFS= read -r -d '' src; do
			stow_ignored "$src" && continue
			rel="${src#"$REPO_DIR/$pkg/"}"
			dest="$TARGET/$rel"
			if [[ ! -e "$dest" && ! -L "$dest" ]]; then
				fail "missing link: $rel"
				failures=$((failures + 1))
				continue
			fi
			resolved="$(readlink -f "$dest" 2>/dev/null || true)"
			if [[ "$resolved" != "$REPO_DIR/$pkg"/* ]]; then
				fail "wrong link target: $rel -> ${resolved:-missing}"
				failures=$((failures + 1))
			fi
		done < <(find "$REPO_DIR/$pkg" -mindepth 1 \( -type f -o -type l \) -print0)
	done
	ok "stow link scan finished"

	log "Checking repository hygiene"
	if [[ -f "$REPO_DIR/.env" ]]; then
		local mode
		mode="$(stat -c '%a' "$REPO_DIR/.env")"
		if (( (8#$mode & 077) == 0 )); then
			ok ".env permissions: $mode"
		else
			warn ".env permissions are $mode; run chmod 600 .env"
		fi
	else
		fail ".env is missing (run ./install.sh packages or copy .env.example)"
		failures=$((failures + 1))
	fi

	if git -C "$REPO_DIR" ls-files --error-unmatch fish/.config/fish/fish_variables >/dev/null 2>&1; then
		fail "fish_variables is still tracked by git"
		failures=$((failures + 1))
	else
		ok "fish_variables is untracked"
	fi

	if git -C "$REPO_DIR" check-ignore -q progress.md 2>/dev/null; then
		ok "progress.md is ignored"
	else
		warn "progress.md is not ignored"
	fi

	if grep -Rq "noctalia" "$REPO_DIR/hyprland" 2>/dev/null; then
		fail "Noctalia references still exist in hyprland/"
		failures=$((failures + 1))
	else
		ok "no Noctalia references"
	fi

	log "Checking referenced Hyprland scripts"
	local ref path
	while IFS= read -r ref; do
		path="${ref/#\~/$TARGET}"
		if [[ -x "$path" ]]; then
			ok "script: ${ref##*/}"
		else
			fail "missing referenced script: $ref"
			failures=$((failures + 1))
		fi
	done < <(grep -Rho '~/.config/hypr/scripts/[A-Za-z0-9_.-]*' "$REPO_DIR/hyprland" 2>/dev/null | sort -u)

	log "Checking fonts"
	if fc-match "Material Symbols Rounded" 2>/dev/null | grep -qi "Material Symbols"; then
		ok "Material Symbols font"
	else
		fail "Material Symbols Rounded font is missing"
		failures=$((failures + 1))
	fi
	if fc-match "JetBrainsMono Nerd Font" 2>/dev/null | grep -qi "JetBrainsMono Nerd Font"; then
		ok "JetBrainsMono Nerd Font"
	else
		fail "JetBrainsMono Nerd Font is missing (ttf-jetbrains-mono-nerd)"
		failures=$((failures + 1))
	fi

	if [[ "$TARGET" == "$HOME" ]]; then
		log "Checking live session/services"
		if pgrep -x Hyprland >/dev/null 2>&1; then
			ok "Hyprland is running"
			local errors
			errors="$(hyprctl configerrors 2>&1 || true)"
			if [[ "$errors" == *"error"* ]]; then
				fail "hyprctl reports config errors: $errors"
				failures=$((failures + 1))
			else
				ok "hyprctl reports no config errors"
			fi
		else
			warn "Hyprland is not running; skipping configerror check"
		fi

		if systemctl --user is-active --quiet orbit.service 2>/dev/null; then
			ok "orbit.service is active"
		else
			warn "orbit.service is not active (systemctl --user enable --now orbit)"
		fi
		if systemctl --user is-active --quiet ydotool.service 2>/dev/null; then
			ok "ydotool.service is active"
		else
			warn "ydotool.service is not active"
		fi
		if command -v voxtype >/dev/null 2>&1; then
			if systemctl --user is-active --quiet voxtype.service 2>/dev/null; then
				ok "voxtype.service is active"
			else
				warn "voxtype.service is not active (systemctl --user enable --now voxtype)"
			fi
		fi
		# Match only the dotfiles shell, not voxtype's OSD instance
		# (/usr/share/voxtype/quickshell).
		local qs_pids=() qs_pid qs_cmd qs_running=0
		mapfile -t qs_pids < <(pgrep -x qs 2>/dev/null; pgrep -x quickshell 2>/dev/null || true)
		for qs_pid in "${qs_pids[@]}"; do
			qs_cmd="$(tr '\0' ' ' <"/proc/$qs_pid/cmdline" 2>/dev/null || true)"
			case "$qs_cmd" in
			*"/usr/share/voxtype/quickshell"*) continue ;;
			esac
			qs_running=1
			break
		done
		if ((qs_running)); then
			ok "Quickshell is running"
		else
			warn "Quickshell is not running (start it with: qs -p ~/.config/quickshell)"
		fi
	fi

	if ((failures)); then
		fail "$failures check(s) failed"
		return 1
	fi
	log "All checks passed"
	return 0
}

main() {
	parse_args "$@"

	case "$MODE" in
	packages)
		confirm "Install/refresh system packages?" || die "Aborted."
		install_packages
		create_env
		((NO_SERVICES)) || enable_services
		;;
	stow)
		stow_configs
		;;
	uninstall)
		unstow_configs
		;;
	doctor)
		doctor
		;;
		full)
		confirm "Set up SrajansDotfiles on this machine?" || die "Aborted."
		install_packages
		create_env
		stow_configs
		((NO_SERVICES)) || enable_services
		if ((!DRY_RUN)); then
			log "Running post-install checks"
			doctor || warn "Some checks failed; review the output above."
		fi
		;;
	esac

	# Stow only changes files; running applications keep their old config.
	if [[ "$MODE" == "stow" || "$MODE" == "full" ]] && ((!DRY_RUN)); then
		log "Restart your terminal and log out/back in to load the new Hyprland, shell, and terminal configs."
	fi
}

main "$@"
