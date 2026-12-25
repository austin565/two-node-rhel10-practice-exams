# Exam 01 "Clinic front office" - prepares node2. Runs as root under `set -euo pipefail`.

# --- task 1
hide_repos

# --- task 22: a small logical volume with data on it
d=$(lab_disk 1)
gpt_disk "$d"
p=$(add_part "$d" 1 2049 visits)
pvcreate -ffy -q "$p"
vgcreate -q datavg "$p"
lvcreate -q -y -n visits -L 320M datavg
mkfs.xfs -q /dev/datavg/visits
mkdir -p /srv/visits
echo '/dev/datavg/visits /srv/visits xfs defaults 0 0' >>/etc/fstab
systemctl daemon-reload
mount /srv/visits
seq 1 60000 | sed 's/^/visit;2025;/' >/srv/visits/visits-2025.db
seq 1 20000 | sed 's/^/visit;2026;/' >/srv/visits/visits-2026.db
remember t22_sha "$(sha256sum /srv/visits/visits-2025.db | cut -d' ' -f1)"

# --- task 23: a tuning profile that does not suit a virtual machine, and a journal that is not kept
tuned-adm profile powersave
rm -rf /var/log/journal

# --- task 16: a directory for node1 to mount
nfs_reset
nfs_export /exports/scans rw,sync
chmod 755 /exports/scans
echo "Scanned documents of the front office. This file is on node2." >/exports/scans/README.txt
nfs_apply

# --- task 20: the account torvald has to reach
useradd -u 3060 -c "Document archive" archive
set_pw archive 'Archive-box5'

# --- task 21: nobody knows the root password any more (do this last)
pw=$(head -c 24 /dev/urandom | base64)
pw=${pw//[^A-Za-z0-9]/}
set_pw root "${pw:0:20}"
