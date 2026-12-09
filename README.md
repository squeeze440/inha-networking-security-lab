# INHA Networking Security — Kathará Lab

Kathará network-emulation lab for the Networking Security (NS-4) course at INHA University Tashkent.

## Topology
- OpenWrt firewall — inter-VLAN routing, DHCP, NAT, port-forwards
- Open vSwitch — 802.1Q VLANs (servers / users / admin / NAC)
- Suricata inline IDS + EveBox
- nginx HTTPS web server (self-signed RSA-3072 / SHA-384)
- FreeRADIUS 802.1X NAC, authenticating against MariaDB / daloRADIUS

## Post-quantum NAC (CNSA 2.0)
The NAC authentication is upgraded to EAP-TTLS over TLS 1.3 using post-quantum crypto:
**ML-DSA-87** certificates, **ML-KEM-1024** key exchange, `TLS_AES_256_GCM_SHA384`.
Setup: `shared/pq-radius.sh` (RADIUS side) and `shared/pq-nacclient.sh` (supplicant side).

Verify on the nacclient:
```
wpa_cli -p /run/wpa_supplicant -i eth0 status
```

## Run
```
kathara lstart
```

## Notes
Replace the `<YOUR_...>` placeholders with your own WireGuard key and daloRADIUS DB
password. The daloRADIUS stack (MariaDB + web UI) runs separately via docker compose.
