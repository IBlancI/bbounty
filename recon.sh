#!/bin/bash
#===============================================================================
#
#   ██████╗ ███████╗ ██████╗ ██████╗ ███╗   ██╗    ███████╗ ██████╗██████╗ ██╗██████╗ ████████╗
#   ██╔══██╗██╔════╝██╔════╝██╔═══██╗████╗  ██║    ██╔════╝██╔════╝██╔══██╗██║██╔══██╗╚══██╔══╝
#   ██████╔╝█████╗  ██║     ██║   ██║██╔██╗ ██║    ███████╗██║     ██████╔╝██║██████╔╝   ██║   
#   ██╔══██╗██╔══╝  ██║     ██║   ██║██║╚██╗██║    ╚════██║██║     ██╔══██╗██║██╔═══╝    ██║   
#   ██║  ██║███████╗╚██████╗╚██████╔╝██║ ╚████║    ███████║╚██████╗██║  ██║██║██║        ██║   
#   ╚═╝  ╚═╝╚══════╝ ╚═════╝ ╚═════╝ ╚═╝  ╚═══╝    ╚══════╝ ╚═════╝╚═╝  ╚═╝╚═╝╚═╝        ╚═╝   
#
#   Automated Reconnaissance Script for Bug Bounty
#   Author: BBounty Automation
#   Version: 1.0
#
#===============================================================================

#===============================================================================
# CONFIGURATION
#===============================================================================

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Emojis for progress
EMOJI_START="🚀"
EMOJI_SUCCESS="✅"
EMOJI_ERROR="❌"
EMOJI_WARNING="⚠️"
EMOJI_SEARCH="🔍"
EMOJI_SCAN="📡"
EMOJI_VULN="🛡️"
EMOJI_DONE="🎯"
EMOJI_FOLDER="📁"
EMOJI_TOOL="🔧"
EMOJI_HTTP="🌐"
EMOJI_CAMERA="📸"

#===============================================================================
# HELPER FUNCTIONS
#===============================================================================

banner() {
    echo -e "${CYAN}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════╗"
    echo "║                        🎯 AUTOMATED RECON SCRIPT 🎯                           ║"
    echo "║                        Bug Bounty Reconnaissance Tool                          ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[${EMOJI_SUCCESS}]${NC} $1"
}

log_error() {
    echo -e "${RED}[${EMOJI_ERROR}]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[${EMOJI_WARNING}]${NC} $1"
}

log_step() {
    echo -e "\n${MAGENTA}═══════════════════════════════════════════════════════════════════════════════${NC}"
    echo -e "${MAGENTA}${EMOJI_START} $1${NC}"
    echo -e "${MAGENTA}═══════════════════════════════════════════════════════════════════════════════${NC}\n"
}

separator() {
    echo -e "${CYAN}───────────────────────────────────────────────────────────────────────────────${NC}"
}

#===============================================================================
# TOOL CHECK FUNCTION
#===============================================================================

check_tools() {
    log_step "STEP 0: Checking Required Tools"
    
    local missing_tools=()
    local required_tools=("subfinder" "assetfinder" "httpx" "nuclei" "gowitness" "curl" "jq" "nmap")
    local optional_tools=("naabu" "eyewitness")
    
    echo -e "${EMOJI_TOOL} Checking required tools..."
    separator
    
    for tool in "${required_tools[@]}"; do
        if command -v "$tool" &> /dev/null; then
            log_success "$tool is installed"
        else
            log_error "$tool is NOT installed"
            missing_tools+=("$tool")
        fi
    done
    
    separator
    echo -e "${EMOJI_TOOL} Checking optional tools..."
    separator
    
    for tool in "${optional_tools[@]}"; do
        if command -v "$tool" &> /dev/null; then
            log_success "$tool is installed (optional)"
        else
            log_warning "$tool is NOT installed (optional)"
        fi
    done
    
    if [ ${#missing_tools[@]} -ne 0 ]; then
        echo ""
        log_error "Missing required tools: ${missing_tools[*]}"
        echo ""
        echo -e "${YELLOW}Installation commands:${NC}"
        echo -e "  ${CYAN}subfinder${NC}:    go install -v github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest"
        echo -e "  ${CYAN}assetfinder${NC}: go install -v github.com/tomnomnom/assetfinder@latest"
        echo -e "  ${CYAN}httpx${NC}:       go install -v github.com/projectdiscovery/httpx/cmd/httpx@latest"
        echo -e "  ${CYAN}naabu${NC}:       go install -v github.com/projectdiscovery/naabu/v2/cmd/naabu@latest"
        echo -e "  ${CYAN}nuclei${NC}:      go install -v github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest"
        echo -e "  ${CYAN}gowitness${NC}:   go install -v github.com/sensepost/gowitness@latest"
        echo -e "  ${CYAN}jq${NC}:          apt install jq / brew install jq"
        echo ""
        exit 1
    fi
    
    log_success "All required tools are installed!"
}

#===============================================================================
# CRT.SH SCRAPING FUNCTION
#===============================================================================

crtsh_enum() {
    local domain=$1
    local output_file=$2
    
    log_info "${EMOJI_SEARCH} Querying crt.sh for ${domain}..."
    
    # Query crt.sh API and extract unique domains
    curl -s "https://crt.sh/?q=%25.${domain}&output=json" 2>/dev/null | \
        jq -r '.[].name_value' 2>/dev/null | \
        sed 's/\*\.//g' | \
        sort -u > "$output_file"
    
    local count=$(wc -l < "$output_file" 2>/dev/null || echo "0")
    log_success "crt.sh found ${count} subdomains"
}

#===============================================================================
# SUBDOMAIN ENUMERATION
#===============================================================================

subdomain_enum() {
    log_step "STEP 1: Subdomain Enumeration"
    
    local domain=$1
    local output_dir=$2
    
    # Create temporary files for each tool
    local subfinder_out="${output_dir}/tmp_subfinder.txt"
    local assetfinder_out="${output_dir}/tmp_assetfinder.txt"
    local crtsh_out="${output_dir}/tmp_crtsh.txt"
    local combined_out="${output_dir}/subdomains.txt"
    
    # Subfinder
    echo -e "${EMOJI_SEARCH} Running ${CYAN}subfinder${NC}..."
    subfinder -d "$domain" -silent -o "$subfinder_out" 2>/dev/null
    local subfinder_count=$(wc -l < "$subfinder_out" 2>/dev/null || echo "0")
    log_success "subfinder found ${subfinder_count} subdomains"
    
    # Assetfinder
    echo -e "${EMOJI_SEARCH} Running ${CYAN}assetfinder${NC}..."
    assetfinder --subs-only "$domain" 2>/dev/null | sort -u > "$assetfinder_out"
    local assetfinder_count=$(wc -l < "$assetfinder_out" 2>/dev/null || echo "0")
    log_success "assetfinder found ${assetfinder_count} subdomains"
    
    # Crt.sh
    crtsh_enum "$domain" "$crtsh_out"
    
    # Combine results
    separator
    log_info "Combining and deduplicating results..."
    cat "$subfinder_out" "$assetfinder_out" "$crtsh_out" 2>/dev/null | \
        grep -E "^[a-zA-Z0-9]" | \
        grep "\.$domain$\|^$domain$" | \
        sort -u > "$combined_out"
    
    # Cleanup temp files
    rm -f "$subfinder_out" "$assetfinder_out" "$crtsh_out"
    
    local total_count=$(wc -l < "$combined_out")
    separator
    log_success "Total unique subdomains: ${GREEN}${total_count}${NC}"
    log_info "Output saved to: ${combined_out}"
}

#===============================================================================
# HTTPX ALIVE CHECK
#===============================================================================

alive_check() {
    log_step "STEP 2: Filtering Active Hosts (HTTPX)"
    
    local output_dir=$1
    local subdomains_file="${output_dir}/subdomains.txt"
    local alive_file="${output_dir}/alive.txt"
    local alive_full="${output_dir}/alive_full.txt"
    
    if [ ! -f "$subdomains_file" ] || [ ! -s "$subdomains_file" ]; then
        log_error "No subdomains found, skipping alive check"
        return 1
    fi
    
    log_info "${EMOJI_HTTP} Checking connectivity with httpx..."
    
    # Run httpx with verbose output for analysis
    httpx -l "$subdomains_file" \
        -silent \
        -status-code \
        -title \
        -tech-detect \
        -content-length \
        -threads 50 \
        -timeout 10 \
        -o "$alive_full" 2>/dev/null
    
    # Extract just the URLs for further processing
    cat "$alive_full" | awk '{print $1}' | sort -u > "$alive_file"
    
    local alive_count=$(wc -l < "$alive_file")
    separator
    log_success "Active hosts: ${GREEN}${alive_count}${NC}"
    log_info "Full results: ${alive_full}"
    log_info "URLs only: ${alive_file}"
}

#===============================================================================
# PORT SCANNING
#===============================================================================

port_scan() {
    log_step "STEP 3.1: Port Scanning (Nmap)"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local ports_file="${output_dir}/ports.txt"
    local ports_xml="${output_dir}/ports.xml"
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping port scan"
        return 1
    fi
    
    # Extract hostnames from URLs
    local hosts_file="${output_dir}/tmp_hosts.txt"
    cat "$alive_file" | sed -e 's|https\?://||' -e 's|/.*||' | sort -u > "$hosts_file"
    
    log_info "${EMOJI_SCAN} Scanning top 1000 ports + priority ports with nmap..."
    log_info "Priority ports: 8080, 8888, 3000, 8000, 9000, 8081, 8443"
    
    # Run nmap with top 1000 ports + specific priority ports
    nmap -iL "$hosts_file" \
        --top-ports 1000 \
        -p 8080,8888,3000,8000,9000,8081,8443 \
        -T4 \
        --open \
        -oN "$ports_file" \
        -oX "$ports_xml" 2>/dev/null
    
    rm -f "$hosts_file"
    
    local ports_count=$(grep -c "open" "$ports_file" 2>/dev/null || echo "0")
    separator
    log_success "Open ports found: ${GREEN}${ports_count}${NC}"
    log_info "Results saved to: ${ports_file}"
    
    # Display priority ports if found
    if [ -s "$ports_file" ]; then
        echo ""
        log_info "Priority ports detected:"
        grep -E "(8080|8888|3000|8000|9000|8081|8443)/tcp.*open" "$ports_file" 2>/dev/null | head -20 || echo "  None found"
    fi
}

#===============================================================================
# TECHNOLOGY DETECTION
#===============================================================================

tech_detect() {
    log_step "STEP 3.2: Technology Stack Detection"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local tech_file="${output_dir}/technologies.txt"
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping tech detection"
        return 1
    fi
    
    log_info "${EMOJI_SEARCH} Detecting technologies with httpx..."
    
    httpx -l "$alive_file" \
        -silent \
        -tech-detect \
        -status-code \
        -title \
        -web-server \
        -content-type \
        -cdn \
        -threads 50 \
        -o "$tech_file" 2>/dev/null
    
    separator
    log_success "Technology detection complete"
    log_info "Results saved to: ${tech_file}"
    
    # Show summary of detected technologies
    if [ -s "$tech_file" ]; then
        echo ""
        log_info "Sample of detected technologies:"
        head -10 "$tech_file"
    fi
}

#===============================================================================
# SCREENSHOT CAPTURE
#===============================================================================

screenshot_capture() {
    log_step "STEP 3.3: Screenshot Capture (gowitness)"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local screenshots_dir="${output_dir}/screenshots"
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping screenshots"
        return 1
    fi
    
    mkdir -p "$screenshots_dir"
    
    log_info "${EMOJI_CAMERA} Capturing screenshots..."
    log_info "This may take a while depending on the number of hosts..."
    
    # Run gowitness
    gowitness file \
        -f "$alive_file" \
        -P "$screenshots_dir" \
        --timeout 20 \
        --threads 4 \
        --delay 1 2>/dev/null
    
    separator
    log_success "Screenshots saved to: ${screenshots_dir}"
    
    # Count screenshots
    local screenshot_count=$(find "$screenshots_dir" -name "*.png" 2>/dev/null | wc -l)
    log_info "Total screenshots captured: ${screenshot_count}"
    
    # Generate report if gowitness supports it
    if [ -f "${screenshots_dir}/gowitness.sqlite3" ]; then
        log_info "Database available at: ${screenshots_dir}/gowitness.sqlite3"
        log_info "Run 'gowitness server' in the screenshots directory to view the report"
    fi
}

#===============================================================================
# PARAMETER DISCOVERY
#===============================================================================

param_discovery() {
    log_step "STEP 4.1: Parameter Discovery"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local params_file="${output_dir}/parameters.txt"
    local urls_with_params="${output_dir}/urls_with_params.txt"
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping parameter discovery"
        return 1
    fi
    
    log_info "${EMOJI_SEARCH} Discovering parameters..."
    
    # Check if paramspider is available
    if command -v paramspider &> /dev/null; then
        log_info "Running ParamSpider..."
        mkdir -p "${output_dir}/paramspider"
        while IFS= read -r url; do
            domain=$(echo "$url" | sed -e 's|https\?://||' -e 's|/.*||')
            paramspider -d "$domain" -o "${output_dir}/paramspider/${domain}.txt" 2>/dev/null
        done < "$alive_file"
        cat "${output_dir}/paramspider/"*.txt 2>/dev/null | sort -u > "$params_file"
        log_success "ParamSpider complete"
    elif command -v waybackurls &> /dev/null; then
        log_info "Using waybackurls for parameter discovery..."
        # Limit to first 10 domains to avoid long waits
        head -10 "$alive_file" | while IFS= read -r url; do
            domain=$(echo "$url" | sed -e 's|https\?://||' -e 's|/.*||')
            timeout 30 waybackurls "$domain" 2>/dev/null
        done | grep "=" | sort -u | head -500 > "$params_file"
        log_success "Waybackurls complete"
    else
        log_warning "No param discovery tools installed (paramspider/waybackurls)"
        log_info "Skipping external param discovery, using common parameters only..."
        touch "$params_file"
    fi
    
    # Generate URLs with common test parameters for XSS/SQLi (limit to first 20 hosts)
    log_info "Generating test URLs with common parameters..."
    common_params=("id" "page" "search" "q" "query" "name" "user" "email" "url" "redirect" "next" "file" "path")
    
    head -20 "$alive_file" | while IFS= read -r url; do
        base_url=$(echo "$url" | sed 's|/$||')
        for param in "${common_params[@]}"; do
            echo "${base_url}?${param}=FUZZ"
        done
    done > "$urls_with_params"
    
    local param_count=$(wc -l < "$params_file" 2>/dev/null || echo "0")
    local test_url_count=$(wc -l < "$urls_with_params" 2>/dev/null || echo "0")
    separator
    log_success "Parameters discovered: ${GREEN}${param_count}${NC}"
    log_success "Test URLs generated: ${GREEN}${test_url_count}${NC}"
    log_info "Parameters file: ${params_file}"
    log_info "Test URLs: ${urls_with_params}"
}

#===============================================================================
# XSS SCANNING (DALFOX)
#===============================================================================

xss_scan() {
    log_step "STEP 4.2: XSS Vulnerability Scanning"
    
    local output_dir=$1
    local params_file="${output_dir}/parameters.txt"
    local urls_with_params="${output_dir}/urls_with_params.txt"
    local xss_output="${output_dir}/xss_results.txt"
    local xss_json="${output_dir}/xss_results.json"
    local xss_input="${output_dir}/xss_test_urls.txt"
    
    # Timeout in seconds (10 minutes)
    local XSS_TIMEOUT=600
    
    # Check if dalfox is installed
    if ! command -v dalfox &> /dev/null; then
        log_warning "Dalfox not installed, skipping XSS scan"
        log_info "Install with: go install github.com/hahwul/dalfox/v2@latest"
        return 0
    fi
    
    # Prepare input file (limit to 50 URLs for faster scanning)
    if [ -s "$params_file" ]; then
        head -50 "$params_file" > "$xss_input"
    elif [ -s "$urls_with_params" ]; then
        head -50 "$urls_with_params" > "$xss_input"
    else
        log_warning "No URLs with parameters found, skipping XSS scan"
        return 0
    fi
    
    local url_count=$(wc -l < "$xss_input")
    log_info "${EMOJI_VULN} Running Dalfox XSS scanner..."
    log_info "Testing ${url_count} URLs (max 50)"
    log_warning "Timeout: ${XSS_TIMEOUT}s (2 min) - partial results will be saved"
    
    # Run dalfox with timeout - saves results found within time limit
    timeout --signal=SIGINT ${XSS_TIMEOUT}s dalfox file "$xss_input" \
        --silence \
        --no-color \
        --skip-bav \
        --worker 10 \
        --timeout 5 \
        -o "$xss_output" \
        --format json \
        --output-all 2>/dev/null | tee "$xss_json"
    
    local exit_code=$?
    
    separator
    
    if [ $exit_code -eq 124 ]; then
        log_warning "XSS scan timed out after ${XSS_TIMEOUT}s - partial results saved"
    fi
    
    if [ -s "$xss_output" ]; then
        local xss_count=$(wc -l < "$xss_output")
        log_success "XSS vulnerabilities found: ${RED}${xss_count}${NC}"
        echo ""
        log_warning "XSS Findings:"
        head -10 "$xss_output"
    else
        log_info "No XSS vulnerabilities found within time limit"
    fi
    
    rm -f "$xss_input"
    log_info "XSS results: ${xss_output}"
}

#===============================================================================
# CORS MISCONFIGURATION SCAN
#===============================================================================

cors_scan() {
    log_step "STEP 4.3: CORS Misconfiguration Scanning"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local cors_output="${output_dir}/cors_results.txt"
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping CORS scan"
        return 1
    fi
    
    log_info "${EMOJI_VULN} Checking for CORS misconfigurations..."
    
    # Manual CORS check if corsy is not installed
    if command -v corsy &> /dev/null; then
        log_info "Running Corsy..."
        corsy -i "$alive_file" -o "$cors_output" -t 10 2>/dev/null
    else
        log_info "Corsy not installed, using manual CORS check..."
        
        while IFS= read -r url; do
            # Test with origin header
            response=$(curl -s -I -H "Origin: https://evil.com" "$url" 2>/dev/null)
            
            # Check for permissive CORS headers
            if echo "$response" | grep -qi "access-control-allow-origin: \*"; then
                echo "[CRITICAL] $url - CORS allows any origin (*)" >> "$cors_output"
            elif echo "$response" | grep -qi "access-control-allow-origin: https://evil.com"; then
                echo "[CRITICAL] $url - CORS reflects arbitrary origin" >> "$cors_output"
            elif echo "$response" | grep -qi "access-control-allow-credentials: true"; then
                acao=$(echo "$response" | grep -i "access-control-allow-origin" | head -1)
                echo "[HIGH] $url - CORS with credentials: $acao" >> "$cors_output"
            fi
        done < "$alive_file"
    fi
    
    separator
    
    if [ -s "$cors_output" ]; then
        local cors_count=$(wc -l < "$cors_output")
        log_success "CORS issues found: ${RED}${cors_count}${NC}"
        echo ""
        log_warning "CORS Findings:"
        cat "$cors_output" | head -15
    else
        log_info "No CORS misconfigurations found"
        touch "$cors_output"
    fi
    
    log_info "CORS results: ${cors_output}"
}

#===============================================================================
# NUCLEI VULNERABILITY SCAN (ENHANCED)
#===============================================================================

vuln_scan() {
    log_step "STEP 4.4: Nuclei Vulnerability Scanning (Enhanced)"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local nuclei_output="${output_dir}/nuclei_results.txt"
    local nuclei_json="${output_dir}/nuclei_results.json"
    local nuclei_critical="${output_dir}/nuclei_critical.txt"
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping vulnerability scan"
        return 1
    fi
    
    log_info "${EMOJI_VULN} Running Enhanced Nuclei vulnerability scanner..."
    
    # Update nuclei templates first
    log_info "Updating nuclei templates..."
    nuclei -update-templates -silent 2>/dev/null
    
    separator
    
    # Phase 1: Quick scan with critical templates
    log_info "Phase 1: Critical vulnerability scan..."
    nuclei -l "$alive_file" \
        -t cves/ \
        -t vulnerabilities/ \
        -t takeovers/ \
        -severity critical,high \
        -c 50 \
        -rate-limit 200 \
        -timeout 15 \
        -o "$nuclei_critical" \
        -silent 2>/dev/null
    
    # Phase 2: Full scan with all relevant templates
    log_info "Phase 2: Comprehensive vulnerability scan..."
    nuclei -l "$alive_file" \
        -t cves/ \
        -t vulnerabilities/ \
        -t exposures/ \
        -t misconfiguration/ \
        -t takeovers/ \
        -t default-logins/ \
        -t file/ \
        -t fuzzing/ \
        -severity low,medium,high,critical \
        -c 25 \
        -rate-limit 150 \
        -timeout 10 \
        -o "$nuclei_output" \
        -jsonl "$nuclei_json" \
        -silent 2>/dev/null
    
    separator
    
    # Count and categorize findings
    if [ -s "$nuclei_output" ]; then
        local total_findings=$(wc -l < "$nuclei_output")
        local critical=$(grep -c "\[critical\]" "$nuclei_output" 2>/dev/null || echo "0")
        local high=$(grep -c "\[high\]" "$nuclei_output" 2>/dev/null || echo "0")
        local medium=$(grep -c "\[medium\]" "$nuclei_output" 2>/dev/null || echo "0")
        local low=$(grep -c "\[low\]" "$nuclei_output" 2>/dev/null || echo "0")
        local info=$(grep -c "\[info\]" "$nuclei_output" 2>/dev/null || echo "0")
        
        log_success "Nuclei scan complete!"
        echo ""
        echo -e "${WHITE}╔═══════════════════════════════════════════════════════════════╗${NC}"
        echo -e "${WHITE}║              🛡️  VULNERABILITY SUMMARY  🛡️                    ║${NC}"
        echo -e "${WHITE}╠═══════════════════════════════════════════════════════════════╣${NC}"
        echo -e "${WHITE}║${NC}  ${RED}🔴 CRITICAL:${NC}  ${critical}                                           ${WHITE}║${NC}"
        echo -e "${WHITE}║${NC}  ${YELLOW}🟠 HIGH:${NC}      ${high}                                           ${WHITE}║${NC}"
        echo -e "${WHITE}║${NC}  ${BLUE}🟡 MEDIUM:${NC}    ${medium}                                           ${WHITE}║${NC}"
        echo -e "${WHITE}║${NC}  ${GREEN}🟢 LOW:${NC}       ${low}                                           ${WHITE}║${NC}"
        echo -e "${WHITE}║${NC}  ${CYAN}ℹ️  INFO:${NC}      ${info}                                           ${WHITE}║${NC}"
        echo -e "${WHITE}╠═══════════════════════════════════════════════════════════════╣${NC}"
        echo -e "${WHITE}║${NC}  📊 TOTAL:     ${total_findings}                                           ${WHITE}║${NC}"
        echo -e "${WHITE}╚═══════════════════════════════════════════════════════════════╝${NC}"
        
        # Show critical and high findings
        if [ "$critical" -gt 0 ] || [ "$high" -gt 0 ]; then
            echo ""
            echo -e "${RED}═══════════════════════════════════════════════════════════════${NC}"
            log_warning "⚠️  CRITICAL/HIGH SEVERITY FINDINGS:"
            echo -e "${RED}═══════════════════════════════════════════════════════════════${NC}"
            grep -E "\[(critical|high)\]" "$nuclei_output" | head -25
        fi
        
        # Check for specific high-value findings
        if grep -qi "takeover\|rce\|sqli\|ssrf\|lfi\|xxe" "$nuclei_output"; then
            echo ""
            echo -e "${RED}🚨 HIGH-VALUE TARGETS DETECTED! Review immediately.${NC}"
        fi
    else
        log_info "No vulnerabilities found with selected templates"
    fi
    
    log_info "Full results: ${nuclei_output}"
    log_info "Critical findings: ${nuclei_critical}"
    log_info "JSON output: ${nuclei_json}"
}

#===============================================================================
# SQL INJECTION SCAN
#===============================================================================

sqli_scan() {
    log_step "STEP 4.5: SQL Injection Scanning"
    
    local output_dir=$1
    local params_file="${output_dir}/parameters.txt"
    local sqli_output="${output_dir}/sqli_results.txt"
    
    # Check for ghauri or sqlmap
    local sqli_tool=""
    if command -v ghauri &> /dev/null; then
        sqli_tool="ghauri"
    elif command -v sqlmap &> /dev/null; then
        sqli_tool="sqlmap"
    else
        log_warning "No SQLi scanner installed (ghauri/sqlmap), skipping"
        log_info "Install ghauri: pip install ghauri"
        log_info "Install sqlmap: apt install sqlmap"
        return 0
    fi
    
    if [ ! -s "$params_file" ]; then
        log_warning "No URLs with parameters found, skipping SQLi scan"
        return 0
    fi
    
    log_info "${EMOJI_VULN} Running SQL Injection scanner ($sqli_tool)..."
    log_warning "This is an active scan - use responsibly!"
    
    # Limit to first 50 URLs to avoid long scans
    local test_urls="${output_dir}/sqli_test_urls.txt"
    head -50 "$params_file" > "$test_urls"
    
    if [ "$sqli_tool" = "ghauri" ]; then
        while IFS= read -r url; do
            ghauri -u "$url" --batch --level 1 --threads 5 2>/dev/null | tee -a "$sqli_output"
        done < "$test_urls"
    else
        # SQLMap batch mode
        sqlmap -m "$test_urls" --batch --level 1 --risk 1 --threads 5 --output-dir="${output_dir}/sqlmap" 2>/dev/null | tee "$sqli_output"
    fi
    
    separator
    
    if [ -s "$sqli_output" ] && grep -qi "injectable\|vulnerable" "$sqli_output"; then
        log_success "Potential SQL Injection vulnerabilities found!"
        log_warning "Review results in: ${sqli_output}"
    else
        log_info "No obvious SQL Injection vulnerabilities found"
    fi
    
    rm -f "$test_urls"
    log_info "SQLi results: ${sqli_output}"
}

#===============================================================================
# PRIVILEGE ESCALATION SCAN
#===============================================================================

privesc_scan() {
    log_step "STEP 4.6: Privilege Escalation & Access Control Testing"
    
    local output_dir=$1
    local alive_file="${output_dir}/alive.txt"
    local privesc_dir="${output_dir}/privesc"
    local admin_panels="${privesc_dir}/admin_panels.txt"
    local idor_results="${privesc_dir}/idor_results.txt"
    local auth_bypass="${privesc_dir}/auth_bypass.txt"
    local exposed_panels="${privesc_dir}/exposed_panels.txt"
    
    # Timeout in seconds (10 minutes)
    local PRIVESC_TIMEOUT=600
    
    if [ ! -f "$alive_file" ] || [ ! -s "$alive_file" ]; then
        log_error "No alive hosts found, skipping privilege escalation scan"
        return 1
    fi
    
    mkdir -p "$privesc_dir"
    
    log_info "${EMOJI_VULN} Running Privilege Escalation scans..."
    
    #---------------------------------------------------------------------------
    # STEP 1: Admin Panel Discovery
    #---------------------------------------------------------------------------
    log_info "Step 1: Discovering admin panels and sensitive endpoints..."
    
    # Create admin endpoints wordlist
    local admin_wordlist="${privesc_dir}/admin_wordlist.txt"
    cat > "$admin_wordlist" << 'ADMINLIST'
admin
administrator
admin.php
admin.html
adminpanel
admin-panel
admin/login
admin/dashboard
dashboard
manager
manage
management
backend
backoffice
cp
controlpanel
control-panel
webadmin
sysadmin
root
superuser
console
portal
secure
private
internal
staff
employee
cms
wp-admin
wp-login.php
phpmyadmin
adminer
phpMyAdmin
server-status
server-info
.git
.env
.htaccess
config.php
configuration.php
settings.php
database.php
db.php
api/admin
api/v1/admin
api/v2/admin
api/users
api/config
graphql
swagger
swagger-ui
api-docs
docs/api
debug
test
staging
dev
development
ADMINLIST

    # Fuzz each alive host for admin panels
    local host_count=0
    while IFS= read -r url && [ $host_count -lt 15 ]; do
        base_url=$(echo "$url" | sed 's|/$||')
        log_info "Scanning: $base_url"
        
        while IFS= read -r endpoint; do
            full_url="${base_url}/${endpoint}"
            response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 --max-time 10 "$full_url" 2>/dev/null)
            
            if [[ "$response" =~ ^(200|301|302|401|403)$ ]]; then
                echo "[$response] $full_url" >> "$admin_panels"
            fi
        done < "$admin_wordlist"
        
        ((host_count++))
    done < "$alive_file"
    
    if [ -s "$admin_panels" ]; then
        local panel_count=$(wc -l < "$admin_panels")
        log_success "Found ${panel_count} potential admin/sensitive endpoints"
        
        # Show 401/403 (potentially interesting - auth required)
        log_info "Endpoints requiring authentication (401/403):"
        grep -E "^\[(401|403)\]" "$admin_panels" | head -10
        
        # Show 200 (directly accessible!)
        if grep -q "^\[200\]" "$admin_panels"; then
            log_warning "⚠️ DIRECTLY ACCESSIBLE ENDPOINTS (200 OK):"
            grep "^\[200\]" "$admin_panels" | head -10
        fi
    else
        log_info "No admin panels discovered"
        touch "$admin_panels"
    fi
    
    separator
    
    #---------------------------------------------------------------------------
    # STEP 2: IDOR Testing (Insecure Direct Object Reference)
    #---------------------------------------------------------------------------
    log_info "Step 2: Testing for IDOR vulnerabilities..."
    
    local params_file="${output_dir}/parameters.txt"
    if [ -s "$params_file" ]; then
        # Look for numeric ID patterns
        grep -E "[?&](id|user_id|uid|account|profile|order|invoice|doc|file|page)=[0-9]+" "$params_file" | head -20 > "${privesc_dir}/idor_candidates.txt"
        
        while IFS= read -r url; do
            # Test ID manipulation (change ID to 1, 2, admin, etc.)
            base_url=$(echo "$url" | sed -E 's/([?&](id|user_id|uid|account|profile|order)=)[0-9]+/\11/')
            
            response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 --max-time 10 "$base_url" 2>/dev/null)
            
            if [ "$response" = "200" ]; then
                echo "[POTENTIAL IDOR] $base_url (Original: $url)" >> "$idor_results"
            fi
        done < "${privesc_dir}/idor_candidates.txt"
        
        if [ -s "$idor_results" ]; then
            local idor_count=$(wc -l < "$idor_results")
            log_warning "Found ${idor_count} potential IDOR vulnerabilities!"
            head -5 "$idor_results"
        else
            log_info "No obvious IDOR patterns found"
            touch "$idor_results"
        fi
    else
        log_info "No parameters file for IDOR testing"
        touch "$idor_results"
    fi
    
    separator
    
    #---------------------------------------------------------------------------
    # STEP 3: Nuclei Auth Bypass & Privilege Escalation Templates
    #---------------------------------------------------------------------------
    log_info "Step 3: Running Nuclei privilege escalation templates..."
    
    if command -v nuclei &> /dev/null; then
        timeout ${PRIVESC_TIMEOUT}s nuclei -l "$alive_file" \
            -t exposed-panels/ \
            -t default-logins/ \
            -t misconfiguration/ \
            -t vulnerabilities/generic/basic-auth-detection.yaml \
            -t vulnerabilities/other/open-redirect.yaml \
            -tags auth,auth-bypass,unauth,default-login,admin,panel \
            -severity medium,high,critical \
            -c 25 \
            -rate-limit 100 \
            -timeout 10 \
            -o "$auth_bypass" \
            -silent 2>/dev/null
        
        if [ -s "$auth_bypass" ]; then
            local bypass_count=$(wc -l < "$auth_bypass")
            log_success "Found ${bypass_count} auth/access control issues!"
            log_warning "Auth Bypass Findings:"
            head -15 "$auth_bypass"
        else
            log_info "No auth bypass vulnerabilities found"
            touch "$auth_bypass"
        fi
    else
        log_warning "Nuclei not available, skipping auth bypass scan"
        touch "$auth_bypass"
    fi
    
    separator
    
    #---------------------------------------------------------------------------
    # STEP 4: Exposed Panels Detection
    #---------------------------------------------------------------------------
    log_info "Step 4: Checking for exposed admin panels with nuclei..."
    
    if command -v nuclei &> /dev/null; then
        timeout 300s nuclei -l "$alive_file" \
            -t exposed-panels/ \
            -t technologies/ \
            -tags panel,admin,login \
            -severity info,low,medium,high,critical \
            -c 30 \
            -rate-limit 150 \
            -o "$exposed_panels" \
            -silent 2>/dev/null
        
        if [ -s "$exposed_panels" ]; then
            local exposed_count=$(wc -l < "$exposed_panels")
            log_success "Found ${exposed_count} exposed panels/services"
            head -10 "$exposed_panels"
        else
            log_info "No exposed panels detected by nuclei"
            touch "$exposed_panels"
        fi
    fi
    
    #---------------------------------------------------------------------------
    # Summary
    #---------------------------------------------------------------------------
    separator
    echo ""
    echo -e "${WHITE}╔═══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${WHITE}║           🔓 PRIVILEGE ESCALATION SUMMARY 🔓                  ║${NC}"
    echo -e "${WHITE}╠═══════════════════════════════════════════════════════════════╣${NC}"
    echo -e "${WHITE}║${NC}  📁 Admin Panels Found:     $(wc -l < "$admin_panels" 2>/dev/null || echo "0")                              ${WHITE}║${NC}"
    echo -e "${WHITE}║${NC}  🔑 IDOR Candidates:        $(wc -l < "$idor_results" 2>/dev/null || echo "0")                              ${WHITE}║${NC}"
    echo -e "${WHITE}║${NC}  🚪 Auth Bypass Issues:     $(wc -l < "$auth_bypass" 2>/dev/null || echo "0")                              ${WHITE}║${NC}"
    echo -e "${WHITE}║${NC}  🖥️  Exposed Panels:         $(wc -l < "$exposed_panels" 2>/dev/null || echo "0")                              ${WHITE}║${NC}"
    echo -e "${WHITE}╚═══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    log_info "Results saved in: ${privesc_dir}/"
    
    # Cleanup
    rm -f "$admin_wordlist"
}

generate_summary() {
    log_step "GENERATING FINAL REPORT"
    
    local output_dir=$1
    local report_file="${output_dir}/SUMMARY_REPORT.md"
    local domain=$2
    
    # Count REAL vulnerabilities from each scan (not logs)
    # XSS: Count only actual findings (JSON with "type":"V" or lines with [V])
    local xss_count=0
    if [ -f "${output_dir}/xss_results.txt" ]; then
        # Count JSON vulnerability entries or dalfox [V] markers
        xss_count=$(grep -cE '"type"\s*:\s*"V"|^\[V\]|\{"type":"V"' "${output_dir}/xss_results.txt" 2>/dev/null || echo "0")
    fi
    
    # SQLi: Count only confirmed injectable (not "might not be injectable")
    local sqli_count=0
    if [ -f "${output_dir}/sqli_results.txt" ]; then
        sqli_count=$(grep -ciE "is vulnerable|Parameter.*injectable|sqlmap identified" "${output_dir}/sqli_results.txt" 2>/dev/null || echo "0")
    fi
    
    # CORS: Count actual findings
    local cors_count=$(grep -cE "^\[CRITICAL\]|^\[HIGH\]" "${output_dir}/cors_results.txt" 2>/dev/null || echo "0")
    
    # Nuclei: Count findings (excluding info)
    local nuclei_count=$(wc -l < "${output_dir}/nuclei_results.txt" 2>/dev/null || echo "0")
    
    # Admin panels: Only count 200 (directly accessible) - exclude 301/302 redirects
    local admin_panels_accessible=$(grep -c "^\[200\]" "${output_dir}/privesc/admin_panels.txt" 2>/dev/null || echo "0")
    local admin_panels_auth=$(grep -cE "^\[(401|403)\]" "${output_dir}/privesc/admin_panels.txt" 2>/dev/null || echo "0")
    
    # IDOR: Count actual findings
    local idor_count=$(grep -c "POTENTIAL IDOR" "${output_dir}/privesc/idor_results.txt" 2>/dev/null || echo "0")
    
    # Auth bypass
    local auth_bypass=$(wc -l < "${output_dir}/privesc/auth_bypass.txt" 2>/dev/null || echo "0")
    
    cat > "$report_file" << EOF
# 🎯 Reconnaissance Report

## Target Information
- **Domain:** ${domain}
- **Date:** $(date '+%Y-%m-%d %H:%M:%S')
- **Output Directory:** ${output_dir}

---

## 📊 Discovery Statistics

| Phase | File | Count |
|-------|------|-------|
| Subdomains | subdomains.txt | $(wc -l < "${output_dir}/subdomains.txt" 2>/dev/null || echo "0") |
| Alive Hosts | alive.txt | $(wc -l < "${output_dir}/alive.txt" 2>/dev/null || echo "0") |
| Open Ports | ports.txt | $(grep -c "open" "${output_dir}/ports.txt" 2>/dev/null || echo "0") |
| Technologies | technologies.txt | $(wc -l < "${output_dir}/technologies.txt" 2>/dev/null || echo "0") |

---

## 🚨 VULNERABILITY FINDINGS

### Summary Table

| Type | Count | Severity | File |
|------|-------|----------|------|
| 🔴 **XSS (Cross-Site Scripting)** | ${xss_count} | HIGH | xss_results.txt |
| 🟠 **SQL Injection** | ${sqli_count} | CRITICAL | sqli_results.txt |
| 🟡 **CORS Misconfiguration** | ${cors_count} | MEDIUM | cors_results.txt |
| 🔵 **Nuclei Findings** | ${nuclei_count} | MIXED | nuclei_results.txt |
| 🟢 **Admin Panels (Accessible)** | ${admin_panels_accessible} | CRITICAL | privesc/admin_panels.txt |
| 🟣 **Admin Panels (Auth Required)** | ${admin_panels_auth} | INFO | privesc/admin_panels.txt |
| 🟤 **IDOR Candidates** | ${idor_count} | HIGH | privesc/idor_results.txt |
| ⚫ **Auth Bypass** | ${auth_bypass} | CRITICAL | privesc/auth_bypass.txt |

---

### 🔴 XSS Vulnerabilities (${xss_count} found)

\`\`\`
$(if [ -s "${output_dir}/xss_results.txt" ]; then
    head -10 "${output_dir}/xss_results.txt" 2>/dev/null | while read line; do
        echo "$line" | jq -r '"[" + .severity + "] " + .data + " | Param: " + .param' 2>/dev/null || echo "$line"
    done
else
    echo "No XSS vulnerabilities found"
fi)
\`\`\`

---

### 🟠 SQL Injection (${sqli_count} found)

\`\`\`
$(if [ -s "${output_dir}/sqli_results.txt" ]; then
    grep -i "injectable\|vulnerable\|payload" "${output_dir}/sqli_results.txt" 2>/dev/null | head -10
else
    echo "No SQL injection vulnerabilities found"
fi)
\`\`\`

---

### 🟡 CORS Misconfiguration (${cors_count} found)

\`\`\`
$(if [ -s "${output_dir}/cors_results.txt" ]; then
    cat "${output_dir}/cors_results.txt" 2>/dev/null | head -10
else
    echo "No CORS misconfigurations found"
fi)
\`\`\`

---

### 🔵 Nuclei Vulnerability Scan

**Severity Breakdown:**
\`\`\`
$(if [ -f "${output_dir}/nuclei_results.txt" ] && [ -s "${output_dir}/nuclei_results.txt" ]; then
    echo "🔴 Critical: $(grep -c "\[critical\]" "${output_dir}/nuclei_results.txt" 2>/dev/null || echo "0")"
    echo "🟠 High:     $(grep -c "\[high\]" "${output_dir}/nuclei_results.txt" 2>/dev/null || echo "0")"
    echo "🟡 Medium:   $(grep -c "\[medium\]" "${output_dir}/nuclei_results.txt" 2>/dev/null || echo "0")"
    echo "🟢 Low:      $(grep -c "\[low\]" "${output_dir}/nuclei_results.txt" 2>/dev/null || echo "0")"
    echo "ℹ️  Info:     $(grep -c "\[info\]" "${output_dir}/nuclei_results.txt" 2>/dev/null || echo "0")"
    echo ""
    echo "📋 Top Findings:"
    grep -E "\[(critical|high|medium)\]" "${output_dir}/nuclei_results.txt" 2>/dev/null | head -10
else
    echo "No nuclei vulnerabilities found"
fi)
\`\`\`

---

### 🔓 Privilege Escalation Findings

**🚨 Directly Accessible Endpoints (${admin_panels_accessible} found):**
\`\`\`
$(if [ -s "${output_dir}/privesc/admin_panels.txt" ] && grep -q "^\[200\]" "${output_dir}/privesc/admin_panels.txt"; then
    grep "^\[200\]" "${output_dir}/privesc/admin_panels.txt" 2>/dev/null | head -15
else
    echo "No directly accessible admin panels found (good!)"
fi)
\`\`\`

**🔒 Auth-Required Endpoints (${admin_panels_auth} found - 401/403):**
\`\`\`
$(if [ -s "${output_dir}/privesc/admin_panels.txt" ] && grep -qE "^\[(401|403)\]" "${output_dir}/privesc/admin_panels.txt"; then
    grep -E "^\[(401|403)\]" "${output_dir}/privesc/admin_panels.txt" 2>/dev/null | head -10
else
    echo "No auth-protected endpoints found"
fi)
\`\`\`

**IDOR Candidates (${idor_count} found):**
\`\`\`
$(if [ -s "${output_dir}/privesc/idor_results.txt" ]; then
    head -5 "${output_dir}/privesc/idor_results.txt" 2>/dev/null
else
    echo "No IDOR vulnerabilities found"
fi)
\`\`\`

---

## 📁 Output Files

| Category | Files |
|----------|-------|
| **Discovery** | subdomains.txt, alive.txt, technologies.txt |
| **Ports** | ports.txt, ports.xml |
| **Screenshots** | screenshots/ |
| **XSS** | xss_results.txt, xss_results.json |
| **SQLi** | sqli_results.txt |
| **CORS** | cors_results.txt |
| **Nuclei** | nuclei_results.txt, nuclei_results.json, nuclei_critical.txt |
| **PrivEsc** | privesc/admin_panels.txt, privesc/idor_results.txt, privesc/auth_bypass.txt |

---

## 🔧 Tools Used

- **Subdomain Enumeration:** subfinder, assetfinder, crt.sh
- **HTTP Probing:** httpx
- **Port Scanning:** nmap
- **Screenshots:** gowitness
- **XSS Scanning:** dalfox
- **SQLi Scanning:** ghauri/sqlmap
- **Vulnerability Scanning:** nuclei

---

## ⚠️ Recommendations

$(if [ "$xss_count" -gt 0 ] || [ "$sqli_count" -gt 0 ]; then
    echo "### 🚨 CRITICAL ACTIONS REQUIRED"
    echo ""
    if [ "$xss_count" -gt 0 ]; then
        echo "1. **XSS Found** - Validate and report XSS vulnerabilities immediately"
    fi
    if [ "$sqli_count" -gt 0 ]; then
        echo "2. **SQLi Found** - SQL Injection is critical, investigate further"
    fi
    echo ""
fi)

1. Review all findings manually before reporting
2. Validate false positives
3. Document PoC for each valid vulnerability
4. Follow responsible disclosure guidelines

---

*Report generated by Automated Recon Script v2.0*
*Scan completed at: $(date '+%Y-%m-%d %H:%M:%S')*
EOF

    log_success "Summary report saved to: ${report_file}"
}

#===============================================================================
# CLEANUP FUNCTION
#===============================================================================

cleanup() {
    log_info "Cleaning up temporary files..."
    # Add any cleanup tasks here
}

#===============================================================================
# USAGE FUNCTION
#===============================================================================

usage() {
    echo -e "${CYAN}Usage:${NC} $0 -d <domain> [-o <output_dir>] [-s] [-h]"
    echo ""
    echo -e "${CYAN}Options:${NC}"
    echo "  -d, --domain      Target domain (required)"
    echo "  -o, --output      Custom output directory (optional)"
    echo "  -s, --skip-vuln   Skip vulnerability scanning (faster recon)"
    echo "  -h, --help        Show this help message"
    echo ""
    echo -e "${CYAN}Examples:${NC}"
    echo "  $0 -d example.com"
    echo "  $0 -d example.com -o /tmp/recon"
    echo "  $0 -d example.com -s"
    echo ""
}

#===============================================================================
# MAIN FUNCTION
#===============================================================================

main() {
    local domain=""
    local output_dir=""
    local skip_vuln=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -d|--domain)
                domain="$2"
                shift 2
                ;;
            -o|--output)
                output_dir="$2"
                shift 2
                ;;
            -s|--skip-vuln)
                skip_vuln=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
    
    # Validate domain
    if [ -z "$domain" ]; then
        log_error "Domain is required!"
        usage
        exit 1
    fi
    
    # Set default output directory with timestamp
    if [ -z "$output_dir" ]; then
        timestamp=$(date +"%Y%m%d_%H%M%S")
        output_dir="./recon_${domain}_${timestamp}"
    fi
    
    # Display banner
    banner
    
    # Start timer
    start_time=$(date +%s)
    
    echo -e "${WHITE}Target Domain:${NC} ${GREEN}${domain}${NC}"
    echo -e "${WHITE}Output Directory:${NC} ${GREEN}${output_dir}${NC}"
    echo -e "${WHITE}Started at:${NC} ${GREEN}$(date '+%Y-%m-%d %H:%M:%S')${NC}"
    separator
    
    # Create output directory
    mkdir -p "$output_dir"
    log_success "${EMOJI_FOLDER} Output directory created: ${output_dir}"
    
    # Run all phases
    check_tools
    
    subdomain_enum "$domain" "$output_dir"
    
    alive_check "$output_dir"
    
    port_scan "$output_dir"
    
    tech_detect "$output_dir"
    
    screenshot_capture "$output_dir"
    
    if [ "$skip_vuln" = false ]; then
        # Enhanced vulnerability scanning pipeline
        param_discovery "$output_dir"
        xss_scan "$output_dir"
        cors_scan "$output_dir"
        vuln_scan "$output_dir"
        sqli_scan "$output_dir"
        privesc_scan "$output_dir"
    else
        log_warning "Skipping vulnerability scan (--skip-vuln flag)"
    fi
    
    generate_summary "$output_dir" "$domain"
    
    # Calculate elapsed time
    end_time=$(date +%s)
    elapsed=$((end_time - start_time))
    elapsed_min=$((elapsed / 60))
    elapsed_sec=$((elapsed % 60))
    
    # Final message
    echo ""
    echo -e "${GREEN}═══════════════════════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}${EMOJI_DONE} RECONNAISSANCE COMPLETE!${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${WHITE}Time elapsed:${NC} ${elapsed_min}m ${elapsed_sec}s"
    echo -e "${WHITE}Results saved to:${NC} ${GREEN}${output_dir}${NC}"
    echo -e "${WHITE}Summary report:${NC} ${GREEN}${output_dir}/SUMMARY_REPORT.md${NC}"
    echo ""
    
    # Cleanup
    cleanup
}

# Trap for cleanup on exit
trap cleanup EXIT

# Run main function with all arguments
main "$@"
