# 03 - Diseño del HOMELAB

Este documento detalla la arquitectura lógica, de red, almacenamiento, distribución de recursos, seguridad y plan de recuperación ante desastres del HomeLab sobre el Dell OptiPlex 7050.

---

## 1. Arquitectura de alto nivel

```
┌──────────────────────────────────────────────────────────────────────┐
│                         INTERNET                                     │
└──────────────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────────────┐
│              Router / Firewall (192.168.1.1)                        │
│             DHCP + DNS delegado a Pi-hole                           │
│             Ningún puerto WAN abierto a servicios                   │
└──────────────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────────────┐
│              Dell OptiPlex 7050 - Proxmox VE 8.x                     │
│              IP: 192.168.1.10 | Bridge: vmbr0 | UEFI                 │
└──────────────────────────────────────────────────────────────────────┘
              │                    │                    │
              ▼                    ▼                    ▼
   ┌───────────────┐      ┌───────────────┐      ┌───────────────┐
   │  LXC: Pi-hole │      │ LXC: Tailscale│      │  VM: Docker   │
   │   192.168.1.20│      │   192.168.1.21│      │  192.168.1.30 │
   │   DNS + Ads   │      │   Red Mesh    │      │  Docker CE    │
   │   vCPU:1 RAM:512│     │  vCPU:1 RAM:256│     │  vCPU:2 RAM:6GB│
   └───────────────┘      └───────────────┘      └───────┬───────┘
                                                          │
              ┌───────────────┐      ┌───────────────┐  │
              │ LXC: Uptime   │      │ LXC: Cloudflared│ │
              │   Kuma .1.22  │      │    .1.23      │ │
              │ vCPU:1 RAM:512│      │ vCPU:1 RAM:256│ │
              └───────┬───────┘      └───────┬───────┘ │
                      │                      │         │
              ┌───────┴───────┐   ┌──────────┴─────────┴──────┐
              │  Contenedores Docker dentro de VM (.1.30)       │
              │  • Nextcloud (nube/archivos) :8080              │
              │  • Immich (galería fotos) :2283                 │
              │  • Home Assistant (automatización) :8123        │
              │  • Portainer (gestión contenedores) :9000       │
              │  • Cloudflared (opcional, si no va en LXC)      │
              └─────────────────────────────────────────────────┘
                            │
                    ┌───────┴───────┐
                    ▼               ▼
              Tailscale         Cloudflare Tunnel
              (mesh privada)      (dominio.web, HTTPS, sin puertos WAN)
```

---

## 2. Diseño de red

### 2.1 Bridge de Proxmox
- **vmbr0**: bridge conectado a la interfaz física `enp1s0` (o el nombre que tenga en el OptiPlex).
- Todas las VMs y LXC se conectan a `vmbr0`.
- El host Proxmox usa una IP estática en `vmbr0`.

### 2.2 Esquema de direccionamiento IP (LAN)
Ver tabla detallada en `02-analisis.md` sección 3.2.

### 2.3 VLANs (opcional, futuro)
Si el switch y el router lo soportan, se podrían crear VLANs:
- VLAN 10: Gestión (Proxmox, Pi-hole)
- VLAN 20: Servicios (VM Docker, Uptime Kuma)
- VLAN 30: Invitados (IoT, aislada)

---

## 3. Diseño de almacenamiento

### 3.1 Discos y particiones (recomendado)
Disco único SSD (`/dev/sda`):

| Partición | Punto de montaje | Tamaño | Sistema de archivos | Uso |
|-----------|------------------|--------|---------------------|-----|
| /dev/sda1 | /boot/efi | 512 MB | FAT32 | EFI / Arranque UEFI |
| /dev/sda2 | / | resto | ext4 o ZFS | Proxmox, ISOs, contenedores, VMs |
| /mnt/datos | /mnt/datos | dentro de / o disco aparte | ext4 | Almacenamiento masivo Nextcloud/Immich/backups |

Si hay 2 discos idénticos: usar **ZFS Mirror (RAID 1)** para redundancia.

### 3.2 Almacenamiento de Proxmox
- **local**: almacenamiento por defecto (VMs, contenedores, backups).
- **local-lvm**: para discos de VM (thin provisioning).
- **dir: /mnt/datos**: almacenamiento adicional para archivos grandes y copias de seguridad.

### 3.3 Volúmenes Docker (dentro de VM 1000)
```
/opt/docker/
├── nextcloud/html
├── nextcloud/db
├── immich/upload
├── immich/db
├── homeassistant/config
├── portainer/data
└── cloudflared (opcional)
```

---

## 4. Diseño de máquinas virtuales y contenedores

### 4.1 Contenedores LXC (en Proxmox)

| ID | Nombre | Plantilla | RAM | vCPU | Disco | Inicio auto | IP | Rol |
|----|--------|-----------|-----|------|-------|-------------|----|-----|
| 100 | lxc-pihole | Debian 12 | 512 MB | 1 | 8 GB | Sí | 192.168.1.20 | DNS + bloqueo anuncios |
| 101 | lxc-tailscale | Debian 12 | 256 MB | 1 | 4 GB | Sí | 192.168.1.21 | Red mesh VPN |
| 102 | lxc-uptimekuma | Debian 12 | 512 MB | 1 | 8 GB | Sí | 192.168.1.22 | Monitoreo de disponibilidad |
| 103 | lxc-cloudflared | Alpine | 256 MB | 1 | 4 GB | Sí | 192.168.1.23 | Cloudflare Tunnel (opcional) |

### 4.2 Máquinas virtuales

| ID | Nombre | SO | RAM | vCPU | Disco | Inicio auto | IP | Uso |
|----|--------|----|-----|------|-------|-------------|----|-----|
| 1000 | vm-docker | Debian 12 | 6 GB | 2 | 64 GB | Sí | 192.168.1.30 | Aloja Docker con Nextcloud, Immich, HA, Portainer |

> Si se necesita separar Nextcloud de Immich por rendimiento, crear `vm-nextcloud` (ID 1001) y `vm-immich` (ID 1002) con 4 GB RAM cada una.

---

## 5. Diseño de servicios Docker (dentro de vm-docker)

Red Docker interna: `homelab-net` (bridge privada entre contenedores).

Servicios:
- **nextcloud**: Nube personal / archivos (puerto 8080)
- **db-nextcloud**: MariaDB para Nextcloud
- **immich-server**: Servidor Immich
- **immich-microservices**: Microservicios Immich
- **database**: PostgreSQL con pgvector para Immich
- **redis**: Caché para Immich
- **homeassistant**: Automatización del hogar (puerto 8123)
- **portainer**: Gestión de contenedores (puerto 9000, solo LAN)

Proxy inverso opcional: Nginx Proxy Manager o Traefik si se exponen múltiples servicios por subdominio.

---

## 6. Diseño de seguridad

### 6.1 Capas de seguridad (defensa en profundidad)
1. **Físico:** equipo en lugar seguro, BIOS con contraseña, arranque UEFI.
2. **Host Proxmox:** SSH solo por clave, 2FA en web UI, usuario sin privilegios para tareas diarias, firewall activado.
3. **Red:** firewall de Proxmox (`pve-firewall`), solo puertos necesarios en vmbr0, ningún puerto WAN abierto.
4. **Servicios:** contraseñas fuertes, 2FA en Nextcloud/Immich/Home Assistant, contraseñas únicas por servicio.
5. **Acceso remoto:** nunca exponer puertos directamente; usar Tailscale y Cloudflare Tunnel.

### 6.2 Reglas de firewall sugeridas (Proxmox)
- Permitir: TCP 8006 (Proxmox web), TCP 22 (SSH), TCP/UDP 53 (Pi-hole DNS), TCP 80/443 (túneles).
- Denegar: todo el resto por defecto.

### 6.3 Secretos
- Usar `.env` para variables sensibles (nunca commitear).
- Usar gestor de contraseñas (Bitwarden, KeePassXC) para credenciales de administración.
- Rotar contraseñas cada 6-12 meses.

---

## 7. Diseño de respaldo y recuperación (Backup & DRP)

| Elemento | Método | Frecuencia | Destino | RPO | RTO |
|----------|--------|------------|---------|-----|-----|
| Proxmox VMs/LXC | `vzdump` (snapshot) | Semanal (domingos 02:00) | `/mnt/datos/backups` o NAS externo | 7 días | < 4h |
| Docker volumes | Script `tar` o `restic` | Semanal | Dentro del backup de la VM | 7 días | < 2h |
| Nextcloud/Immich datos | Copia de `/mnt/datos` | Diario incremental | Disco externo o nube cifrada | 24h | < 4h |
| Configuraciones Git | `git push` | Cada cambio | GitHub (remoto) | Tiempo real | Inmediato |

### Plan de recuperación ante desastres (DRP)
1. Reinstalar Proxmox VE desde ISO.
2. Restaurar configuración de red y almacenamiento.
3. Restaurar backups de VMs/LXC con `vzdump restore`.
4. Levantar servicios y verificar IPs.
5. Actualizar DNS del router si cambió la IP de Pi-hole.
6. Verificar smoke tests (`tests/smoke-test.sh`).

---

## 8. Matriz de decisiones de diseño

| Decisión | Opción seleccionada | Justificación |
|----------|---------------------|---------------|
| Hipervisor | Proxmox VE 8 | LXC nativo, backup integrado, web UI |
| Formato servicios ligeros | LXC | Bajo consumo, inicio rápido |
| Formato apps pesadas | VM + Docker | Aislamiento, facilidad de migración |
| DNS / bloqueo anuncios | Pi-hole | Estándar de industria, comunidad grande |
| Nube de archivos | Nextcloud | Maduro, clientes multiplataforma |
| Galería de fotos | Immich | Enfocado en fotos, buen rendimiento |
| Acceso remoto | Tailscale + Cloudflare Tunnel | Seguridad sin abrir puertos |
| Monitoreo | Uptime Kuma | Muy ligero para OptiPlex i5 |

---

> **Siguiente paso:** Implementación paso a paso en `04-desarrollo-implementacion.md` (instalación de Proxmox, creación de LXC/VM, despliegue de Docker y servicios).