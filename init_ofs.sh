
#!/usr/bin/env bash
set -euo pipefail
BR=${1:-OFS}; shift || true
IFACES="${*:-}"
sudo ovs-vsctl --may-exist add-br "$BR"
for IFACE in $IFACES; do
  sudo ip addr flush dev "$IFACE" || true
  sudo ip link set "$IFACE" up
  # si la interfaz esta en otor bidge se quita primero
  sudo ovs-vsctl --if-exists del-port "$IFACE"
  sudo ovs-vsctl --may-exist add-port "$BR" "$IFACE" trunks=100,200,300
done
sudo ip link set "$BR" up
sudo ovs-vsctl show

