#!/usr/bin/env bash

# This script demonstrates the "easy way" to create a CA
# and issue a certificate using the 'easyrsa' wrapper.
#
# It is for demonstration only and does not use our
# main '~/cicd_stack/ca' directory.

DEMO_DIR="easyrsa-demo"
REPO_URL="https://github.com/OpenVPN/easy-rsa.git"
REPO_BRANCH="v3.2.4"
SERVICE_NAME="gitlab-demo"

# --- 1. Installation (via Git) ---
echo "--- 1. Installing 'git' (prerequisite) ---"
sudo apt-get update -qq && sudo apt-get install -y -qq git

# --- 2. Setup ---
echo "--- 2. Cloning easyrsa branch '$REPO_BRANCH' into demo directory: $DEMO_DIR ---"
rm -rf $DEMO_DIR
git clone --depth=1 -b $REPO_BRANCH $REPO_URL $DEMO_DIR

# Navigate into the new demo directory
cd $DEMO_DIR || (echo "Failed to clone easyrsa. Aborting." && exit 1)

# Navigate into the easyrsa3 directory where the executable is
cd easyrsa3 || (echo "Failed to find 'easyrsa3' directory. Aborting." && exit 1)


# --- 3. Create the PKI and Root CA ---
echo "--- 3. Initializing PKI and building Root CA ---"

# Initialize the PKI (creates 'pki' dir, index, serial, etc.)
./easyrsa init-pki

# Build the CA, 'nopass' = no password on the private key
# 'batch' = use defaults for the DN (Country, Org, etc.)
./easyrsa --batch build-ca nopass

# --- 4. Issue a Service Certificate ---
echo "--- 4. Issuing service certificate for '$SERVICE_NAME' (with SANs) ---"

# We MUST explicitly pass the SANs. We will add the service name,
# localhost, and 127.0.0.1, just like our "hard way" script.
SANS="DNS:$SERVICE_NAME,DNS:localhost,IP:127.0.0.1"
echo "--- Using SANs: $SANS ---"
./easyrsa --batch --san="$SANS" build-server-full $SERVICE_NAME nopass

# --- 5. Verification ---
echo "--- Demo complete. Verifying generated files: ---"

echo "1. CA Certificate:"
ls -l pki/ca.crt

echo "2. Service Private Key:"
ls -l pki/private/$SERVICE_NAME.key

echo "3. Service Certificate:"
ls -l pki/issued/$SERVICE_NAME.crt

echo ""
echo "--- Verifying SANs in the 'easyrsa' generated cert: ---"
openssl x509 -in pki/issued/$SERVICE_NAME.crt -noout -text | grep -A1 "Subject Alternative Name"

# Clean up by returning to the original directory
cd ../..