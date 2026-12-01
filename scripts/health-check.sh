#!/bin/bash
# =============================================================================
# health-check.sh - Verificación rápida de salud del HomeLab
# =============================================================================
set -euo pipefail

echo "=============================================="
echo "  HOMELAB - Health Check"
echo "  Fecha: $(date)"
echo "=============================================="

echo ""
echo "[1] Uso de memoria RAM:"
free -h

echo ""
echo "[2] Uso de disco (Proxmox host):"
df -h | grep -E 'Filesystem|/dev/'

echo ""
echo "[3] Contenedores LXC en Proxmox (si se ejecuta en el host):"
if command -v pct >/dev/null 2>&1; then
  pct list
else
  echo "  (No se ejecuta en el host Proxmox directamente)"
fi

echo ""
echo "[4] VMs en Proxmox (si se ejecuta en el host):"
if command -v qm >/dev/null 2>&1; then
  qm list
else
  echo "  (No se ejecuta en el host Proxmox directamente)"
fi

echo ""
echo "[5] Servicios Docker (dentro de vm-docker):"
echo "  Ejecutar dentro de la VM: docker ps"

echo ""
echo "[6] Conectividad a Pi-hole (DNS):"
if command -v dig >/dev/null 2>&1; then
  dig +short google.com @192.168.1.20 || echo "  Pi-hole no responde"
else
  ping -c 1 192.168.1.20 && echo "  Pi-hole alcanzable" || echo "  Pi-hole no alcanzable"
fi

echo ""
echo "=============================================="
echo "  Health check finalizado"
echo "=============================================="