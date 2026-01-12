#!/bin/bash
# Quick install missing tools
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin
export GOPATH=$HOME/go

echo "Installing missing tools..."

# Install libpcap for naabu
echo "[1/3] Installing naabu..."
sudo apt install -y libpcap-dev 2>/dev/null
/usr/local/go/bin/go install -v github.com/projectdiscovery/naabu/v2/cmd/naabu@latest
echo "✅ naabu installed"

echo "[2/3] Installing nuclei..."
/usr/local/go/bin/go install -v github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
echo "✅ nuclei installed"

echo "[3/3] Installing gowitness..."
/usr/local/go/bin/go install -v github.com/sensepost/gowitness@latest
echo "✅ gowitness installed"

echo ""
echo "=== Verification ==="
ls -la ~/go/bin/
echo ""
echo "✅ All tools installed!"
