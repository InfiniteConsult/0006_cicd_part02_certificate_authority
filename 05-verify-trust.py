#!/usr/bin/env python3

import http.server
import ssl
import os
from pathlib import Path

# --- Configuration ---
# This is the "simple name" of the certificate we want to use.
# It must match one of the subdirectories we created in pki/services/
# We will use 'gitlab' as our test certificate.
CERT_NAME = "gitlab.cicd.local"

# Find the '~/cicd_stack/ca' directory from the user's home
HOME_DIR = Path.home()
CA_DIR = HOME_DIR / "cicd_stack" / "ca"
PKI_DIR = CA_DIR / "pki"
CERT_DIR = PKI_DIR / "services" / CERT_NAME

# Paths to the certificate and private key files
CERT_FILE = CERT_DIR / f"{CERT_NAME}.crt.pem"
KEY_FILE = CERT_DIR / f"{CERT_NAME}.key.pem"

# Server configuration
HOST = "localhost"
PORT = 8443

# --- Validation ---
if not PKI_DIR.exists():
    print(f"--- ERROR ---")
    print(f"Could not find CA directory at: {CA_DIR}")
    print("Please ensure you have run '01-create-ca.sh' successfully.")
    exit(1)

if not CERT_FILE.exists() or not KEY_FILE.exists():
    print(f"--- ERROR ---")
    print(f"Could not find certificate files for '{CERT_NAME}'.")
    print(f"Expected cert at: {CERT_FILE}")
    print(f"Expected key at:  {KEY_FILE}")
    print("Please run './03-issue-all-certs.sh' first.")
    exit(1)

# --- Server Setup ---
print(f"--- Starting HTTPS server on https://{HOST}:{PORT} ---")
print(f"Loading certificate: {CERT_FILE}")
print(f"Loading private key: {KEY_FILE}")

# Create a standard TCP server
httpd = http.server.HTTPServer(
    (HOST, PORT), http.server.SimpleHTTPRequestHandler
)

# Create an SSL context
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(certfile=CERT_FILE, keyfile=KEY_FILE)

# Wrap the server socket with our new SSL context
httpd.socket = context.wrap_socket(httpd.socket, server_side=True)

print(f"--- Server is running. Open https://{HOST}:{PORT} in your browser. ---")
print("Press Ctrl+C to stop.")

try:
    httpd.serve_forever()
except KeyboardInterrupt:
    print("\n--- Server stopped. ---")