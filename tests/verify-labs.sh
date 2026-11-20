#!/bin/bash
# ============================================================
# Deploys each lab, checks that it behaves as its exercises say, and destroys it.
# Run inside the Ubuntu environment, from anywhere:
#   tests/verify-labs.sh              # every lab, about 15 minutes
#   tests/verify-labs.sh '^5\.'       # labs whose number matches a regex
# Exits non-zero if any check fails.
# ============================================================

REPO=$(cd "$(dirname "$0")/.." && pwd)
FILTER=${1:-.}
PASS=0
FAIL=0
TOPO=""

ok()  { PASS=$((PASS + 1)); echo "  PASS  $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL  $1"; }

# Run a command on a node of the current lab.
on() {
  local node=$1
  shift
  sudo timeout 40 docker exec "clab-$TOPO-$node" "$@"
}

# Run vtysh commands on a node.
vt() {
  local node=$1
  shift
  local args=()
  local cmd
  for cmd in "$@"; do args+=(-c "$cmd"); done
  on "$node" vtysh "${args[@]}" 2>&1
}

# Apply configuration commands, then give BGP a moment to act on them.
cfg() {
  local node=$1
  shift
  vt "$node" 'conf t' "$@" >/dev/null
}

expect_ok()   { local d=$1; shift; if on "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi; }
expect_fail() { local d=$1; shift; if on "$@" >/dev/null 2>&1; then bad "$d (should fail)"; else ok "$d"; fi; }

# Output of a vtysh command must match, or must not match, a regex.
shows() {
  local desc=$1 node=$2 cmd=$3 pattern=$4 i
  for i in $(seq 1 8); do
    vt "$node" "$cmd" | grep -qE "$pattern" && { ok "$desc"; return; }
    sleep 2
  done
  bad "$desc"
  vt "$node" "$cmd" | head -14 | sed 's/^/        /'
}
lacks() {
  local desc=$1 node=$2 cmd=$3 pattern=$4
  if vt "$node" "$cmd" | grep -qE "$pattern"; then
    bad "$desc"
    vt "$node" "$cmd" | head -14 | sed 's/^/        /'
  else
    ok "$desc"
  fi
}

# reach <node> <target> [ping args]: retries, since BGP may still be converging.
reach() {
  local node=$1 target=$2 i
  shift 2
  for i in 1 2 3 4 5 6; do
    on "$node" ping -c2 -W1 "$@" "$target" >/dev/null 2>&1 && { ok "$node reaches $target"; return; }
    sleep 2
  done
  bad "$node reaches $target"
}
unreachable() {
  local node=$1 target=$2
  shift 2
  if on "$node" ping -c2 -W1 "$@" "$target" >/dev/null 2>&1; then
    bad "$node should not reach $target"
  else
    ok "$node cannot reach $target"
  fi
}

# established <node> <count>: wait until the node has exactly this many sessions up.
established() {
  local node=$1 want=$2 have=0 i
  for i in $(seq 1 30); do
    have=$(on "$node" vtysh -c 'show bgp summary json' 2>/dev/null | grep -c '"state":"Established"')
    [ "$have" -eq "$want" ] && { ok "$node has $want BGP sessions up"; return; }
    sleep 2
  done
  bad "$node has $have BGP sessions up, expected $want"
}

has_route() {
  local node=$1 prefix=$2 i
  for i in $(seq 1 15); do
    vt "$node" "show ip route $prefix" | grep -q "Routing entry for $prefix" && { ok "$node has route $prefix"; return; }
    sleep 2
  done
  bad "$node has route $prefix"
}
no_route() {
  if vt "$1" "show ip route $2" | grep -q "Routing entry for $2"; then
    bad "$1 should not have route $2"
  else
    ok "$1 has no route $2"
  fi
}

# next_hop <node> <prefix> <ip>: FRR prints the next hop as "* 10.0.0.1, via eth1".
next_hop() {
  local node=$1 prefix=$2 hop=$3 i
  for i in $(seq 1 15); do
    vt "$node" "show ip route $prefix" | grep -qF "* $hop," && { ok "$node reaches $prefix via $hop"; return; }
    sleep 2
  done
  bad "$node reaches $prefix via $hop"
  vt "$node" "show ip route $prefix" | sed 's/^/        /'
}

hop_count() {
  local node=$1 want=$2 have
  shift 2
  have=$(on "$node" traceroute -n -w1 "$@" | tail -n +2 | wc -l)
  if [ "$have" = "$want" ]; then ok "$node traceroute shows $want hops"; else bad "$node traceroute shows $have hops, expected $want"; fi
}

# captures <desc> <capture-node> <iface> <filter> <grep-pattern> <traffic command...>
captures() {
  local desc=$1 node=$2 iface=$3 filter=$4 pattern=$5 file
  shift 5
  file=$(mktemp)
  on "$node" timeout 6 tcpdump -c4 -i "$iface" -n -e "$filter" >"$file" 2>/dev/null &
  sleep 1
  on "$@" >/dev/null 2>&1
  wait
  if grep -q "$pattern" "$file"; then ok "$desc"; else bad "$desc"; fi
  rm -f "$file"
}

pid_of() { sudo docker inspect -f '{{.State.Pid}}' "clab-$TOPO-$1"; }

# Time from running a command until a node's route uses the expected next hop.
time_failover() {
  local node=$1 prefix=$2 hop=$3 i start
  shift 3
  start=$(date +%s.%N)
  "$@"
  for i in $(seq 1 1500); do
    vt "$node" "show ip route $prefix" | grep -qF "* $hop," && break
    sleep 0.05
  done
  printf '  INFO  failover took %.1fs\n' "$(echo "$(date +%s.%N) - $start" | bc)"
}

bfd_up() {
  local node=$1 want=$2 i
  for i in $(seq 1 30); do
    [ "$(vt "$node" 'show bfd peers brief' | grep -c ' up')" = "$want" ] && { ok "$node has $want BFD peers up"; return; }
    sleep 1
  done
  bad "$node has $want BFD peers up"
}

# lab <number> <phase> <file> <topology name> <check function>
lab() {
  [[ $1 =~ $FILTER ]] || return 0
  echo
  echo "=== Lab $1 ($5)"
  TOPO=$4
  cd "$REPO/$2" || exit 1
  local log errors
  log=$(mktemp)
  if ! sudo containerlab deploy -t "$3" >"$log" 2>&1; then
    bad "deploy failed"
    sed 's/\x1b\[[0-9;]*m//g' "$log" | grep -v ' INFO ' | tail -8 | cut -c1-170 | sed 's/^/        /'
    sudo containerlab destroy -t "$3" --cleanup >/dev/null 2>&1
    return
  fi
  errors=$(sed 's/\x1b\[[0-9;]*m//g' "$log" | grep -E 'ERRO|Failed to execute' | cut -c1-170 | sort -u | head -8)
  if [ -n "$errors" ]; then
    bad "startup commands failed"
    echo "$errors" | sed 's/^/        /'
  else
    ok "deployed with no startup errors"
  fi
  rm -f "$log"
  sleep 2
  "$5"
  sudo containerlab destroy -t "$3" --cleanup >/dev/null 2>&1
}

new_bridge() {
  sudo ip link del "$1" 2>/dev/null
  sudo ip link add "$1" type bridge && sudo ip link set "$1" up
}

# ------------------------------------------------------------
# Phase 1–3
# ------------------------------------------------------------
lab_1_1() {
  reach host1 192.168.1.2
  if bridge fdb show br bridge1 | grep -qv permanent; then ok "bridge learned MACs"; else bad "bridge learned MACs"; fi
}
lab_1_2() {
  reach host1 10.0.0.2
  reach host1 10.0.0.3
}
lab_2_1() {
  reach sales1 10.10.0.2
  reach eng1 10.20.0.2
  unreachable sales1 10.20.0.1
}
lab_2_2() {
  reach host-sw1-v10 10.10.0.22
  reach host-sw1-v20 10.20.0.22
  unreachable host-sw1-v10 10.20.0.11
  captures "trunk frames carry VLAN 10" sw1 eth3 'vlan 10' 'vlan 10' host-sw1-v10 ping -c3 10.10.0.22
}
lab_3_1() {
  reach host-v10 10.20.0.1
  hop_count host-v10 2 10.20.0.1
}
lab_3_2() {
  reach host-v10-a 10.10.0.2
  reach host-v10-a 10.20.0.1
  hop_count host-v10-a 2 10.20.0.1
}
lab_3_3() {
  reach client 172.16.1.11
  reach instance-a 172.16.2.254

  on instance-a ip addr add 172.16.1.50/32 dev eth1
  reach client 172.16.1.50
  on instance-a ip addr del 172.16.1.50/32 dev eth1
  on instance-b ip addr add 172.16.1.50/32 dev eth1
  on instance-b arping -c2 -U -I eth1 172.16.1.50 >/dev/null 2>&1
  reach client 172.16.1.50

  local router a b mac_before mac_after
  router=$(pid_of vpc-router); a=$(pid_of instance-a); b=$(pid_of instance-b)
  sudo ip link add eni-test type veth peer name eni-test-br
  sudo ip link set eni-test-br netns "$router"
  sudo nsenter -t "$router" -n ip link set eni-test-br master br-subnet1
  sudo nsenter -t "$router" -n ip link set eni-test-br up
  sudo ip link set eni-test netns "$a"
  sudo nsenter -t "$a" -n ip addr add 172.16.1.200/24 dev eni-test
  sudo nsenter -t "$a" -n ip link set eni-test up
  mac_before=$(sudo nsenter -t "$a" -n ip -br link show eni-test | awk '{print $3}')
  reach client 172.16.1.200

  sudo nsenter -t "$a" -n ip link set eni-test netns "$b"
  sudo nsenter -t "$b" -n ip addr add 172.16.1.200/24 dev eni-test
  sudo nsenter -t "$b" -n ip link set eni-test up
  sudo nsenter -t "$b" -n arping -c2 -U -I eni-test 172.16.1.200 >/dev/null 2>&1
  mac_after=$(sudo nsenter -t "$b" -n ip -br link show eni-test | awk '{print $3}')
  if [ -n "$mac_before" ] && [ "$mac_before" = "$mac_after" ]; then ok "moved ENI keeps its MAC"; else bad "moved ENI keeps its MAC"; fi
  reach client 172.16.1.200
}

# ------------------------------------------------------------
# Phase 4
# ------------------------------------------------------------
# ttl_at <desc> <node> <iface> <ttl>: an echo request from host-a to host-b arrives with this TTL.
ttl_at() {
  local desc=$1 node=$2 iface=$3 want=$4 file
  file=$(mktemp)
  on "$node" timeout 6 tcpdump -c1 -v -n -i "$iface" 'icmp[icmptype] == icmp-echo' >"$file" 2>/dev/null &
  sleep 1
  on host-a ping -c2 10.2.0.20 >/dev/null 2>&1
  wait
  if grep -q "ttl $want," "$file"; then ok "$desc"; else bad "$desc"; sed 's/^/        /' "$file"; fi
  rm -f "$file"
}

lab_3_4() {
  unreachable host-a 10.2.0.20
  on r1 ip route add 10.2.0.0/24 via 10.0.12.2
  captures "with one route, the request reaches host-b" host-b eth1 'icmp[icmptype] == icmp-echo' 'echo request' host-a ping -c2 -W1 10.2.0.20
  unreachable host-a 10.2.0.20
  on r2 ip route add 10.1.0.0/24 via 10.0.12.1
  reach host-a 10.2.0.20
  hop_count host-a 3 10.2.0.20

  ttl_at "TTL 64 on host-a's link" r1 eth1 64
  ttl_at "TTL 63 between the routers" r2 eth1 63
  ttl_at "TTL 62 at host-b" host-b eth1 62
  mac=$(on r2 cat /sys/class/net/eth2/address)
  captures "host-b's frames come from r2's MAC address" host-b eth1 'icmp[icmptype] == icmp-echo' "$mac" host-a ping -c2 10.2.0.20

  on r1 ip route add blackhole 10.2.0.16/28
  unreachable host-a 10.2.0.20
  on r1 ip route del blackhole 10.2.0.16/28
  reach host-a 10.2.0.20

  on r1 ip route del 10.2.0.0/24
  on r1 ip route add default via 10.0.12.2
  reach host-a 10.2.0.20

  on r2 ip route add default via 10.0.12.1
  captures "a routing loop ends in ICMP time exceeded" host-a eth1 'icmp[icmptype] == icmp-timxceed' 'time exceeded' host-a ping -c2 -W1 10.9.9.9
}

lab_4_1() {
  lacks "vtysh starts without config warnings" router-a 'show version' "processing failure|Can't open"
  established router-a 1
  has_route router-a 172.16.0.0/24
  has_route router-b 192.168.1.0/24
  reach router-a 172.16.0.1 -I 192.168.1.1

  cfg router-a 'router bgp 65001' 'bgp ebgp-requires-policy'
  vt router-a 'clear bgp ipv4 unicast 10.0.0.2 soft' >/dev/null
  shows "RFC 8212 shows (Policy)" router-a 'show bgp summary' 'Policy'
  cfg router-a 'router bgp 65001' 'no bgp ebgp-requires-policy'
  vt router-a 'clear bgp ipv4 unicast 10.0.0.2' >/dev/null
  established router-a 1

  cfg router-a 'router bgp 65001' 'neighbor 10.0.0.2 remote-as 99999'
  sleep 3
  established router-a 0
  cfg router-a 'router bgp 65001' 'neighbor 10.0.0.2 remote-as 65002'
  established router-a 1

  cfg router-a 'ip route 172.16.0.0/24 blackhole'
  shows "a static route beats eBGP for the same prefix" router-a 'show ip route 172.16.0.0/24' 'Known via "static", distance 1.*best'
  unreachable router-a 172.16.0.1 -I 192.168.1.1
  cfg router-a 'no ip route 172.16.0.0/24 blackhole'
  shows "without it, the BGP route is selected again" router-a 'show ip route 172.16.0.0/24' 'Known via "bgp", distance 20.*best'
  reach router-a 172.16.0.1 -I 192.168.1.1
}
lab_4_2() {
  established router-c 2
  next_hop router-c 192.168.1.0/24 10.0.13.1
  reach router-c 192.168.1.1 -I 172.16.3.1

  cfg router-a 'route-map PREPEND-TO-C permit 10' 'set as-path prepend 65001 65001 65001' \
    'router bgp 65001' 'address-family ipv4 unicast' 'neighbor 10.0.13.2 route-map PREPEND-TO-C out'
  vt router-a 'clear bgp ipv4 unicast 10.0.13.2 soft out' >/dev/null
  next_hop router-c 192.168.1.0/24 10.0.23.1

  cfg router-c 'route-map PREFER-DIRECT permit 10' 'set local-preference 200' \
    'router bgp 65003' 'address-family ipv4 unicast' 'neighbor 10.0.13.1 route-map PREFER-DIRECT in'
  vt router-c 'clear bgp ipv4 unicast * soft in' >/dev/null
  next_hop router-c 192.168.1.0/24 10.0.13.1

  cfg router-a 'route-map TAG-ROUTES permit 10' 'set community 65001:100' \
    'router bgp 65001' 'address-family ipv4 unicast' 'neighbor 10.0.12.2 route-map TAG-ROUTES out'
  vt router-a 'clear bgp ipv4 unicast 10.0.12.2 soft out' >/dev/null
  cfg router-b 'bgp community-list standard MY-COMMUNITY permit 65001:100' \
    'route-map FILTER-BY-COMMUNITY permit 10' 'match community MY-COMMUNITY' 'route-map FILTER-BY-COMMUNITY deny 20' \
    'router bgp 65002' 'address-family ipv4 unicast' 'neighbor 10.0.23.2 route-map FILTER-BY-COMMUNITY out'
  vt router-b 'clear bgp ipv4 unicast 10.0.23.2 soft out' >/dev/null
  shows "tagged path passes the community filter" router-c 'show bgp ipv4 unicast 192.168.1.0/24' '65002 65001'
  cfg router-a 'router bgp 65001' 'address-family ipv4 unicast' 'no neighbor 10.0.12.2 route-map TAG-ROUTES out'
  vt router-a 'clear bgp ipv4 unicast 10.0.12.2 soft out' >/dev/null
  sleep 5
  lacks "untagged path is filtered" router-c 'show bgp ipv4 unicast 192.168.1.0/24' '65002 65001'
}
lab_4_2_med() {
  established router-c 2
  next_hop router-c 192.168.1.0/24 10.0.13.1
  cfg router-a 'route-map TO-C permit 10' 'set as-path prepend 65001' 'set metric 200' \
    'router bgp 65001' 'address-family ipv4 unicast' 'neighbor 10.0.13.2 route-map TO-C out'
  vt router-a 'clear bgp ipv4 unicast 10.0.13.2 soft out' >/dev/null
  sleep 3
  cfg router-c 'router bgp 65003' 'bgp always-compare-med'
  next_hop router-c 192.168.1.0/24 10.0.23.1
}
lab_4_3() {
  established rr1 4
  shows "reflected next hop is inaccessible" r1 'show bgp ipv4 unicast 192.168.13.0/24' 'inaccessible'
  no_route r1 192.168.13.0/24
  unreachable r1 192.168.13.1 -I 192.168.11.1

  cfg rr1 'router bgp 65000' 'address-family ipv4 unicast' \
    'neighbor 10.0.0.2 next-hop-self force' 'neighbor 10.0.0.6 next-hop-self force' \
    'neighbor 10.0.0.10 next-hop-self force' 'neighbor 10.0.0.14 next-hop-self force'
  vt rr1 'clear bgp ipv4 unicast * soft out' >/dev/null
  next_hop r1 192.168.13.0/24 10.0.0.1
  shows "reflected route has an originator ID" r1 'show bgp ipv4 unicast 192.168.13.0/24' 'Originator'
  reach r1 192.168.13.1 -I 192.168.11.1

  cfg rr1 'router bgp 65000' 'address-family ipv4 unicast' \
    'no neighbor 10.0.0.2 route-reflector-client' 'no neighbor 10.0.0.6 route-reflector-client' \
    'no neighbor 10.0.0.10 route-reflector-client' 'no neighbor 10.0.0.14 route-reflector-client'
  vt rr1 'clear bgp ipv4 unicast * soft' >/dev/null
  sleep 5
  shows "rr1 still has r3's prefix" rr1 'show bgp ipv4 unicast' '192.168.13.0/24'
  lacks "without reflection, r1 loses r3's prefix" r1 'show bgp ipv4 unicast' '192.168.13.0/24'
}
lab_4_4() {
  shows "OSPF neighbours are up" r1 'show ip ospf neighbor' 'Full'
  established r1 2
  shows "next hop is r3's loopback" r1 'show bgp ipv4 unicast 192.168.3.0/24' '10\.255\.0\.3 '
  reach r1 192.168.3.1 -I 192.168.1.1

  on r1 ip link set eth2 down
  sleep 3
  established r1 2
  reach r1 192.168.3.1 -I 192.168.1.1
  hop_count r1 2 -s 192.168.1.1 192.168.3.1
  on r1 ip link set eth2 up

  sleep 3
  cfg r1 'no router ospf'
  shows "without an IGP, the next hop is inaccessible" r1 'show bgp ipv4 unicast 192.168.3.0/24' 'inaccessible|% Network not in table'
  unreachable r1 192.168.3.1 -I 192.168.1.1
}

# answered_by <user> <server>: the anycast web page names the server that answered.
answered_by() {
  local user=$1 server=$2 i
  for i in $(seq 1 15); do
    on "$user" curl -s -m2 http://203.0.113.1:8000/ | grep -qx "$server" && { ok "$user reaches $server"; return; }
    sleep 2
  done
  bad "$user reaches $server"
}
lab_4_5() {
  established isp-a 2
  established isp-b 2
  answered_by user-a server1
  answered_by user-b server2
  next_hop isp-a 203.0.113.0/24 10.0.1.2
  shows "isp-a holds a longer path through isp-b" isp-a 'show bgp ipv4 unicast 203.0.113.0/24' '65020 65100'

  on server1 iptables -A INPUT -d 203.0.113.1 -j DROP
  expect_fail "a failed service with its route up loses traffic" user-a curl -s -m2 http://203.0.113.1:8000/
  next_hop isp-a 203.0.113.0/24 10.0.1.2
  answered_by user-b server2

  on server1 ip addr del 203.0.113.1/24 dev lo
  next_hop isp-a 203.0.113.0/24 10.0.12.2
  answered_by user-a server2
  shows "server1 receives the path to server2" server1 'show bgp ipv4 unicast neighbors 10.0.1.1 received-routes' '65010 65020 65100'
  lacks "loop prevention keeps it out of the BGP table" server1 'show bgp ipv4 unicast 203.0.113.0/24' '65020 65100'

  on server1 ip addr add 203.0.113.1/24 dev lo
  on server1 iptables -D INPUT -d 203.0.113.1 -j DROP
  next_hop isp-a 203.0.113.0/24 10.0.1.2
  answered_by user-a server1

  cfg server1 'route-map DRAIN permit 10' 'set as-path prepend 65100 65100' \
    'router bgp 65100' 'address-family ipv4 unicast' 'neighbor 10.0.1.1 route-map DRAIN out'
  vt server1 'clear bgp ipv4 unicast 10.0.1.1 soft out' >/dev/null
  next_hop isp-a 203.0.113.0/24 10.0.12.2
  answered_by user-a server2
  answered_by user-b server2

  cfg server1 'route-map DRAIN permit 10' 'no set as-path prepend 65100 65100' 'set as-path prepend 65100'
  vt server1 'clear bgp ipv4 unicast 10.0.1.1 soft out' >/dev/null
  shows "one prepend ties, and the older path wins" isp-a 'show bgp ipv4 unicast 203.0.113.0/24' 'best \(Older Path\)'
  next_hop isp-a 203.0.113.0/24 10.0.12.2
  vt isp-a 'clear bgp 10.0.12.2' >/dev/null
  next_hop isp-a 203.0.113.0/24 10.0.1.2
  answered_by user-a server1
}

# ------------------------------------------------------------
# Phase 5
# ------------------------------------------------------------
lab_5_1() {
  reach customer-router 10.1.1.2
  unreachable customer-router 10.1.2.2
  on customer-router ip route add 10.0.0.0/24 via 10.1.1.2
  on dx-crossconnect ip route add 10.0.0.0/24 via 10.1.2.2
  on aws-edge ip route add 10.0.0.0/24 via 10.1.3.2
  unreachable customer-router 10.0.0.10
  on vgw ip route add 10.1.1.0/30 via 10.1.3.1
  on aws-edge ip route add 10.1.1.0/30 via 10.1.2.1
  reach customer-router 10.0.0.10
}
lab_5_2() {
  established on-prem-router 1
  has_route on-prem-router 10.0.0.0/24
  has_route vpc-gateway 10.100.0.0/24
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  unreachable on-prem-router 10.0.0.10
  hop_count on-prem-router 3 -s 10.100.0.1 10.0.0.10
  expect_ok "web service answers on EC2" on-prem-router nc -zv -w2 -s 10.100.0.1 10.0.0.10 8000
  captures "dx-location sees VLAN 100" dx-location eth1 'vlan 100' 'vlan 100' on-prem-router ping -c3 -I 10.100.0.1 10.0.0.10
}
lab_5_3() {
  established on-prem-router 2
  shows "AWS side of the public VIF is AS 7224" on-prem-router 'show bgp summary' '198\.51\.100\.2 +4 +7224'
  has_route on-prem-router 52.92.0.0/20
  has_route on-prem-router 10.0.0.0/24
  reach on-prem-router 52.92.0.1 -I 203.0.113.1
  unreachable on-prem-router 52.92.0.1 -I 10.100.0.1
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  expect_ok "public service answers" on-prem-router nc -zv -w2 -s 203.0.113.1 52.92.0.1 8443
  has_route vgw 10.100.0.0/24
  no_route vgw 203.0.113.0/24
  has_route aws-public-svc 203.0.113.0/24
  no_route aws-public-svc 10.100.0.0/24
  shows "edge kept its own hostname" aws-edge 'show running-config' '^hostname aws-edge$'
  lacks "private prefix stays off the public VIF" aws-edge 'show bgp ipv4 unicast neighbors 198.51.100.1 received-routes' '10\.100\.0\.0/24'

  shows "same-Region route carries 7224:8100" on-prem-router 'show bgp ipv4 unicast 52.92.0.0/20' '7224:8100'
  shows "routes carry NO_EXPORT" on-prem-router 'show bgp ipv4 unicast 52.92.0.0/20' 'no-export'
  shows "same-continent route carries 7224:8200" on-prem-router 'show bgp ipv4 unicast 52.94.0.0/22' '7224:8200'

  cfg on-prem-router 'route-map SCOPE-OUT permit 10' 'set community 7224:9100' \
    'router bgp 65001' 'address-family ipv4 unicast' 'neighbor 198.51.100.2 route-map SCOPE-OUT out'
  vt on-prem-router 'clear bgp 198.51.100.2 soft out' >/dev/null
  shows "aws-edge sees the scope community" aws-edge 'show bgp ipv4 unicast 203.0.113.0/24' '7224:9100'

  cfg on-prem-router 'bgp community-list standard SAME-REGION permit 7224:8100' \
    'route-map ONLY-SAME-REGION permit 10' 'match community SAME-REGION' \
    'router bgp 65001' 'address-family ipv4 unicast' 'neighbor 198.51.100.2 route-map ONLY-SAME-REGION in'
  vt on-prem-router 'clear bgp 198.51.100.2 soft in' >/dev/null
  sleep 3
  has_route on-prem-router 52.92.0.0/20
  no_route on-prem-router 52.94.0.0/22

  cfg on-prem-router 'router bgp 65001' 'address-family ipv4 unicast' 'no neighbor 198.51.100.2 prefix-list PUBLIC-OUT out'
  vt on-prem-router 'clear bgp 198.51.100.2 soft out' >/dev/null
  shows "removing the filter leaks the private prefix" aws-edge 'show bgp ipv4 unicast neighbors 198.51.100.1 received-routes' '10\.100\.0\.0/24'
  lacks "aws-edge rejects the leaked prefix" aws-edge 'show bgp ipv4 unicast neighbors 198.51.100.1 routes' '10\.100\.0\.0/24'
}
lab_5_4() {
  established on-prem-router 1
  established tgw 4
  has_route on-prem-router 10.0.2.0/24
  has_route vpc-a-gw 10.100.0.0/22
  has_route vpc-a-gw 10.0.2.0/24
  reach on-prem-router 10.0.1.10 -I 10.100.0.1
  reach on-prem-router 10.0.2.10 -I 10.100.0.1
  reach on-prem-router 10.0.3.10 -I 10.100.0.1
  reach ec2-vpc-a 10.0.2.10

  cfg tgw 'ip prefix-list BLOCK-VPC-B deny 10.0.2.0/24' 'ip prefix-list BLOCK-VPC-B permit any' \
    'router bgp 64512' 'address-family ipv4 unicast' 'neighbor 10.200.1.2 prefix-list BLOCK-VPC-B out'
  vt tgw 'clear bgp 10.200.1.2 soft out' >/dev/null
  sleep 5
  unreachable ec2-vpc-a 10.0.2.10
  reach on-prem-router 10.0.2.10 -I 10.100.0.1
}

drop_primary() {
  on aws-edge-1 iptables -A INPUT -i eth1.100 -j DROP
  on aws-edge-1 iptables -A FORWARD -i eth1.100 -j DROP
  on aws-edge-1 iptables -A OUTPUT -o eth1.100 -j DROP
}
lab_5_5() {
  established on-prem-router 2
  bfd_up on-prem-router 2
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  next_hop vpc-gateway 10.100.0.0/22 10.200.0.1
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2

  time_failover on-prem-router 10.0.0.0/24 169.254.200.2 drop_primary
  next_hop on-prem-router 10.0.0.0/24 169.254.200.2
  next_hop vpc-gateway 10.100.0.0/22 10.200.0.5
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  on aws-edge-1 iptables -F
  established on-prem-router 2
  next_hop vpc-gateway 10.100.0.0/22 10.200.0.1

  cfg on-prem-router 'route-map BACKUP-OUT permit 10' 'set community 7224:7300'
  vt on-prem-router 'clear bgp ipv4 unicast 169.254.200.2 soft out' >/dev/null
  next_hop vpc-gateway 10.100.0.0/22 10.200.0.5

  cfg aws-edge-1 'router bgp 64512' 'address-family ipv4 unicast' 'neighbor 169.254.100.1 maximum-prefix 1'
  on on-prem-router ip addr add 10.100.1.1/24 dev lo
  cfg on-prem-router 'router bgp 65001' 'address-family ipv4 unicast' 'network 10.100.1.0/24'
  shows "going over the prefix limit drops the session" aws-edge-1 'show bgp summary' '169\.254\.100\.1.*Idle'
}
lab_5_5_timers() {
  established on-prem-router 2
  bfd_up on-prem-router 2
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2
  echo "  INFO  link down"
  time_failover on-prem-router 10.0.0.0/24 169.254.200.2 on aws-edge-1 ip link set eth1 down
  on aws-edge-1 ip link set eth1 up
  established on-prem-router 2
  bfd_up on-prem-router 2
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2

  cfg on-prem-router 'router bgp 65001' 'no neighbor 169.254.100.2 bfd'
  sleep 10
  established on-prem-router 2
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2
  shows "negotiated hold time is AWS's 90 seconds" on-prem-router 'show bgp neighbors 169.254.100.2' 'Hold time is 90 seconds'
  echo "  INFO  silent failure without BFD, waits for the hold timer"
  time_failover on-prem-router 10.0.0.0/24 169.254.200.2 drop_primary
  next_hop on-prem-router 10.0.0.0/24 169.254.200.2
}
lab_5_6() {
  reach external-client 10.0.2.20
  reach app-server 10.0.3.100
  expect_ok "DB port open before the security group rule" app-server nc -zv -w2 10.0.3.10 5432

  on db-primary ip addr del 10.0.3.100/32 dev eth1
  on db-standby ip addr add 10.0.3.100/32 dev eth1
  on db-standby arping -c2 -U -I eth1 10.0.3.100 >/dev/null 2>&1
  reach app-server 10.0.3.100

  local router primary standby
  router=$(pid_of vpc-router); primary=$(pid_of db-primary); standby=$(pid_of db-standby)
  sudo ip link add eni-db type veth peer name eni-db-br
  sudo ip link set eni-db-br netns "$router"
  sudo nsenter -t "$router" -n ip link set eni-db-br master br-db
  sudo nsenter -t "$router" -n ip link set eni-db-br up
  sudo ip link set eni-db netns "$primary"
  sudo nsenter -t "$primary" -n ip addr add 10.0.3.200/24 dev eni-db
  sudo nsenter -t "$primary" -n ip link set eni-db up
  reach app-server 10.0.3.200
  sudo nsenter -t "$primary" -n ip link set eni-db netns "$standby"
  sudo nsenter -t "$standby" -n ip addr add 10.0.3.200/24 dev eni-db
  sudo nsenter -t "$standby" -n ip link set eni-db up
  reach app-server 10.0.3.200

  on db-primary iptables -A INPUT -s 10.0.2.20 -p tcp --dport 5432 -j DROP
  reach app-server 10.0.3.10
  expect_fail "security group rule blocks the DB port" app-server nc -zv -w2 10.0.3.10 5432

  on app-server ip route add 10.0.1.50/32 via 10.0.2.10
  reach app-server 10.0.1.50
  on nat-instance iptables -A FORWARD -j DROP
  unreachable app-server 10.0.1.50
  on nat-instance iptables -D FORWARD -j DROP
  reach app-server 10.0.1.50
}
lab_5_7() {
  established on-prem-router 1
  established dxgw 3
  has_route on-prem-router 10.0.1.0/24
  has_route on-prem-router 10.0.2.0/24
  reach on-prem-router 10.0.1.10 -I 10.100.0.1
  reach on-prem-router 10.0.2.10 -I 10.100.0.1
  hop_count on-prem-router 3 -s 10.100.0.1 10.0.1.10
  next_hop dx-router 10.0.1.0/24 10.200.0.11
  next_hop vgw-east 10.100.0.0/24 10.200.0.1

  local file
  file=$(mktemp)
  on dxgw timeout 5 tcpdump -c1 -i eth1 -n icmp >"$file" 2>/dev/null &
  sleep 1
  on on-prem-router ping -c3 -I 10.100.0.1 10.0.1.10 >/dev/null 2>&1
  wait
  if grep -q ICMP "$file"; then bad "dxgw should not see traffic"; sed 's/^/        /' "$file"; else ok "dxgw sees no traffic"; fi
  rm -f "$file"

  no_route vgw-east 10.0.2.0/24
  unreachable ec2-east 10.0.2.10

  cfg dxgw 'no ip prefix-list ALLOWED-EAST' 'ip prefix-list ALLOWED-EAST permit 10.0.1.0/25'
  vt dxgw 'clear bgp ipv4 unicast 10.200.0.11 soft in' >/dev/null
  sleep 5
  no_route on-prem-router 10.0.1.0/24
  cfg dxgw 'no ip prefix-list ALLOWED-EAST' 'ip prefix-list ALLOWED-EAST permit 10.0.0.0/15 le 24'
  vt dxgw 'clear bgp ipv4 unicast 10.200.0.11 soft in' >/dev/null
  has_route on-prem-router 10.0.1.0/24

  on on-prem-router ip route add blackhole 10.0.0.0/8
  cfg on-prem-router 'router bgp 65001' 'address-family ipv4 unicast' 'network 10.0.0.0/8'
  has_route vgw-east 10.0.0.0/8
  reach ec2-east 10.0.2.10
  hop_count ec2-east 4 10.0.2.10
}
drop_dx() {
  on aws-edge iptables -A INPUT -i eth1.100 -j DROP
  on aws-edge iptables -A FORWARD -i eth1.100 -j DROP
  on aws-edge iptables -A OUTPUT -o eth1.100 -j DROP
}
lab_5_8() {
  established on-prem-router 2
  bfd_up on-prem-router 1
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2
  next_hop vgw 10.100.0.0/24 10.200.0.1
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  time_failover on-prem-router 10.0.0.0/24 169.254.50.2 drop_dx
  next_hop on-prem-router 10.0.0.0/24 169.254.50.2
  next_hop vgw 10.100.0.0/24 169.254.50.1
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  on aws-edge iptables -F
  established on-prem-router 2
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2
  next_hop vgw 10.100.0.0/24 10.200.0.1
}
lab_5_8_preference() {
  established on-prem-router 2
  cfg on-prem-router 'route-map DX-OUT permit 10' 'set as-path prepend 65001 65001 65001 65001' \
    'router bgp 65001' 'address-family ipv4 unicast' 'neighbor 169.254.100.2 route-map DX-OUT out'
  vt on-prem-router 'clear bgp ipv4 unicast 169.254.100.2 soft out' >/dev/null
  shows "prepending reaches vgw" vgw 'show bgp ipv4 unicast 10.100.0.0/24' '65001 65001 65001 65001'
  next_hop vgw 10.100.0.0/24 10.200.0.1

  on on-prem-router ip addr add 10.100.0.129/25 dev lo
  cfg on-prem-router 'ip prefix-list NOT-SPECIFIC deny 10.100.0.128/25' 'ip prefix-list NOT-SPECIFIC permit any' \
    'router bgp 65001' 'address-family ipv4 unicast' 'network 10.100.0.128/25' 'neighbor 169.254.100.2 prefix-list NOT-SPECIFIC out'
  next_hop vgw 10.100.0.128/25 169.254.50.1
  next_hop vgw 10.100.0.0/24 10.200.0.1
}
lab_5_9() {
  established on-prem-router 1
  has_route on-prem-router 10.0.0.0/24
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  cfg on-prem-router 'router bgp 65001' 'neighbor 169.254.100.2 password wrong-key'
  established on-prem-router 0
  reach on-prem-router 169.254.100.2
  cfg on-prem-router 'router bgp 65001' 'neighbor 169.254.100.2 password dx-lab-md5'
  established on-prem-router 1
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  local big=(ping -c2 -W1 -M do -s 8000 -I 10.100.0.1 10.0.0.10) out
  out=$(on on-prem-router "${big[@]}" 2>&1)
  if echo "$out" | grep -qi 'message too long'; then ok "8000-byte packet fails at MTU 1500"; else bad "8000-byte packet fails at MTU 1500"; echo "$out" | tail -3 | sed 's/^/        /'; fi
  on on-prem-router ip link set eth1 mtu 9001
  on on-prem-router ip link set eth1.100 mtu 9001
  on aws-edge ip link set eth1 mtu 9001
  on aws-edge ip link set eth1.100 mtu 9001
  on aws-edge ip link set eth2 mtu 9001
  on vgw ip link set eth1 mtu 9001

  out=$(on on-prem-router "${big[@]}" 2>&1)
  if echo "$out" | grep -qiE 'frag needed|message too long'; then ok "last hop reports that fragmentation is needed"; else bad "last hop reports that fragmentation is needed"; echo "$out" | tail -3 | sed 's/^/        /'; fi

  on vgw iptables -A OUTPUT -p icmp --icmp-type fragmentation-needed -j DROP
  on on-prem-router ip route flush cache
  out=$(on on-prem-router "${big[@]}" 2>&1)
  if echo "$out" | grep -q '100% packet loss' && ! echo "$out" | grep -qi 'frag needed'; then ok "filtered ICMP gives a silent black hole"; else bad "filtered ICMP gives a silent black hole"; echo "$out" | tail -3 | sed 's/^/        /'; fi
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  on vgw ip link set eth2 mtu 9001
  on ec2 ip link set eth1 mtu 9001
  expect_ok "jumbo frames work end to end" on-prem-router "${big[@]}"
}
lab_5_10() {
  shows "IPv4 session is up" on-prem-router 'show bgp ipv4 unicast summary' '169\.254\.100\.2 .* 00:'
  shows "IPv6 session is up" on-prem-router 'show bgp ipv6 unicast summary' '2001:db8:100::2'
  shows "IPv6 route is learned" on-prem-router 'show ipv6 route bgp' '2001:db8:b::/64'
  shows "IPv4 route is learned" on-prem-router 'show ip route bgp' '10\.0\.0\.0/24'
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  reach on-prem-router 2001:db8:b::10 -6 -I 2001:db8:a::1

  cfg on-prem-router 'router bgp 65001' 'no neighbor 2001:db8:100::2'
  sleep 3
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
  unreachable on-prem-router 2001:db8:b::10 -6 -I 2001:db8:a::1
}

# ------------------------------------------------------------
# Phase 6
# ------------------------------------------------------------
lab_6_1() {
  established on-prem-router 2
  has_route on-prem-router 10.0.0.0/24
  next_hop on-prem-router 10.0.0.0/24 169.254.10.2
  next_hop on-prem-router 10.0.0.0/24 169.254.20.2
  next_hop vpc-gw 10.100.0.0/24 10.200.0.1
  next_hop vpc-gw 10.100.0.0/24 10.200.1.1
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  local a0 b0 a1 b1
  a0=$(on on-prem-router cat /sys/class/net/eth1.100/statistics/tx_bytes)
  b0=$(on on-prem-router cat /sys/class/net/eth2.100/statistics/tx_bytes)
  expect_ok "iperf3 runs" on-prem-router iperf3 -c 10.0.0.10 -B 10.100.0.1 -t 3 -P 8
  a1=$(on on-prem-router cat /sys/class/net/eth1.100/statistics/tx_bytes)
  b1=$(on on-prem-router cat /sys/class/net/eth2.100/statistics/tx_bytes)
  echo "  INFO  path A $(((a1 - a0) / 1048576)) MiB, path B $(((b1 - b0) / 1048576)) MiB"
  if [ $((a1 - a0)) -gt 1000000 ] && [ $((b1 - b0)) -gt 1000000 ]; then ok "traffic uses both paths"; else bad "traffic uses both paths"; fi

  on aws-edge-1 ip link set eth1 down
  sleep 5
  if [ "$(vt on-prem-router 'show ip route 10.0.0.0/24' | grep -c '\* 169\.')" = 1 ]; then ok "one next hop left after a failure"; else bad "one next hop left after a failure"; fi
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
}
lab_6_2() {
  reach on-prem-host 10.0.0.10
  expect_ok "HTB classes exist" on-prem-router tc class show dev eth2 classid 1:10

  local bulk ef sent
  bulk=$(mktemp); ef=$(mktemp)
  on on-prem-host iperf3 -c 10.0.0.10 -p 5201 -t 8 -b 100M >"$bulk" 2>&1 &
  sleep 1
  on on-prem-host iperf3 -c 10.0.0.10 -p 5202 -t 4 -u -b 5M -S 0xb8 >"$ef" 2>&1
  wait
  grep receiver "$bulk" | tail -1 | sed 's/^/  INFO  bulk: /'
  grep receiver "$ef" | tail -1 | sed 's/^/  INFO  EF: /'
  if grep receiver "$ef" | grep -q '(0%)'; then ok "EF traffic has no loss during congestion"; else bad "EF traffic has no loss during congestion"; fi
  sent=$(on on-prem-router tc -s class show dev eth2 | grep -A1 'class htb 1:10' | grep -oE 'Sent [0-9]+' | cut -d' ' -f2)
  if [ "${sent:-0}" -gt 1000000 ]; then ok "EF class carried the traffic"; else bad "EF class carried the traffic"; fi
  rm -f "$bulk" "$ef"
}
lab_6_3() {
  established on-prem-router 0
  shows "fault 1: wrong ASN keeps the session down" on-prem-router 'show bgp summary' '99999.*(Active|Idle|Connect)'
  cfg on-prem-router 'router bgp 65001' 'neighbor 169.254.100.2 remote-as 64512'
  established on-prem-router 1

  shows "fault 2: session up but (Policy)" aws-edge 'show bgp summary' '169\.254\.100\.1.*Policy'
  no_route on-prem-router 10.0.0.0/24
  no_route aws-edge 10.100.0.0/24
  cfg aws-edge 'router bgp 64512' 'no bgp ebgp-requires-policy'
  vt aws-edge 'clear bgp ipv4 unicast 169.254.100.1 soft' >/dev/null
  has_route aws-edge 10.100.0.0/24

  no_route aws-edge 10.0.0.0/24
  no_route on-prem-router 10.0.0.0/24
  cfg vpc-gw 'router bgp 64512' 'address-family ipv4 unicast' 'no network 10.0.0.0/16' 'network 10.0.0.0/24'
  has_route on-prem-router 10.0.0.0/24
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  on aws-edge sysctl -w net.ipv4.ip_forward=0 >/dev/null
  unreachable on-prem-router 10.0.0.10 -I 10.100.0.1
}
lab_6_4() {
  reach client 10.0.3.100
  on appliance-active ip addr del 10.0.3.100/32 dev eth1
  on appliance-standby ip addr add 10.0.3.100/32 dev eth1
  on appliance-standby arping -c2 -U -I eth1 10.0.3.100 >/dev/null 2>&1
  reach client 10.0.3.100

  expect_ok "web ENI allows port 8000" client nc -zv -w2 10.0.0.30 8000
  expect_fail "web ENI blocks port 3306" client nc -zv -w2 10.0.0.30 3306
  expect_fail "db ENI blocks the mgmt subnet" client nc -zv -w2 10.0.2.30 3306
  expect_ok "db ENI allows the app subnet" shared-eni-host nc -zv -w2 10.0.2.30 3306

  local ip
  for ip in 51 52 53 54; do reach client "10.0.1.$ip"; done
  on shared-eni-host ip addr del 10.0.1.54/32 dev eth1
  on vpc-router ip neigh flush to 10.0.1.54
  unreachable client 10.0.1.54

  for ip in 61 62 63; do reach client "10.0.1.$ip"; done
  captures "pod traffic is VLAN-tagged" eni-trunk-host eth1 'vlan 101' 'vlan 101.*10.0.1.61' client ping -c3 10.0.1.61
  captures "pod replies are VLAN-tagged" eni-trunk-host eth1 'vlan 101' 'vlan 101.*10.0.1.61 > ' client ping -c3 10.0.1.61
}
lab_6_5() {
  established on-prem-router 2
  bfd_up on-prem-router 2
  expect_ok "LACP has two active members" on-prem-router sh -c "grep -A3 'Slave Interface' /proc/net/bonding/bond0 | grep -c 'MII Status: up' | grep -qx 2"
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2
  next_hop vgw 10.100.0.0/24 10.200.0.1
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  on edge-loc1 ip link set eth1 down
  sleep 3
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2
  reach on-prem-router 10.0.0.10 -I 10.100.0.1

  on on-prem-router ip link set bond0 down
  on on-prem-router ip link set bond0 type bond min_links 2
  on on-prem-router ip link set bond0 up
  next_hop on-prem-router 10.0.0.0/24 169.254.200.2
  on on-prem-router ip link set bond0 down
  on on-prem-router ip link set bond0 type bond min_links 1
  on on-prem-router ip link set bond0 up
  on edge-loc1 ip link set eth1 up
  established on-prem-router 2
  next_hop on-prem-router 10.0.0.0/24 169.254.100.2

  on edge-loc1 ip link set eth1 down
  on edge-loc1 ip link set eth2 down
  next_hop on-prem-router 10.0.0.0/24 169.254.200.2
  next_hop vgw 10.100.0.0/24 10.200.0.5
  reach on-prem-router 10.0.0.10 -I 10.100.0.1
}

# ------------------------------------------------------------
# Phase 7
# ------------------------------------------------------------
# answers <desc> <node> <url> <pattern>: an HTTP request returns a line matching the pattern.
answers() {
  local desc=$1 node=$2 url=$3 pattern=$4 i
  for i in $(seq 1 10); do
    on "$node" curl -s -m3 "$url" | grep -qE "$pattern" && { ok "$desc"; return; }
    sleep 2
  done
  bad "$desc"
}

lab_7_1() {
  expect_fail "the check on the private ENI blocks the request" private-host curl -s -m3 http://198.51.100.10/
  on vpc-router iptables -F ENI-PRIVATE
  answers "with the check off, the internet sees the NAT address" private-host http://198.51.100.10/ 'sees you as 10\.0\.1\.10$'

  on nat-instance iptables -t nat -D POSTROUTING -o eth1 -j MASQUERADE
  expect_fail "without NAT, the public ENI's check drops private-host's address" private-host curl -s -m3 http://198.51.100.10/
  on vpc-router iptables -F ENI-PUBLIC
  expect_fail "with both checks off, the reply can't return to a private address" private-host curl -s -m3 http://198.51.100.10/
  on nat-instance iptables -t nat -A POSTROUTING -o eth1 -j MASQUERADE
  on vpc-router iptables -A ENI-PUBLIC -i eth1 ! -s 10.0.1.10 -j DROP
  on vpc-router iptables -A ENI-PUBLIC -o eth1 ! -d 10.0.1.10 -j DROP
  answers "NAT restored" private-host http://198.51.100.10/ 'sees you as 10\.0\.1\.10$'

  on nat-instance sysctl -w net.ipv4.ip_forward=0 >/dev/null
  expect_fail "without forwarding, nat-instance drops the request" private-host curl -s -m3 http://198.51.100.10/
  on nat-instance sysctl -w net.ipv4.ip_forward=1 >/dev/null

  answers "admin reaches the public ENI" admin http://10.0.1.10:8000/ 'nat-instance sees you as 10\.0\.3\.30'
  expect_fail "admin can't reach the private ENI: the reply leaves eth1" admin curl -s -m3 http://10.0.2.10:8000/
  expect_ok "the reply to admin routes out eth1" nat-instance sh -c "ip route get 10.0.3.30 from 10.0.2.10 | grep -q 'dev eth1'"
  on nat-instance ip rule add from 10.0.2.10 table 102
  on nat-instance ip route add default via 10.0.2.1 dev eth2 table 102
  answers "a policy route sends the reply out eth2" admin http://10.0.2.10:8000/ 'nat-instance sees you as 10\.0\.3\.30'
}

lab_7_2() {
  shows "r1 and r2 are PIM neighbours" r2 'show ip pim neighbor' '10\.0\.12\.1'
  on rcv1 sh -c "python3 -u /mcast.py recv 239.1.1.1 5000 10.2.0.11 >/tmp/rx.log 2>&1 &"
  shows "r2 learned rcv1's membership" r2 'show ip igmp groups' '239\.1\.1\.1'
  on sender sh -c "python3 /mcast.py send 239.1.1.1 5000 >/dev/null 2>&1 &"
  expect_ok "rcv1 receives the stream" rcv1 sh -c "sleep 6; grep -q 'from 10.1.0.10' /tmp/rx.log"
  shows "r1 has (S,G) state" r1 'show ip mroute' '10\.1\.0\.10 +239\.1\.1\.1'
  shows "r2 has (S,G) state" r2 'show ip mroute' '10\.1\.0\.10 +239\.1\.1\.1'
  expect_ok "sw has an MDB entry for the group" sw sh -c "bridge mdb show | grep -q 239.1.1.1"
  expect_ok "sw has heard r2's IGMP queries" sw sh -c "for i in \$(seq 1 30); do ip -d link show br0 | grep -q 'querier_ipv4_addr 10.2.0.1' && exit 0; sleep 1; done; exit 1"
  sleep 12   # sw keeps flooding for one query response time after it first hears the querier
  expect_fail "with snooping on, bystander gets nothing" bystander sh -c "timeout 4 tcpdump -c1 -n -i eth1 udp port 5000 2>/dev/null | grep -q UDP"
  on sw ip link set br0 type bridge mcast_snooping 0
  expect_ok "with snooping off, bystander gets the stream" bystander sh -c "timeout 4 tcpdump -c1 -n -i eth1 udp port 5000 2>/dev/null | grep -q UDP"
  on sw ip link set br0 type bridge mcast_snooping 1
  on rcv1 pkill -f mcast.py
  sleep 12
  expect_fail "after the last member leaves, the stream stops crossing r1-r2" r1 sh -c "timeout 4 tcpdump -c1 -n -i eth2 udp port 5000 2>/dev/null | grep -q UDP"
}

# ecmp_paths <node> <prefix> <count>: the route has this many next hops.
ecmp_paths() {
  local node=$1 prefix=$2 want=$3 have i
  for i in $(seq 1 15); do
    have=$(vt "$node" "show ip route $prefix" | grep -c ', via ')
    [ "$have" = "$want" ] && { ok "$node has $want paths to $prefix"; return; }
    sleep 2
  done
  bad "$node has $have paths to $prefix, expected $want"
}

lab_7_3() {
  answers "the L2 service IP lands on node1" client http://10.10.0.200:8080/ '^node1 '
  on node1 ip addr del 10.10.0.200/32 dev eth1
  on node2 ip addr add 10.10.0.200/32 dev eth1
  on node2 python3 /garp.py eth1 10.10.0.200
  answers "after the gratuitous ARP, node2 answers" client http://10.10.0.200:8080/ '^node2 '

  established router 3
  ecmp_paths router 192.0.2.10/32 3
  expect_ok "connections spread across nodes" client sh -c \
    "for i in \$(seq 1 15); do curl -s -m2 http://192.0.2.10:8080/; done | cut -d' ' -f1 | sort -u | wc -l | grep -qE '^ *[23]\$'"
  cfg node3 'router bgp 64501' 'address-family ipv4 unicast' 'no network 192.0.2.10/32'
  ecmp_paths router 192.0.2.10/32 2
  expect_fail "node3 gets no more connections" client sh -c \
    "for i in \$(seq 1 15); do curl -s -m2 http://192.0.2.10:8080/; done | grep -q '^node3 '"
}

# ------------------------------------------------------------
# Run
# ------------------------------------------------------------
[[ 1.1 =~ $FILTER ]] && new_bridge bridge1
lab 1.1 phase1 lab1.1-first-topology.clab.yml lab1-1-first-topology lab_1_1
sudo ip link del bridge1 2>/dev/null
[[ 1.2 =~ $FILTER ]] && new_bridge sw1
lab 1.2 phase1 lab1.2-l2-connectivity.clab.yml lab1-2-l2-connectivity lab_1_2
sudo ip link del sw1 2>/dev/null
lab 2.1 phase2 lab2.1-vlans.clab.yml lab2-1-vlans lab_2_1
lab 2.2 phase2 lab2.2-trunking.clab.yml lab2-2-trunking lab_2_2
lab 3.1 phase3 lab3.1-intervlan.clab.yml lab3-1-intervlan lab_3_1
lab 3.2 phase3 lab3.2-svi.clab.yml lab3-2-svi lab_3_2
lab 3.3 phase3 lab3.3-eni.clab.yml lab3-3-eni lab_3_3
lab 3.4 phase3 lab3.4-two-routers.clab.yml lab3-4-two-routers lab_3_4
lab 4.1 phase4 lab4.1-bgp-basic.clab.yml lab4-1-bgp-basic lab_4_1
lab 4.2 phase4 lab4.2-bgp-attributes.clab.yml lab4-2-bgp-attributes lab_4_2
lab 4.2 phase4 lab4.2-bgp-attributes.clab.yml lab4-2-bgp-attributes lab_4_2_med
lab 4.3 phase4 lab4.3-ibgp-rr.clab.yml lab4-3-ibgp-rr lab_4_3
lab 4.4 phase4 lab4.4-ospf-ibgp.clab.yml lab4-4-ospf-ibgp lab_4_4
lab 4.5 phase4 lab4.5-anycast.clab.yml lab4-5-anycast lab_4_5
lab 5.1 phase5 lab5.1-dx-overview.clab.yml lab5-1-dx-overview lab_5_1
lab 5.2 phase5 lab5.2-private-vif.clab.yml lab5-2-private-vif lab_5_2
lab 5.3 phase5 lab5.3-public-vif.clab.yml lab5-3-public-vif lab_5_3
lab 5.4 phase5 lab5.4-transit-vif.clab.yml lab5-4-transit-vif lab_5_4
lab 5.5 phase5 lab5.5-dx-advanced.clab.yml lab5-5-dx-advanced lab_5_5
lab 5.5 phase5 lab5.5-dx-advanced.clab.yml lab5-5-dx-advanced lab_5_5_timers
lab 5.6 phase5 lab5.6-eni-vpc.clab.yml lab5-6-eni-vpc lab_5_6
lab 5.7 phase5 lab5.7-dx-gateway.clab.yml lab5-7-dx-gateway lab_5_7
lab 5.8 phase5 lab5.8-vpn-backup.clab.yml lab5-8-vpn-backup lab_5_8
lab 5.8 phase5 lab5.8-vpn-backup.clab.yml lab5-8-vpn-backup lab_5_8_preference
lab 5.9 phase5 lab5.9-vif-security-mtu.clab.yml lab5-9-vif-security-mtu lab_5_9
lab 5.10 phase5 lab5.10-ipv6-vif.clab.yml lab5-10-ipv6-vif lab_5_10
lab 6.1 phase6 lab6.1-ecmp.clab.yml lab6-1-ecmp lab_6_1
lab 6.2 phase6 lab6.2-qos.clab.yml lab6-2-qos lab_6_2
lab 6.3 phase6 lab6.3-troubleshooting.clab.yml lab6-3-troubleshoot lab_6_3
lab 6.4 phase6 lab6.4-advanced-eni.clab.yml lab6-4-adv-eni lab_6_4
lab 6.5 phase6 lab6.5-resiliency.clab.yml lab6-5-resiliency lab_6_5
lab 7.1 phase7 lab7.1-nat-instance.clab.yml lab7-1-nat-instance lab_7_1
lab 7.2 phase7 lab7.2-multicast.clab.yml lab7-2-multicast lab_7_2
lab 7.3 phase7 lab7.3-metallb.clab.yml lab7-3-metallb lab_7_3

echo
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
