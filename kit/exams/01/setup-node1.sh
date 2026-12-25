# Exam 01 "Clinic front office" - prepares node1. Runs as root under `set -euo pipefail`.
K=$LAB_ROOT/repo/extras/Packages

# --- task 2: an old tallyho and an unwanted package are already installed
rpm -U --quiet --force "$K/tallyho-1.4-1.noarch.rpm" "$K/oldmill-1.0-1.noarch.rpm"

# --- task 1: the distribution's own repositories are switched off
hide_repos

# --- task 3: Flatpak has to be installed by the candidate
if rpm -q flatpak >/dev/null 2>&1; then dnf -y -q remove flatpak >/dev/null 2>&1 || rpm -e --nodeps flatpak; fi

# --- people who work here already
groupadd -g 3040 itsupport
useradd -u 3050 -c "Torvald, records clerk" torvald
useradd -u 3051 -c "Leontine, IT support" -G itsupport leontine
set_pw torvald 'Torvald-pw1'
set_pw leontine 'Leontine-pw1'

# --- task 8: a tree of files with different owners
base=/opt/clinic
mkdir -p "$base"/{rooms,staff,templates,archive/2024,archive/2025/drafts}
mk() {   # mk PATH OWNER MODE DATE LINES
  seq 1 "$5" | sed "s|^|$(basename "$1") line |" >"$1"
  chown "$2:$2" "$1"; chmod "$3" "$1"; touch -d "$4" "$1"
}
mk "$base/rooms/room-plan-east.txt"        torvald  640 "2025-03-14 09:12" 40
mk "$base/rooms/room-plan-west.txt"        root     644 "2025-03-14 09:20" 38
mk "$base/rooms/cleaning-rota.txt"         leontine 644 "2025-05-06 16:45" 22
mk "$base/staff/rota-week12.txt"           torvald  600 "2025-06-02 07:55" 61
mk "$base/staff/rota-week13.txt"           root     600 "2025-06-09 07:58" 64
mk "$base/staff/phone-list.txt"            torvald  664 "2025-02-11 11:30" 17
mk "$base/staff/holidays.txt"              leontine 640 "2025-01-20 10:02" 29
mk "$base/templates/letter-recall.txt"     torvald  644 "2024-11-20 14:05" 12
mk "$base/templates/letter-invoice.txt"    root     644 "2024-11-20 14:07" 15
mk "$base/templates/label-sheet.txt"       root     644 "2024-12-02 08:31" 9
mk "$base/archive/2024/intake-q3.csv"      torvald  640 "2024-10-01 18:00" 210
mk "$base/archive/2024/intake-q4.csv"      torvald  640 "2025-01-03 18:00" 244
mk "$base/archive/2024/audit-2024.txt"     root     600 "2025-01-15 12:00" 55
mk "$base/archive/2025/intake-q1.csv"      torvald  600 "2025-04-02 18:00" 198
mk "$base/archive/2025/intake-q2.csv"      leontine 640 "2025-07-01 18:00" 187
mk "$base/archive/2025/notes-torvald.txt"  torvald  644 "2025-08-19 13:37" 33
mk "$base/archive/2025/drafts/draft-a.txt" leontine 644 "2025-08-20 09:00" 8
mk "$base/archive/2025/drafts/draft-b.txt" root     644 "2025-08-21 09:00" 6
chown torvald:torvald "$base/archive/2025/drafts"      # a directory of his, but not a regular file
find "$base" -type f -user torvald -printf '%f %m %T@\n' | while read -r name mode mtime; do
  printf '%s %s %s %s\n' "$name" "$(sha256sum "$(find "$base" -name "$name")" | cut -d' ' -f1)" "$mode" "${mtime%.*}"
done | sort >"$LAB_STATE/vars-t8"
remember t8_manifest "$(cat "$LAB_STATE/vars-t8")"; rm -f "$LAB_STATE/vars-t8"

# --- task 9: an appointment log and a configuration directory
mkdir -p /var/log/clinic
{
  echo "# appointment log of the front office - one line per appointment"
  echo "# fields: date time room patient status (status 'cancelled' is entered by hand, so the spelling varies)"
  n=0
  for day in 03 04 05 06 07; do
    for slot in 08:30 09:15 10:00 10:45 11:30 13:15 14:00 14:45; do
      n=$(( n + 1 ))
      case $(( n % 9 )) in
        0) st=cancelled ;; 3) st=no-show ;; 4) st=Cancelled ;; 7) st=CANCELLED ;; *) st=completed ;;
      esac
      (( n % 13 == 0 )) && echo "# note: appointments cancelled by the clinic are not charged"
      printf '2026-11-%s %s room=%d patient=K-%04d status=%s\n' "$day" "$slot" $(( n % 6 + 1 )) $(( 2000 + n * 37 % 900 )) "$st"
    done
  done
} >/var/log/clinic/visits.log
mkdir -p /etc/clinic/staff.d
printf 'site_name = Front office\nopening = 08:00\nclosing = 17:30\n'  >/etc/clinic/site.conf
printf 'rooms = 6\nwaiting_room = yes\n'                                >/etc/clinic/rooms.conf
printf 'shift = day\nstart = 07:30\n'                                   >/etc/clinic/staff.d/day.conf
printf 'shift = night\nstart = 19:30\n'                                 >/etc/clinic/staff.d/night.conf
printf 'Settings of the front office programs. Edit with care.\n'       >/etc/clinic/README

# --- task 10: something to count in the home directories
install -d -o leontine -g leontine /home/leontine/notes/2025 /home/leontine/notes/2026
for f in notes/todo.txt notes/2025/jan.txt notes/2025/feb.txt notes/2026/jan.txt handover.txt; do
  echo "note" >"/home/leontine/$f"; chown leontine:leontine "/home/leontine/$f"
done
for f in rota-draft.txt scan-list.txt; do echo "draft" >"/home/torvald/$f"; chown torvald:torvald "/home/torvald/$f"; done

# --- tasks 11 and 12: the programs that are to be scheduled
cat >/usr/local/bin/clinic-backup <<'S'
#!/bin/bash
# Stand-in for the clinic's backup job: it only records when it ran.
echo "backup run $(date +%FT%T)" >>/var/log/clinic-backup.log
S
cat >/usr/local/bin/clinic-report <<'S'
#!/bin/bash
# Stand-in for the daily report: it only records when it ran.
echo "report run $(date +%FT%T)" >>"$HOME/clinic-report.log"
S
chmod 755 /usr/local/bin/clinic-backup /usr/local/bin/clinic-report

# --- task 17: a web site that does not start
mkdir -p /srv/clinic/intranet
tmp=$(mktemp -d /root/site.XXXXXX)
printf '<html><body><h1>Clinic intranet</h1><p>Opening hours and rota: see the notice board.</p><!-- CLINIC-INTRANET-7Q4 --></body></html>\n' >"$tmp/index.html"
printf '<html><body><h1>Opening hours</h1><p>Monday to Friday 08:00 - 17:30</p></body></html>\n' >"$tmp/hours.html"
mv "$tmp"/*.html /srv/clinic/intranet/      # moved, not copied: the files keep the label of root's home
rmdir "$tmp"
cat >/etc/httpd/conf.d/clinic.conf <<'S'
# Intranet site of the clinic front office
Listen 8085
<VirtualHost *:8085>
    ServerName node1.lab.test
    DocumentRoot /srv/clinic/intranet
    <Directory /srv/clinic/intranet>
        Require all granted
    </Directory>
</VirtualHost>
S
remember t17_conf "$(sha256sum /etc/httpd/conf.d/clinic.conf | cut -d' ' -f1)"
systemctl disable --now httpd >/dev/null 2>&1 || true

# --- task 19: a program that eats a processor core and comes back when it is killed
cat >/usr/local/bin/clinic-indexer <<'S'
#!/bin/bash
# clinic-indexer: rebuilt the search index of the old records system. That system is retired.
# Burns a processor core, but yields for a moment so the kernel watchdog
# can run. A tight loop can soft-lock the guest when VirtualBox runs on
# top of Hyper-V.
while :; do
  for ((__i = 0; __i < 80000; __i++)); do :; done
  sleep 0.01
done
S
chmod 755 /usr/local/bin/clinic-indexer
cat >/etc/systemd/system/clinic-indexer.service <<'S'
[Unit]
Description=Search index of the old records system

[Service]
ExecStart=/usr/local/bin/clinic-indexer
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
S
restorecon -R /usr/local/bin /etc/systemd/system /etc/clinic /var/log/clinic /opt/clinic >/dev/null 2>&1 || true
systemctl daemon-reload
systemctl enable --now clinic-indexer.service >/dev/null 2>&1
