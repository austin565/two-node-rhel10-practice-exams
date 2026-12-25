#!/usr/bin/env bash
# Installs the lab kit into this virtual machine and prepares it as node1 or node2.
#   sudo bash install.sh node1          (asks for confirmation)
#   sudo bash install.sh node2 --yes    (no question; used by the Vagrantfile)
set -euo pipefail
role=${1:-}
yes=${2:-}
if [[ $role != node1 && $role != node2 ]]; then
  echo "usage: sudo bash install.sh node1|node2 [--yes]" >&2
  exit 2
fi
if [[ $EUID -ne 0 ]]; then
  echo "run this as root, for example: sudo bash install.sh $role" >&2
  exit 2
fi
src=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
dest=/opt/labkit
if [[ $src != "$dest" ]]; then
  rm -rf "$dest.new"
  cp -r "$src" "$dest.new"
  rm -rf "$dest"
  mv "$dest.new" "$dest"
fi
chown -R root:root "$dest"
chmod -R u+rwX,go+rX,go-w "$dest"
chmod 755 "$dest/bin/lab" "$dest/install.sh"
chmod 600 "$dest/lib/labkey"
restorecon -R "$dest" >/dev/null 2>&1 || true
rm -f /usr/local/sbin/lab
ln -sfn "$dest/bin/lab" /usr/bin/lab     # /usr/bin so that "sudo lab" works (sudo's secure_path has no /usr/local)
exec "$dest/bin/lab" bootstrap "$role" $yes
