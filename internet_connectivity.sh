#!/usr/bin/env bash
# Uso:
# sudo ./internet_connectivity.sh <INET_IF> <GW_IF_1> <SUBNET_1> [<GW_IF_2> <SUBNET_2> ...]
# Ej.:
# sudo ./internet_connectivity.sh ens3 v100gw 192.168.10.0/24 v200gw 192.168.20.0/24 v300gw 192.168.30.0/24
set -euo pipefail

if [[ $# -lt 2 || $(( ($#-1) % 2 )) -ne 0 ]]; then
  echo "Uso: $0 <INET_IF> <GW_IF_1> <SUBNET_1> [<GW_IF_2> <SUBNET_2> ...]"
  exit 1
fi

INET="$1"; shift

# Habilitar forward y relajar rp_filter
sysctl -w net.ipv4.ip_forward=1 >/dev/null
sysctl -w net.ipv4.conf.all.rp_filter=0 >/dev/null
sysctl -w net.ipv4.conf.default.rp_filter=0 >/dev/null
sysctl -w net.ipv4.conf."${INET}".rp_filter=0 >/dev/null || true

# Política segura y limpiar FORWARD
iptables -P FORWARD DROP
iptables -F FORWARD

# Reglas por cada par (GW_IF, SUBNET)
while [[ $# -gt 0 ]]; do
  GW_IF="$1"; SUBNET="$2"; shift 2

  # rp_filter laxo en el GW_IF (por si acaso)
  sysctl -w net.ipv4.conf."${GW_IF}".rp_filter=0 >/dev/null || true

  # Forward VLAN -> Internet y retorno
  iptables -A FORWARD -i "${GW_IF}" -o "${INET}" -j ACCEPT
  iptables -A FORWARD -i "${INET}" -o "${GW_IF}" -m state --state ESTABLISHED,RELATED -j ACCEPT

  # NAT para la subred
  iptables -t nat -C POSTROUTING -s "${SUBNET}" -o "${INET}" -j MASQUERADE 2>/dev/null || \
  iptables -t nat -A POSTROUTING -s "${SUBNET}" -o "${INET}" -j MASQUERADE

  echo "[OK] Forward/NAT: ${GW_IF} <-> ${INET} | ${SUBNET}"
done

echo "[OK] Conectividad a Internet aplicada sobre ${INET}"
