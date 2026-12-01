# 05 - Documentación para repositorio Git / GitHub

Este documento define cómo crear, estructurar y gestionar el repositorio de código y documentación del HomeLab, con ramas para **Test**, **Versiones** e **Implementación**.

---

## 1. Objetivo del repositorio

Centralizar de forma versionada:
- Scripts de instalación y configuración (Proxmox, LXC, Docker).
- Archivos `docker-compose.yml` y variables de entorno.
- Documentación técnica (este proyecto).
- Playbooks de Ansible (opcional).
- Planes de backup y recuperación.

**Regla crítica:** Nunca commitear contraseñas, tokens, claves privadas ni archivos `.env` con valores reales.

---

## 2. Estructura de carpetas propuesta

```
homelab-optiplex-7050/
├── .github/
│   ├── pull_request_template.md
│   └── workflows/
│       ├── lint.yml
│       ├── test.yml
│       └── deploy.yml
├── configs/
│   ├── proxmox/
│   │   ├── post-install.sh
│   │   └── pct-create-lxc.sh
│   ├── docker/
│   │   ├── docker-compose.yml
│   │   └── .env.example
│   └── ansible/            # opcional
├── docs/
│   ├── 01-planificacion.md
│   ├── 02-analisis.md
│   ├── 03-diseno.md
│   ├── 04-desarrollo-implementacion.md
│   ├── 05-documentacion-git-github.md
│   └── inventario-homelab.md
├── scripts/
│   ├── backup-homelab.sh
│   └── health-check.sh
├── tests/
│   └── smoke-test.sh
├── .gitignore
├── .env.example
├── LICENSE
├── README.md
└── CHANGELOG.md
```

---

## 3. Modelo de ramas (GitFlow simplificado)

| Rama | Propósito | Protección | ¿Quién puede mergear? |
|------|-----------|------------|------------------------|
| `main` | Código estable y listo para producción | Sí | Solo mediante Pull Request aprobado |
| `develop` | Integración de nuevas funcionalidades (estado de desarrollo) | Sí | Desarrollador mediante PR |
| `test` / `testing` | Rama de pruebas antes de pasar a `main` | Sí | QA / administrador |
| `release/v1.0.0` | Preparación de versión (release candidate) | Sí | Desarrollador |
| `hotfix/...` | Corrección crítica urgente en producción | Sí | Desarrollador |
| `feature/...` | Nuevas características (rama corta desde `develop`) | No | Desarrollador |

### Flujo recomendado

1. Crear rama `feature/pi-hole-lxc` desde `develop`.
2. Desarrollar y commitear cambios.
3. Abrir Pull Request hacia `develop`.
4. Cuando `develop` esté estable, crear rama `test` y ejecutar pruebas (`tests/smoke-test.sh`).
5. Si pasan las pruebas, crear `release/v1.0.0` desde `develop`.
6. Hacer merge de `release/v1.0.0` a `main` y etiquetar con `v1.0.0`.
7. Hacer merge de `main` a `develop` para sincronizar.

---

## 4. Versionado

Usar **Versionado Semántico (SemVer)**: `MAYOR.MENOR.PARCHE`

- **MAYOR:** cambios incompatibles (ej. cambio de hipervisor, restructuración de red).
- **MENOR:** nueva funcionalidad compatible (ej. agregar nuevo servicio LXC).
- **PARCHE:** corrección de errores sin nuevas funcionalidades (ej. actualizar versión de un contenedor).

Ejemplo de etiquetas:
- `v1.0.0` — Primera versión estable del HomeLab.
- `v1.1.0` — Se agrega Immich y monitoreo.
- `v1.1.1` — Corrección de permisos en volumen de Nextcloud.

Crear etiqueta:
```bash
git tag -a v1.0.0 -m "Primera versión estable del HomeLab"
git push origin v1.0.0
```

---

## 5. Archivo .gitignore

Véase `.gitignore` en la raíz. Contenido clave:

```gitignore
# Variables de entorno reales
.env
.env.local
*.env

# Secretos y claves
*.key
*.pem
*.crt
secrets/
vault/
id_*

# IDE y editores
.vscode/
.idea/
*.swp
*~

# Sistemas operativos
.DS_Store
Thumbs.db

# Logs
*.log
logs/

# Backups locales
backups/
*.tar.gz
*.vma.zst
vzdump/

# Docker
docker-data/
```

---

## 6. Archivo .env.example

Véase `configs/docker/.env.example`. Ejemplo (sin valores reales):

```env
# MySQL root (para db-nextcloud)
MYSQL_ROOT_PASSWORD=cambiar_por_una_contraseña_segura

# Nextcloud
NEXTCLOUD_DB_PASSWORD=cambiar_por_una_contraseña_segura
NEXTCLOUD_DB_USER=nextcloud
NEXTCLOUD_DB_NAME=nextcloud

# Immich
IMMICH_DB_PASSWORD=cambiar_por_una_contraseña_segura
IMMICH_DB_USER=postgres
IMMICH_DB_NAME=immich

# Tailscale
TAILSCALE_AUTH_KEY=tskey-auth-...

# Cloudflare
CLOUDFLARE_TOKEN=...
CLOUDFLARE_TUNNEL_ID=...
```

Instrucción para usar:
```bash
cp configs/docker/.env.example configs/docker/.env
# Editar .env con valores reales (nunca se sube a GitHub)
```

---

## 7. GitHub Actions (CI/CD)

### 7.1 `.github/workflows/lint.yml` — Validar YAML y scripts

```yaml
name: Lint
on: [push, pull_request]
jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Validate YAML
        run: |
          sudo apt-get update && sudo apt-get install -y yq
          yq eval '.' configs/docker/docker-compose.yml > /dev/null
      - name: ShellCheck
        run: |
          sudo apt-get install -y shellcheck
          shellcheck scripts/*.sh
```

### 7.2 `.github/workflows/test.yml` — Pruebas en rama `test`

```yaml
name: Test
on:
  push:
    branches: [test]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Smoke test
        run: bash tests/smoke-test.sh
```

### 7.3 `.github/workflows/deploy.yml` — Implementación (solo `main`)

```yaml
name: Deploy
on:
  push:
    branches: [main]
  release:
    types: [published]
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Notify deployment
        run: echo "Desplegando versión ${{ github.ref }} en HomeLab"
```

> **Nota:** El despliegue real en el OptiPlex se puede hacer manualmente ejecutando los scripts del repositorio, o automáticamente con un runner autoalojado (self-hosted runner) dentro del HomeLab.

---

## 8. Plantilla de Pull Request

Véase `.github/pull_request_template.md`:

```markdown
## Descripción
Breve resumen del cambio.

## Tipo de cambio
- [ ] Corrección de bug
- [ ] Nueva funcionalidad
- [ ] Documentación
- [ ] Refactorización

## Checklist
- [ ] Se actualizó la documentación
- [ ] Se probó en el entorno `test`
- [ ] No se commitearon secretos
- [ ] Se actualizó el CHANGELOG si aplica
```

---

## 9. Documentación mínima en el repo

Cada cambio importante debe reflejarse en:

| Archivo | Contenido |
|---------|-----------|
| `README.md` | Vistazo general, tabla de servicios, cómo empezar |
| `docs/inventario-homelab.md` | Hardware, IPs, credenciales de acceso (sin secretos reales) |
| `CHANGELOG.md` | Registro de cambios por versión |
| `docs/04-desarrollo-implementacion.md` | Pasos actualizados de despliegue |

---

## 10. Flujo de trabajo diario (resumen)

1. **Antes de tocar el HomeLab:** crear rama `feature/x` desde `develop`.
2. **Durante el desarrollo:** commitear cambios con mensajes claros.
   ```bash
   git add .
   git commit -m "feat(lxc): agregar contenedor Pi-hole con DNS estático"
   ```
3. **Antes de aplicar en producción:** hacer merge a `test` y ejecutar pruebas.
4. **Implementación:** hacer merge a `main`, crear etiqueta `vX.Y.Z` y aplicar en el OptiPlex.
5. **Después de implementar:** actualizar documentación en `docs/` e inventario.

---

## 11. Comandos Git de referencia

```bash
# Clonar el repositorio
git clone https://github.com/TU_USUARIO/homelab-optiplex-7050.git
cd homelab-optiplex-7050

# Crear rama de funcionalidad
git checkout -b feature/agregar-nextcloud develop

# Sincronizar con remoto
git fetch origin
git pull origin develop

# Subir cambios
git push origin feature/agregar-nextcloud

# Crear release
git checkout -b release/v1.0.0 develop
# ... pruebas ...
git checkout main
git merge release/v1.0.0
git tag -a v1.0.0 -m "Release v1.0.0"
git push origin main --tags
```

---

## 12. Plantilla de inventario (sin secretos)

Ver archivo `docs/inventario-homelab.md` para registrar:
- Hardware (serie, RAM, discos).
- Direcciones IP asignadas.
- URLs de servicios (LAN y Tailscale).
- Último backup y fecha de restauración probada.

**Nunca incluir contraseñas reales en este archivo.**

---

> Con esta estructura, el HomeLab queda documentado, versionado y reproducible. Cualquier cambio se registra en Git antes de tocar el equipo físico.