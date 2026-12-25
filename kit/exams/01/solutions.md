# Practice exam 01 - Clinic front office - worked solutions

Read this after your own attempt. There is usually more than one correct way;
the grader checks the result, not the commands. Every command block marked
`node1` or `node2` below is run, exactly as printed, by the kit's self-test
on a freshly prepared pair of nodes, followed by a restart and `lab grade`.

Disk names differ between virtual machine programs (`/dev/vdb`, `/dev/sdb`,
`/dev/nvme0n2` ...). The storage blocks therefore ask `lab status` for the
name instead of assuming one. At the keyboard you would simply look at
`lab status` and `lsblk` and type the name.

---

## Task 1 - Package repositories (node1 and node2)

A repository is a section in a file that ends in `.repo` under
`/etc/yum.repos.d`. `baseurl` and `enabled` are what the task asks for.
Checking signatures is good practice; node2 publishes the key.

```bash node1
cat >/etc/yum.repos.d/lab.repo <<'EOF'
[lab-baseos]
name=Lab BaseOS
baseurl=http://node2.lab.test/repo/baseos/
enabled=1
gpgcheck=1
gpgkey=http://node2.lab.test/repo/RPM-GPG-KEY-os

[lab-appstream]
name=Lab AppStream
baseurl=http://node2.lab.test/repo/appstream/
enabled=1
gpgcheck=1
gpgkey=http://node2.lab.test/repo/RPM-GPG-KEY-os
EOF
dnf clean all
dnf repolist
```

node2 needs the same file. You can only log in to node2 after task 21.

```bash node2
cat >/etc/yum.repos.d/lab.repo <<'EOF'
[lab-baseos]
name=Lab BaseOS
baseurl=http://node2.lab.test/repo/baseos/
enabled=1
gpgcheck=1
gpgkey=http://node2.lab.test/repo/RPM-GPG-KEY-os

[lab-appstream]
name=Lab AppStream
baseurl=http://node2.lab.test/repo/appstream/
enabled=1
gpgcheck=1
gpgkey=http://node2.lab.test/repo/RPM-GPG-KEY-os
EOF
dnf clean all
dnf repolist
```

Check: `dnf repolist` lists both, and `dnf info bash` finds the package.

## Task 2 - Install, update and remove packages (node1)

With `gpgcheck=1` dnf needs the public key. Naming it in `gpgkey=` lets dnf
import it at the first installation (`-y` answers the question).

```bash node1
cat >/etc/yum.repos.d/extras.repo <<'EOF'
[lab-extras]
name=Lab extras
baseurl=http://node2.lab.test/repo/extras/
enabled=1
gpgcheck=1
gpgkey=http://node2.lab.test/repo/RPM-GPG-KEY-labkit
EOF
dnf -y install quillpad
dnf -y update tallyho
dnf -y remove oldmill
rpm -q quillpad tallyho
```

`dnf list --showduplicates tallyho` shows which versions a repository has.

## Task 3 - Flatpak application (node1)

`--system` is the default for root; it is written out here to make the
intention clear. A `.flatpakrepo` file carries the address and the signing
key of the repository, so nothing else is needed.

```bash node1
dnf -y install flatpak
flatpak remote-add --system labapps http://node2.lab.test/flatpak/lab.flatpakrepo
flatpak install --system -y labapps test.lab.Lantern
flatpak remotes --system
flatpak list --system
```

Check: `flatpak run test.lab.Lantern` prints one line.

## Task 4 - Groups and users (node1)

`-G` sets the additional groups, `-s` the login shell.

```bash node1
groupadd -g 3100 frontdesk
groupadd -g 3200 records
useradd -u 3101 -G frontdesk odalys
useradd -u 3102 -G frontdesk,records bram
useradd -u 3103 -G records -s /sbin/nologin keziah
for u in odalys bram keziah; do echo 'Clinic-pass7' | passwd --stdin "$u"; done
id odalys; id bram; id keziah
```

## Task 5 - Password rules (node1)

The default for new accounts is `PASS_MAX_DAYS` in `/etc/login.defs`.
`chage` changes existing accounts: `-M` maximum age, `-W` warning days,
`-d 0` forces a change at the next login, `-E` sets the expiry date of the
account.

```bash node1
sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS\t90/' /etc/login.defs
chage -M 45 -W 10 odalys
chage -d 0 bram
chage -E 2027-12-31 keziah
grep ^PASS_MAX_DAYS /etc/login.defs
chage -l odalys
```

## Task 6 - Administrator rights (node1)

Put local rules in a file of their own under `/etc/sudoers.d`. At the
keyboard use `visudo -f /etc/sudoers.d/clinic`, which checks the syntax when
you save. Commands must be written with their full path.

```bash node1
cat >/etc/sudoers.d/clinic <<'EOF'
torvald ALL=(root) NOPASSWD: /usr/bin/systemctl restart crond, /usr/bin/systemctl status crond
%itsupport ALL=(ALL) ALL
EOF
chmod 440 /etc/sudoers.d/clinic
visudo -cf /etc/sudoers.d/clinic
sudo -l -U torvald
```

Check: `sudo -l -U leontine` shows `(ALL) ALL`.

## Task 7 - Shared directory (node1)

Mode 3770: the leading 2 (set-group-ID) makes new files inherit the group of
the directory, the leading 1 (sticky bit) lets only the owner of a file
delete or rename it, 770 gives owner and group full access and others none.

```bash node1
mkdir -p /srv/clinic/frontdesk
chgrp frontdesk /srv/clinic/frontdesk
chmod 3770 /srv/clinic/frontdesk
ls -ld /srv/clinic/frontdesk
```

## Task 8 - Find and copy files (node1)

`-type f` keeps directories out, `-user` selects the owner, and `cp -p`
preserves owner, permissions and times.

```bash node1
mkdir /root/torvald-files
find /opt/clinic -type f -user torvald -exec cp -p {} /root/torvald-files/ \;
ls -l /root/torvald-files
```

## Task 9 - Search text and make an archive (node1)

`grep -i` ignores the letter case; the second grep drops the comment lines
(`-v` inverts the match, `^#` means "begins with #").

```bash node1
grep -i 'cancelled' /var/log/clinic/visits.log | grep -v '^#' >/root/cancelled.txt
tar -cjf /root/clinic-config.tar.bz2 /etc/clinic
tar -tjf /root/clinic-config.tar.bz2
```

`-j` selects bzip2 (`-z` would be gzip, `-J` xz).

## Task 10 - Shell script (node1)

The script needs a test (`if`), a loop over the arguments (`"$@"`), and it
works on the output of other commands (`getent`, `find`, `wc`).

```bash node1
cat >/usr/local/bin/homesize <<'EOF'
#!/bin/bash
if [ $# -eq 0 ]; then
    echo "usage: homesize USER..." >&2
    exit 2
fi
for name in "$@"; do
    home=$(getent passwd "$name" | cut -d: -f6)
    if [ -n "$home" ]; then
        echo "$name: $(find "$home" -type f | wc -l)"
    else
        echo "$name: no such user"
    fi
done
EOF
chmod 755 /usr/local/bin/homesize
/usr/local/bin/homesize torvald nobody-here leontine
```

## Task 11 - Scheduled backup with a systemd timer (node1)

A timer starts the service of the same name. The service needs no
`[Install]` section because it is the timer that is enabled.

```bash node1
cat >/etc/systemd/system/clinic-backup.service <<'EOF'
[Unit]
Description=Clinic backup

[Service]
Type=oneshot
ExecStart=/usr/local/bin/clinic-backup
EOF
cat >/etc/systemd/system/clinic-backup.timer <<'EOF'
[Unit]
Description=Clinic backup every day at 21:15

[Timer]
OnCalendar=*-*-* 21:15:00

[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now clinic-backup.timer
systemctl list-timers clinic-backup.timer
```

`systemd-analyze calendar '*-*-* 21:15:00'` shows how systemd reads a
calendar expression and when it fires next.

## Task 12 - Scheduled report with cron (node1)

At the keyboard: `crontab -e -u torvald`. The five fields are minute, hour,
day of the month, month and day of the week.

```bash node1
echo '40 7 * * 1-5 /usr/local/bin/clinic-report' | crontab -u torvald -
crontab -l -u torvald
```

## Task 13 - Time zone and time server (node1)

Switch off the pool that is configured by default and name node2 instead.

```bash node1
timedatectl set-timezone America/Denver
sed -i 's/^pool /#pool /; s/^server /#server /' /etc/chrony.conf
echo 'server node2.lab.test iburst' >>/etc/chrony.conf
systemctl enable chronyd
systemctl restart chronyd
sleep 5
chronyc sources
```

## Task 14 - Logical volume (node1)

The extent size is a property of the volume group (`vgcreate -s`). A small
`-l` gives a size in extents, a capital `-L` a size in bytes.

```bash node1
DISK=$(lab status | awk '/^exam disk 1/ {print $5}')
parted -s "$DISK" mklabel gpt mkpart clinic 1MiB 2049MiB set 1 lvm on
udevadm settle
PART=$(lsblk -nrpo NAME,TYPE "$DISK" | awk '$2 == "part" {print $1}' | head -1)
pvcreate "$PART"
vgcreate -s 8M clinicvg "$PART"
lvcreate -n charts -l 75 clinicvg
mkfs.ext4 -q /dev/clinicvg/charts
mkdir -p /srv/charts
echo '/dev/clinicvg/charts /srv/charts ext4 defaults 0 0' >>/etc/fstab
systemctl daemon-reload
mount -a
df -h /srv/charts
```

Check: `vgdisplay clinicvg` shows "PE Size 8.00 MiB", `lvdisplay` shows
"Current LE 75". Always test a new `/etc/fstab` line with `mount -a` before
you restart.

## Task 15 - Swap space (node1)

```bash node1
DISK=$(lab status | awk '/^exam disk 2/ {print $5}')
parted -s "$DISK" mklabel gpt mkpart swap1 linux-swap 1MiB 401MiB
udevadm settle
PART=$(lsblk -nrpo NAME,TYPE "$DISK" | awk '$2 == "part" {print $1}' | head -1)
mkswap "$PART"
echo "UUID=$(blkid -s UUID -o value "$PART") none swap defaults 0 0" >>/etc/fstab
swapon -a
swapon --show
```

## Task 16 - Automatic network mount (node1)

An indirect map: the master map says which directory the automounter
manages (`/shares`) and which map file describes it; each line of the map
file is "name below that directory, mount options, source".

```bash node1
dnf -y install autofs
echo '/shares /etc/auto.shares' >/etc/auto.master.d/shares.autofs
echo 'scans -rw node2.lab.test:/exports/scans' >/etc/auto.shares
systemctl enable --now autofs
ls /shares/scans
```

`/shares/scans` does not exist until somebody asks for it; `ls /shares` on
its own shows an empty directory.

## Task 17 - Web site on port 8085 (node1)

`systemctl start httpd` fails, and `journalctl -u httpd` shows "Permission
denied ... could not bind to address 0.0.0.0:8085". Three things are in the
way:

1. SELinux only lets the web server listen on ports labelled for it
   (`semanage port -l | grep http_port_t`). Port 8085 is not one of them.
2. The pages were moved here from root's home directory and still carry its
   label (`ls -Z /srv/clinic/intranet`). The web server may not read that.
   `chcon` would repair it only until the next relabel; a rule added with
   `semanage fcontext` is permanent, and `restorecon` applies it.
3. The firewall does not let port 8085 in.

```bash node1
semanage port -a -t http_port_t -p tcp 8085
semanage fcontext -a -t httpd_sys_content_t '/srv/clinic/intranet(/.*)?'
restorecon -Rv /srv/clinic/intranet
firewall-cmd --permanent --add-port=8085/tcp
firewall-cmd --reload
systemctl enable --now httpd
curl -s http://localhost:8085/
```

Check from node2: `curl http://node1.lab.test:8085/`.

## Task 18 - Network addresses and names (node1)

The `+` in front of `ipv4.addresses` adds an address instead of replacing
the list. A profile only applies its changes when it is activated again.

```bash node1
nmcli connection modify labnet +ipv4.addresses 192.168.56.111/24 ipv6.method manual ipv6.addresses fd00:56::11/64
nmcli connection up labnet
echo '192.168.56.12 records.clinic.test' >>/etc/hosts
sleep 3
ip -brief address show
ping -6 -c 2 fd00:56::12
getent hosts records.clinic.test
```

## Task 19 - Runaway program (node1)

`top` shows a `clinic-indexer` process at 100% of a processor. Killing it
does not help: it is back three seconds later. `systemctl status <PID>`
tells you which service a process belongs to; that service has to be stopped
and disabled.

```bash node1
systemctl disable --now clinic-indexer.service
systemctl is-enabled clinic-indexer.service || true
```

## Task 20 - SSH key login (node1)

At the keyboard, as torvald:

```text
su - torvald
ssh-keygen -t ed25519            (press Enter at every question)
ssh-copy-id archive@node2.lab.test    (password: Archive-box5)
ssh archive@node2.lab.test hostname   (no password question any more)
```

<!-- harness node1
runuser -l torvald -c 'ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519'
cat /home/torvald/.ssh/id_ed25519.pub | ssh -i /opt/labkit/lib/labkey -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR root@192.168.56.12 'install -d -m 700 -o archive -g archive /home/archive/.ssh; cat >>/home/archive/.ssh/authorized_keys; chown archive:archive /home/archive/.ssh/authorized_keys; chmod 600 /home/archive/.ssh/authorized_keys; restorecon -R /home/archive/.ssh'
-->

(The self-test cannot type a password, so it installs the public key on
node2 with the kit's own key instead of `ssh-copy-id`.)

## Task 21 - Lost root password (node2)

This is done at the console of node2 (its window in your virtual machine
program), not over SSH.

```text
1. Restart node2 and wait for the boot menu. Press e (the entry that is
   highlighted is the one that would start).
2. Go to the line that begins with "linux", press End, and add a space and
       rd.break
3. Press Ctrl-x. The system starts and stops early with
   "Press Enter for maintenance". Press Enter: you have a root shell
   without having been asked for a password.
4. The real system is mounted read-only on /sysroot. Make it writable,
   switch into it and set the password:
       mount -o remount,rw /sysroot
       chroot /sysroot
       passwd root                 (type Clinic-root9 twice)
5. SELinux is not active in this early shell, so the changed /etc/shadow
   loses its label. Order a relabel for the next start, or nobody will be
   able to log in:
       touch /.autorelabel
   (passwd may print "BAD PASSWORD: ..."; that is only a warning for root,
   the password is set all the same.)
6. Leave both shells:
       exit
       exit
   The system relabels its files (a minute or two), restarts by itself and
   then accepts the new password.
```

<!-- harness node2
echo 'root:Clinic-root9' | chpasswd
-->

(The self-test sets the password directly; the console procedure above was
checked by hand on AlmaLinux 10.)

## Task 22 - Grow a file system (node2)

`lvextend -r` enlarges the logical volume and the file system on it in one
step. `-L 800M` sets the new total size; `-L +480M` would add to it.

```bash node2
vgs datavg
lvextend -r -L 800M /dev/datavg/visits
df -h /srv/visits
```

## Task 23 - Tuning profile and persistent journal (node2)

journald keeps the journal on disk as soon as `/var/log/journal` exists.

```bash node2
tuned-adm recommend
tuned-adm profile "$(tuned-adm recommend)"
tuned-adm active
mkdir -p /var/log/journal
systemctl restart systemd-journald
journalctl --flush
```

---

When everything is done: `lab reboot` on node1, wait for both nodes, then
`lab grade`.
