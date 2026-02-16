#!/bin/bash
#
# hashfiles.sh - Bulk file hasher and integrity checker
# Author: ByteCreeper
#

usage() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  hash <path>     Generate hashes for files"
    echo "  verify <file>   Verify files against hash file"
    echo ""
    echo "Options:"
    echo "  -a <algo>       Algorithm: md5, sha1, sha256, sha512 (default: sha256)"
    echo "  -r              Recursive"
    echo "  -o <file>       Output file"
    echo "  -e <ext>        Filter by extension"
    echo ""
    echo "Examples:"
    echo "  $0 hash /var/www -r -a sha256 -o hashes.txt"
    echo "  $0 verify hashes.txt"
    exit 1
}

ALGO="sha256"
RECURSIVE=false
OUTPUT=""
EXTENSION=""

get_hash_cmd() {
    case $1 in
        md5) echo "md5sum" ;;
        sha1) echo "sha1sum" ;;
        sha256) echo "sha256sum" ;;
        sha512) echo "sha512sum" ;;
        *) echo "sha256sum" ;;
    esac
}

hash_files() {
    local path="$1"
    local hashcmd=$(get_hash_cmd "$ALGO")
    
    if ! command -v "$hashcmd" &>/dev/null; then
        echo "Error: $hashcmd not found"
        exit 1
    fi
    
    echo "[*] Hashing files in: $path" >&2
    echo "[*] Algorithm: $ALGO" >&2
    
    local find_opts="-type f"
    if [ "$RECURSIVE" = false ]; then
        find_opts="$find_opts -maxdepth 1"
    fi
    
    if [ -n "$EXTENSION" ]; then
        find_opts="$find_opts -name '*.$EXTENSION'"
    fi
    
    local count=0
    
    eval "find '$path' $find_opts" 2>/dev/null | while read -r file; do
        if [ -f "$file" ] && [ -r "$file" ]; then
            hash=$($hashcmd "$file" 2>/dev/null | awk '{print $1}')
            if [ -n "$hash" ]; then
                echo "$hash  $file"
                ((count++))
            fi
        fi
    done
    
    echo "[*] Hashed files" >&2
}

verify_files() {
    local hashfile="$1"
    
    if [ ! -f "$hashfile" ]; then
        echo "Error: Hash file not found: $hashfile"
        exit 1
    fi
    
    echo "[*] Verifying against: $hashfile"
    
    # Detect algorithm from hash length
    first_hash=$(head -1 "$hashfile" | awk '{print $1}')
    hash_len=${#first_hash}
    
    case $hash_len in
        32) ALGO="md5" ;;
        40) ALGO="sha1" ;;
        64) ALGO="sha256" ;;
        128) ALGO="sha512" ;;
    esac
    
    echo "[*] Detected algorithm: $ALGO"
    
    local hashcmd=$(get_hash_cmd "$ALGO")
    local passed=0
    local failed=0
    local missing=0
    
    while IFS= read -r line; do
        [[ "$line" =~ ^# ]] && continue
        [[ -z "$line" ]] && continue
        
        expected=$(echo "$line" | awk '{print $1}')
        filepath=$(echo "$line" | sed 's/^[a-f0-9]*  //')
        
        if [ ! -f "$filepath" ]; then
            echo "[MISSING] $filepath"
            ((missing++))
            continue
        fi
        
        actual=$($hashcmd "$filepath" 2>/dev/null | awk '{print $1}')
        
        if [ "$expected" = "$actual" ]; then
            echo "[OK] $filepath"
            ((passed++))
        else
            echo "[FAILED] $filepath"
            echo "  Expected: $expected"
            echo "  Actual:   $actual"
            ((failed++))
        fi
    done < "$hashfile"
    
    echo ""
    echo "========================================"
    echo "Results: $passed passed, $failed failed, $missing missing"
    
    if [ $failed -gt 0 ] || [ $missing -gt 0 ]; then
        return 1
    fi
    return 0
}

# Parse arguments
COMMAND=""
TARGET=""

while [[ $# -gt 0 ]]; do
    case $1 in
        hash|verify) COMMAND="$1"; shift ;;
        -a) ALGO="$2"; shift 2 ;;
        -r) RECURSIVE=true; shift ;;
        -o) OUTPUT="$2"; shift 2 ;;
        -e) EXTENSION="$2"; shift 2 ;;
        -h|--help) usage ;;
        -*) echo "Unknown option: $1"; usage ;;
        *) TARGET="$1"; shift ;;
    esac
done

if [ -z "$COMMAND" ] || [ -z "$TARGET" ]; then
    usage
fi

case $COMMAND in
    hash)
        if [ -n "$OUTPUT" ]; then
            hash_files "$TARGET" > "$OUTPUT"
            echo "[+] Hashes saved to: $OUTPUT"
        else
            hash_files "$TARGET"
        fi
        ;;
    verify)
        verify_files "$TARGET"
        ;;
    *)
        usage
        ;;
esac
