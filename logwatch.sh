#!/bin/bash
#
# logwatch.sh - Real-time security log monitor
# Author: ByteCreeper
#

LOGFILES=(
    "/var/log/auth.log"
    "/var/log/secure"
    "/var/log/syslog"
    "/var/log/messages"
)

# Patterns to highlight
ALERT_PATTERNS="Failed password|authentication failure|BREAK-IN|Invalid user|Connection closed.*preauth|Accepted password|session opened|sudo:|su:|COMMAND="
WARNING_PATTERNS="error|warning|denied|refused|timeout|unreachable"

RED='\033[0;31m'
YELLOW='\033[0;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

usage() {
    echo "Usage: $0 [-f logfile] [-p pattern] [-n lines]"
    echo "  -f    Specific log file to monitor"
    echo "  -p    Additional grep pattern"
    echo "  -n    Number of historical lines to show (default: 50)"
    echo "  -a    Show all logs (not just security events)"
    exit 1
}

CUSTOM_LOG=""
CUSTOM_PATTERN=""
LINES=50
SHOW_ALL=false

while getopts "f:p:n:ah" opt; do
    case $opt in
        f) CUSTOM_LOG="$OPTARG" ;;
        p) CUSTOM_PATTERN="$OPTARG" ;;
        n) LINES="$OPTARG" ;;
        a) SHOW_ALL=true ;;
        h) usage ;;
        *) usage ;;
    esac
done

# Find available log file
if [ -n "$CUSTOM_LOG" ]; then
    if [ -f "$CUSTOM_LOG" ]; then
        LOGFILE="$CUSTOM_LOG"
    else
        echo "Error: Log file not found: $CUSTOM_LOG"
        exit 1
    fi
else
    for log in "${LOGFILES[@]}"; do
        if [ -f "$log" ]; then
            LOGFILE="$log"
            break
        fi
    done
fi

if [ -z "$LOGFILE" ]; then
    echo "Error: No log files found. Try running as root."
    exit 1
fi

echo -e "${CYAN}[*] Log Monitor - $(hostname)${NC}"
echo -e "${CYAN}[*] Watching: $LOGFILE${NC}"
echo -e "${CYAN}[*] Press Ctrl+C to stop${NC}"
echo "========================================"

# Show recent history
echo -e "\n${CYAN}[Recent Events]${NC}"
if [ "$SHOW_ALL" = true ]; then
    tail -n "$LINES" "$LOGFILE"
else
    tail -n "$LINES" "$LOGFILE" | grep -E "$ALERT_PATTERNS|$WARNING_PATTERNS" 2>/dev/null
fi

echo -e "\n${CYAN}[Live Monitoring]${NC}"
echo "----------------------------------------"

# Monitor in real-time
tail -F "$LOGFILE" 2>/dev/null | while read line; do
    # Custom pattern
    if [ -n "$CUSTOM_PATTERN" ]; then
        if echo "$line" | grep -qE "$CUSTOM_PATTERN"; then
            echo -e "${GREEN}$line${NC}"
            continue
        fi
    fi
    
    # Alert patterns (red)
    if echo "$line" | grep -qE "$ALERT_PATTERNS"; then
        echo -e "${RED}$line${NC}"
    # Warning patterns (yellow)
    elif echo "$line" | grep -qE "$WARNING_PATTERNS"; then
        echo -e "${YELLOW}$line${NC}"
    # Show all if requested
    elif [ "$SHOW_ALL" = true ]; then
        echo "$line"
    fi
done
