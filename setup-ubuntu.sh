#!/bin/bash
# ============================================================
# Ubuntu Setup for Containerlab
# Run this script on any Ubuntu 26.04 LTS machine:
#   - Multipass VM, EC2 instance, Proxmox VM, bare metal
# ============================================================

set -e

echo "==> Installing Docker..."
apt-get update -q
apt-get install -y -q ca-certificates curl gnupg lsb-release
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  > /etc/apt/sources.list.d/docker.list
apt-get update -q
apt-get install -y -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Add current user to docker group (skip if running as root with no regular user)
if [ -n "$SUDO_USER" ]; then
  usermod -aG docker "$SUDO_USER"
fi

echo "==> Installing Containerlab..."
curl -sL https://containerlab.dev/setup | sudo bash -s -- all

echo "==> Installing network tools..."
apt-get install -y -q \
  tcpdump \
  wireshark-common \
  tshark \
  net-tools \
  iproute2 \
  bridge-utils \
  iputils-ping \
  traceroute \
  nmap \
  iperf3 \
  jq \
  tree \
  vim \
  tmux

# Containers can't load kernel modules themselves. Labs 5.8 and 6.5 need these.
echo "==> Loading kernel modules..."
printf 'bonding\nip_gre\n' > /etc/modules-load.d/networking-labs.conf
modprobe bonding
modprobe ip_gre

# Both base images are multi-arch (amd64 + arm64) and pinned, so the labs behave
# the same on Intel and Apple Silicon. Neither ships every tool the labs use.
echo "==> Building lab images..."
docker build -q -t networking-labs/frr:10.5.5 - <<'EOF'
FROM quay.io/frrouting/frr:10.5.5
RUN apk add --no-cache tcpdump iperf3 iptables iputils-ping
RUN echo 'service integrated-vtysh-config' > /etc/frr/vtysh.conf
EOF
docker build -q -t networking-labs/host:0.10.0 - <<'EOF'
FROM ghcr.io/srl-labs/network-multitool:v0.10.0
RUN apk add --no-cache iptables
EOF

echo ""
echo "============================================"
echo "  Setup complete!"
echo "============================================"
echo ""
echo "Clone or copy the lab files, then:"
echo "  cd networking-labs/phase1"
echo "  sudo containerlab deploy -t lab1.1-first-topology.clab.yml"
