#!/bin/bash
# ─────────────────────────────────────────────────────────────
#  Dotfiles Installer — Cyberpunk Red
#  Arch Linux · Hyprland · Waybar · Kitty · Rofi · SwayNC
# ─────────────────────────────────────────────────────────────

set -e

R='\033[38;2;255;0;60m'
Y='\033[38;2;252;238;10m'
C='\033[38;2;0;207;255m'
G='\033[38;2;255;204;204m'
B='\033[1m'
RST='\033[0m'

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info()    { echo -e "  ${C}::${RST} $*"; }
success() { echo -e "  ${Y}✓${RST}  $*"; }
warn()    { echo -e "  ${R}!${RST}  $*"; }
section() { echo -e "\n${R}${B}── $* ─────────────────────────────────────────${RST}"; }

# ── Comprobaciones previas ────────────────────────────────────
section "Verificando entorno"

if [ "$EUID" -eq 0 ]; then
    warn "No ejecutes este script como root."
    exit 1
fi

if ! command -v pacman &>/dev/null; then
    warn "Este script es solo para Arch Linux."
    exit 1
fi

success "Arch Linux detectado"

# ── Instalar yay si no está ───────────────────────────────────
section "AUR helper (yay)"

if ! command -v yay &>/dev/null; then
    info "Instalando yay..."
    sudo pacman -S --needed --noconfirm git base-devel
    tmp=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$tmp/yay"
    (cd "$tmp/yay" && makepkg -si --noconfirm)
    rm -rf "$tmp"
    success "yay instalado"
else
    success "yay ya está instalado"
fi

# ── Paquetes ──────────────────────────────────────────────────
section "Instalando paquetes"

PKGS_PACMAN=(
    # WM y compositor
    hyprland
    hyprpaper
    hypridle
    hyprlock
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk

    # Barra
    waybar

    # Terminal
    kitty

    # Lanzador
    rofi-wayland

    # Notificaciones
    swaync

    # Fuentes
    ttf-jetbrains-mono-nerd

    # Audio
    pipewire
    pipewire-pulse
    wireplumber
    pavucontrol

    # Bluetooth
    bluez
    bluez-utils

    # Red
    networkmanager
    network-manager-applet

    # Brillo
    brightnessctl

    # Captura de pantalla
    grim
    slurp
    wl-clipboard

    # Media
    playerctl

    # Reproductor de video / audio
    mpv

    # Visor de imágenes
    imv
    feh

    # Visor de PDF
    zathura

    # Archivos comprimidos
    unar

    # Monitor de recursos
    btop

    # Editor
    neovim

    # Gestores de archivos
    yazi
    ranger
    udiskie
    nautilus

    # ls moderno
    lsd

    # Utilidades
    python
    libnotify
    polkit-gnome
    qt5-wayland
    qt6-wayland
)

PKGS_AUR=(
    # Wallpaper extra / utilidades Hyprland
    hyprshade
    wlogout
    swayosd-git
)

info "Instalando paquetes oficiales..."
sudo pacman -S --needed --noconfirm "${PKGS_PACMAN[@]}"
success "Paquetes oficiales instalados"

info "Instalando paquetes AUR..."
yay -S --needed --noconfirm "${PKGS_AUR[@]}" || warn "Algunos paquetes AUR fallaron (no críticos)"

# ── Servicios ─────────────────────────────────────────────────
section "Habilitando servicios"

sudo systemctl enable --now bluetooth.service
success "Bluetooth habilitado"

sudo systemctl enable --now NetworkManager.service
success "NetworkManager habilitado"

# ── Symlinks ──────────────────────────────────────────────────
section "Creando symlinks en ~/.config"

mkdir -p "$HOME/.config"

link_config() {
    local src="$DOTFILES_DIR/$1"
    local dst="$HOME/.config/$1"
    if [ ! -e "$src" ]; then
        warn "No existe $src, omitiendo"
        return
    fi
    if [ -L "$dst" ]; then
        rm "$dst"
    elif [ -e "$dst" ]; then
        info "Backup: $dst → $dst.bak"
        mv "$dst" "$dst.bak"
    fi
    ln -s "$src" "$dst"
    success "~/.config/$1 → $src"
}

link_config hypr
link_config waybar
link_config kitty
link_config rofi
link_config nvim
link_config yazi
link_config udiskie
link_config swaync
link_config swayosd
link_config lsd
link_config ranger

# ── Notificaciones: swaync como único demonio ────────────────
# Si hay otro demonio instalado (mako, dunst…), D-Bus puede arrancarlo
# antes que swaync y las notificaciones pierden el tema Cyberpunk.
section "Notificaciones (swaync)"

DBUS_USER_SERVICES="$HOME/.local/share/dbus-1/services"
mkdir -p "$DBUS_USER_SERVICES"
cat > "$DBUS_USER_SERVICES/org.freedesktop.Notifications.service" <<'EOF'
[D-BUS Service]
Name=org.freedesktop.Notifications
Exec=/usr/bin/swaync
SystemdService=swaync.service
EOF
success "D-Bus: org.freedesktop.Notifications → swaync"

for daemon in mako dunst; do
    if systemctl --user cat "$daemon.service" &>/dev/null; then
        if systemctl --user mask "$daemon.service" &>/dev/null; then
            success "$daemon.service bloqueado (conflicto con swaync)"
        else
            warn "No se pudo bloquear $daemon.service (¿sin sesión de usuario?)"
        fi
    fi
done

# ── Tema GTK Arasaka-Red ──────────────────────────────────────
section "Tema GTK Arasaka-Red"

mkdir -p "$HOME/.themes"
if [ -d "$DOTFILES_DIR/gtk-theme/Arasaka-Red" ]; then
    cp -r "$DOTFILES_DIR/gtk-theme/Arasaka-Red" "$HOME/.themes/"
    success "~/.themes/Arasaka-Red"
else
    warn "Tema GTK no encontrado en dotfiles"
fi

# ── cmus ──────────────────────────────────────────────────────
section "cmus (reproductor TUI)"

mkdir -p "$HOME/.config/cmus/theme"
if [ -f "$DOTFILES_DIR/cmus/theme/cyberpunk-red.theme" ]; then
    cp "$DOTFILES_DIR/cmus/theme/cyberpunk-red.theme" "$HOME/.config/cmus/theme/"
    success "~/.config/cmus/theme/cyberpunk-red.theme"
fi
if [ -f "$DOTFILES_DIR/cmus/rc" ]; then
    if [ -f "$HOME/.config/cmus/rc" ] && ! diff -q "$DOTFILES_DIR/cmus/rc" "$HOME/.config/cmus/rc" &>/dev/null; then
        cp "$HOME/.config/cmus/rc" "$HOME/.config/cmus/rc.bak"
        info "Backup: ~/.config/cmus/rc → ~/.config/cmus/rc.bak"
    fi
    cp "$DOTFILES_DIR/cmus/rc" "$HOME/.config/cmus/"
    success "~/.config/cmus/rc"
fi

# ── Scripts ejecutables ───────────────────────────────────────
section "Permisos de scripts"

chmod +x "$DOTFILES_DIR/hypr/scripts/"*.sh 2>/dev/null && \
    success "hypr/scripts/ → ejecutables"

chmod +x "$DOTFILES_DIR/util/bluetooth/btmenu" \
         "$DOTFILES_DIR/util/wifi/wifimenu" \
         "$DOTFILES_DIR/util/udiskie/"*.sh \
         "$DOTFILES_DIR/util/sftp/"*.sh \
         "$DOTFILES_DIR/util/capslock/"*.sh \
         "$DOTFILES_DIR/util/calendar/"*.py 2>/dev/null && \
    success "util/ → ejecutables"

# ── Directorio de imágenes ────────────────────────────────────
section "Directorio de wallpapers"

if [ ! -d "$HOME/images" ]; then
    mkdir -p "$HOME/images"
    info "Creado ~/images/ — copia tu wallpaper.png aquí"
    warn "hyprpaper.conf apunta a ~/images/wallpaper.png"
else
    success "~/images/ ya existe"
fi

# ── Resumen ───────────────────────────────────────────────────
echo ""
echo -e "${R}${B}"
echo "  ╔══════════════════════════════════════════╗"
echo "  ║   Instalación completada                 ║"
echo "  ╠══════════════════════════════════════════╣"
echo "  ║                                          ║"
echo -e "  ║  ${Y}Próximos pasos:${R}                          ║"
echo -e "  ║  ${G}1.${RST} Copia wallpaper.png a ~/images/    ${R}  ║"
echo -e "  ║  ${G}2.${RST} Reinicia o ejecuta: Hyprland       ${R}  ║"
echo -e "  ║  ${G}3.${RST} Super+R para abrir Rofi            ${R}  ║"
echo -e "  ║  ${G}4.${RST} Super+S para el sidepad            ${R}  ║"
echo -e "${R}${B}"
echo "  ╚══════════════════════════════════════════╝"
echo -e "${RST}"
