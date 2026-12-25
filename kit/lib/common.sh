# shellcheck shell=bash
# Shared settings and helpers for the lab kit. Sourced by bin/lab and by every exam script.

LAB_ROOT=${LAB_ROOT:-/opt/labkit}
LAB_STATE=/var/lib/labkit
LAB_ETC=/etc/labkit
LAB_WWW=/var/www/labkit
LAB_KEY=$LAB_ROOT/lib/labkey
LAB_VERSION=$(cat "$LAB_ROOT/VERSION" 2>/dev/null || echo unknown)

LAB_NET_PREFIX=192.168.56
NODE1_IP=$LAB_NET_PREFIX.11
NODE2_IP=$LAB_NET_PREFIX.12
NODE2_IP6=fd00:56::12
LAB_DOMAIN=lab.test
LAB_ROOT_PASSWORD=practice

die()  { printf 'lab: %s\n' "$*" >&2; exit 1; }
note() { printf '%s\n' "$*"; }
need_root() { [[ $EUID -eq 0 ]] || die "run this as root (for example: sudo lab $*)"; }

lab_role() { cat "$LAB_ETC/role" 2>/dev/null; }
other_role() { [[ $(lab_role) == node1 ]] && echo node2 || echo node1; }
other_ip() { [[ $(lab_role) == node1 ]] && echo "$NODE2_IP" || echo "$NODE1_IP"; }
my_ip() { [[ $(lab_role) == node1 ]] && echo "$NODE1_IP" || echo "$NODE2_IP"; }

# Run a command on the other node as root, using the kit's control key.
on_other() {
  ssh -i "$LAB_KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
      -o LogLevel=ERROR -o ConnectTimeout=6 -o ServerAliveInterval=10 "root@$(other_ip)" "$@"
}
other_reachable() { on_other true >/dev/null 2>&1; }

# --- remembered values (written by setup scripts, read by graders) ---------------------------
remember() { mkdir -p "$LAB_STATE/vars"; printf '%s\n' "$2" >"$LAB_STATE/vars/$1"; }
recall()   { cat "$LAB_STATE/vars/$1" 2>/dev/null; }

current_exam() { cat "$LAB_STATE/exam" 2>/dev/null; }
exam_dir() { printf '%s/exams/%s' "$LAB_ROOT" "$1"; }
exam_ids() { find "$LAB_ROOT/exams" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null | sort; }
exam_title() { sed -n 's/^TITLE="\(.*\)"$/\1/p' "$(exam_dir "$1")/exam.conf" 2>/dev/null; }

# --- lab disks --------------------------------------------------------------------------------
# The extra, empty disks the exams are allowed to use. They are adopted once at bootstrap
# (stable /dev/disk/by-path names in $LAB_ETC/disks) so an exam never touches any other disk.
os_disks() {
  local src d
  for src in $(findmnt -rno SOURCE / /boot /boot/efi 2>/dev/null | sort -u); do
    while read -r d; do [[ -n $d ]] && echo "$d"; done < <(lsblk -rnso NAME,TYPE "$src" 2>/dev/null | awk '$2=="disk"{print $1}')
  done | sort -u
}
candidate_disks() {   # empty whole disks, 1-64 GiB, not carrying the operating system
  local name size type
  while read -r name size type; do
    [[ $type == disk ]] || continue
    os_disks | grep -qx "$name" && continue
    (( size >= 1073741824 && size <= 68719476736 )) || continue
    [[ $(lsblk -rno NAME "/dev/$name" | wc -l) -eq 1 ]] || continue
    [[ -z $(wipefs -n "/dev/$name" 2>/dev/null) ]] || continue
    echo "$name"
  done < <(lsblk -brndo NAME,SIZE,TYPE)
}
stable_path() {       # /dev/vdb -> /dev/disk/by-path/... (first match), falls back to the device itself
  local dev=$1 l
  for l in /dev/disk/by-path/*; do
    [[ -e $l && $(readlink -f "$l") == "$dev" ]] && { echo "$l"; return; }
  done
  echo "$dev"
}
lab_disk() {          # lab_disk N -> current device name of the Nth adopted disk (/dev/vdb ...)
  local p
  p=$(sed -n "${1}p" "$LAB_ETC/disks" 2>/dev/null)
  [[ -n $p && -e $p ]] || return 1
  readlink -f "$p"
}
lab_disk_count() { grep -c . "$LAB_ETC/disks" 2>/dev/null || echo 0; }
part_dev() {          # part_dev /dev/vdb 2 -> /dev/vdb2 ; /dev/nvme0n2 2 -> /dev/nvme0n2p2
  [[ $1 =~ [0-9]$ ]] && echo "${1}p$2" || echo "$1$2"
}

# node2 hands out the kit's own package repository, Flatpak repository and a download area.
www_sync() {
  install -d -m 755 "$LAB_WWW" "$LAB_WWW/pub" "$LAB_WWW/repo"
  rm -rf "$LAB_WWW/repo/extras" "$LAB_WWW/flatpak"
  cp -r "$LAB_ROOT/repo/extras" "$LAB_WWW/repo/extras"
  cp "$LAB_ROOT/repo/RPM-GPG-KEY-labkit" "$LAB_WWW/repo/"
  cp -r "$LAB_ROOT/flatpak" "$LAB_WWW/flatpak"
  chmod -R a+rX "$LAB_WWW"
  restorecon -R "$LAB_WWW" >/dev/null 2>&1 || true
}

# The network interface that carries the lab network.
lab_if() { cat "$LAB_ETC/lab_if" 2>/dev/null; }
