#!/bin/bash
#===============================================================================
# Installation Script for Bug Bounty Reconnaissance Tools
#===============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}╔═══════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║     🛠️  INSTALLATION DES OUTILS DE RECONNAISSANCE 🛠️              ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Update system
echo -e "${YELLOW}[1/8] Mise à jour du système...${NC}"
sudo apt update -y && sudo apt upgrade -y

# Install basic dependencies
echo -e "${YELLOW}[2/8] Installation des dépendances de base...${NC}"
sudo apt install -y curl wget git jq unzip chromium-browser

# Install Go
echo -e "${YELLOW}[3/8] Installation de Go...${NC}"
if ! command -v go &> /dev/null; then
    wget -q https://go.dev/dl/go1.21.5.linux-amd64.tar.gz
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf go1.21.5.linux-amd64.tar.gz
    rm go1.21.5.linux-amd64.tar.gz
    echo 'export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin' >> ~/.bashrc
    export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin
    echo -e "${GREEN}✅ Go installé${NC}"
else
    echo -e "${GREEN}✅ Go déjà installé${NC}"
fi

# Ensure Go paths are set
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin
export GOPATH=$HOME/go

# Install subfinder
echo -e "${YELLOW}[4/8] Installation de subfinder...${NC}"
go install -v github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
echo -e "${GREEN}✅ subfinder installé${NC}"

# Install assetfinder
echo -e "${YELLOW}[5/8] Installation de assetfinder...${NC}"
go install -v github.com/tomnomnom/assetfinder@latest
echo -e "${GREEN}✅ assetfinder installé${NC}"

# Install httpx
echo -e "${YELLOW}[6/8] Installation de httpx...${NC}"
go install -v github.com/projectdiscovery/httpx/cmd/httpx@latest
echo -e "${GREEN}✅ httpx installé${NC}"

# Install naabu
echo -e "${YELLOW}[7/8] Installation de naabu...${NC}"
sudo apt install -y libpcap-dev
go install -v github.com/projectdiscovery/naabu/v2/cmd/naabu@latest
echo -e "${GREEN}✅ naabu installé${NC}"

# Install nuclei
echo -e "${YELLOW}[8/8] Installation de nuclei...${NC}"
go install -v github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest
echo -e "${GREEN}✅ nuclei installé${NC}"

# Install gowitness
echo -e "${YELLOW}[BONUS] Installation de gowitness...${NC}"
go install github.com/sensepost/gowitness@latest
echo -e "${GREEN}✅ gowitness installé${NC}"

# Update nuclei templates
echo -e "${YELLOW}Mise à jour des templates nuclei...${NC}"
$HOME/go/bin/nuclei -update-templates

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              ✅ INSTALLATION TERMINÉE AVEC SUCCÈS! ✅             ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${CYAN}Redémarrez votre terminal ou exécutez:${NC}"
echo -e "  source ~/.bashrc"
echo ""
echo -e "${CYAN}Puis testez avec:${NC}"
echo -e "  subfinder -version"
echo -e "  httpx -version"
echo -e "  nuclei -version"
