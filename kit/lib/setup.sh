# shellcheck shell=bash
# Helpers for exam setup scripts (setup-nodeN.sh), which run as root under `set -euo pipefail`.

set_pw() { echo "$1:$2" | chpasswd; }                 # set_pw USER PASSWORD

hide_repos() {   # move the distribution's repository files away (kept for: lab repos restore)
  local f
  install -d "$LAB_STATE/repos.orig"
  for f in /etc/yum.repos.d/*.repo; do
    [[ -e $f ]] && mv "$f" "$LAB_STATE/repos.orig/"
  done
  dnf clean all >/dev/null 2>&1 || true
}

gpt_disk() { wipefs -aq "$1"; parted -s "$1" mklabel gpt; udevadm settle; }
add_part() {     # add_part DISK START_MIB END_MIB [NAME]  -> prints the new partition's device name
  parted -s "$1" mkpart "${4:-data}" "${2}MiB" "${3}MiB" >/dev/null
  partprobe "$1" 2>/dev/null || true
  udevadm settle
  lsblk -nrpo NAME,TYPE "$1" | awk '$2=="part"{n=$1} END{print n}'
}

nfs_reset()  { install -d /etc/exports.d; : >/etc/exports.d/labkit.exports; }
nfs_export() {   # nfs_export DIRECTORY 'rw,sync,...'    (node2)
  install -d "$1"
  printf '%s %s.0/24(%s)\n' "$1" "$LAB_NET_PREFIX" "$2" >>/etc/exports.d/labkit.exports
}
nfs_apply()  { exportfs -ra; }

pub_file() {     # pub_file NAME < content    -> http://node2.lab.test/pub/NAME
  install -d "$LAB_WWW/pub"
  cat >"$LAB_WWW/pub/$1"
  chmod 644 "$LAB_WWW/pub/$1"
  restorecon "$LAB_WWW/pub/$1" 2>/dev/null || true
}
