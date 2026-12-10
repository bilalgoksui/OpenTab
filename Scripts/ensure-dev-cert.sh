#!/usr/bin/env bash
set -euo pipefail

# Stable self-signed code-signing identity so Accessibility TCC survives rebuilds.
# Ad-hoc (`codesign -s -`) binds TCC to the binary hash; every build looks like a new app.

CERT_NAME="${OPENTAB_SIGN_IDENTITY:-OpenTab Developer}"
SUPPORT="$HOME/Library/Application Support/OpenTab/signing"
KEYCHAIN="${HOME}/Library/Keychains/login.keychain-db"

mkdir -p "$SUPPORT"

if security find-identity -v -p codesigning 2>/dev/null | grep -F -q "$CERT_NAME"; then
  echo "$CERT_NAME"
  exit 0
fi

echo "==> Creating code-signing certificate: $CERT_NAME" >&2

openssl genrsa -out "$SUPPORT/opentab.key" 2048 >/dev/null 2>&1
openssl req -new -x509 -key "$SUPPORT/opentab.key" -out "$SUPPORT/opentab.crt" -days 3650 \
  -subj "/CN=${CERT_NAME}/O=OpenTab/C=US" \
  -addext "extendedKeyUsage=codeSigning" \
  -addext "keyUsage=critical,digitalSignature"

# OpenSSL 3 needs -legacy for a p12 that `security` can read; macOS LibreSSL has no such flag.
P12_ARGS=(-export -out "$SUPPORT/opentab.p12" -inkey "$SUPPORT/opentab.key" -in "$SUPPORT/opentab.crt" \
  -name "$CERT_NAME" -passout pass:opentab)
openssl pkcs12 "${P12_ARGS[@]}" -legacy 2>/dev/null || openssl pkcs12 "${P12_ARGS[@]}"

security import "$SUPPORT/opentab.p12" -k "$KEYCHAIN" -P opentab \
  -A -T /usr/bin/codesign -T /usr/bin/security >/dev/null

security add-trusted-cert -d -r unspecified -p codeSign -k "$KEYCHAIN" "$SUPPORT/opentab.crt" >/dev/null 2>&1 || true
security add-trusted-cert -d -r trustRoot -p codeSign -k "$KEYCHAIN" "$SUPPORT/opentab.crt" >/dev/null 2>&1 || true

# Allow codesign to use the key without a GUI prompt.
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "" "$KEYCHAIN" >/dev/null 2>&1 || true

if ! security find-identity -v -p codesigning 2>/dev/null | grep -F -q "$CERT_NAME"; then
  echo "Failed to install $CERT_NAME" >&2
  exit 1
fi

echo "$CERT_NAME"
