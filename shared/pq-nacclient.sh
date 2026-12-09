#!/bin/bash
# CNSA 2.0 OpenSSL profile
cat > /etc/cnsa2-openssl.cnf <<'EOF'
openssl_conf = openssl_init
[openssl_init]
ssl_conf = ssl_configuration
[ssl_configuration]
system_default = tls_configuration
[tls_configuration]
MinProtocol = TLSv1.3
MaxProtocol = TLSv1.3
Groups = MLKEM1024
SignatureAlgorithms = mldsa87
Ciphersuites = TLS_AES_256_GCM_SHA384
EOF

# wpa_supplicant EAP-TTLS (inner PAP) against the SQL user, validating the ML-DSA CA
cat > /etc/wpa_supplicant-cnsa2.conf <<'EOF'
ctrl_interface=/run/wpa_supplicant
ap_scan=0

network={
    key_mgmt=IEEE8021X
    eap=TTLS
    anonymous_identity="anonymous"
    identity="nacstudent"
    password="Student123"
    ca_cert="/shared/radius-cnsa2-ca.crt"
    domain_match="radius.kathara.lab"
    phase1="tls_disable_tlsv1_0=1 tls_disable_tlsv1_1=1 tls_disable_tlsv1_2=1 tls_disable_tlsv1_3=0"
    phase2="auth=PAP"
    eapol_flags=0
}
EOF
chmod 600 /etc/wpa_supplicant-cnsa2.conf

pkill -x wpa_supplicant 2>/dev/null || true
sleep 1
mkdir -p /run/wpa_supplicant
ip link set eth0 up
ip -4 addr flush dev eth0

OPENSSL_CONF=/etc/cnsa2-openssl.cnf wpa_supplicant -B -D wired -i eth0 \
  -c /etc/wpa_supplicant-cnsa2.conf -f /tmp/wpa-cnsa2.log -dd

sleep 7
echo "--- auth state ---"
wpa_cli -p /run/wpa_supplicant -i eth0 status 2>/dev/null | grep -iE "wpa_state|EAP state|suppPortStatus|selectedMethod|eap_tls_version|TLS cipher|Phase2"
# get a DHCP lease so ip_address shows (port opens after auth)
timeout 15 dhclient -v eth0 >/tmp/nac-dhcp.log 2>&1 || true
sleep 2
echo "=== FINAL STATUS (the 2-point proof) ==="
wpa_cli -p /run/wpa_supplicant -i eth0 status
