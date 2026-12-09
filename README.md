# networking security kathara lab

kathara lab for the networking security (NS-4) course at inha.

## whats inside
- openwrt firewall - inter-vlan routing, dhcp, nat, port forwards
- open vswitch 802.1q vlans (servers / users / admin / nac)
- suricata inline ids + evebox
- nginx https webserver, self-signed rsa-3072 cert
- freeradius 802.1x nac, users pulled from mariadb (daloradius)

## post-quantum nac
802.1x auth runs over eap-ttls / tls 1.3 with post-quantum crypto - ml-dsa-87
certs and ml-kem-1024 key exchange. setup is in shared/pq-radius.sh and
shared/pq-nacclient.sh.

check it on the nacclient:

    wpa_cli -p /run/wpa_supplicant -i eth0 status

## run

    kathara lstart

## notes
set your own wireguard key and daloradius db password where it says <YOUR_...>.
daloradius (mariadb + web ui) runs on its own with docker compose.
