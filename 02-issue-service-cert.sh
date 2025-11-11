#!/usr/bin/env bash

# This script issues a new, signed certificate for a service.
#
# USAGE: ./02-issue-service-cert.sh <service_name_or_path>
#
# EXAMPLE: ./02-issue-service-cert.sh gitlab.cicd.local
# EXAMPLE: ./02-issue-service-cert.sh elk/elasticsearch.cicd.local
#
# This will create a new directory 'pki/services/gitlab.cicd.local'
# containing 'gitlab.cicd.local.key.pem' and 'gitlab.cicd.local.crt.pem'.

cd ~/cicd_stack/ca || (echo "no CICD directory present" && exit)

# --- Configuration ---
# This MUST match the password you used in '01-create-ca.sh'
CA_PASSWORD="your_secure_password"

# --- Script ---
SERVICE_NAME=$1
CERT_NAME=$(basename "$SERVICE_NAME")

if [ -z "$SERVICE_NAME" ]; then
  echo "ERROR: No service name provided."
  echo "USAGE: ./02-issue-service-cert.sh <service_name_or_path>"
  exit 1
fi

echo "--- Preparing environment for service: $SERVICE_NAME ---"
echo "--- Certificate simple name will be: $CERT_NAME ---"

# 1. Define all file paths
SERVICE_DIR="pki/services/$SERVICE_NAME"
KEY_FILE="$SERVICE_DIR/$CERT_NAME.key.pem"
CSR_FILE="$SERVICE_DIR/$CERT_NAME.csr"
CERT_FILE="$SERVICE_DIR/$CERT_NAME.crt.pem"
EXT_FILE="$SERVICE_DIR/v3.ext"

# 2. Create the service's private directory
mkdir -p $SERVICE_DIR
chmod 700 $SERVICE_DIR

# 3. Generate the service's Private Key
echo "--- 1. Generating Private Key ($CERT_NAME.key.pem) ---"
openssl genrsa -out $KEY_FILE 4096
chmod 400 $KEY_FILE

# 4. Create the SAN (Subject Alternative Name) config file
# This is critical for modern browser compatibility.
echo "--- 2. Creating SAN config file (v3.ext) ---"
cat > $EXT_FILE <<- EOM
[ v3_ext ]
subjectAltName = @alt_names
[alt_names]
DNS.1 = $CERT_NAME
DNS.2 = localhost
IP.1 = 127.0.0.1
EOM

# 5. Generate a Certificate Signing Request (CSR)
echo "--- 3. Generating Certificate Signing Request ($CERT_NAME.csr) ---"
openssl req -new -sha256 \
      -key $KEY_FILE \
      -subj "/C=ZA/ST=Gauteng/L=Johannesburg/O=Local CICD Stack/CN=$CERT_NAME" \
      -out $CSR_FILE

# 6. Sign the CSR with our Root CA
echo "--- 4. Signing the certificate with our Root CA ---"
openssl ca -config openssl.cnf \
      -extensions v3_ext -extfile $EXT_FILE \
      -days 365 -notext -md sha256 \
      -passin pass:$CA_PASSWORD \
      -in $CSR_FILE \
      -out $CERT_FILE \
      -batch # Use non-interactive "batch" mode

# 7. Clean up temporary files
rm $CSR_FILE
rm $EXT_FILE

echo "--- Successfully issued certificate for $SERVICE_NAME ---"
echo "Certificate: $CERT_FILE"
echo "Verifying SANs..."

# 8. Verify the certificate's SANs
openssl x509 -in $CERT_FILE -noout -text | grep -A1 "Subject Alternative Name"