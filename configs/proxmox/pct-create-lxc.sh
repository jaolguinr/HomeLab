#!/bin/bash
# =============================================================================
# pct-create-lxc.sh - Crear contenedores LXC base en Proxmox
# HomeLab - Dell OptiPlex 7050
# =============================================================================
set -euo pipefail

TEMPLATE="local:vztmpl/debian-12-standard_12.x-1_amd64.tar.zst"
BRIDGE="vmbr0"
GATEWAY="192.168.1.1"

echo "[+] Creando LXC Pi-hole (ID 100)..."
pct create 100 "$TEMPLATE" \
  --hostname pihole \
  --memory 512 --swap 512 --cores 1 \
  --rootfs local-lvm:8 \
  --net0 name=eth0,bridge="$BRIDGE",ip=192.168.1.20/24,gw="$GATEWAY" \
  --onboot 1 --start 1

echo "[+] Creando LXC Tailscale (ID 101)..."
pct create 101 "$TEMPLATE" \
  --hostname tailscale \
  --memory 256 --swap 256 --cores 1 \
  --rootfs local-lvm:4 \
  --net0 name=eth0,bridge="$BRIDGE",ip=192.168.1.21/24,gw="$GATEWAY" \
  --onboot 1 --start 1

echo "[+] Creando LXC Uptime Kuma (ID 102)..."
pct create 102 "$TEMPLATE" \
  --hostname uptimekuma \
  --memory 512 --swap 512 --cores 1 \
  --rootfs local-lvm:8 \
  --net0 name=eth0,bridge="$BRIDGE",ip=192.168.1.22/24,gw="$GATEWAY" \
  --onboot 1 --start 1

echo "[+] Creando LXC Cloudflared (ID 103)..."
pct create 103 "$TEMPLATE" \
  --hostname cloudflared \
  --memory 256 --swap 256 --cores 1 \
  --rootfs local-lvm:4 \
  --net0 name=eth0,bridge="$BRIDGE",ip=192.168.1.23/24,gw="$GATEWAY" \
  --onboot 1 --start 1

echo "[+] Contenedores LXC creados."
echo "[+] Ejemplo: pct enter 100  (luego instalar Pi-hole)"