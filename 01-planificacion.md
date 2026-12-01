# 01 - Planificación del HOMELAB

Este documento detalla la planificación inicial del proyecto: alcance, objetivos, requisitos funcionales y no funcionales, supuestos, restricciones, análisis de riesgos, cronograma, presupuesto y criterios de aceptación.

---

## 1. Alcance del proyecto

### Incluido (In Scope)
- Instalación y configuración de **Proxmox VE 8.x** como hipervisor en el Dell OptiPlex 7050.
- Creación de contenedores **LXC** para servicios ligeros de red (Pi-hole, Tailscale, Uptime Kuma, Cloudflare Tunnel).
- Creación de una **VM dedicada con Docker** para aplicaciones más pesadas (Nextcloud, Immich, Home Assistant, Portainer).
- Despliegue de servicios: bloqueo de anuncios en red, nube personal, galería de fotos, acceso remoto seguro (Tailscale y Cloudflare Tunnel), automatización del hogar y monitoreo de disponibilidad.
- Documentación técnica completa y versionada en repositorio Git/GitHub.
- Plan de respaldo (backup) automatizado y procedimiento de recuperación ante desastres.

### No incluido (Out of Scope)
- Compra de hardware adicional (se asume uso del equipo existente y discos actuales).
- Servicios en la nube pública como infraestructura principal (solo túneles de acceso remoto).
- Acceso público directo a servicios sin autenticación ni túnel cifrado.
- Soporte multiplocation (solo una sede física).

---

## 2. Objetivos medibles

| ID | Objetivo | Indicador de éxito (KPI) | Meta |
|----|----------|---------------------------|------|
| OBJ-01 | Hipervisor estable disponible 24/7 | Disponibilidad del host Proxmox | > 95% |
| OBJ-02 | Bloqueo de anuncios y rastreo en toda la red local | Pi-hole/AdGuard como DNS de la red | 100% dispositivos LAN |
| OBJ-03 | Nube personal y galería de fotos privada accesible desde LAN y remoto | Nextcloud y/o Immich operativos | Disponible vía túnel |
| OBJ-04 | Acceso remoto seguro sin abrir puertos en el router | Tailscale y/o Cloudflare Tunnel operativos | Cero puertos abiertos en WAN |
| OBJ-05 | Monitoreo de servicios y alertas de caída | Uptime Kuma con paneles y notificaciones | Todos los servicios críticos monitoreados |
| OBJ-06 | Control de versiones y despliegue repetible | Repositorio Git con ramas test/versión/implementación | 100% cambios versionados |
| OBJ-07 | Copias de seguridad automatizadas | Backup semanal de VMs/LXC y datos | RPO < 24h, RTO < 4h |

---

## 3. Requisitos

### Requisitos funcionales (RF)
- **RF-01:** El hipervisor debe arrancar automáticamente tras un corte de energía.
- **RF-02:** Los contenedores LXC y VMs deben iniciar con el host (auto-start).
- **RF-03:** Debe existir un DNS local que filtre anuncios para todos los dispositivos de la red.
- **RF-04:** Acceso remoto a servicios sin exponer puertos directamente a Internet.
- **RF-05:** Copias de seguridad automatizadas de configuraciones y datos críticos.
- **RF-06:** Documentación actualizada y versionada en repositorio Git.

### Requisitos no funcionales (RNF)
- **RNF-01:** Uso de RAM del host Proxmox no superior a ~4 GB en reposo.
- **RNF-02:** Tiempo de arranque de servicios críticos < 3 minutos tras reinicio del host.
- **RNF-03:** Documentación completa y actualizada en GitHub.
- **RNF-04:** Sin almacenamiento de secretos en texto plano en el repositorio.
- **RNF-05:** Acceso a Proxmox web UI restringido a LAN y Tailscale (nunca WAN directo).

---

## 4. Suposiciones y restricciones

### Suposiciones
- El OptiPlex 7050 tiene al menos un disco SSD o NVMe disponible.
- La virtualización (Intel VT-x) está soportada y puede habilitarse en BIOS.
- Existe acceso a Internet por cable Ethernet en el equipo.
- El usuario tiene permisos de administrador en el equipo y en el router local.

### Restricciones
- Solo 1 puerto Gigabit Ethernet (no hay redundancia de red física).
- Procesador de 4 hilos: no se deben sobreasignar demasiadas vCPUs simultáneas.
- 32 GB de RAM son suficientes, pero hay que evitar overcommit agresivo.
- Sin UPS (salvo que se adquiera opcionalmente): riesgo ante cortes de energía.

---

## 5. Análisis de riesgos

| Riesgo | Probabilidad | Impacto | Mitigación |
|--------|--------------|---------|------------|
| Fallo del disco único | Media | Alto | Backup externo, disco de repuesto, ZFS si hay 2 discos |
| Corte de energía sin UPS | Media | Alto | Arranque automático en BIOS; considerar UPS |
| Sobreasignación de RAM/CPU | Media | Medio | Asignación estática, monitoreo, límites de CPU en Proxmox |
| Exposición accidental de servicios | Baja | Alto | Tailscale + Cloudflare Tunnel; firewall en Proxmox; sin puertos WAN abiertos |
| Pérdida de configuración | Media | Medio | Repositorio Git con configs versionadas y commits antes de cada cambio |
| Fallo de actualización de Proxmox | Baja | Medio | Backup previo a actualizaciones, snapshot de VMs |

---

## 6. Cronograma estimado

| Fase | Duración | Entregable |
|------|----------|------------|
| Planificación y Análisis | 1-2 días | `01-planificacion.md`, `02-analisis.md` |
| Diseño de arquitectura | 1 día | `03-diseno.md` |
| Instalación de Proxmox | 0.5 día | Hipervisor operativo |
| Creación de VMs y LXC | 1 día | Infraestructura base |
| Despliegue de servicios Docker | 2-3 días | Servicios operativos |
| Documentación y GitHub | 1-2 días | Repositorio con ramas y versiones |
| Pruebas y optimización | 1-2 días | Informe de rendimiento, smoke tests |
| **Total estimado** | **~7-12 días** | **HomeLab operativo y documentado** |

---

## 7. Presupuesto estimado (uso de equipo existente)

| Concepto | Costo | Observación |
|----------|-------|-------------|
| Hardware (OptiPlex 7050, i5, 32 GB RAM) | $0 | Equipo ya disponible |
| Software (Proxmox, Linux, Docker, Pi-hole, etc.) | $0 | Código abierto / gratuito |
| Dominio o DNS dinámico (opcional) | $0 - $15/año | Solo si se desea acceso remoto con dominio propio |
| Disco adicional o UPS (opcional) | $50 - $150 | Recomendado para producción casera |
| **Total aproximado** | **$0 - $165** | Dependiendo de mejoras opcionales |

---

## 8. Criterios de aceptación

- [ ] Proxmox VE instalado y accesible por web (puerto 8006).
- [ ] Al menos 1 contenedor LXC con Pi-hole o AdGuard Home funcionando como DNS de la red.
- [ ] 1 VM con Docker desplegando Nextcloud o Immich.
- [ ] Acceso remoto funcional vía Tailscale y/o Cloudflare Tunnel.
- [ ] Monitoreo básico con Uptime Kuma o similar.
- [ ] Repositorio GitHub creado con ramas, versiones y documentación.
- [ ] Backup programado de Proxmox y de datos críticos.
- [ ] Smoke tests pasan en rama `test` antes de promover a `main`.

---

## 9. Roles y responsabilidades

| Rol | Responsable | Funciones |
|-----|-------------|-----------|
| Arquitecto / Administrador | Usuario | Diseño, instalación, configuración, documentación |
| Probador | Usuario | Pruebas de funcionalidad, rendimiento y recuperación |
| Gestor de cambios | Usuario | Actualizar repositorio antes de cada cambio en producción |

---

> **Siguiente paso:** Pasar al documento `02-analisis.md` para validar hardware, software, red y capacidad antes del diseño.