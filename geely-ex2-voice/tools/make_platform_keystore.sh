#!/usr/bin/env bash
# Converts keys/platform.pk8 + keys/platform.x509.pem into keys/platform.jks
# and writes keystore.properties so Gradle signs with the platform key.
set -euo pipefail
cd "$(dirname "$0")/.."
K=keys
PASS=android
[ -f $K/platform.pk8 ] && [ -f $K/platform.x509.pem ] || { echo "Missing $K/platform.pk8 or $K/platform.x509.pem"; exit 1; }

openssl pkcs8 -inform DER -nocrypt -in $K/platform.pk8 -out $K/platform.key.pem
openssl pkcs12 -export -in $K/platform.x509.pem -inkey $K/platform.key.pem \
  -name platform -out $K/platform.p12 -password pass:$PASS
rm -f $K/platform.jks
keytool -importkeystore -noprompt \
  -srckeystore $K/platform.p12 -srcstoretype PKCS12 -srcstorepass $PASS \
  -destkeystore $K/platform.jks -deststoretype PKCS12 -deststorepass $PASS -destkeypass $PASS \
  -alias platform
rm -f $K/platform.key.pem $K/platform.p12

cat > keystore.properties <<PROPS
storeFile=keys/platform.jks
storePassword=$PASS
keyAlias=platform
keyPassword=$PASS
PROPS
echo "OK -> $K/platform.jks + keystore.properties"
keytool -list -v -keystore $K/platform.jks -storepass $PASS | grep -E "SHA256|Owner" | head -3
