# dk-tui — Visor de Terminal de Contenedores Docker

![Linux](https://img.shields.io/badge/OS-Linux-FCC624?logo=linux&logoColor=black)
![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose%20v2-2496ED?logo=docker&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-green)

## ¿De qué trata?

Cuando administras varios proyectos en Docker Compose (por ejemplo un stack de 8 contenedores de una app web, 4 de Immich, 3 de monitoreo y otros proyectos detenidos), ejecutar `docker ps -a` devuelve una lista plana y larga donde se pierde la visión general del ecosistema y cuesta recordar qué contenedor pertenece a qué proyecto o qué comandos usar para encender o apagar cada stack.

**`dk-tui`** (`dk`) resuelve ese problema con un **enfoque híbrido en terminal**:
1. **Panel compacto y colapsable por proyecto (`dk`):** agrupa todos los contenedores de un mismo proyecto Compose en **una sola fila**, mostrando estado, cantidad de contenedores activos, **suma en vivo de CPU y RAM**, puertos expuestos y ruta del stack. Pulsando `Enter` despliegas el detalle contenedor por contenedor.
2. **Cero comandos que memorizar:** barra de atajos siempre visible abajo para encender (`u`), detener con confirmación (`s`), reiniciar (`r`), ver logs en vivo (`l`) o filtrar solo activos (`f`).
3. **Integración directa con `lazydocker` (`z`):** cuando necesitas gráficas históricas, inspección de imágenes, volúmenes o limpieza (`prune`), presionas `z` para abrir `lazydocker` y al salir con `q` regresas automáticamente a `dk`.
4. **Sin dependencias externas de Python:** funciona únicamente con la librería estándar de Python 3 (`curses`) — sin entornos virtuales ni paquetes `pip`.

---

## Captura de pantalla

![Vista interactiva de dk-tui agrupada por proyecto y con métricas de recursos en vivo](assets/screenshot.png)

---

## Características principales

- **Árbol colapsable por proyecto Compose:** un stack de 5, 7 o 9 contenedores ocupa 1 sola línea; expándelo con `Enter` cuando necesites inspeccionar un contenedor específico.
- **Métricas de recursos en tiempo real:** barra superior con **CPU, RAM y Disco del servidor** + consumo **CPU% y RAM sumados por proyecto** (actualización en segundo plano sin bloquear el teclado).
- **Descubrimiento de proyectos apagados (`down`):** escanea tus carpetas configuradas (`scan_dirs`) para mostrar incluso los `docker-compose.yml` que aún no tienen contenedores creados y poder levantarlos con `u`.
- **Soporte para contenedores en `network_mode: host`:** detecta puertos declarados en el `docker-compose.yml` (ej. `:3001(host)`).
- **Control remoto por SSH:** ejecuta `dk <alias-ssh>` desde tu equipo local para abrir el panel de cualquier servidor Linux remoto.
- **Detección automática de túneles VPN y hooks personalizados:** muestra interfaces VPN activas en la cabecera y permite configurar scripts propios por proyecto en `~/.config/dk/config.json`.

---

## Sistemas compatibles

### Sistemas operativos

| Sistema operativo | Estado | Notas |
| :--- | :--- | :--- |
| **Ubuntu** (`22.04 LTS`, `24.04 LTS` y superiores) | Soportado | Probado en Ubuntu Server y Desktop (Python 3.10 / 3.12) |
| **Debian** (`12 Bookworm` y superiores) | Soportado | Compatible con librería estándar de Python 3 |
| **Fedora** (`39` – `45+`) | Soportado | Probado en Fedora Workstation / KDE (Python 3.12 – 3.15) |
| **Linux Mint / Pop!_OS / Elementary OS** | Soportado | Basados en Ubuntu LTS |
| **Rocky Linux / AlmaLinux / RHEL** (`9+`) | Soportado | Requiere Python 3.10+ |
| **Arch Linux / Manjaro / EndeavourOS** | Soportado | Totalmente compatible |
| **Raspberry Pi OS (64-bit / 32-bit)** | Soportado | Incluye descarga automática de `lazydocker` para ARM |
| **Windows (WSL2 con Ubuntu/Debian/Fedora)** | Soportado | Usando Docker Desktop o Docker Engine dentro de WSL2 |

> *Nota:* No soporta Windows nativo (CMD/PowerShell) ni macOS sin Linux `/proc`, ya que lee métricas del host desde `/proc/stat` y `/proc/meminfo`.

### Arquitecturas y requisitos

- **Arquitecturas soportadas:** `x86_64` (`amd64`), `aarch64` (`arm64`) y `armv7l` (el instalador descarga automáticamente el binario oficial de `lazydocker` correspondiente).
- **Requisitos mínimos:**
  - **Python** `>= 3.10` (solo librería estándar, sin `pip` ni `venv`)
  - **Docker CLI** y **Docker Compose v2** (`docker compose`)
  - **`curl` y `tar`** (solo para la instalación automática de `lazydocker`)
  - Terminal con soporte **UTF-8** y `ncurses` (cualquier terminal moderna de Linux o sesión SSH)

---

## Instalación rápida

### Opción 1: Instalador en 1 comando (`curl`)
```bash
curl -fsSL https://raw.githubusercontent.com/cokardox/dk-tui/main/install.sh | bash
```

### Opción 2: Clonando el repositorio
```bash
git clone https://github.com/cokardox/dk-tui.git
cd dk-tui
./install.sh
```

**Opciones del instalador:**
```bash
./install.sh --no-lazydocker   # Instala solo dk sin descargar lazydocker
./install.sh --uninstall       # Desinstala dk y lazydocker (conserva ~/.config/dk)
```

*(Si es la primera vez que agregas `~/.local/bin` al `PATH`, recarga tu shell con `source ~/.bashrc` o abre una nueva terminal).*

---

## Uso

```bash
dk                   # Abre el panel interactivo en el equipo actual
dk --once            # Muestra tabla compacta una sola vez y sale (también: dk -1 o dk ls)
dk -a                # Inicia mostrando solo proyectos activos
dk mi-servidor       # Abre dk remotamente vía SSH (usa ~/.ssh/config o remote_hosts)
dk mi-servidor -1    # Consulta rápida remota en modo tabla
dk --version         # Muestra la versión instalada
```

### Atajos de teclado

| Tecla | Acción |
| :--- | :--- |
| `↑` / `↓` (o `j` / `k`) | Mover selección |
| `Enter` / `Espacio` / `→` / `←` | Expandir o colapsar los contenedores de un proyecto |
| `u` | Encender proyecto (`docker compose up -d`) o contenedor |
| `s` | Detener proyecto o contenedor (pide confirmación `[s/N]`) |
| `r` | Reiniciar proyecto o contenedor (pide confirmación `[s/N]`) |
| `l` | Ver logs en vivo (`Ctrl+C` para volver a `dk`) |
| `f` | Alternar filtro: **Todos** / **Solo activos** |
| `v` | Ejecutar comando de estado VPN (si configuraste `vpn_status_cmd`) |
| `z` | Abrir **`lazydocker`** (`q` vuelve directo a `dk`) |
| `R` / `F5` | Refrescar manualmente |
| `?` / `q` | Mostrar ayuda / Salir |

---

## Configuración personal (`~/.config/dk/config.json`)

Toda configuración propia de tus máquinas vive localmente en `~/.config/dk/config.json` (con permisos `600`, nunca se sube a Git):

```json
{
  "scan_dirs": [
    "~/docker_projects",
    "/opt/stacks"
  ],
  "remote_hosts": {
    "srv-prod": "usuario@mi-servidor"
  },
  "custom_hooks": {
    "mi-stack-especial": "/usr/local/bin/mi-orquestador"
  },
  "vpn_status_cmd": [
    "/usr/local/bin/mi-orquestador",
    "status"
  ],
  "skip_dirs": []
}
```

- **`scan_dirs`**: directorios donde buscar proyectos `docker-compose.yml` apagados (también configurable vía variable de entorno `DK_PROJECTS_DIR`).
- **`remote_hosts`**: alias cortos para `dk <alias>` (si no aparece en este mapa, pasa el nombre directamente a `ssh` usando tu `~/.ssh/config`).
- **`custom_hooks`**: si un proyecto requiere lógica previa (por ejemplo levantar una VPN antes de arrancar el contenedor), `u`/`s`/`r` ejecutan `<hook> start|stop|restart`.
- **`vpn_status_cmd`**: comando opcional que se ejecuta al presionar `[v]`.

---

## Pruebas

```bash
python3 -m unittest discover -s tests -v
```

Incluye pruebas unitarias de parseo de métricas/puertos/Compose y validación automática de higiene para evitar fugas de IPs privadas, claves o credenciales en el repositorio.

## Licencia

Distribuido bajo licencia [MIT](LICENSE).
