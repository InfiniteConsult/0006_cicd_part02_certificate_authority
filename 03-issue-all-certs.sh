#!/usr/bin/env bash

# This script automates the issuance of certificates for all
# services in our 10-article CI/CD stack by looping
# over an array and calling our '02-issue-service-cert.sh' script.

# --- Configuration ---
# This array defines the service names. These names will be used
# for the certificate Common Name (CN) and the directory path
# inside 'pki/services/'.
#
# Note the nested paths for ELK, which our script handles automatically.
SERVICES=(
  "gitlab.cicd.local"
  "jenkins.cicd.local"
  "artifactory.cicd.local"
  "sonarqube.cicd.local"
  "mattermost.cicd.local"
  "elk/elasticsearch.cicd.local"
  "elk/logstash.cicd.local"
  "elk/kibana.cicd.local"
  "prometheus.cicd.local"
  "grafana.cicd.local"
)

ISSUER_SCRIPT="./02-issue-service-cert.sh"

# --- Pre-run Checks ---
if [ ! -f "$ISSUER_SCRIPT" ]; then
    echo "ERROR: Issuer script '$ISSUER_SCRIPT' not found."
    echo "Please ensure you are in the '~/cicd_stack/ca' directory."
    exit 1
fi

if [ ! -x "$ISSUER_SCRIPT" ]; then
    echo "ERROR: Issuer script '$ISSUER_SCRIPT' is not executable."
    echo "Please run: chmod +x $ISSUER_SCRIPT"
    exit 1
fi

echo "---=== Issuing all service certificates ===---"
echo "This will use the CA password hardcoded in '$ISSUER_SCRIPT'."

# --- Main Loop ---
for service in "${SERVICES[@]}"; do
    echo ""
    echo "------------------------------------------------"
    echo "Issuing certificate for: $service"
    echo "------------------------------------------------"

    # Call the issuer script with the service name
    ./$ISSUER_SCRIPT "$service"

    if [ $? -ne 0 ]; then
        echo "ERROR: Failed to issue certificate for $service. Aborting."
        exit 1
    fi
done

echo ""
echo "------------------------------------------------"
echo "---=== All service certificates issued successfully ===---"
echo "You can view the new directory structure:"
ls -lR ~/cicd_stack/ca/pki/services/