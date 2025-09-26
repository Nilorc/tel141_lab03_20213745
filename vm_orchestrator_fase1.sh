#!/usr/bin/env bash
set -euo pipefail

###############  AJUSTES RÁPIDOS  ###############
HOST="10.20.12.43"     # IP pública del gateway
OFS_PORT=5805          # ofs
W1_PORT=5802           # server2 (worker1)
W2_PORT=5803           # server3 (worker2)
W3_PORT=5804           # server4 (worker3)
SSH_USER="ubuntu"      # usuario SSH es ubuntu en todos los servers

# Red / OvS
OFS_BRIDGE="OFS"                 # reutiliza el bridge existente en OFS
OFS_IFACES="ens4 ens5 ens6"      # puertos del OFS hacia los 3 workers
W_UPLINK="ens4"                  # uplink de cada worker hacia OFS
VLAN_LIST="100,200,300"          # VLANs que viajan por los trunks

###############  HELPERS  ###############
ssh_ofs(){ ssh -t -p "$OFS_PORT" "${SSH_USER}@${HOST}" "$@"; }
ssh_w1(){  ssh -t -p "$W1_PORT"  "${SSH_USER}@${HOST}" "$@"; }
ssh_w2(){  ssh -t -p "$W2_PORT"  "${SSH_USER}@${HOST}" "$@"; }
ssh_w3(){  ssh -t -p "$W3_PORT"  "${SSH_USER}@${HOST}" "$@"; }

###############  PASO 1: OFS  ###############
echo "[1/3] OFS → preparar bridge '${OFS_BRIDGE}' e ifaces: ${OFS_IFACES}"
ssh_ofs "bash -lc '
  mkdir -p ~/scripts
  cat > ~/scripts/init_ofs.sh <<\"EOF\"
#!/usr/bin/env bash
set -euo pipefail
BR=\${1:-OFS}; shift || true
IFACES=\"\${*:-}\"
sudo ovs-vsctl --may-exist add-br \"\$BR\"
for IFACE in \$IFACES; do
  sudo ip addr flush dev \"\$IFACE\" || true
  sudo ip link set \"\$IFACE\" up
  # si la interfaz estaba en otro bridge, quítala antes de añadirla
  sudo ovs-vsctl --if-exists del-port \"\$IFACE\"
  sudo ovs-vsctl --may-exist add-port \"\$BR\" \"\$IFACE\" trunks=${VLAN_LIST}
done
sudo ip link set \"\$BR\" up
sudo ovs-vsctl show
EOF
  chmod +x ~/scripts/init_ofs.sh
  ~/scripts/init_ofs.sh ${OFS_BRIDGE} \"${OFS_IFACES}\"
'"
###############  PASO 2: WORKERS  ###############
echo "[2/3] Workers → crear br-int y poner uplink '${W_UPLINK}' como trunk (${VLAN_LIST})"
for SSHF in ssh_w1 ssh_w2 ssh_w3; do
  $SSHF "bash -lc '
    mkdir -p ~/scripts
    cat > ~/scripts/init_worker.sh <<\"EOF\"
#!/usr/bin/env bash
set -euo pipefail
BR=\${1:-br-int}; shift || true
IFACES=\"\${*:-}\"
sudo ovs-vsctl --may-exist add-br \"\$BR\"
for IFACE in \$IFACES; do
  sudo ip addr flush dev \"\$IFACE\" || true
  sudo ip link set \"\$IFACE\" up
  sudo ovs-vsctl --if-exists del-port \"\$IFACE\"
  sudo ovs-vsctl --may-exist add-port \"\$BR\" \"\$IFACE\" trunks=${VLAN_LIST}
done
sudo ip link set \"\$BR\" up
sudo ovs-vsctl show
EOF
    chmod +x ~/scripts/init_worker.sh
    ~/scripts/init_worker.sh br-int \"${W_UPLINK}\"
  '"
done
###############  PASO 3: VMs (VM1→100, VM2→200, VM3→300)  ###############
echo "[3/3] Crear VMs (displays 11/12/13 por worker)"
create_vm_block='
#!/usr/bin/env bash
set -euo pipefail
VM_NAME="$1"; BR="$2"; VLAN="$3"; VNC="$4"
IMG="/var/lib/vms/images/cirros-0.5.1-x86_64-disk.img"
mkdir -p "$(dirname "$IMG")"
[ -f "$IMG" ] || wget -O "$IMG" -c https://download.cirros-cloud.net/0.5.1/cirros-0.5.1-x86_64-disk.img
DISK="/var/lib/vms/${VM_NAME}.qcow2"
mkdir -p /var/lib/vms
[ -f "$DISK" ] || qemu-img create -f qcow2 -b "$IMG" "$DISK"
TAP="tap_${VM_NAME}"
sudo ip tuntap add dev "$TAP" mode tap user "$USER" 2>/dev/null || true
sudo ip link set "$TAP" up
sudo ovs-vsctl --if-exists del-port "$TAP"
sudo ovs-vsctl --may-exist add-port "$BR" "$TAP" tag="$VLAN"
sudo qemu-system-x86_64 -enable-kvm -m 512 -smp 1 \
  -drive file="$DISK",if=virtio,cache=writeback,format=qcow2 \
  -netdev tap,id=net0,ifname="$TAP",script=no,downscript=no \
  -device virtio-net-pci,netdev=net0 \
  -vnc 0.0.0.0:"$VNC" -daemonize -name "$VM_NAME"
'
# Worker1 (server2): displays 11/12/13
ssh_w1 "bash -lc '
  [ -f ~/scripts/vm_create.sh ] || cat > ~/scripts/vm_create.sh <<\"EOF\"
${create_vm_block}
EOF
  chmod +x ~/scripts/vm_create.sh
  ~/scripts/vm_create.sh vm1 br-int 100 11 && ~/scripts/vm_create.sh vm2 br-int 200 12 && ~/scripts/vm_create.sh vm3 br>'"

# Worker2 (server3): displays 21/22/23
ssh_w2 "bash -lc '
  [ -f ~/scripts/vm_create.sh ] || cat > ~/scripts/vm_create.sh <<\"EOF\"
${create_vm_block}
EOF
  chmod +x ~/scripts/vm_create.sh
  ~/scripts/vm_create.sh vm1 br-int 100 21 && ~/scripts/vm_create.sh vm2 br-int 200 22 && ~/scripts/vm_create.sh vm3 br>'"

# Worker3 (server4): displays 31/32/33
ssh_w3 "bash -lc '
  [ -f ~/scripts/vm_create.sh ] || cat > ~/scripts/vm_create.sh <<\"EOF\"
${create_vm_block}
EOF
  chmod +x ~/scripts/vm_create.sh
  ~/scripts/vm_create.sh vm1 br-int 100 31 && ~/scripts/vm_create.sh vm2 br-int 200 32 && ~/scripts/vm_create.sh vm3 br>'"

echo "Fase 1 lista. Comprobar con 'sudo ovs-vsctl show'."