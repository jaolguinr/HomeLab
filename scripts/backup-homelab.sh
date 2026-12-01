#!/bin/bash
# =============================================================================
# backup-homelab.sh - Script de respaldo del HomeLab
# HomeLab - Dell OptiPlex 7050 (Proxmox VE)
# =============================================================================
set -euo pipefail

FECHA=$(date +%F_%H-%M)
DESTINO="/mnt/datos/backups"
LOGFILE="/var/log/backup-homelab.log"

mkdir -p "$DESTINO"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOGFILE"
}

log "=== Inicio del backup HomeLab ($FECHA) ==="

# 1. Backup de VMs y LXC de Proxmox
# IDs: 100 (Pi-hole), 101 (Tailscale), 102 (Uptime Kuma), 103 (Cloudflared), 1000 (VM Docker)
log "Ejecutando vzdump de contenedores y VMs..."
vzdump 100,101,102,103,1000 \
  --compress zstd \
  --mode snapshot \
  --storage local \
  --dumpdir "$DESTINO" \
  >> "$LOGFILE" 2>&1

# 2. Backup de datos de Docker (volúmenes y compose)
if [ -d /opt/docker ]; then
  log "Empaquetando datos de Docker..."
  tar czvf "$DESTINO/docker-data-$FECHA.tar.gz" -C /opt docker \
    >> "$LOGFILE" 2>&1
else
  log "ADVERTENCIA: /opt/docker no existe, se omite backup de Docker."
fi

# 3. Limpiar backups antiguos (mantener últimos 7 días)
log "Limpiando backups antiguos (más de 7 días)..."
find "$DESTINO" -type f -mtime +7 -delete >> "$LOGFILE" 2>&1 || true

log "=== Backup finalizado exitosamente ==="