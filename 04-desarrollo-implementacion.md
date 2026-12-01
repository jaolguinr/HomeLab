# 04 - Desarrollo e Implementación del HOMELAB

Esta es la guía técnica detallada y paso a paso para instalar Proxmox VE, crear los contenedores LXC y la VM con Docker, y desplegar todos los servicios planificados en el Dell OptiPlex 7050 (i5, 32 GB RAM).

---

## 0. Checklist pre-instalación

- [ ] ISO de **Proxmox VE 8.x** descargada desde https://www.proxmox.com/en/downloads
- [ ] USB booteable creado (Rufus, BalenaEtcher o `dd if=proxmox.iso of=/dev/sdX bs=4M status=progress`)
- [ ] OptiPlex 7050 conectado por cable Ethernet al router
- [ ] Teclado y monitor conectados para consola local
- [ ] IP estática reservada para el host Proxmox (ej. 192.168.1.10)

### Configuración BIOS (F2 al arrancar)

| Opción | Valor |
|--------|-------|
| Intel Virtualization Technology (VT-x) | **Enabled** |
| VT-d | **Enabled** (opcional, para passthrough) |
| Arranque | **UEFI** |
| Secure Boot | **Disabled** (recomendado) |
| SATA Mode | AHCI |

---

## 1. Instalación de Proxmox VE

1. Arrancar desde el USB y seleccionar **Install Proxmox VE**.
2. Seleccionar el disco destino (SSD/NVMe del OptiPlex).
3. Configurar:
   - **Country/Timezone:** America/Bogota (o la correspondiente).
   - **Keyboard layout:** según teclado.
   - **Admin password:** contraseña segura para el usuario `root`.
   - **Management interface:** seleccionar la interfaz Ethernet (ej. `enp1s0`).
   - **IP address / Gateway / DNS:** 192.168.1.10 / 192.168.1.1 / 1.1.1.1 (temporal, se cambiará a Pi-hole después).
   - **Hostname:** `proxmox.local` o `homelab`.
4. Finalizar instalación y reiniciar.
5. Acceder a la web UI: `https://192.168.1.10:8006` (aceptar certificado autofirmado).

---

## 2. Post-instalación del host Proxmox

### 2.1 Actualización del sistema

```bash
# Ejecutar en la consola del host Proxmox o por SSH
apt update && apt upgrade -y
```

### 2.2 Herramientas básicas

```bash
apt install -y curl wget vim git sudo bash-completion htop iotop
```

### 2.3 Zona horaria y NTP

```bash
timedatectl set-timezone America/Bogota
timedatectl set-ntp true
```

### 2.4 Usuario administrativo (no usar root directamente)

```bash
adduser admin
usermod -aG sudo admin
```

### 2.5 SSH solo con clave pública

```bash
# Generar clave en tu máquina cliente (no en el servidor)
ssh-keygen -t ed25519 -f ~/.ssh/homelab_key

# Copiar clave pública al host Proxmox
ssh-copy-id -i ~/.ssh/homelab_key.pub root@192.168.1.10

# Deshabilitar autenticación por contraseña en SSH
sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
systemctl restart ssh
```

### 2.6 2FA en Proxmox Web UI

Desde la web UI: **Datacenter → Permissions → Users → root@pam → TOTP** → configurar aplicación autenticadora (Google Authenticator, Authy, etc.).

---

## 3. Creación de contenedores LXC

### 3.1 Descargar plantillas

Desde la web UI: **local → Templates (CT) → Plantillas** → descargar:
- `debian-12-standard_12.x-1_amd64.tar.zst`
- (Opcional) `alpine-3.x-default_3.x-amd64.tar.gz`

O por CLI:
```bash
pveam download local debian-12-standard_12.x-1_amd64.tar.zst
```

### 3.2 LXC: Pi-hole (ID 100)

```bash
pct create 100 local:vztmpl/debian-12-standard_12.x-1_amd64.tar.zst \
  --hostname pihole \
  --memory 512 --swap 512 --cores 1 \
  --rootfs local-lvm:8 \
  --net0 name=eth0,bridge=vmbr0,ip=192.168.1.20/24,gw=192.168.1.1 \
  --onboot 1 --start 1
```

Entrar y instalar Pi-hole:
```bash
pct enter 100
apt update && apt install -y curl
curl -sSL https://install.pi-hole.net | bash
```
Durante la instalación:
- Interface: `eth0`
- DNS upstream: Cloudflare (1.1.1.1) o Quad9 (9.9.9.9)
- Protocolo: IPv4
- Dirección IP estática: 192.168.1.20

Salir (`exit`) y configurar el router para usar `192.168.1.20` como DNS principal.

### 3.3 LXC: Tailscale (ID 101)

```bash
pct create 101 local:vztmpl/debian-12-standard_12.x-1_amd64.tar.zst \
  --hostname tailscale \
  --memory 256 --swap 256 --cores 1 \
  --rootfs local-lvm:4 \
  --net0 name=eth0,bridge=vmbr0,ip=192.168.1.21/24,gw=192.168.1.1 \
  --onboot 1 --start 1
```

Instalar Tailscale dentro del contenedor:
```bash
pct enter 101
curl -fsSL https://tailscale.com/install.sh | sh
tailscale up
```
Seguir el enlace de autenticación que imprime en pantalla para vincular a tu cuenta de Tailscale.

Obtener IP de Tailscale:
```bash
tailscale ip -4
```

### 3.4 LXC: Uptime Kuma (ID 102)

```bash
pct create 102 local:vztmpl/debian-12-standard_12.x-1_amd64.tar.zst \
  --hostname uptimekuma \
  --memory 512 --swap 512 --cores 1 \
  --rootfs local-lvm:8 \
  --net0 name=eth0,bridge=vmbr0,ip=192.168.1.22/24,gw=192.168.1.1 \
  --onboot 1 --start 1
```

Dentro del contenedor instalar Uptime Kuma:
```bash
pct enter 102
apt update && apt install -y git nodejs npm sqlite3
git clone https://github.com/louislam/uptime-kuma.git
cd uptime-kuma
npm run setup
npm start
```

O desplegar con Docker dentro del LXC (requiere contenedor privilegiado o nesting habilitado).

### 3.5 LXC: Cloudflare Tunnel (ID 103) — Opcional

```bash
pct create 103 local:vztmpl/debian-12-standard_12.x-1_amd64.tar.zst \
  --hostname cloudflared \
  --memory 256 --swap 256 --cores 1 \
  --rootfs local-lvm:4 \
  --net0 name=eth0,bridge=vmbr0,ip=192.168.1.23/24,gw=192.168.1.1 \
  --onboot 1 --start 1
```

Dentro del contenedor instalar `cloudflared` y configurar el túnel hacia los servicios de la VM Docker.

---

## 4. Creación de la VM con Docker (ID 1000)

Esta VM alojará Nextcloud, Immich, Home Assistant, Portainer y (opcionalmente) Cloudflare Tunnel.

### 4.1 Crear VM en Proxmox

Desde shell del host Proxmox:
```bash
qm create 1000 --name vm-docker --memory 6144 --cores 2 --net0 virtio,bridge=vmbr0 \
  --ide2 local-lvm:cloudinit --ciuser dockeruser --cipassword 'CambiarEsto123!' \
  --ipconfig0 ip=192.168.1.30/24,gw=192.168.1.1 \
  --ostype l26 --scsihw virtio-scsi-pci --boot order=scsi0 \
  --scsi0 local-lvm:64 --onboot 1
```

Luego importar imagen de Debian 12 cloud-init o instalar desde ISO mediante la web UI.

### 4.2 Instalar Docker en la VM

Acceder a la VM (por consola Proxmox o SSH):
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y ca-certificates curl gnupg lsb-release

sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo usermod -aG docker $USER
```

Cerrar sesión y volver a entrar para aplicar el grupo `docker`.

### 4.3 Crear directorios de datos

```bash
sudo mkdir -p /opt/docker/{nextcloud,immich,homeassistant,portainer,cloudflared}
sudo chown -R $USER:$USER /opt/docker
```

---

## 5. Despliegue de servicios con Docker

### 5.1 Archivo docker-compose.yml principal

Véase `configs/docker/docker-compose.yml` para el archivo completo. Resumen de servicios:

| Servicio | Puerto | Descripción |
|----------|--------|-------------|
| nextcloud | 8080 | Nube personal / archivos |
| db-nextcloud | 3306 (interna) | MariaDB para Nextcloud |
| immich-server | 2283 | Galería de fotos |
| immich-microservices | 2283 (interna) | Microservicios Immich |
| database | 5432 (interna) | PostgreSQL con pgvector |
| redis | 6379 (interna) | Caché Immich |
| homeassistant | 8123 | Automatización del hogar |
| portainer | 9000 | Gestión de contenedores (solo LAN) |

Desplegar:
```bash
cd /opt/docker
docker compose up -d
```

### 5.2 Variables de entorno

Copiar `.env.example` a `.env` y rellenar con valores reales:
```bash
cp configs/docker/.env.example .env
# Editar .env con valores reales (nunca se sube a GitHub)
```

---

## 6. Configuración de acceso remoto seguro

### 6.1 Tailscale

Ya instalado en el LXC `tailscale` (ID 101). Ejecutar `tailscale up` y autenticarse. Obtendrá una IP tipo `100.x.y.z` para acceder al HomeLab desde cualquier dispositivo con Tailscale instalado.

Para acceder a Proxmox por Tailscale:
- Abrir `https://<ip-tailscale-proxmox>:8006` desde un dispositivo de la mesh.

Instalar Tailscale en dispositivos cliente (Windows, macOS, Linux, iOS, Android) y unirse a la misma red mesh.

### 6.2 Cloudflare Tunnel

**Opción A (en LXC `cloudflared` ID 103):**
1. Instalar `cloudflared`: `curl -L --output cloudflared.deb https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb && dpkg -i cloudflared.deb`
2. Autenticarse: `cloudflared tunnel login`
3. Crear túnel: `cloudflared tunnel create homelab`
4. Configurar rutas hacia `http://192.168.1.30:8080` (Nextcloud), `http://192.168.1.30:8123` (Home Assistant), etc.
5. Asignar dominio/subdominio en Cloudflare Dashboard.

**Opción B (Docker dentro de vm-docker):** agregar servicio `cloudflared` al `docker-compose.yml`.

---

## 7. Configuración de monitoreo

Acceder a Uptime Kuma en `http://192.168.1.22:3001` y agregar monitores:

| Monitor | URL | Tipo |
|---------|-----|------|
| Pi-hole | http://192.168.1.20/admin | HTTP |
| Nextcloud | http://192.168.1.30:8080 | HTTP |
| Home Assistant | http://192.168.1.30:8123 | HTTP |
| Cloudflare Tunnel | https://tuneldominio.com | HTTP |
| Tailscale | https://login.tailscale.com | HTTP |

Configurar notificaciones (email, Telegram, Discord, etc.).

---

## 8. Backup y respaldo

### 8.1 Backup de Proxmox (VMs y LXC)

Desde web UI: **Datacenter → Backup** → agregar schedule:
- Ejecutar todos los domingos a las 02:00.
- Modo: Snapshot (stop) o Snapshot (live).
- Almacenamiento: `local` o `/mnt/datos`.

Desde CLI:
```bash
vzdump 100,101,102,1000 --compress zstd --mode snapshot --storage local
```

### 8.2 Backup de datos Docker

Véase `scripts/backup-homelab.sh`.

### 8.3 Script de backup automatizado

Guardar en `/usr/local/bin/backup-homelab.sh` (copia de `scripts/backup-homelab.sh`):
```bash
chmod +x /usr/local/bin/backup-homelab.sh
crontab -e
# Ejecutar cada domingo a las 3:00
0 3 * * 0 /usr/local/bin/backup-homelab.sh >> /var/log/backup-homelab.log 2>&1
```

---

## 9. Hardening y buenas prácticas

| Acción | Comando / configuración |
|--------|-------------------------|
| Cambiar contraseña root de Proxmox | `passwd` |
| Agregar usuario con sudo | `adduser admin && usermod -aG sudo admin` |
| SSH solo con clave pública | `PasswordAuthentication no` en `/etc/ssh/sshd_config` |
| 2FA en Proxmox web UI | Opciones → Usuarios → TOTP |
| Firewall de Proxmox activado | Datacenter → Firewall → Enable |
| No commitear contraseñas | Usar `.env` y `.env.example` en GitHub |

---

## 10. Validación y pruebas (Smoke Tests)

- [ ] Acceder a Proxmox web UI desde LAN y desde Tailscale.
- [ ] Resolver nombres de red mediante Pi-hole (configurar PC con DNS 192.168.1.20).
- [ ] Navegar a Nextcloud (http://192.168.1.30:8080) y crear usuario.
- [ ] Acceder a Immich y subir una foto de prueba.
- [ ] Acceder a Home Assistant y agregar una integración.
- [ ] Acceder a Uptime Kuma y verificar que los monitores están activos.
- [ ] Acceder desde fuera de casa vía Tailscale y Cloudflare Tunnel.
- [ ] Probar restauración de un backup de Proxmox en una VM de prueba.
- [ ] Ejecutar `tests/smoke-test.sh` y verificar que todos pasan.

---

> **Siguiente paso:** Documentar todo en un repositorio Git/GitHub siguiendo `05-documentacion-git-github.md`.