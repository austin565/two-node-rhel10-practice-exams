# Exam 01 "Clinic front office" - checks on node2.

task 1
ok "the BaseOS repository of node2 is configured and enabled" repo_configured http://node2.lab.test/repo/baseos
ok "the AppStream repository of node2 is configured and enabled" repo_configured http://node2.lab.test/repo/appstream
LAB_CHECK_TIMEOUT=150 ok "dnf can read both repositories" dnf_sees bash httpd

task 21
ok "root's password is the one asked for" user_password root 'Clinic-root9'
ok "/etc/shadow has the right SELinux label (logins keep working)" se_type /etc/shadow shadow_t
ok "SELinux is enforcing" se_enforcing

task 22
ok "the logical volume datavg/visits is about 800 MiB" lv_size_between datavg visits 780 820
ok "the file system on /srv/visits has grown with it" mnt_size_between /srv/visits 700 820
ok "it is an XFS file system on that logical volume" lv_at datavg visits /srv/visits
ok "the data is intact" sha_is /srv/visits/visits-2025.db "$(recall t22_sha)"

task 23
t23_tuned() { tuned_is "$(tuned-adm recommend 2>/dev/null)"; }
ok "the active tuned profile is the recommended one" t23_tuned
ok "tuned is running" active tuned
ok "the journal is written to /var/log/journal" journal_persistent
