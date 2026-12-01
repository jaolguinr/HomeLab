# 🏠 HOMELAB
## Dell OptiPlex 7050 (i5, 32 GB RAM)

Repositorio completo de documentación, planos, implementación, operaciones y control de versiones para un laboratorio casero (HomeLab) basado en un equipo local **Dell OptiPlex 7050** con **Intel Core i5** y **32 GB RAM DDR4**.

El objetivo es albergar máquinas virtuales (VM) y contenedores (LXC/Docker) con servicios de red, nube personal, galería de fotos, acceso remoto seguro, automatización y monitoreo, manteniendo buen rendimiento y estabilidad.

---

## 📋 Estructura del repositorio

| Ruta | Descripción |
|------|-------------|
| `01-planificacion.md` | Alcance, objetivos, requisitos, supuestos, restricciones, riesgos, cronograma y presupuesto. |
| `02-analisis.md` | Análisis profundo de hardware, software, red, capacidad de recursos y selección de soluciones. |
| `03-diseno.md` | Arquitectura lógica, diagrama de red, almacenamiento, distribución de recursos, seguridad y DRP. |
| `04-desarrollo-implementacion.md` | Guía paso a paso de instalación de Proxmox, creación de LXC/VM, despliegue de Docker, servicios y hardening. |
| `05-documentacion-git-github.md` | Guía para crear el repositorio Git/GitHub: ramas, versionado, testing, CI/CD e implementación. |
| `inventario-homelab.md` | Plantilla de inventario de hardware, IPs, credenciales (sin secretos), backups e historial. |
| `configs/` | Scripts, `docker-compose.yml`, playbooks y configuraciones de ejemplo. |
| `scripts/` | Scripts operativos (backup, health-check). |
| `tests/` | Pruebas de humo (smoke tests) para validación antes de promover a producción. |

---

## 🖥️ Hardware base (equipo local)

| Componente | Especificación |
|------------|----------------|
| Servidor | Dell OptiPlex 7050 (SFF / Micro / Tower) |
| Procesador | Intel Core i5 (6ª o 7ª generación, 4 núcleos / 4 hilos) |
| Memoria RAM | 32 GB DDR4 |
| Almacenamiento | 1× SSD SATA o NVMe (sistema y VMs) + opcional HDD para datos/backups |
| Red | 1× Puerto Gigabit Ethernet |
| Video | DisplayPort / HDMI integrado (consola local) |

> **BIOS:** Habilitar **Intel VT-x** (virtualización), **VT-d** si se requiere passthrough, arranque **UEFI**, deshabilitar Secure Boot si causa conflictos con Proxmox.

---

## 🛠️ Software y servicios planificados

| Categoría | Solución | Formato |
|-----------|----------|---------|
| Hipervisor | **Proxmox VE 8.x** (Debian-based) | Metal desnudo |
| Contenedores ligeros | **LXC** (Proxmox) | Pi-hole, AdGuard Home, Tailscale, Cloudflare Tunnel, Uptime Kuma |
| Contenedores aplicaciones | **Docker** (VM Debian dedicada) | Nextcloud, Immich, Home Assistant, Portainer |
| Bloqueo de anuncios | Pi-hole / AdGuard Home | LXC |
| Nube personal / Fotos | Nextcloud / Immich | VM + Docker |
| Acceso remoto seguro | Tailscale + Cloudflare Tunnel | LXC / Docker |
| Automatización | Home Assistant | VM + Docker |
| Monitoreo | Uptime Kuma | LXC o Docker |

---

## 🗺️ Hoja de ruta rápida

1. **Planificación** → `01-planificacion.md`
2. **Análisis** → `02-analisis.md`
3. **Diseño** → `03-diseno.md`
4. **Desarrollo / Implementación** → `04-desarrollo-implementacion.md`
5. **Git / GitHub** → `05-documentacion-git-github.md`

---

## ⚠️ Advertencias críticas

- **Nunca commitear contraseñas, tokens ni claves privadas** en Git. Usar `.env.example` y secretos cifrados de GitHub.
- **Backups regulares** de Proxmox (`vzdump`) y de datos de Nextcloud/Immich.
- **Firewall de Proxmox** activo y acceso SSH solo por clave + 2FA en la web UI.
- Documentar **cada cambio** en el repositorio **antes** de aplicarlo en producción.

---

**Estado:** v1.0  
**Última actualización:** Noviembre 2026
