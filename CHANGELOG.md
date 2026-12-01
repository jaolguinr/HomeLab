# Changelog

Todos los cambios notables del HomeLab se documentarán en este archivo.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/),
y el proyecto adhiere al [Versionado Semántico](https://semver.org/lang/es/spec.html).

## [No publicado]

### Agregado
- Documentación inicial de planificación, análisis, diseño e implementación.
- Scripts de creación de contenedores LXC (Pi-hole, Tailscale, Uptime Kuma, Cloudflared).
- `docker-compose.yml` con Nextcloud, Immich, Home Assistant, Portainer.
- Plantilla de inventario y archivo `.env.example`.
- Workflows de GitHub Actions (lint, test, deploy).
- Smoke tests para validación antes de promover a producción.
- Scripts de backup y health-check.

### Cambiado
- Ninguno.

### Deprecado
- Ninguno.

### Eliminado
- Ninguno.

### Corregido
- Ninguno.

### Seguridad
- Se agregó `.gitignore` para evitar subir secretos (`.env`, claves, certificados).

## [1.0.0] - 2026-11-30

### Agregado
- Primera versión estable del HomeLab en Dell OptiPlex 7050.
- Hipervisor Proxmox VE instalado.
- Pi-hole como DNS y bloqueo de anuncios en red.
- Tailscale para acceso remoto seguro.
- Nextcloud como nube personal.
- Immich como galería de fotos.
- Monitoreo con Uptime Kuma.
- Repositorio Git/GitHub con ramas main, develop y test.

---