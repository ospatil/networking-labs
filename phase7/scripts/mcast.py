# mcast.py send GROUP PORT
# mcast.py recv GROUP PORT LOCAL_ADDRESS
# send: sends one numbered UDP packet a second to the group.
# recv: joins the group on the interface that owns LOCAL_ADDRESS, which makes the
#       kernel send an IGMP membership report, then prints every packet it receives.
import socket
import sys
import time

mode, group, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

if mode == "send":
    # A TTL above 1 lets routers forward the packets beyond the sender's subnet
    s.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 8)
    n = 0
    while True:
        n += 1
        s.sendto(f"packet {n} to {group}".encode(), (group, port))
        time.sleep(1)
else:
    local = sys.argv[4]
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("", port))
    membership = socket.inet_aton(group) + socket.inet_aton(local)
    s.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, membership)
    while True:
        data, source = s.recvfrom(1500)
        print(f"{data.decode()} from {source[0]}", flush=True)
