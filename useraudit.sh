#!/bin/bash
#
# useraudit.sh - User and permission auditor
# Author: ByteCreeper
#

echo "[*] User Security Audit"
echo "========================================"
echo "Host: $(hostname)"
echo "Date: $(date)"
echo "========================================"

echo -e "\n[CURRENT SESSION]"
echo "User: $(whoami)"
echo "UID: $(id -u)"
echo "Groups: $(groups)"

echo -e "\n[USER ACCOUNTS]"
echo "Users with login shells:"
while IFS=: read -r user _ uid gid _ home shell; do
    if [[ "$shell" == */bash || "$shell" == */sh || "$shell" == */zsh ]]; then
        # Check if user has logged in recently
        lastlog=$(lastlog -u "$user" 2>/dev/null | tail -1)
        echo "  $user (UID:$uid) - $shell"
        echo "    Home: $home"
        
        # Check for SSH keys
        if [ -f "$home/.ssh/authorized_keys" ]; then
            keycount=$(wc -l < "$home/.ssh/authorized_keys" 2>/dev/null || echo 0)
            echo "    SSH keys: $keycount"
        fi
    fi
done < /etc/passwd

echo -e "\n[PRIVILEGED USERS]"
echo "UID 0 accounts:"
awk -F: '$3 == 0 {print "  " $1}' /etc/passwd

echo -e "\nSudo group members:"
getent group sudo wheel 2>/dev/null | cut -d: -f4 | tr ',' '\n' | while read user; do
    [ -n "$user" ] && echo "  $user"
done

echo -e "\nSudoers NOPASSWD entries:"
grep -r "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#" | while read line; do
    echo "  $line"
done

echo -e "\n[RECENT ACTIVITY]"
echo "Last 10 logins:"
last -n 10 2>/dev/null | head -10

echo -e "\nCurrently logged in:"
who 2>/dev/null

echo -e "\n[PASSWORD STATUS]"
echo "Accounts with empty passwords:"
awk -F: '($2 == "" || $2 == "!") && $1 !~ /^(#|nobody|nologin)/ {print "  " $1 " (WARNING)"}' /etc/shadow 2>/dev/null || echo "  (requires root)"

echo -e "\nPassword aging:"
echo "  Checking /etc/login.defs..."
grep -E "^(PASS_MAX_DAYS|PASS_MIN_DAYS|PASS_WARN_AGE)" /etc/login.defs 2>/dev/null | while read line; do
    echo "    $line"
done

echo -e "\n[HOME DIRECTORY PERMISSIONS]"
echo "Checking /home permissions..."
for dir in /home/*; do
    if [ -d "$dir" ]; then
        perms=$(stat -c "%a" "$dir" 2>/dev/null)
        owner=$(stat -c "%U" "$dir" 2>/dev/null)
        
        # Flag if world-readable/writable
        if [ "${perms: -1}" != "0" ]; then
            echo "  [WARN] $dir ($perms) - world accessible"
        else
            echo "  [OK] $dir ($perms)"
        fi
    fi
done

echo -e "\n[SSH SECURITY]"
if [ -f /etc/ssh/sshd_config ]; then
    echo "SSH Configuration:"
    
    rootlogin=$(grep -E "^PermitRootLogin" /etc/ssh/sshd_config | awk '{print $2}')
    passauth=$(grep -E "^PasswordAuthentication" /etc/ssh/sshd_config | awk '{print $2}')
    pubkey=$(grep -E "^PubkeyAuthentication" /etc/ssh/sshd_config | awk '{print $2}')
    
    [ -z "$rootlogin" ] && rootlogin="(default: prohibit-password)"
    [ -z "$passauth" ] && passauth="(default: yes)"
    [ -z "$pubkey" ] && pubkey="(default: yes)"
    
    echo "  PermitRootLogin: $rootlogin"
    echo "  PasswordAuthentication: $passauth"
    echo "  PubkeyAuthentication: $pubkey"
    
    # Check for key-only auth
    if [ "$passauth" = "no" ] && [ "$pubkey" = "yes" ]; then
        echo "  [GOOD] Key-only authentication enabled"
    fi
    
    # Check for root login
    if [ "$rootlogin" = "yes" ]; then
        echo "  [WARN] Root login is enabled"
    fi
fi

echo -e "\n[AUTHENTICATION LOGS]"
echo "Recent failed authentications:"
if [ -f /var/log/auth.log ]; then
    grep "authentication failure\|Failed password" /var/log/auth.log 2>/dev/null | tail -10
elif [ -f /var/log/secure ]; then
    grep "authentication failure\|Failed password" /var/log/secure 2>/dev/null | tail -10
else
    echo "  (log file not accessible)"
fi

echo -e "\n========================================"
echo "[*] Audit complete"
