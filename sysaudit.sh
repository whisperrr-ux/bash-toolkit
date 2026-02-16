#!/bin/bash
#
# sysaudit.sh - Linux system security audit
# Author: ByteCreeper
#

set -e

OUTPUT_DIR="${1:-.}"
HOSTNAME=$(hostname)
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT="$OUTPUT_DIR/sysaudit_${HOSTNAME}_${TIMESTAMP}.txt"

echo "[*] Linux System Security Audit"
echo "[*] Output: $REPORT"
echo "========================================"

{
    echo "========================================"
    echo "SYSTEM SECURITY AUDIT"
    echo "Host: $HOSTNAME"
    echo "Date: $(date)"
    echo "========================================"

    echo -e "\n[SYSTEM INFO]"
    echo "Kernel: $(uname -r)"
    echo "OS: $(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d'"' -f2)"
    echo "Uptime: $(uptime -p 2>/dev/null || uptime)"
    echo "Architecture: $(uname -m)"

    echo -e "\n[USERS]"
    echo "Current user: $(whoami)"
    echo "Logged in users:"
    who 2>/dev/null || echo "  (unable to determine)"
    
    echo -e "\nUsers with shell access:"
    grep -E '/bin/(bash|sh|zsh)' /etc/passwd 2>/dev/null | cut -d: -f1 | while read u; do
        echo "  $u"
    done

    echo -e "\n[SUDO CONFIGURATION]"
    if [ -f /etc/sudoers ]; then
        echo "Sudoers entries (non-comments):"
        grep -v '^#' /etc/sudoers 2>/dev/null | grep -v '^$' | head -20
    fi
    
    echo -e "\nUsers in sudo/wheel group:"
    getent group sudo wheel 2>/dev/null | cut -d: -f4

    echo -e "\n[NETWORK]"
    echo "IP Addresses:"
    ip -4 addr show 2>/dev/null | grep inet | awk '{print "  " $2 " on " $NF}' || \
        ifconfig 2>/dev/null | grep "inet " | awk '{print "  " $2}'
    
    echo -e "\nListening ports:"
    ss -tlnp 2>/dev/null | tail -n +2 || netstat -tlnp 2>/dev/null | tail -n +2

    echo -e "\n[FIREWALL]"
    if command -v ufw &>/dev/null; then
        echo "UFW Status:"
        ufw status 2>/dev/null || echo "  (requires root)"
    elif command -v firewall-cmd &>/dev/null; then
        echo "Firewalld Status:"
        firewall-cmd --state 2>/dev/null || echo "  (requires root)"
    else
        echo "iptables rules:"
        iptables -L -n 2>/dev/null | head -20 || echo "  (requires root)"
    fi

    echo -e "\n[RUNNING SERVICES]"
    systemctl list-units --type=service --state=running 2>/dev/null | head -25 || \
        service --status-all 2>/dev/null | grep '+' | head -20

    echo -e "\n[CRON JOBS]"
    echo "System crontab:"
    cat /etc/crontab 2>/dev/null | grep -v '^#' | grep -v '^$' | head -10
    
    echo -e "\nUser cron jobs:"
    crontab -l 2>/dev/null || echo "  (none or not accessible)"
    
    echo -e "\n/etc/cron.d contents:"
    ls -la /etc/cron.d/ 2>/dev/null

    echo -e "\n[SSH CONFIGURATION]"
    if [ -f /etc/ssh/sshd_config ]; then
        echo "Key settings:"
        grep -E "^(PermitRootLogin|PasswordAuthentication|PubkeyAuthentication|Port)" /etc/ssh/sshd_config 2>/dev/null
    fi
    
    echo -e "\nAuthorized keys:"
    for home in /home/* /root; do
        if [ -f "$home/.ssh/authorized_keys" ]; then
            count=$(wc -l < "$home/.ssh/authorized_keys" 2>/dev/null || echo 0)
            echo "  $home: $count keys"
        fi
    done

    echo -e "\n[WORLD-WRITABLE FILES]"
    echo "Checking common directories (limited)..."
    find /tmp /var/tmp /dev/shm -type f -perm -002 2>/dev/null | head -20

    echo -e "\n[SUID/SGID BINARIES]"
    echo "SUID binaries:"
    find /usr/bin /usr/sbin /bin /sbin -perm -4000 2>/dev/null | head -20
    
    echo -e "\nSGID binaries:"
    find /usr/bin /usr/sbin /bin /sbin -perm -2000 2>/dev/null | head -10

    echo -e "\n[RECENT LOGINS]"
    last -n 15 2>/dev/null

    echo -e "\n[FAILED LOGINS]"
    lastb -n 10 2>/dev/null || grep "Failed password" /var/log/auth.log 2>/dev/null | tail -10

    echo -e "\n[INSTALLED PACKAGES (security-related)]"
    if command -v dpkg &>/dev/null; then
        dpkg -l | grep -E "(ssh|ssl|crypto|firewall|audit)" | head -15
    elif command -v rpm &>/dev/null; then
        rpm -qa | grep -E "(ssh|ssl|crypto|firewall|audit)" | head -15
    fi

    echo -e "\n========================================"
    echo "AUDIT COMPLETE"
    echo "========================================"

} | tee "$REPORT"

echo -e "\n[+] Audit saved to: $REPORT"
