#!/usr/bin/env bash

# This script creates the CA directory structure, database,
# and generates the Root CA private key and certificate.

cd ~/cicd_stack/ca || (echo "no CICD directory present" && exit)

if [ ! -f "openssl.cnf" ]; then
echo "openssl.cnf not found in ~/cicd_stack/ca. Please create it before proceeding"
exit
fi

# --- Configuration ---
# The password for your new Root CA private key.
# IMPORTANT: Change this to a strong, secure password.
CA_PASSWORD="your_secure_password"

# The Distinguished Name (DN) for your Root CA.
# Customize these values for your organization.
COUNTRY="ZA"
STATE="Gauteng"
LOCALITY="Johannesburg"
ORG_NAME="Local CICD Stack"
CA_CN="Local CICD Root CA"

# --- Setup ---
echo "--- Creating PKI directory structure ---"
mkdir -p pki/{private,certs,newcerts,crl}

# Set correct permissions for the "vault"
chmod 700 pki/private

echo "--- Creating CA database ---"
touch pki/index.txt
echo "1000" > pki/serial

# --- Generate Root CA ---
echo "--- 1. Generating Root CA Private Key (ca.key) ---"
# Use -passout to provide the password non-interactively
openssl genrsa -aes256 -passout pass:$CA_PASSWORD \
  -out pki/private/ca.key 4096

# Secure the key
chmod 400 pki/private/ca.key

echo "--- 2. Generating Root CA Certificate (ca.pem) ---"
# Use the '-subj' flag to pass DN info non-interactively
openssl req -config openssl.cnf \
      -key pki/private/ca.key \
      -passin pass:$CA_PASSWORD \
      -new -x509 -days 3650 -sha256 -extensions v3_ca \
      -subj "/C=$COUNTRY/ST=$STATE/L=$LOCALITY/O=$ORG_NAME/CN=$CA_CN" \
      -out pki/certs/ca.pem

echo "--- CA creation complete ---"
echo "CA Private Key: pki/private/ca.key"
echo "CA Certificate: pki/certs/ca.pem"