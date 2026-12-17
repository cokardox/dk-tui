#!/usr/bin/env bash
# Instalador oficial de dk-tui (dk + lazydocker) para Linux (x86_64 / arm64)
set -euo pipefail

REPO_RAW_URL="https://raw.githubusercontent.com/cokardox/dk-tui/main"
BIN_DIR="${HOME}/.local/bin"
CFG_DIR="${HOME}/.config/dk"
INSTALL_LAZYDOCKER=1
UNINSTALL=0

for arg in "$@"; do
    case "$arg" in
        --no-lazydocker) INSTALL_LAZYDOCKER=0 ;;
        --uninstall)     UNINSTALL=1 ;;
        -h|--help)
            cat << 'EOF'
Uso: ./install.sh [opciones]

Opciones:
  --no-lazydocker   Instala solo dk sin descargar lazydocker
  --uninstall       Elimina dk y lazydocker de ~/.local/bin (conserva ~/.config/dk)
  -h, --help        Muestra esta ayuda
EOF
            exit 0
            ;;
        *)
            echo "[dk-tui] Opción desconocida: $arg" >&2
            exit 2
            ;;
    esac
done

if [[ "${UNINSTALL}" -eq 1 ]]; then
    rm -f "${BIN_DIR}/dk" "${BIN_DIR}/lazydocker"
    echo "[dk-tui] ✓ Eliminado ${BIN_DIR}/dk y ${BIN_DIR}/lazydocker (tu configuración en ${CFG_DIR} se conservó)."
    exit 0
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo "[dk-tui] ERROR: Se requiere python3 (>= 3.10)." >&2
    exit 1
fi

mkdir -p "${BIN_DIR}" "${CFG_DIR}"

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

# 1. Instalar dk
if [[ -n "${SCRIPT_DIR}" && -f "${SCRIPT_DIR}/dk" ]]; then
    install -m 755 "${SCRIPT_DIR}/dk" "${BIN_DIR}/dk"
    echo "[dk-tui] ✓ Instalado dk desde repositorio local -> ${BIN_DIR}/dk"
else
    echo "[dk-tui] Descargando dk desde GitHub..."
    curl -fsSL "${REPO_RAW_URL}/dk" -o "${BIN_DIR}/dk"
    chmod 755 "${BIN_DIR}/dk"
    echo "[dk-tui] ✓ Instalado dk -> ${BIN_DIR}/dk"
fi

# 2. Crear ~/.config/dk/config.json solo si no existe (sin sobreescribir)
if [[ ! -f "${CFG_DIR}/config.json" ]]; then
    if [[ -n "${SCRIPT_DIR}" && -f "${SCRIPT_DIR}/config.example.json" ]]; then
        cp "${SCRIPT_DIR}/config.example.json" "${CFG_DIR}/config.json"
    else
        curl -fsSL "${REPO_RAW_URL}/config.example.json" -o "${CFG_DIR}/config.json"
    fi
    chmod 600 "${CFG_DIR}/config.json"
    echo "[dk-tui] ✓ Creada configuración base en ${CFG_DIR}/config.json"
fi

# 3. Instalar última versión oficial de lazydocker
if [[ "${INSTALL_LAZYDOCKER}" -eq 1 ]]; then
    ARCH="$(uname -m)"
    case "${ARCH}" in
        x86_64|amd64)   LD_ARCH="Linux_x86_64" ;;
        aarch64|arm64)  LD_ARCH="Linux_arm64" ;;
        armv7l)         LD_ARCH="Linux_armv7" ;;
        *)
            echo "[dk-tui] AVISO: Arquitectura ${ARCH} no soportada para descarga automática de lazydocker."
            LD_ARCH=""
            ;;
    esac

    if [[ -n "${LD_ARCH}" ]]; then
        echo "[dk-tui] Descargando última versión oficial de lazydocker (${LD_ARCH})..."
        DL_URL="$(curl -fsSL "https://api.github.com/repos/jesseduffield/lazydocker/releases/latest" \
            | python3 -c "import sys, json; d=json.load(sys.stdin); print(next((a['browser_download_url'] for a in d.get('assets',[]) if '${LD_ARCH}' in a['name'] and a['name'].endswith('.tar.gz')), ''))")"
        if [[ -n "${DL_URL}" ]]; then
            TMPD="$(mktemp -d)"
            trap 'rm -rf "${TMPD}"' EXIT
            curl -fsSL "${DL_URL}" -o "${TMPD}/lazydocker.tar.gz"
            tar -xzf "${TMPD}/lazydocker.tar.gz" -C "${TMPD}" lazydocker
            install -m 755 "${TMPD}/lazydocker" "${BIN_DIR}/lazydocker"
            echo "[dk-tui] ✓ Instalado lazydocker -> ${BIN_DIR}/lazydocker"
        else
            echo "[dk-tui] AVISO: No se pudo resolver la URL de descarga de lazydocker; puedes instalarlo manualmente."
        fi
    fi
fi

# 4. Asegurar ~/.local/bin en PATH
add_path_if_missing() {
    local rc_file="$1"
    if [[ -f "${rc_file}" ]] && ! grep -q '\.local/bin' "${rc_file}"; then
        printf '\n# dk-tui\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "${rc_file}"
        echo "[dk-tui] ✓ Agregado ~/.local/bin al PATH en ${rc_file}"
    fi
}

add_path_if_missing "${HOME}/.bashrc"
add_path_if_missing "${HOME}/.zshrc"

echo ""
echo "[dk-tui] Instalación completa."
echo "  Ejecuta: dk          (panel interactivo)"
echo "  O bien:  dk --once   (vista rápida en consola)"
echo "  Config:  ${CFG_DIR}/config.json"
