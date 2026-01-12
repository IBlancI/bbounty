#!/bin/bash
# Install additional vulnerability scanning tools
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin
export GOPATH=$HOME/go

echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║     🛠️  INSTALLATION DES OUTILS DE VULN SCAN AVANCÉS 🛠️          ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""

# Dalfox - XSS Scanner
echo "[1/5] Installing Dalfox (XSS Scanner)..."
/usr/local/go/bin/go install github.com/hahwul/dalfox/v2@latest
echo "✅ Dalfox installed"

# ParamSpider - Parameter Discovery
echo "[2/5] Installing ParamSpider..."
pip3 install paramspider 2>/dev/null || pip install paramspider 2>/dev/null
echo "✅ ParamSpider installed"

# Waybackurls - Historical URL Discovery
echo "[3/5] Installing Waybackurls..."
/usr/local/go/bin/go install github.com/tomnomnom/waybackurls@latest
echo "✅ Waybackurls installed"

# Ghauri - SQLi Scanner (faster than sqlmap)
echo "[4/5] Installing Ghauri (SQLi Scanner)..."
pip3 install ghauri 2>/dev/null || pip install ghauri 2>/dev/null
echo "✅ Ghauri installed"

# SQLMap - SQL Injection Tool
echo "[5/5] Installing SQLMap..."
sudo apt install -y sqlmap 2>/dev/null
echo "✅ SQLMap installed"

echo ""
echo "╔═══════════════════════════════════════════════════════════════════╗"
echo "║              ✅ INSTALLATION TERMINÉE! ✅                         ║"
echo "╚═══════════════════════════════════════════════════════════════════╝"
echo ""
echo "Outils installés:"
echo "  - dalfox    : XSS vulnerability scanner"
echo "  - paramspider: Parameter discovery"
echo "  - waybackurls: Historical URL discovery"
echo "  - ghauri    : SQL injection scanner"
echo "  - sqlmap    : Advanced SQL injection"
echo ""
