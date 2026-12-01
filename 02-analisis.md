# 02 - Análisis del HOMELAB

Este documento analiza profundamente el hardware disponible, el software candidato, los requisitos de red, la capacidad de recursos y la selección final de soluciones para garantizar un buen rendimiento en el Dell OptiPlex 7050 (i5, 32 GB RAM).

---

## 1. Análisis de hardware (Dell OptiPlex 7050)

### 1.1 Procesador (detectado en el equipo)
- Modelo: Intel(R) Core(TM) i5-6500T CPU @ 2.50GHz (6ª generación, 4 núcleos / 4 hilos físicos)
- Arquitectura: 64 bits, compatible con virtualización Intel VT-x
- Frecuencia base: 2.40 GHz actual (Turbo hasta 4.2 GHz)
- Socket: U3E1
- **Consideración crítica:** al ser solo 4 hilos, no se recomienda asignar más de 4 vCPUs totales en máquinas activas simultáneas bajo carga. Distribuir con cuidado entre VMs y contenedores. Usar CPU units y CPU limit en Proxmox para evitar que un contenedor acapare el procesador.

### 1.2 Memoria RAM (32 GB DDR4)
Distribución sugerida y conservadora:

| Componente | RAM asignada | Notas |
|------------|--------------|-------|
| Proxmox Host (reserva sistema) | 2-4 GB | Kernel, servicios del hipervisor, ZFS ARC si aplica |
| LXC Pi-hole | 512 MB | Muy ligero |
| LXC AdGuard Home (alternativa) | 512 MB | Similar a Pi-hole |
| LXC Tailscale | 256-512 MB | Ligero, WireGuard-based |
| LXC Cloudflare Tunnel | 256 MB | Ligero |
| LXC Uptime Kuma | 512 MB | Ligero, Node.js |
| VM Docker (Debian 12) | 4-6 GB | Aloja múltiples contenedores Docker |
| Reserva / caché Linux | 4-6 GB | No asignar todo al inicio; dejar margen para picos |
| **Total estimado en uso** | **~18-26 GB** | Deja margen de 6-14 GB para picos y sobrecarga |

### 1.3 Almacenamiento (detectado en el equipo)
- **Disco 1 (Sistema):** NVMe WDC PC SN530 256 GB (nvme0n1, 238.5 GB) — para Proxmox + VMs + ISOs
- **Disco 2 (Datos):** HDD Seagate ST1000LM035-1RK172 1 TB (sda) — para datos Nextcloud/Immich/backups
- **Disco 3 (Datos/Backup adicional):** HDD Toshiba MQ01ABD100 1 TB (sdb) — disponible para expansión o backup externo
- Recomendación: usar **ext4** en cada disco (los HDD no son idénticos, no ZFS Mirror). Habilitar TRIM en el NVMe.
- Particionamiento sugerido: `/boot/efi` (512 MB), `/` en NVMe (resto para Proxmox), `/mnt/datos` en HDD para almacenamiento masivo.

### 1.4 Red
- 1× puerto Gigabit Ethernet (enp1s0, 1 Gbps full duplex) — actualmente DOWN, se requiere cable de red conectado para uso en servidor.
- 2× interfaces WiFi (wlan0, wlan1) disponibles como alternativa o respaldo.
- 1× interfaz Tailscale (tailscale0, 100.106.226.4/32) ya configurada y activa.
- Suficiente para tráfico doméstico y servicios del HomeLab.
- No hay red dedicada de almacenamiento ni redundancia de enlaces (no bonding).

### 1.5 BIOS / Firmware (estado real detectado)
- Versión BIOS: **1.27.0** (Dell Inc., 09/18/2023)
- Intel Virtualization Technology (VT-x): **Sí, disponible** (vmx en /proc/cpuinfo, módulo kvm_intel cargado)
- VT-d: Por verificar en BIOS (opcional, para passthrough de dispositivos)
- Arranque: **UEFI confirmado** (/sys/firmware/efi presente)
- Secure Boot: Por verificar en BIOS (recomendado deshabilitar para Proxmox)

---

## 2. Análisis de software

### 2.1 Hipervisor — Comparativa

| Opción | Pros | Contras | Veredicto |
|--------|------|---------|-----------|
| **Proxmox VE 8.x** | Basado en Debian, LXC nativo, ZFS, backup integrado (vzdump), web UI excelente, comunidad grande | Curva de aprendizaje inicial | ✅ **Seleccionado** |
| VMware ESXi | Estándar empresarial, muy estable | Licencia gratuita limitada (8 vCPUs, 32 vRAM), menor soporte LXC, pago para funciones avanzadas | ❌ |
| XCP-ng / Xen | Libre, potente, Xen Orchestra | Comunidad más pequeña, UI menos amigable que Proxmox | ❌ |
| KVM puro (sin capa de gestión) | Muy ligero, nativo Linux | Falta interfaz gráfica centralizada, gestión manual de VMs | ❌ |

**Decisión:** Proxmox VE 8.x (basado en Debian 12).

### 2.2 Contenedores y aplicaciones — Justificación por formato

| Servicio | Formato recomendado | Justificación técnica |
|----------|---------------------|----------------------|
| Pi-hole / AdGuard Home | **LXC** | Muy ligero (512 MB RAM), se ejecuta como DNS de red, bajo consumo CPU, inicio rápido |
| Tailscale | **LXC** o directamente en host | Red mesh ligera (WireGuard), fácil de mantener, bajo overhead |
| Cloudflare Tunnel (cloudflared) | **Docker** o **LXC** | Acceso remoto sin abrir puertos, ligero |
| Nextcloud | **VM + Docker** | Requiere PHP, base de datos (MariaDB), mucho almacenamiento; mejor aislado en VM |
| Immich | **VM + Docker** | Enfocado en fotos, consumo moderado-alto (PostgreSQL, Redis, machine learning opcional) |
| Home Assistant | **VM + Docker** (Supervised) | Automatización del hogar, necesita estabilidad y acceso a dispositivos USB/zigbee si aplica |
| Uptime Kuma | **LXC** o **Docker** | Monitoreo ligero de disponibilidad, Node.js |
| Portainer | **Docker** | Gestión visual de contenedores (opcional, solo red local recomendado) |

### 2.3 Sistemas operativos invitados
- **LXC:** Debian 12 (estándar), Alpine (muy ligero para cloudflared/Tailscale).
- **VM:** Debian 12 (para Docker host), Ubuntu Server 22.04 LTS (alternativa).

---

## 3. Análisis de red

### 3.1 Topología lógica

```
INTERNET
   │
   ▼
Router ISP / MikroTik / OpenWrt (192.168.1.1)
   │  DHCP + DNS delegado a Pi-hole (192.168.1.20)
   ▼
Switch (opcional)
   │
   ▼
Dell OptiPlex 7050 - Proxmox VE (192.168.1.10)
   │  Bridge vmbr0 (interfaz física enp1s0)
   ├── LXC Pi-hole (192.168.1.20)        - DNS + bloqueo anuncios
   ├── LXC Tailscale (192.168.1.21)      - Red mesh VPN
   ├── LXC Uptime Kuma (192.168.1.22)    - Monitoreo
   ├── LXC Cloudflared (192.168.1.23)    - Cloudflare Tunnel (opcional)
   └── VM Docker (192.168.1.30, 6 GB RAM)
       ├── Nextcloud (:8080)
       ├── Immich (:2283)
       ├── Home Assistant (:8123)
       ├── Portainer (:9000, solo LAN)
       └── Cloudflared (opcional, si no va en LXC)
   │
   └── Acceso remoto
       ├── Tailscale (100.x.y.z, red mesh privada WireGuard)
       └── Cloudflare Tunnel (dominio.tld, HTTPS, sin puertos WAN abiertos)
```

### 3.2 Direccionamiento IP (LAN)

| Dispositivo | IP estática | Máscara | Puerta de enlace | DNS |
|-------------|-------------|---------|------------------|-----|
| Router / Gateway | 192.168.1.1 | /24 | — | 192.168.1.20 |
| Proxmox Host | 192.168.1.10 | /24 | 192.168.1.1 | 192.168.1.20 |
| Pi-hole / AdGuard | 192.168.1.20 | /24 | 192.168.1.1 | 127.0.0.1 |
| Tailscale | 192.168.1.21 | /24 | 192.168.1.1 | 192.168.1.20 |
| Uptime Kuma | 192.168.1.22 | /24 | 192.168.1.1 | 192.168.1.20 |
| Cloudflared (LXC) | 192.168.1.23 | /24 | 192.168.1.1 | 192.168.1.20 |
| VM Docker | 192.168.1.30 | /24 | 192.168.1.1 | 192.168.1.20 |
| Clientes LAN (DHCP) | 192.168.1.100-200 | /24 | 192.168.1.1 | 192.168.1.20 |

> **Recomendación:** Configurar el router para que use a Pi-hole (192.168.1.20) como DNS principal, o bien configurar DHCP para repartir esa IP como DNS a todos los clientes de la red.

### 3.3 Acceso remoto seguro

| Servicio | Medio | Puerto | Notas |
|----------|-------|--------|-------|
| Proxmox Web UI | Tailscale (solo LAN/VPN) | 8006 | Nunca exponer a Internet directo |
| SSH Proxmox | Tailscale | 22 | Clave SSH + 2FA |
| Nextcloud | Cloudflare Tunnel | 443 (túnel) | Dominio propio, sin abrir puertos |
| Immich | Cloudflare Tunnel | 443 (túnel) | Idem |
| Home Assistant | Cloudflare Tunnel o Tailscale | 8123 | Idem |
| Portainer | Tailscale solo | 9000 | No exponer a Internet |

---

## 4. Análisis de capacidad y rendimiento

### 4.1 Presupuesto de RAM (32 GB totales)

Ya detallado en la sección 1.2. La clave es **no asignar todo al inicio**. Proxmox y Linux usan memoria no asignada como caché del sistema de archivos, lo que mejora el rendimiento. Se sugiere comenzar con asignaciones conservadoras y crecer según necesidad real.

### 4.2 Presupuesto de CPU (4 hilos físicos)

| Servicio | vCPUs sugeridas | CPU units (proporción) |
|----------|-----------------|------------------------|
| Proxmox Host | 0 (sobrecarga mínima) | — |
| LXC Pi-hole | 1 | 100 |
| LXC Tailscale | 1 | 100 |
| LXC Uptime Kuma | 1 | 100 |
| LXC Cloudflared | 1 | 50 |
| VM Docker | 2 | 200-300 |
| VM Nextcloud/Immich (si separada) | 2 | 200 |

> **Regla de oro:** no asignar más vCPUs de las que tiene el host físico si todas van a estar bajo carga simultánea. Usar **CPU units** y **CPU limit** en Proxmox para evitar que un contenedor acapare el procesador.

### 4.3 Almacenamiento

| Disco | Uso | Tamaño sugerido | Sistema de archivos |
|-------|-----|-----------------|---------------------|
| Disco 1 (SSD/NVMe) | Proxmox, ISOs, VMs, LXC, backups locales | 256 GB - 1 TB | ext4 o ZFS |
| Disco 2 (HDD/SSD opcional) | Datos Nextcloud, Immich, backups externos | 1 TB - 4 TB | ext4 |

---

## 5. Comparativa de servicios seleccionados

| Servicio | Opción A | Opción B | Selección | Razón |
|----------|----------|----------|-----------|-------|
| Bloqueo anuncios | Pi-hole | AdGuard Home | **Pi-hole** | Comunidad más grande, fácil integración con Proxmox, listas de bloqueo extensas |
| Nube de archivos | Nextcloud | OwnCloud | **Nextcloud** | Más maduro, clientes multiplataforma, ecosistema de apps |
| Galería de fotos | Immich | Piwigo / Nextcloud Fotos | **Immich** | Enfocado en fotos, buen rendimiento, app móvil nativa |
| Acceso remoto | Tailscale | Cloudflare Tunnel | **Ambos** | Tailscale para gestión/red mesh; Cloudflare Tunnel para servicios web expuestos |
| Automatización | Home Assistant | OpenHAB | **Home Assistant** | Mayor ecosistema de integraciones, comunidad activa |
| Monitoreo | Uptime Kuma | Prometheus + Grafana | **Uptime Kuma** (básico) | Muy ligero para OptiPlex i5; Prometheus+Grafana si se necesita métricas profundas |

---

## 6. Conclusión del análisis

El Dell OptiPlex 7050 con i5 y 32 GB RAM es **suficiente y equilibrado** para un HomeLab doméstico con los servicios listados, siempre que:

1. Se use **Proxmox VE** como hipervisor.
2. Se prefieran **LXC** para servicios ligeros (DNS, Tailscale, monitoreo, cloudflared).
3. Se use una **VM dedicada con Docker** para aplicaciones más pesadas (Nextcloud, Immich, Home Assistant).
4. Se evite la sobreasignación de RAM y vCPUs.
5. Se implemente un plan de backup desde el día 1.

---

> **Siguiente paso:** Diseño detallado en `03-diseno.md` (arquitectura lógica, almacenamiento, red, distribución de recursos y diagrama de despliegue).