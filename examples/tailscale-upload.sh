#!/usr/bin/env bash
# Upload multiple PNGs to remote VM via Tailscale SSH (bypass ACL/firewall)
# Usage: ./tailscale-upload.sh user@vm-name /remote/dir/path file1.png file2.png ...

set -e
TARGET="$1"          # e.g. root@lucas-ambiente
REMOTE_DIR="$2"      # e.g. /var/www/site/assets/
shift 2

if [ -z "$TARGET" ] || [ -z "$REMOTE_DIR" ] || [ $# -eq 0 ]; then
  echo "Usage: $0 <user@vm-name> <remote-dir> <file1> [file2 ...]"
  exit 1
fi

# Ensure remote dir exists
tailscale ssh "$TARGET" -- "mkdir -p $REMOTE_DIR && chmod 755 $REMOTE_DIR" || {
  echo "Failed to create remote dir"
  exit 1
}

# Upload files in parallel
echo "Uploading $# files to $TARGET:$REMOTE_DIR..."
for f in "$@"; do
  if [ ! -f "$f" ]; then
    echo "  ✗ MISSING: $f"
    continue
  fi
  fname=$(basename "$f")
  sz=$(stat -c %s "$f")
  (
    cat "$f" | tailscale ssh "$TARGET" -- "cat > $REMOTE_DIR/$fname" \
      && echo "  ✓ $fname ($sz bytes)" \
      || echo "  ✗ $fname FAILED"
  ) &
done

wait
echo ""
echo "Done. Verify on remote:"
echo "  tailscale ssh $TARGET -- ls -la $REMOTE_DIR"
