#!/bin/bash
#
# portscan.sh - Simple bash port scanner
# Author: ByteCreeper
#
# No dependencies - uses /dev/tcp
#

usage() {
    echo "Usage: $0 <target> [options]"
    echo "  -p    Port range (e.g., 1-1000 or 22,80,443)"
    echo "  -t    Timeout in seconds (default: 1)"
    echo "  -c    Common ports only"
    echo "  -v    Verbose output"
    echo ""
    echo "Examples:"
    echo "  $0 192.168.1.1 -c"
    echo "  $0 example.com -p 1-100"
    echo "  $0 10.0.0.1 -p 22,80,443,8080"
    exit 1
}

COMMON_PORTS="21 22 23 25 53 80 110 111 135 139 143 443 445 993 995 1433 1521 3306 3389 5432 5900 6379 8080 8443 27017"
TIMEOUT=1
VERBOSE=false
TARGET=""
PORTS=""
USE_COMMON=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -p) PORTS="$2"; shift 2 ;;
        -t) TIMEOUT="$2"; shift 2 ;;
        -c) USE_COMMON=true; shift ;;
        -v) VERBOSE=true; shift ;;
        -h|--help) usage ;;
        -*) echo "Unknown option: $1"; usage ;;
        *) TARGET="$1"; shift ;;
    esac
done

if [ -z "$TARGET" ]; then
    usage
fi

# Parse ports
parse_ports() {
    local spec="$1"
    local result=""
    
    IFS=',' read -ra PARTS <<< "$spec"
    for part in "${PARTS[@]}"; do
        if [[ "$part" == *-* ]]; then
            IFS='-' read start end <<< "$part"
            for ((p=start; p<=end; p++)); do
                result="$result $p"
            done
        else
            result="$result $part"
        fi
    done
    echo $result
}

if [ "$USE_COMMON" = true ]; then
    PORT_LIST=$COMMON_PORTS
elif [ -n "$PORTS" ]; then
    PORT_LIST=$(parse_ports "$PORTS")
else
    PORT_LIST=$COMMON_PORTS
fi

# Count ports
PORT_COUNT=$(echo $PORT_LIST | wc -w)

echo "[*] Scanning $TARGET"
echo "[*] Ports: $PORT_COUNT"
echo "[*] Timeout: ${TIMEOUT}s"
echo "========================================"

OPEN_PORTS=()

scan_port() {
    local host=$1
    local port=$2
    local timeout=$3
    
    (echo >/dev/tcp/$host/$port) 2>/dev/null &
    local pid=$!
    
    # Wait with timeout
    local count=0
    while [ $count -lt $((timeout * 10)) ]; do
        if ! kill -0 $pid 2>/dev/null; then
            wait $pid 2>/dev/null
            return $?
        fi
        sleep 0.1
        ((count++))
    done
    
    kill $pid 2>/dev/null
    return 1
}

# Service names
get_service() {
    local port=$1
    case $port in
        21) echo "ftp" ;;
        22) echo "ssh" ;;
        23) echo "telnet" ;;
        25) echo "smtp" ;;
        53) echo "dns" ;;
        80) echo "http" ;;
        110) echo "pop3" ;;
        143) echo "imap" ;;
        443) echo "https" ;;
        445) echo "smb" ;;
        3306) echo "mysql" ;;
        3389) echo "rdp" ;;
        5432) echo "postgres" ;;
        6379) echo "redis" ;;
        8080) echo "http-proxy" ;;
        27017) echo "mongodb" ;;
        *) echo "unknown" ;;
    esac
}

START_TIME=$(date +%s)
SCANNED=0

for port in $PORT_LIST; do
    if [ "$VERBOSE" = true ]; then
        echo -ne "\r[*] Scanning port $port...    "
    fi
    
    if scan_port "$TARGET" "$port" "$TIMEOUT"; then
        service=$(get_service $port)
        echo -e "\r[+] $port/tcp open ($service)          "
        OPEN_PORTS+=($port)
    fi
    
    ((SCANNED++))
done

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo ""
echo "========================================"
echo "[*] Scan complete"
echo "[*] Duration: ${DURATION}s"
echo "[*] Open ports: ${#OPEN_PORTS[@]}"

if [ ${#OPEN_PORTS[@]} -gt 0 ]; then
    echo ""
    echo "Open ports: ${OPEN_PORTS[*]}"
fi
