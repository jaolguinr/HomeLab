# Inventario del HomeLab

> **⚠️ Advertencia:** Este archivo es una plantilla. No incluir contraseñas reales, tokens ni claves privadas. Usar gestores de secretos o archivos `.env` locales no versionados.

---

## 1. Hardware del equipo local (Dell OptiPlex 7050)

| Campo | Valor |
|-------|-------|
| Modelo | Dell OptiPlex 7050 |
| Formato | SFF |
| Número de serie | -------- |
| Service Tag | -------- |
| Procesador | Intel(R) Core(TM) i5-6500T CPU @ 2.50GHz (6ª gen, 4 núcleos / 4 hilos) |
| Frecuencia CPU | 2.40 GHz actual (Turbo hasta 4.2 GHz) |
| Memoria RAM | 32 GB DDR4 (2× 16 GiB, 2667 MT/s, configurado a 2133 MT/s) |
| Disco 1 (Sistema) | NVMe WDC PC SN530 256 GB (nvme0n1, 238.5 GB) |
| Disco 2 (Datos / Backup) | 2× HDD 1 TB: Seagate ST1000LM035-1RK172 (sda) + Toshiba MQ01ABD100 (sdb) |
| Red | 1× Ethernet Gigabit (enp1s0, DOWN) + 2× WiFi (wlan0, wlan1) + Tailscale (100.106.226.4/32) |
| Video | DisplayPort / HDMI integrado (consola local) |
| Puerto serie | 1× RS-232 (opcional) |
| BIOS versión | 1.27.0 (Dell Inc., 09/18/2023) |
| Virtualización VT-x | Sí — disponible (vmx en /proc/cpuinfo, módulo kvm_intel cargado) |
| VT-d | Por verificar en BIOS |
| Arranque UEFI | Sí |
| Secure Boot | Por verificar en BIOS |
| SATA Mode | AHCI |

---

## 2. Software instalado

| Componente | Versión | Notas |
|------------|---------|-------|
| Proxmox VE | 8.x | Hipervisor basado en Debian 12 |
| Sistema host | Debian 12 | Base de Proxmox |
| Docker | xx.xx | Dentro de VM `vm-docker` |
| Docker Compose | v2 | Plugin de Docker |
| Pi-hole | xx.xx | LXC ID 100 |
| Tailscale | xx.xx | LXC ID 101 |
| Uptime Kuma | xx.xx | LXC ID 102 |
| Cloudflared | xx.xx | LXC ID 103 (opcional) |
| Nextcloud | xx.xx | Docker en VM 1000 |
| Immich | xx.xx | Docker en VM 1000 |
| Home Assistant | xx.xx | Docker en VM 1000 |
| Portainer | xx.xx | Docker en VM 1000 (opcional, solo LAN) |

---

## 3. Direccionamiento de red (LAN)

| Dispositivo | Hostname | IP estática | Máscara | Puerta de enlace | DNS | Rol | Acceso |
|-------------|----------|-------------|---------|------------------|-----|-----|--------|
| Router / Gateway | router | 192.168.1.1 | /24 | — | 192.168.1.20 | DNS/DHCP | Web UI del router |
| Proxmox Host | proxmox | 192.168.1.10 | /24 | 192.168.1.1 | 192.168.1.20 | Hipervisor | https://192.168.1.10:8006 |
| Pi-hole / AdGuard | pihole | 192.168.1.20 | /24 | 192.168.1.1 | 127.0.0.1 | DNS + bloqueo anuncios | http://192.168.1.20/admin |
| Tailscale | tailscale | 192.168.1.21 | /24 | 192.168.1.1 | 192.168.1.20 | Red mesh VPN | IP Tailscale 100.x.y.z |
| Uptime Kuma | uptimekuma | 192.168.1.22 | /24 | 192.168.1.1 | 192.168.1.20 | Monitoreo | http://192.168.1.22:3001 |
| Cloudflared | cloudflared | 192.168.1.23 | /24 | 192.168.1.1 | 192.168.1.20 | Cloudflare Tunnel | — |
| VM Docker | vm-docker | 192.168.1.30 | /24 | 192.168.1.1 | 192.168.1.20 | Aloja contenedores Docker | — |
| Nextcloud | nextcloud | — | — | — | — | Nube personal | http://192.168.1.30:8080 |
| Immich | immich | — | — | — | — | Galería de fotos | http://192.168.1.30:2283 |
| Home Assistant | homeassistant | — | — | — | — | Automatización | http://192.168.1.30:8123 |
| Portainer | portainer | — | — | — | — | Gestión Docker | http://192.168.1.30:9000 |

### Acceso remoto
| Servicio | Dirección / URL | Notas |
|----------|-----------------|-------|
| Tailscale Mesh | 100.x.y.z (IP asignada por Tailscale) | Solo dispositivos autorizados en la mesh |
| Cloudflare Tunnel | https://subdominio.tudominio.com | Requiere dominio configurado en Cloudflare |

---

## 4. Distribución de recursos (Proxmox VE)

### Contenedores LXC

| ID | Nombre | Plantilla | RAM | vCPU | Disco | Inicio auto | IP | Rol |
|----|--------|-----------|-----|------|-------|-------------|----|-----|
| 100 | lxc-pihole | Debian 12 | 512 MB | 1 | 8 GB | Sí | 192.168.1.20 | DNS + bloqueo anuncios |
| 101 | lxc-tailscale | Debian 12 | 256 MB | 1 | 4 GB | Sí | 192.168.1.21 | Red mesh VPN |
| 102 | lxc-uptimekuma | Debian 12 | 512 MB | 1 | 8 GB | Sí | 192.168.1.22 | Monitoreo de disponibilidad |
| 103 | lxc-cloudflared | Alpine | 256 MB | 1 | 4 GB | Sí | 192.168.1.23 | Cloudflare Tunnel (opcional) |

### Máquinas Virtuales

| ID | Nombre | SO | RAM | vCPU | Disco | Inicio auto | IP | Uso |
|----|--------|----|-----|------|-------|-------------|----|-----|
| 1000 | vm-docker | Debian 12 | 6 GB | 2 | 64 GB | Sí | 192.168.1.30 | Aloja Docker: Nextcloud, Immich, HA, Portainer |

**Resumen de asignación (confirmado con hardware real):**
- Procesador: Intel Core i5-6500T (4 núcleos / 4 hilos físicos)
- RAM total instalada: 32 GB DDR4
- RAM total asignada a servicios: ~2.3 GB (LXC) + 6 GB (VM) = ~8.3 GB
- RAM reservada para host Proxmox: ~2-4 GB
- RAM libre para caché y picos: ~20-22 GB
- vCPUs totales asignadas: 4 (LXC) + 2 (VM) = 6 vCPUs lógicas sobre 4 hilos físicos (usar CPU units/limits en Proxmox para evitar sobrecarga)
- Discos disponibles: NVMe 256 GB (sistema) + 2× HDD 1 TB (datos/backups)

---

## 5. Almacenamiento y rutas

| Ruta | Uso | Disco |
|------|-----|-------|
| / | Proxmox y sistemas | SSD / NVMe (Disco 1) |
| /var/lib/vz | VMs, contenedores, templates, ISOs | SSD / NVMe (Disco 1) |
| /mnt/datos | Datos Nextcloud, Immich, backups | HDD o segundo SSD (Disco 2) |
| /opt/docker (dentro de VM 1000) | Compose y volúmenes Docker | Disco virtual de la VM |

---

## 6. Credenciales de acceso (plantilla — NO guardar valores reales aquí)

| Servicio | Usuario | Contraseña | 2FA | Notas |
|----------|---------|------------|-----|-------|
| Proxmox (root) | root | [en gestor de contraseñas] | Sí | Web UI :8006 |
| Pi-hole admin | admin | [en gestor de contraseñas] | — | http://192.168.1.20/admin |
| Nextcloud admin | admin | [en gestor de contraseñas] | Sí | Primera configuración |
| Immich | — | — | — | Configurar en primer arranque |
| Home Assistant | — | — | — | Configurar usuario inicial |
| Portainer | admin | [en gestor de contraseñas] | — | Solo LAN recomendado |
| Tailscale | cuenta@email.com | — | Sí | Auth key en consola Tailscale |
| Cloudflare | cuenta@email.com | — | Sí | Token de API para túneles |

---

## 7. Backups

| Elemento | Método | Frecuencia | Destino | Última prueba de restauración |
|----------|--------|------------|---------|-------------------------------|
| Proxmox VMs/LXC | `vzdump` | Semanal (domingos 02:00) | `/mnt/datos/backups` o NAS externo | ____________________ |
| Datos Docker / Nextcloud / Immich | `tar` o `restic` | Semanal | Disco externo / NAS | ____________________ |
| Configuraciones Git | `git push` | Cada cambio | GitHub (remoto) | ____________________ |

---

## 8. Historial de cambios (versiones implementadas)

| Versión | Fecha | Cambios principales | Estado |
|---------|-------|---------------------|--------|
| v0.1.0 | | Instalación base de Proxmox | Planificado |
| v1.0.0 | | Pi-hole, Tailscale, Nextcloud, Immich, monitoreo | En producción |
| v1.1.0 | | Home Assistant, Cloudflare Tunnel | Planificado |

---

## 9. Contactos y soporte

- Administrador: ____________________
- Proveedor de Internet: ____________________
- Modelo del router: ____________________
- Documentación completa: repositorio GitHub `homelab-optiplex-7050`

---

## 10. Diagrama de arquitectura

Consultar archivo `docs/diagrama-arquitectura.mmd` (Mermaid) y `docs/diagrama-arquitectura.png` (imagen generada) para la representación visual de la red, contenedores, VMs y acceso remoto.

---
