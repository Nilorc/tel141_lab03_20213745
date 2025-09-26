#!/usr/bin/env bash
# Uso: ./vm_create.sh <VM_NAME> <BRIDGE_OVS> <VLAN_ID> <VNC_DISPLAY> [MAC]
# Ej.: ./vm_create.sh vm1 br-int 100 11
set -euo pipefail

VM_NAME="$1"; BR="$2"; VLAN="$3"; VNC="$4"
MAC_ARG="${5:-}"   # MAC opcional

# Carpeta en HOME 
BASE_DIR="$HOME/vms"
IMG_DIR="$BASE_DIR/images"
IMG="$IMG_DIR/cirros-0.5.1-x86_64-disk.img"

mkdir -p "$IMG_DIR"
# Se reusa la imagen si ya existe en HOME
[ -f "$HOME/cirros-0.5.1-x86_64-disk.img" ] && [ ! -f "$IMG" ] && cp "$HOME/cirros-0.5.1-x86_64-disk.img" "$IMG"
# Si no existe,se descarga
[ -f "$IMG" ] || wget -O "$IMG" -c https://download.cirros-cloud.net/0.5.1/cirros-0.5.1-x86_64-disk.img

# Disco QCOW2 de la VM
DISK="$BASE_DIR/${VM_NAME}.qcow2"
mkdir -p "$BASE_DIR"
[ -f "$DISK" ] || qemu-img create -f qcow2 -b "$IMG" "$DISK"

# TAP
TAP="tap_${VM_NAME}"
sudo ip tuntap add dev "$TAP" mode tap user "$USER" 2>/dev/null || true
sudo ip link set "$TAP" up
sudo ovs-vsctl --if-exists del-port "$TAP"
sudo ovs-vsctl --may-exist add-port "$BR" "$TAP" tag="$VLAN"


# MAC única 
if [ -z "$MAC_ARG" ]; then
  MAC_ARG="52:54:00:$(openssl rand -hex 3 | sed 's/\(..\)/\1:/g; s/:$//')"
fi

# QEMU
sudo qemu-system-x86_64 \
  -enable-kvm -m 512 -smp 1 \
  -drive file="$DISK",if=virtio,cache=writeback,format=qcow2 \
  -netdev tap,id=net0,ifname="$TAP",script=no,downscript=no \
  -device virtio-net-pci,netdev=net0,mac="$MAC_ARG" \
  -vnc 0.0.0.0:"$VNC" \
  -daemonize \
  -name "$VM_NAME"

echo "La VM $VM_NAME quedó con MAC $MAC_ARG, VLAN $VLAN, VNC :$VNC."

