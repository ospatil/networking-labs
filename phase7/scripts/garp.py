# garp.py IFACE ADDRESS
# Sends two gratuitous ARP requests that announce ADDRESS at IFACE's MAC address,
# the way `arping -U` does. Neighbours that already have ADDRESS in their ARP cache
# update the entry, so traffic for ADDRESS moves to this node at once.
import socket
import struct
import sys

iface, address = sys.argv[1], sys.argv[2]
ETH_P_ARP = 0x0806

s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(ETH_P_ARP))
s.bind((iface, ETH_P_ARP))
mac = s.getsockname()[4]
ip = socket.inet_aton(address)

# Ethernet header: broadcast destination, our source MAC, type ARP
frame = b"\xff" * 6 + mac + struct.pack("!H", ETH_P_ARP)
# ARP request: hardware Ethernet, protocol IPv4, sender and target address both ADDRESS
frame += struct.pack("!HHBBH6s4s6s4s", 1, 0x0800, 6, 4, 1, mac, ip, b"\x00" * 6, ip)

for _ in range(2):
    s.send(frame)
