#!/bin/bash
set -e
cd /etc/freeradius/3.0/certs
mkdir -p cnsa2 && cd cnsa2

# ML-DSA-87 CA
openssl genpkey -algorithm ML-DSA-87 -out ca.key
openssl req -new -x509 -key ca.key -out ca.crt -days 365 \
  -subj "/CN=Kathara CNSA2 CA" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"

# ML-DSA-87 server cert
openssl genpkey -algorithm ML-DSA-87 -out server.key
openssl req -new -key server.key -out server.csr -subj "/CN=radius.kathara.lab"
cat > server.ext <<'EOF'
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=DNS:radius.kathara.lab,IP:10.34.50.2
EOF
openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out server.crt -days 365 -extfile server.ext

chown root:freerad server.key; chmod 640 server.key
chmod 600 ca.key; chmod 644 ca.crt server.crt
cp ca.crt /shared/radius-cnsa2-ca.crt
echo "--- cert alg ---"; openssl x509 -in server.crt -noout -text | grep -E 'Signature Algorithm|Public Key Algorithm' | head -2

# EAP -> TTLS with the CNSA2 certs, TLS 1.3
E=/etc/freeradius/3.0/mods-available/eap
[ -f "$E.backup" ] || cp "$E" "$E.backup"
sed -i '0,/default_eap_type = md5/s//default_eap_type = ttls/' "$E"
sed -i 's|^\([[:space:]]*\)private_key_file = .*|\1private_key_file = ${certdir}/cnsa2/server.key|' "$E"
sed -i 's|^\([[:space:]]*\)certificate_file = .*|\1certificate_file = ${certdir}/cnsa2/server.crt|' "$E"
sed -i 's|^\([[:space:]]*\)ca_file = .*|\1ca_file = ${certdir}/cnsa2/ca.crt|' "$E"
sed -i 's|^\([[:space:]]*\)private_key_password = .*|\1# private_key_password = whatever|' "$E"
sed -i 's|^\([[:space:]]*\)tls_min_version = .*|\1tls_min_version = "1.3"|' "$E"
sed -i 's|^\([[:space:]]*\)tls_max_version = .*|\1tls_max_version = "1.3"|' "$E"

# CNSA 2.0 OpenSSL profile
cat > /etc/freeradius/cnsa2-openssl.cnf <<'EOF'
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

# restart FreeRADIUS under the CNSA2 OpenSSL profile
pkill -x freeradius 2>/dev/null || true
sleep 1
echo "--- freeradius -XC ---"
OPENSSL_CONF=/etc/freeradius/cnsa2-openssl.cnf freeradius -XC 2>&1 | tail -4
OPENSSL_CONF=/etc/freeradius/cnsa2-openssl.cnf freeradius -f >/tmp/radius-cnsa2.log 2>&1 &
sleep 3
echo "--- freeradius running? ---"; pgrep -af freeradius | head -1
