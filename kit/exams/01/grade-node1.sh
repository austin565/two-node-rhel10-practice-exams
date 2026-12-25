# Exam 01 "Clinic front office" - checks on node1.

task 1
ok "the BaseOS repository of node2 is configured and enabled" repo_configured http://node2.lab.test/repo/baseos
ok "the AppStream repository of node2 is configured and enabled" repo_configured http://node2.lab.test/repo/appstream
LAB_CHECK_TIMEOUT=150 ok "dnf can read both repositories" dnf_sees bash httpd

task 2
ok "the extras repository is configured with signature checking switched on" repo_configured http://node2.lab.test/repo/extras 1
ok "quillpad is installed" installed quillpad
ok "tallyho has been updated to version 2.1" pkg_version tallyho 2.1
ok "oldmill has been removed" not_installed oldmill

task 3
ok "the package flatpak is installed" installed flatpak
ok "the Flatpak remote 'labapps' exists system-wide and points to node2" flatpak_remote labapps '^http://(node2\.lab\.test|node2|192\.168\.56\.12)/flatpak/repo/?$'
ok "the application test.lab.Lantern is installed system-wide" flatpak_app test.lab.Lantern

task 4
ok "group frontdesk has GID 3100" group_gid frontdesk 3100
ok "group records has GID 3200" group_gid records 3200
ok "odalys has UID 3101" user_uid odalys 3101
ok "odalys is a member of frontdesk" user_in odalys frontdesk
ok "odalys is not a member of records" user_not_in odalys records
ok "bram has UID 3102" user_uid bram 3102
ok "bram is a member of frontdesk" user_in bram frontdesk
ok "bram is a member of records" user_in bram records
ok "keziah has UID 3103" user_uid keziah 3103
ok "keziah is a member of records" user_in keziah records
t4_nologin() { user_exists keziah || return 1; [[ $(_pw keziah 7) =~ ^(/usr)?/sbin/nologin$ ]] || fail "the login shell of keziah is $(_pw keziah 7), expected /sbin/nologin"; }
ok "keziah has no interactive login shell" t4_nologin
ok "the password of odalys is the one asked for" user_password odalys 'Clinic-pass7'
ok "the password of bram is the one asked for" user_password bram 'Clinic-pass7'
ok "the password of keziah is the one asked for" user_password keziah 'Clinic-pass7'

task 5
ok "new accounts get a maximum password age of 90 days" logindefs PASS_MAX_DAYS 90
ok "the password of odalys must be changed after 45 days" pw_max odalys 45
ok "odalys is warned 10 days before" pw_warn odalys 10
ok "bram must choose a new password at the first login" pw_change_at_login bram
ok "the account keziah expires on 2027-12-31" acct_expires keziah 2027-12-31

task 6
ok "the sudo configuration has no syntax errors" sudoers_ok
ok "torvald may run 'systemctl status crond' as root without a password" sudo_runs torvald /usr/bin/systemctl status crond
ok "torvald may run 'systemctl restart crond' as root without a password" sudo_runs torvald /usr/bin/systemctl restart crond
ok "torvald may not run 'systemctl stop crond'" sudo_forbids torvald /usr/bin/systemctl stop crond
ok "torvald may not run other commands (tried: id)" sudo_forbids torvald /usr/bin/id
ok "members of itsupport may run any command as root (tried: leontine, id)" sudo_allows leontine /usr/bin/id
ok "members of itsupport may run commands as other users (tried: leontine as torvald)" sudo_allows leontine -u torvald /usr/bin/id
ok "members of itsupport are asked for their password" sudo_asks leontine /usr/bin/id

task 7
ok "/srv/clinic/frontdesk is a directory" is_dir /srv/clinic/frontdesk
ok "it belongs to the group frontdesk" group_is /srv/clinic/frontdesk frontdesk
ok "group members have full access, others none, new files inherit the group, only owners delete" perm_bits /srv/clinic/frontdesk 3077 3070
ok "odalys can create a file there and it belongs to frontdesk" as_user odalys 'f=/srv/clinic/frontdesk/.lab-check-odalys; rm -f "$f"; touch "$f" && [ "$(stat -c %G "$f")" = frontdesk ] && rm -f "$f"'
ok "torvald, who is not in the group, cannot list it" as_user_fails torvald 'ls /srv/clinic/frontdesk'

task 8
t8_copies() {
  local name sha mode mtime f n=0 want
  is_dir /root/torvald-files || return 1
  while read -r name sha mode mtime; do
    [[ -n $name ]] || continue
    n=$(( n + 1 ))
    f=$(find /root/torvald-files -type f -name "$name" | head -1)
    [[ -n $f ]] || { fail "$name is missing in /root/torvald-files"; return 1; }
    [[ $(sha256sum "$f" | cut -d' ' -f1) == "$sha" ]] || { fail "$name does not have the content of the original"; return 1; }
    [[ $(stat -c %U "$f") == torvald ]] || { fail "$name is not owned by torvald any more (copy with the attributes kept)"; return 1; }
    [[ $(stat -c %a "$f") == "$mode" ]] || { fail "$name has permissions $(stat -c %a "$f"), the original has $mode"; return 1; }
    [[ $(stat -c %Y "$f") == "$mtime" ]] || { fail "$name does not have the modification time of the original"; return 1; }
  done <<<"$(recall t8_manifest)"
  want=$n
  n=$(find /root/torvald-files -type f | wc -l)
  [[ $n == "$want" ]] || fail "/root/torvald-files holds $n regular files, expected $want (only torvald's files)"
}
ok "/root/torvald-files holds exactly torvald's files, with owner, permissions and time kept" t8_copies

task 9
ok "/root/cancelled.txt holds the cancelled appointments, in order, without comment lines" \
   same_text /root/cancelled.txt "$(grep -i 'cancelled' /var/log/clinic/visits.log | grep -v '^#')"
ok "/root/clinic-config.tar.bz2 is a bzip2-compressed tar archive" tar_kind /root/clinic-config.tar.bz2 bzip2
ok "the archive contains /etc/clinic with its sub-directory" tar_has /root/clinic-config.tar.bz2 '(^|/)etc/clinic/staff\.d/night\.conf$'
ok "the archive contains all 5 files of /etc/clinic" tar_files /root/clinic-config.tar.bz2 5

task 10
H=/usr/local/bin/homesize
t10_expected() {
  local u home
  for u in "$@"; do
    home=$(getent passwd "$u" | cut -d: -f6)
    if [[ -n $home ]]; then echo "$u: $(find "$home" -type f 2>/dev/null | wc -l)"; else echo "$u: no such user"; fi
  done
}
t10_exec() { [[ -f $H && -x $H ]] || fail "$H does not exist or is not executable"; }
t10_usage() {
  local out err rc=0
  err=$(timeout 10 "$H" 2>&1 >/dev/null </dev/null) || true
  out=$(timeout 10 "$H" 2>/dev/null </dev/null) || rc=$?
  [[ $rc == 2 ]] || { fail "without arguments the exit status is $rc, expected 2"; return 1; }
  [[ -z $out ]] || { fail "without arguments something is printed on standard output"; return 1; }
  [[ $err == "usage: homesize USER..." ]] || fail "without arguments standard error shows '$err', expected 'usage: homesize USER...'"
}
ok "$H exists and is executable" t10_exec
ok "three names, one of them unknown: correct lines in the order given" run_gives "$(t10_expected leontine zz-nobody-here torvald)" "$H" leontine zz-nobody-here torvald
ok "a single name works too" run_gives "$(t10_expected torvald)" "$H" torvald
ok "the exit status is 0 when names are given" run_exits 0 "$H" torvald zz-nobody-here
ok "without arguments: usage message on standard error, exit status 2" t10_usage

task 11
t11_runs() {
  local before after
  before=$(grep -c '' /var/log/clinic-backup.log 2>/dev/null || true)
  timeout 30 systemctl start clinic-backup.service 2>/dev/null || { fail "clinic-backup.service cannot be started"; return 1; }
  sleep 1
  after=$(grep -c '' /var/log/clinic-backup.log 2>/dev/null || true)
  (( ${after:-0} > ${before:-0} )) || fail "starting clinic-backup.service did not run /usr/local/bin/clinic-backup"
}
t11_pair() { [[ $(systemctl show -p Unit --value clinic-backup.timer 2>/dev/null) == clinic-backup.service ]] || fail "clinic-backup.timer does not start clinic-backup.service"; }
ok "/etc/systemd/system/clinic-backup.service exists" is_file /etc/systemd/system/clinic-backup.service
ok "/etc/systemd/system/clinic-backup.timer exists" is_file /etc/systemd/system/clinic-backup.timer
ok "the service runs /usr/local/bin/clinic-backup" t11_runs
ok "the timer starts that service" t11_pair
ok "the timer is set to every day at 21:15" timer_calendar clinic-backup.timer '*-*-* 21:15:00'
ok "the timer is enabled at boot" enabled clinic-backup.timer
ok "the timer is running now" active clinic-backup.timer

task 12
ok "torvald's crontab runs /usr/local/bin/clinic-report at 07:40 from Monday to Friday" cron_job torvald '40 7 * * 1-5' '^/usr/local/bin/clinic-report(\s|$)'
ok "the cron service is running" active crond

task 13
ok "the time zone is America/Denver" tz_is America/Denver
ok "chrony is configured to use node2" chrony_uses 'node2\.lab\.test' '192\.168\.56\.12|node2'
ok "no other time server or pool is configured" chrony_only 'node2\.lab\.test' '192\.168\.56\.12|node2'
ok "chronyd is enabled at boot" enabled chronyd
ok "chronyd is running and lists node2 as its source" chrony_sees 192.168.56.12

task 14
ok "volume group clinicvg exists" vg_exists clinicvg
ok "clinicvg is on exam disk 1" vg_on_disk clinicvg 1
ok "its extent size is 8 MiB" vg_extent clinicvg 8
ok "logical volume charts has exactly 75 extents" lv_extents clinicvg charts 75
ok "charts is mounted on /srv/charts" lv_at clinicvg charts /srv/charts
ok "the file system is ext4" mnt_type /srv/charts ext4
ok "/etc/fstab has an entry for /srv/charts" in_fstab /srv/charts

task 15
ok "a swap partition of about 400 MiB on exam disk 2 is active" swap_on_part 2 380 420
ok "/etc/fstab refers to the swap area by UUID" swap_fstab_by UUID

task 16
ok "autofs is installed" installed autofs
ok "autofs is enabled at boot" enabled autofs
ok "autofs is running" active autofs
ok "/shares is managed by the automounter" automount_point /shares
ok "reading /shares/scans/README.txt works (this mounts the share)" reads /shares/scans/README.txt
ok "what is mounted on /shares/scans is the NFS export of node2" mnt_src /shares/scans '^(node2\.lab\.test|node2|192\.168\.56\.12):/exports/scans/?$'
ok "it is mounted read-write" mnt_opt /shares/scans rw
ok "there is no /etc/fstab entry for it" not_in_fstab /shares/scans

task 17
ok "SELinux is enforcing" se_enforcing
ok "/etc/httpd/conf.d/clinic.conf is unchanged" sha_is /etc/httpd/conf.d/clinic.conf "$(recall t17_conf)"
ok "TCP port 8085 carries a port label the web server may use" se_port 'http_port_t|http_cache_port_t' tcp 8085
ok "the labels of /srv/clinic/intranet would survive a relabel" se_relabel_safe /srv/clinic/intranet
ok "httpd is enabled at boot" enabled httpd
ok "httpd is running" active httpd
ok "the firewall is running" fw_running
ok "node2 can fetch the intranet page from http://node1.lab.test:8085/" from_other "node2 cannot fetch the page (firewall? port? labels?)" \
   "curl -fsS --max-time 8 http://192.168.56.11:8085/ | grep -q CLINIC-INTRANET-7Q4"

task 18
ok "the profile labnet still has 192.168.56.11/24" nm_addr 192.168.56.11/24
ok "a profile that starts at boot has 192.168.56.111/24" nm_addr 192.168.56.111/24
ok "a profile that starts at boot has fd00:56::11/64" nm_addr fd00:56::11/64
ok "192.168.56.11 is active" has_addr 192.168.56.11/24
ok "192.168.56.111 is active" has_addr 192.168.56.111/24
ok "fd00:56::11 is active" has_addr fd00:56::11/64
t18_ping6() { ping -6 -c 1 -W 3 fd00:56::12 >/dev/null 2>&1 || fail "node2 does not answer on fd00:56::12"; }
ok "node2 answers over IPv6 (ping fd00:56::12)" t18_ping6
ok "records.clinic.test resolves to 192.168.56.12" resolves records.clinic.test 192.168.56.12

task 19
ok "the program clinic-indexer is not running" no_process /usr/local/bin/clinic-indexer
ok "clinic-indexer.service will not start at boot" disabled clinic-indexer.service
ok "its program file is still there" is_file /usr/local/bin/clinic-indexer
ok "its unit file is still there" is_file /etc/systemd/system/clinic-indexer.service

task 20
ok "torvald can log in as archive on node2 with a key, without a password" ssh_login torvald archive@node2.lab.test
