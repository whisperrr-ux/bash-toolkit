# Bash Security Toolkit

Linux/Unix shell scripts for security auditing and monitoring.

## Scripts

| Script | Description |
|--------|-------------|
| `sysaudit.sh` | Comprehensive system security audit |
| `logwatch.sh` | Real-time security log monitor |
| `portscan.sh` | Simple TCP port scanner (no dependencies) |
| `hashfiles.sh` | Bulk file hasher and integrity verifier |
| `useraudit.sh` | User accounts and permissions audit |

## Installation

```bash
chmod +x *.sh
```

## Usage

### System Audit
```bash
./sysaudit.sh
./sysaudit.sh /path/to/output
```

### Log Monitor
```bash
./logwatch.sh
./logwatch.sh -f /var/log/auth.log
./logwatch.sh -p "sudo" -n 100
./logwatch.sh -a  # show all lines
```

### Port Scanner
```bash
./portscan.sh 192.168.1.1 -c          # common ports
./portscan.sh example.com -p 1-1000   # port range
./portscan.sh 10.0.0.1 -p 22,80,443   # specific ports
./portscan.sh host -t 2 -v            # 2s timeout, verbose
```

### File Hasher
```bash
./hashfiles.sh hash /var/www -r -o hashes.txt
./hashfiles.sh hash /etc -a sha512
./hashfiles.sh verify hashes.txt
```

### User Audit
```bash
./useraudit.sh
sudo ./useraudit.sh  # for full access
```

## Requirements

- Bash 4.0+
- Standard Unix utilities (grep, awk, find, etc.)
- Some scripts need root for full functionality

## Notes

- Scripts use portable syntax where possible
- Tested on Ubuntu, Debian, CentOS, and macOS
- Port scanner uses `/dev/tcp` (bash built-in, may not work on all systems)
