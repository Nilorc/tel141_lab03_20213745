#!/usr/bin/env bash
# Orquestador Fase 2 (desde TU PC) — llama a scripts en server1 (HeadNode)
set -euo pipefail

HEAD="ubuntu@10.20.12.43"
PORT=5801

BR_HN="br-hn"
UPLINK_TO_OFS="ens4"   # trunk VLANs al OFS (ens7 del OFS)
INET_IF="ens3"         # salida a Internet en HeadNode

sshHN(){ ssh -t -p "$PORT" "$HEAD" "$@"; }

echo "[check] Verificando scripts en server1..."
sshHN 'test -x ~/scripts/init_headnode.sh && test -x ~/scripts/net_create.sh && test -x ~/scripts/internet_connectivity.sh'
echo "[ok] Scripts presentes"

echo "[1/4] Inicializar HeadNode"
sshHN "sudo ~/scripts/init_headnode.sh ${BR_HN} ${UPLINK_TO_OFS} ${INET_IF}"

echo "[2/4] Crear VLAN100 (NS + DHCP + GW interno)"
sshHN "sudo ~/scripts/net_create.sh vlan100ns ${BR_HN} 100 192.168.10.0/24 192.168.10.1 192.168.10.50 192.168.10.200"

echo "[3/4] Crear VLAN200 y VLAN300"
sshHN "sudo ~/scripts/net_create.sh vlan200ns ${BR_HN} 200 192.168.20.0/24 192.168.20.1 192.168.20.50 192.168.20.200"
sshHN "sudo ~/scripts/net_create.sh vlan300ns ${BR_HN} 300 192.168.30.0/24 192.168.30.1 192.168.30.50 192.168.30.200"

echo "[4/4] Conectividad a Internet (FORWARD+NAT por VLAN)"
sshHN "sudo ~/scripts/internet_connectivity.sh ${INET_IF} v100gw 192.168.10.0/24 v200gw 192.168.20.0/24 v300gw 192.168.30.0/24"

echo "✅ Fase 2 OK: DHCP y salida a Internet activos en server1."
echo "   Prueba en una VM: ip a ; ip r ; ping -c 3 8.8.8.8"
