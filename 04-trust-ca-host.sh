#!/usr/bin/env bash

# This script trusts our Root CA on the host machine.
# It will prompt for your password for 'sudo' commands.
#
# It trusts the CA in THREE places:
# 1. The Host OS (for curl, apt, git, etc.)
# 2. The system-wide NSS database (for Chrome/Chromium)
# 3. The Firefox browser (which uses its own private store)

echo "--- Navigating to CA directory ---"
# Navigate to the CA directory to find the certs
cd ~/cicd_stack/ca || (echo "ERROR: ~/cicd_stack/ca directory not found." && exit)

CA_CERT_NAME="cicd-stack-ca.crt"
CA_CERT_PATH="pki/certs/ca.pem"
CA_NICKNAME="Local CICD Root CA"

if [ ! -f "$CA_CERT_PATH" ]; then
    echo "ERROR: Root CA certificate not found at $CA_CERT_PATH"
    exit 1
fi

# --- 0. Install Prerequisites (NSS Tools) ---
echo "--- Installing 'libnss3-tools' (for certutil) ---"
sudo apt-get update -qq && sudo apt-get install -y -qq libnss3-tools

# --- 1. Trust CA in Host OS (for curl, Chrome, ...) ---
echo "--- 1. Trusting CA in Host OS (OpenSSL store) ---"
sudo cp $CA_CERT_PATH /usr/local/share/ca-certificates/$CA_CERT_NAME
sudo update-ca-certificates

# --- 2. Trust CA in System-wide NSS DB (for Chrome) ---
echo "--- 2. Trusting CA in NSS DB (for Chrome) ---"

# Create the NSS database directory if it doesn't exist
mkdir -p $HOME/.pki/nssdb

# Add the certificate to the NSS database
# -d sql:$HOME/.pki/nssdb : Specifies the database path
# -A : Add a certificate
# -n : Nickname
# -t "C,T,C" : Set trust attributes (C=SSL Client, T=SSL Server, C=Email)
certutil -A -n "$CA_NICKNAME" -t "C,T,C" -i $CA_CERT_PATH -d sql:$HOME/.pki/nssdb

# --- 3. Trusting CA in Firefox ---
echo "--- 3. Trusting CA in Firefox (private store) ---"

# Find all Firefox profile databases (cert9.db)
FF_PROFILES_DB=$(find $HOME/.mozilla/firefox -name "cert9.db")

if [ -z "$FF_PROFILES_DB" ]; then
    echo "WARNING: Could not find Firefox cert9.db. Skipping Firefox trust."
    echo "You may need to add the CA manually via Firefox settings."
else
    for db in $FF_PROFILES_DB; do
        PROFILE_PATH=$(dirname $db)
        echo "--- Found Firefox profile, adding CA to: $PROFILE_PATH ---"
        
        # Add the CA to the Firefox NSS database
        certutil -A -n "$CA_NICKNAME" -t "C,T,C" -i $CA_CERT_PATH -d sql:$PROFILE_PATH
    done
fi

echo "--- Host trust setup complete ---"
echo "IMPORTANT: Please restart Google Chrome for changes to take effect."
