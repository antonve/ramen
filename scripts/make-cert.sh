#!/usr/bin/env bash
set -euo pipefail

umask 077
S="${RAMEN_SIGNING_DIR:-$HOME/.config/ramen/signing}"
mkdir -p "$S"
chmod 700 "$S"

if [ -e "$S/ramen-dev.p12" ] || [ -e "$S/ramen-dev.passphrase" ]; then
    echo "Signing files already exist in $S; reuse the shared identity from 1Password instead." >&2
    exit 1
fi

identities="$(security find-identity -p codesigning)"
if [[ "$identities" == *'"Ramen Dev"'* ]]; then
    echo "Signing identity \"Ramen Dev\" already exists in keychain; reuse the shared identity from 1Password instead." >&2
    exit 1
fi

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

/usr/bin/openssl rand -base64 24 > "$T/ramen-dev.passphrase"

cat > "$T/cert.cnf" <<'EOF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = Ramen Dev
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
subjectKeyIdentifier = hash
EOF

/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes \
    -keyout "$T/key.pem" -out "$T/cert.pem" \
    -days 3650 -config "$T/cert.cnf"

/usr/bin/openssl pkcs12 -export \
    -inkey "$T/key.pem" -in "$T/cert.pem" \
    -name "Ramen Dev" -out "$T/ramen-dev.p12" \
    -passout file:"$T/ramen-dev.passphrase"

# Move into place only after export succeeds, so a failed run leaves nothing behind.
mv "$T/ramen-dev.p12" "$T/ramen-dev.passphrase" "$S/"
chmod 600 "$S/ramen-dev.p12" "$S/ramen-dev.passphrase"

echo "Created signing identity in $S:"
echo "  $S/ramen-dev.p12"
echo "  $S/ramen-dev.passphrase"
echo "Store both files in 1Password and copy them to this directory on each Mac."
