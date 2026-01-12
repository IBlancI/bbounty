#!/bin/bash
# Run script to fix PATH and execute recon
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin

# Check what domain to scan
DOMAIN="${1:-}"

if [ -z "$DOMAIN" ]; then
    echo "Usage: ./run_recon.sh <domain>"
    echo "Example: ./run_recon.sh example.com"
    exit 1
fi

# Execute the recon script
cd /mnt/c/Users/IBlan/Desktop/bbounty
chmod +x recon.sh
./recon.sh -d "$DOMAIN"
