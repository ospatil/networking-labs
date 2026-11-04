# FAULTS.md — Answer key for Lab 6.3 fault injection scenarios
# ============================================================
#
# FAULT 1 — Wrong remote-as on on-prem-router
#   File: configs/on-prem-broken.conf
#   Broken line:  neighbor 169.254.100.2 remote-as 99999
#   Fixed line:   neighbor 169.254.100.2 remote-as 64512
#   Symptom: BGP never reaches Established; show bgp summary shows Active or Idle
#
# FAULT 2 — eBGP policy required on aws-edge (RFC 8212)
#   File: configs/aws-edge-broken.conf
#   Missing line under router bgp: no bgp ebgp-requires-policy
#   Better real-world fix: apply inbound and outbound route-maps to the peer
#   Symptom: BGP Established, but the peer's PfxRcd and PfxSnt show (Policy)
#   and no routes are exchanged
#
# FAULT 3 — network statement for a prefix not in the RIB on vpc-gw
#   File: configs/vpc-gw-broken.conf
#   Broken line:  network 10.0.0.0/16  (the connected route on eth2 is a /24)
#   Fixed line:   network 10.0.0.0/24
#   Symptom: BGP session up, aws-edge receives no VPC prefix from vpc-gw
#
# FAULT 4 — ip_forward disabled on aws-edge (BONUS — not pre-injected)
#   Unlike faults 1-3, this one is NOT broken in the deployed topology.
#   The exec section enables ip_forward. To practice this fault, manually
#   disable it after deploy:
#     docker exec clab-lab6-3-troubleshoot-aws-edge sysctl -w net.ipv4.ip_forward=0
#   Symptom: BGP works, routes installed everywhere, but ping through aws-edge fails
#   Fix: sysctl -w net.ipv4.ip_forward=1
#
# After fixing everything, test from the on-prem network, not the peering address:
#   docker exec clab-lab6-3-troubleshoot-on-prem-router ping -c3 -I 10.100.0.1 10.0.0.10
