# shellcheck shell=bash
# Check helpers used by the graders. Each helper returns 0 when the condition holds.
# Otherwise it records a one-line reason with `why` and returns 1. Graders call them as:
#     ok "what the student sees" helper arg...

why()  { printf '%s\n' "$*" >"${LAB_WHY:-/dev/null}"; }
fail() { why "$*"; return 1; }
not()  { if "$@" 2>/dev/null; then why "should not be true: $*"; return 1; fi; : >"${LAB_WHY:-/dev/null}"; }

# ------------------------------------------------------------------ users and groups
_pw() { getent passwd "$1" | cut -d: -f"$2"; }
_sh() { getent shadow "$1" | cut -d: -f"$2"; }
user_exists()  { getent passwd "$1" >/dev/null || fail "user '$1' does not exist"; }
user_absent()  { ! getent passwd "$1" >/dev/null || fail "user '$1' still exists"; }
user_uid()     { user_exists "$1" || return 1; local v; v=$(_pw "$1" 3); [[ $v == "$2" ]] || fail "UID of $1 is $v, expected $2"; }
user_shell()   { user_exists "$1" || return 1; local v; v=$(_pw "$1" 7); [[ $v == "$2" ]] || fail "login shell of $1 is $v, expected $2"; }
user_home()    { user_exists "$1" || return 1; local v; v=$(_pw "$1" 6); [[ $v == "$2" ]] || fail "home directory of $1 is $v, expected $2"; }
user_comment() { user_exists "$1" || return 1; local v; v=$(_pw "$1" 5); [[ $v == "$2" ]] || fail "comment field of $1 is '$v', expected '$2'"; }
user_group()   { user_exists "$1" || return 1; local v; v=$(id -gn "$1"); [[ $v == "$2" ]] || fail "primary group of $1 is $v, expected $2"; }
user_in()      { user_exists "$1" || return 1; id -nG "$1" | tr ' ' '\n' | grep -qxF -- "$2" || fail "$1 is not in group $2 (groups: $(id -nG "$1"))"; }
user_not_in()  { user_exists "$1" || return 1; ! id -nG "$1" | tr ' ' '\n' | grep -qxF -- "$2" || fail "$1 is still in group $2"; }
group_exists() { getent group "$1" >/dev/null || fail "group '$1' does not exist"; }
group_absent() { ! getent group "$1" >/dev/null || fail "group '$1' still exists"; }
group_gid()    { group_exists "$1" || return 1; local v; v=$(getent group "$1" | cut -d: -f3); [[ $v == "$2" ]] || fail "GID of $1 is $v, expected $2"; }

user_password() {   # user_password USER PASSWORD   the account accepts this password
  user_exists "$1" || return 1
  printf '%s\0' "$2" | /usr/sbin/unix_chkpwd "$1" nullok >/dev/null 2>&1 || fail "the password of $1 is not the one asked for"
}
user_locked()   { user_exists "$1" || return 1; [[ $(_sh "$1" 2) == '!'* ]] || fail "the password of $1 is not locked"; }
user_unlocked() { user_exists "$1" || return 1; [[ $(_sh "$1" 2) != '!'* ]] || fail "the password of $1 is locked"; }
pw_max()      { local v; v=$(_sh "$1" 5); [[ $v == "$2" ]] || fail "maximum password age of $1 is '${v}' days, expected $2"; }
pw_min()      { local v; v=$(_sh "$1" 4); [[ $v == "$2" ]] || fail "minimum password age of $1 is '${v}' days, expected $2"; }
pw_warn()     { local v; v=$(_sh "$1" 6); [[ $v == "$2" ]] || fail "password warning period of $1 is '${v}' days, expected $2"; }
pw_inactive() { local v; v=$(_sh "$1" 7); [[ $v == "$2" ]] || fail "inactivity period of $1 is '${v}' days, expected $2"; }
pw_change_at_login() { [[ $(_sh "$1" 3) == 0 ]] || fail "$1 is not forced to change the password at the next login"; }
acct_expires() {    # acct_expires USER YYYY-MM-DD
  local want v
  want=$(( $(date -ud "$2" +%s) / 86400 )); v=$(_sh "$1" 8)
  [[ $v == "$want" ]] || fail "account $1 expires on $([[ -n $v ]] && date -ud "@$((v * 86400))" +%F || echo 'no date'), expected $2"
}
logindefs() {       # logindefs KEY VALUE
  local v; v=$(awk -v k="$1" '$1==k{print $2}' /etc/login.defs | tail -1)
  [[ $v == "$2" ]] || fail "$1 in /etc/login.defs is '${v:-unset}', expected $2"
}

# ------------------------------------------------------------------ sudo
sudoers_ok()   { ! visudo -c 2>&1 | grep -qiE 'syntax error|parse error' || fail "visudo -c reports a syntax error in the sudoers files"; }
sudo_allows()  { local u=$1; shift; sudo -l -U "$u" "$@" >/dev/null 2>&1 || fail "$u is not allowed to run: sudo $*"; }
sudo_forbids() { local u=$1; shift; ! sudo -l -U "$u" "$@" >/dev/null 2>&1 || fail "$u may run 'sudo $*' but should not be able to"; }
sudo_rule()    {    # sudo_rule USER EXTENDED-REGEX   matched against the output of: sudo -l -U USER
  local o; o=$(sudo -l -U "$1" 2>/dev/null)
  grep -Eq -- "$2" <<<"$o" || fail "sudo -l -U $1 shows no matching rule"
}
_sudo_try() {      # prints what sudo itself says when USER runs the command without a terminal
  local u=$1; shift
  timeout 15 runuser -u "$u" -- sudo -n -- "$@" 2>&1 >/dev/null </dev/null
}
sudo_runs() {      # sudo_runs USER command...   allowed, and no password is asked (the command really runs)
  local u=$1; shift
  sudo_allows "$u" "$@" || return 1
  ! _sudo_try "$u" "$@" | grep -q 'password is required' || fail "$u is asked for a password for: sudo $*"
}
sudo_asks() {      # sudo_asks USER command...   allowed, but only after typing the password
  local u=$1; shift
  sudo_allows "$u" "$@" || return 1
  _sudo_try "$u" "$@" | grep -q 'password is required' || fail "$u can run 'sudo $*' without a password; a password should be required"
}

# ------------------------------------------------------------------ files
is_file()   { [[ -f $1 ]] || fail "$1 does not exist (or is not a regular file)"; }
is_dir()    { [[ -d $1 ]] || fail "$1 does not exist (or is not a directory)"; }
gone()      { [[ ! -e $1 && ! -L $1 ]] || fail "$1 still exists"; }
mode_is()   { local m; m=$(stat -c %a "$1" 2>/dev/null) || { fail "$1 does not exist"; return 1; }; [[ $m == "$2" ]] || fail "permissions of $1 are $m, expected $2"; }
owner_is()  { local m; m=$(stat -c %U "$1" 2>/dev/null) || { fail "$1 does not exist"; return 1; }; [[ $m == "$2" ]] || fail "owner of $1 is $m, expected $2"; }
group_is()  { local m; m=$(stat -c %G "$1" 2>/dev/null) || { fail "$1 does not exist"; return 1; }; [[ $m == "$2" ]] || fail "group of $1 is $m, expected $2"; }
has_line()  { is_file "$1" || return 1; grep -Eq -- "$2" "$1" || fail "$1 has no line matching: $2"; }
lacks_line(){ [[ ! -f $1 ]] || ! grep -Eq -- "$2" "$1" || fail "$1 still has a line matching: $2"; }
_norm()     { sed -e 's/[[:space:]]*$//' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}'; }
same_text() {       # same_text FILE EXPECTED   ignores trailing spaces and trailing blank lines
  is_file "$1" || return 1
  [[ $(_norm <"$1") == "$(_norm <<<"$2")" ]] || fail "the content of $1 is not what was asked for"
}
same_lines() {      # same_lines FILE EXPECTED   same lines in any order
  is_file "$1" || return 1
  [[ $(_norm <"$1" | sort) == "$(_norm <<<"$2" | sort)" ]] || fail "$1 does not contain exactly the expected lines"
}
same_file() { is_file "$1" || return 1; cmp -s "$1" "$2" || fail "$1 is not identical to $2"; }
sha_is()    { is_file "$1" || return 1; [[ $(sha256sum "$1" | cut -d' ' -f1) == "$2" ]] || fail "$1 does not have the expected content"; }
link_to()   {       # link_to LINK TARGET
  [[ -L $1 ]] || { fail "$1 is not a symbolic link"; return 1; }
  [[ $(readlink "$1") == "$2" || $(readlink -f "$1") == "$(readlink -f "$2")" ]] || fail "$1 points to $(readlink "$1"), expected $2"
}
hardlink_of() {
  [[ -f $1 && ! -L $1 ]] || { fail "$1 does not exist as a regular file"; return 1; }
  [[ -e $2 && $(stat -c %d:%i "$1") == "$(stat -c %d:%i "$2")" ]] || fail "$1 is not a hard link to $2"
}
se_type()   { local t; t=$(stat -c %C "$1" 2>/dev/null | cut -d: -f3); [[ $t == "$2" ]] || fail "SELinux type of $1 is ${t:-unknown}, expected $2"; }

# ------------------------------------------------------------------ services and packages
enabled()   { local s; s=$(systemctl is-enabled "$1" 2>/dev/null); [[ $s == enabled ]] || fail "$1 is not enabled at boot (state: ${s:-not found})"; }
disabled()  { local s; s=$(systemctl is-enabled "$1" 2>/dev/null); [[ $s == disabled || $s == masked || -z $s ]] || fail "$1 would still start at boot (state: $s)"; }
masked()    { local s; s=$(systemctl is-enabled "$1" 2>/dev/null); [[ $s == masked ]] || fail "$1 is not masked (state: ${s:-not found})"; }
active()    { systemctl -q is-active "$1" || fail "$1 is not running (state: $(systemctl is-active "$1" 2>/dev/null))"; }
inactive()  { ! systemctl -q is-active "$1" || fail "$1 is still running"; }
default_target() { local t; t=$(systemctl get-default); [[ $t == "$1" ]] || fail "the default target is $t, expected $1"; }
installed()     { rpm -q "$1" >/dev/null 2>&1 || fail "package $1 is not installed"; }
not_installed() { ! rpm -q "$1" >/dev/null 2>&1 || fail "package $1 is still installed"; }
pkg_version()   {
  local v; v=$(rpm -q --qf '%{VERSION}' "$1" 2>/dev/null) || { fail "package $1 is not installed"; return 1; }
  [[ $v == "$2" ]] || fail "$1 is version $v, expected $2"
}

repo_configured() { # repo_configured BASEURL [gpgcheck 0|1|any] [enabled 0|1] [gpgkey-url|any]
  local msg
  msg=$(python3 - "$@" <<'PY' 2>/dev/null
import sys
import dnf
def canon(u):   # node2, node2.lab.test and its address are the same server
    u = u.strip().rstrip('/')
    for alias in ('//192.168.56.12', '//node2.lab.test', '//node2'):
        if u.lower().startswith('http:' + alias) and u[len('http:' + alias):][:1] in ('', '/', ':'):
            return 'http://node2.lab.test' + u[len('http:' + alias):]
    return u
want = canon(sys.argv[1])
gpg = sys.argv[2] if len(sys.argv) > 2 else 'any'
ena = sys.argv[3] if len(sys.argv) > 3 else '1'
key = canon(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4] != 'any' else 'any'
base = dnf.Base()
base.conf.substitutions.update_from_etc('/')
try:
    base.read_all_repos()
except Exception as e:
    print('the files in /etc/yum.repos.d cannot be read: %s' % e)
    sys.exit(1)
problems = []
for r in base.repos.all():
    if want not in [canon(u) for u in (r.baseurl or [])]:
        continue
    p = []
    if ('1' if r.enabled else '0') != ena:
        p.append('repository [%s] is %s' % (r.id, 'enabled' if r.enabled else 'not enabled'))
    if gpg != 'any' and ('1' if r.gpgcheck else '0') != gpg:
        p.append('repository [%s] has gpgcheck %s' % (r.id, 'on' if r.gpgcheck else 'off'))
    if key != 'any' and key not in [canon(k) for k in (r.gpgkey or [])]:
        p.append('repository [%s] does not use the key %s' % (r.id, key))
    if not p:
        sys.exit(0)
    problems += p
print('; '.join(problems) if problems else 'no repository with baseurl %s' % want)
sys.exit(1)
PY
  ) && return 0
  fail "${msg:-could not read the repository configuration}"
}
repo_answers() {    # repo_answers BASEURL   the repository metadata can be downloaded
  curl -fsS --max-time 15 -o /dev/null "${1%/}/repodata/repomd.xml" 2>/dev/null || fail "cannot download ${1%/}/repodata/repomd.xml"
}

# ------------------------------------------------------------------ storage
mounted()     { findmnt -rn --mountpoint "$1" >/dev/null || fail "nothing is mounted on $1"; }
not_mounted() { ! findmnt -rn --mountpoint "$1" >/dev/null || fail "something is still mounted on $1"; }
mnt_type()    { local t; t=$(findmnt -rno FSTYPE --mountpoint "$1" | tail -1); [[ $t =~ ^($2)$ ]] || fail "the file system on $1 is ${t:-not mounted}, expected ${2//|/ or }"; }
mnt_src()     { local s; s=$(findmnt -rno SOURCE --mountpoint "$1" | tail -1); grep -Eq -- "$2" <<<"$s" || fail "$1 is mounted from '${s:-nothing}'"; }
mnt_opt()     { findmnt -rno OPTIONS --mountpoint "$1" | tail -1 | tr ',' '\n' | grep -qxE -- "$2" || fail "$1 is not mounted with the option $2"; }
mnt_size_between() {
  local s; s=$(df -BM --output=size "$1" 2>/dev/null | tail -1 | tr -dc 0-9)
  [[ -n $s ]] && (( s >= $2 && s <= $3 )) || fail "the file system on $1 is ${s:-?} MiB, expected $2 to $3 MiB"
}
fs_label()    { local l; l=$(findmnt -rno LABEL --mountpoint "$1" | tail -1); [[ $l == "$2" ]] || fail "the file system on $1 has the label '${l}', expected $2"; }
fstab_line()  { awk -v m="$1" '$1 !~ /^#/ && $2==m' /etc/fstab | tail -1; }
in_fstab()    { [[ -n $(fstab_line "$1") ]] || fail "there is no /etc/fstab entry for $1"; }
not_in_fstab(){ [[ -z $(fstab_line "$1") ]] || fail "/etc/fstab still has an entry for $1"; }
fstab_by()    { # fstab_by MOUNTPOINT 'UUID' | 'LABEL' | 'UUID|LABEL'
  local spec; spec=$(fstab_line "$1" | awk '{print $1}')
  [[ $spec =~ ^($2)= ]] || fail "/etc/fstab refers to $1 by '${spec:-nothing}', expected ${2//|/= or }=..."
}
fstab_type()  { local t; t=$(fstab_line "$1" | awk '{print $3}'); [[ $t =~ ^($2)$ ]] || fail "/etc/fstab gives type '${t}' for $1, expected ${2//|/ or }"; }
fstab_opt()   { fstab_line "$1" | awk '{print $4}' | tr ',' '\n' | grep -qxE -- "$2" || fail "the /etc/fstab entry for $1 lacks the option $2"; }
fstab_sane()  { findmnt --verify >/dev/null 2>&1 || fail "findmnt --verify reports errors in /etc/fstab"; }

swap_count()  { local n; n=$(swapon --noheadings --show=NAME | wc -l); (( n >= $1 )) || fail "$n swap area(s) active, expected at least $1"; }
swap_sized()  { # swap_sized MIN_MIB MAX_MIB   some active swap area has a size in that range
  swapon --noheadings --bytes --show=NAME,SIZE | awk -v a="$1" -v b="$2" '{m=$2/1048576} m>=a && m<=b {f=1} END{exit !f}' \
    || fail "no active swap area of $1 to $2 MiB"
}
swap_fstab_by() { awk '$1 !~ /^#/ && $3=="swap"{print $1}' /etc/fstab | grep -q "^$1=" || fail "no swap entry in /etc/fstab that uses $1="; }

vg_exists()   { vgs "$1" >/dev/null 2>&1 || fail "volume group $1 does not exist"; }
vg_absent()   { ! vgs "$1" >/dev/null 2>&1 || fail "volume group $1 still exists"; }
vg_extent()   { # vg_extent VG MIB
  local e; e=$(vgs --noheadings --units m --nosuffix -o vg_extent_size "$1" 2>/dev/null | tr -d ' ')
  [[ ${e%.*} == "$2" ]] || fail "the extent size of $1 is ${e:-unknown} MiB, expected $2 MiB"
}
vg_pvs()      { local n; n=$(vgs --noheadings -o pv_count "$1" 2>/dev/null | tr -d ' '); [[ $n == "$2" ]] || fail "$1 has ${n:-0} physical volume(s), expected $2"; }
lv_exists()   { lvs "$1/$2" >/dev/null 2>&1 || fail "logical volume $2 does not exist in $1"; }
lv_absent()   { ! lvs "$1/$2" >/dev/null 2>&1 || fail "logical volume $1/$2 still exists"; }
lv_size_between() { # lv_size_between VG LV MIN_MIB MAX_MIB
  local s; s=$(lvs --noheadings --units m --nosuffix -o lv_size "$1/$2" 2>/dev/null | tr -d ' '); s=${s%.*}
  [[ -n $s ]] || { fail "logical volume $1/$2 does not exist"; return 1; }
  (( s >= $3 && s <= $4 )) || fail "$1/$2 is $s MiB, expected $3 to $4 MiB"
}
lv_extents()  { # lv_extents VG LV COUNT
  local s e n
  s=$(lvs --noheadings --units k --nosuffix -o lv_size "$1/$2" 2>/dev/null | tr -d ' '); s=${s%.*}
  e=$(vgs --noheadings --units k --nosuffix -o vg_extent_size "$1" 2>/dev/null | tr -d ' '); e=${e%.*}
  [[ -n $s && -n $e ]] || { fail "logical volume $1/$2 does not exist"; return 1; }
  n=$(( s / e )); [[ $n == "$3" ]] || fail "$1/$2 has $n extents, expected $3"
}
lv_at()       { # lv_at VG LV MOUNTPOINT   that logical volume is what is mounted there
  local src; src=$(findmnt -rno SOURCE --mountpoint "$3" | tail -1)
  [[ -n $src && $(readlink -f "$src") == "$(readlink -f "/dev/$1/$2")" ]] || fail "$3 is not the logical volume $1/$2"
}
part_exists() { # part_exists MIN_MIB MAX_MIB [FSTYPE]   some partition has that size (and file system)
  lsblk -bnrpo NAME,SIZE,TYPE,FSTYPE | awk -v a="$1" -v b="$2" -v f="${3:-}" \
    '$3=="part"{m=$2/1048576; if (m>=a && m<=b && (f=="" || $4==f)) ok=1} END{exit !ok}' \
    || fail "no partition of $1 to $2 MiB${3:+ holding $3}"
}
src_is_partition() { # src_is_partition MOUNTPOINT   the mounted device is a plain partition
  local s; s=$(findmnt -rno SOURCE --mountpoint "$1" | tail -1)
  [[ -n $s && $(lsblk -dnro TYPE "$s" 2>/dev/null) == part ]] || fail "$1 is not mounted from a disk partition"
}

_disk_of()    { # the whole disk a device sits on: /dev/vdb1 -> /dev/vdb
  local p; p=$(lsblk -ndo PKNAME "$1" 2>/dev/null | head -1)
  [[ -n $p ]] && echo "/dev/$p" || echo "$1"
}
vg_on_disk()  { # vg_on_disk VG N   every physical volume of VG is on exam disk N
  local want pv bad=0 any=0
  want=$(lab_disk "$2") || { fail "exam disk $2 is missing"; return 1; }
  while read -r pv; do
    [[ -n $pv ]] || continue
    any=1
    [[ $(_disk_of "$pv") == "$want" ]] || bad=1
  done < <(pvs --noheadings -o pv_name -S "vg_name=$1" 2>/dev/null | tr -d ' ')
  (( any == 1 )) || { fail "volume group $1 does not exist"; return 1; }
  (( bad == 0 )) || fail "volume group $1 is not (only) on exam disk $2, which is $want"
}
swap_on_part() { # swap_on_part N MIN_MIB MAX_MIB   an active swap partition of that size on exam disk N
  local want name size
  want=$(lab_disk "$1") || { fail "exam disk $1 is missing"; return 1; }
  while read -r name size; do
    [[ $(lsblk -ndo TYPE "$name" 2>/dev/null) == part && $(_disk_of "$name") == "$want" ]] || continue
    (( size / 1048576 >= $2 && size / 1048576 <= $3 )) && return 0
  done < <(swapon --noheadings --bytes --show=NAME,SIZE)
  fail "no active swap partition of $2 to $3 MiB on exam disk $1, which is $want"
}
swap_on_lv()  { # swap_on_lv VG LV MIN_MIB MAX_MIB   that logical volume is an active swap area of that size
  local dev name size
  dev=$(readlink -f "/dev/$1/$2" 2>/dev/null)
  [[ -b $dev ]] || { fail "logical volume $1/$2 does not exist"; return 1; }
  while read -r name size; do
    [[ $(readlink -f "$name") == "$dev" ]] || continue
    (( size / 1048576 >= $3 && size / 1048576 <= $4 )) && return 0
    fail "the swap area on $1/$2 is $(( size / 1048576 )) MiB, expected $3 to $4 MiB"; return 1
  done < <(swapon --noheadings --bytes --show=NAME,SIZE)
  fail "the logical volume $1/$2 is not an active swap area"
}
part_size_at() { # part_size_at MOUNTPOINT MIN_MIB MAX_MIB   size of the partition that is mounted there
  local s b
  s=$(findmnt -rno SOURCE --mountpoint "$1" | tail -1)
  b=$(lsblk -bndo SIZE "$s" 2>/dev/null)
  [[ -n $b ]] && (( b / 1048576 >= $2 && b / 1048576 <= $3 )) \
    || fail "what is mounted on $1 is $(( ${b:-0} / 1048576 )) MiB, expected $2 to $3 MiB"
}
vg_free_extents() { # vg_free_extents VG COUNT
  local n; n=$(vgs --noheadings -o vg_free_count "$1" 2>/dev/null | tr -d ' ')
  [[ $n == "$2" ]] || fail "volume group $1 has ${n:-?} free extents, expected $2"
}
lv_share_between() { # lv_share_between VG LV MIN_PERCENT MAX_PERCENT   size of the volume as a share of the whole group
  local l v p
  l=$(lvs --noheadings --units k --nosuffix -o lv_size "$1/$2" 2>/dev/null | tr -d ' '); l=${l%.*}
  v=$(vgs --noheadings --units k --nosuffix -o vg_size "$1" 2>/dev/null | tr -d ' '); v=${v%.*}
  [[ -n $l && -n $v ]] || { fail "logical volume $1/$2 does not exist"; return 1; }
  p=$(( l * 1000 / v ))
  (( p >= $3 * 10 && p <= $4 * 10 )) || fail "$1/$2 takes $(( p / 10 ))% of the volume group, expected $3% to $4%"
}
fs_on_part()  { # fs_on_part MOUNTPOINT N   the mounted file system is a partition of exam disk N
  local want s
  want=$(lab_disk "$2") || { fail "exam disk $2 is missing"; return 1; }
  s=$(findmnt -rno SOURCE --mountpoint "$1" | tail -1)
  [[ -n $s && $(lsblk -ndo TYPE "$s" 2>/dev/null) == part && $(_disk_of "$s") == "$want" ]] \
    || fail "$1 is not a partition of exam disk $2, which is $want"
}

# ------------------------------------------------------------------ firewall and SELinux
fw_service()    { # fw_service SERVICE [ZONE]   permanent and running configuration
  local z=${2:+--zone=$2}
  firewall-cmd -q --permanent $z --query-service="$1" 2>/dev/null || { fail "service $1 is not in the permanent firewall configuration"; return 1; }
  firewall-cmd -q $z --query-service="$1" 2>/dev/null || fail "service $1 is not allowed by the running firewall"
}
fw_no_service() { local z=${2:+--zone=$2}; ! firewall-cmd -q --permanent $z --query-service="$1" 2>/dev/null || fail "service $1 is still in the permanent firewall configuration"; }
fw_port()       { # fw_port 8085/tcp [ZONE]
  local z=${2:+--zone=$2}
  firewall-cmd -q --permanent $z --query-port="$1" 2>/dev/null || { fail "port $1 is not in the permanent firewall configuration"; return 1; }
  firewall-cmd -q $z --query-port="$1" 2>/dev/null || fail "port $1 is not allowed by the running firewall"
}
fw_no_port()    { local z=${2:+--zone=$2}; ! firewall-cmd -q --permanent $z --query-port="$1" 2>/dev/null || fail "port $1 is still open in the permanent firewall configuration"; }
fw_rich()       { firewall-cmd --permanent ${2:+--zone=$2} --list-rich-rules 2>/dev/null | grep -Eq -- "$1" || fail "no matching rich rule in the permanent firewall configuration"; }
fw_source()     { firewall-cmd -q --permanent --zone="$1" --query-source="$2" 2>/dev/null || fail "zone $1 does not have the source $2"; }
fw_running()    { [[ $(firewall-cmd --state 2>/dev/null) == running ]] || fail "firewalld is not running"; }

se_enforcing()  { [[ $(getenforce) == Enforcing ]] || fail "SELinux is $(getenforce) right now"; }
se_config()     { local m; m=$(awk -F= '/^SELINUX=/{print $2}' /etc/selinux/config | tail -1); [[ $m == "$1" ]] || fail "/etc/selinux/config says SELINUX=${m:-?}, expected $1"; }
se_bool()       { # se_bool NAME on|off   now and after a reboot
  local cur per
  cur=$(getsebool "$1" 2>/dev/null | awk '{print $3}')
  [[ $cur == "$2" ]] || { fail "the boolean $1 is ${cur:-unknown} right now, expected $2"; return 1; }
  per=$(semanage boolean -l 2>/dev/null | awk -v b="$1" '$1==b{print $4}' | tr -d ')')
  [[ $per == "$2" ]] || fail "the boolean $1 is not set persistently (use -P)"
}
se_port()       { # se_port 'TYPE[|TYPE...]' tcp|udp PORT
  semanage port -l 2>/dev/null | awk -v t="^($1)\$" -v p="$2" -v n="$3" '
    $1 ~ t && $2==p { for (i=3; i<=NF; i++) { x=$i; gsub(/,/, "", x)
        if (x==n) f=1
        if (x ~ /-/) { split(x, r, "-"); if (n+0>=r[1]+0 && n+0<=r[2]+0) f=1 } } }
    END { exit !f }' || fail "port $3/$2 does not have the SELinux type ${1//|/ or }"
}
se_rule()       { # se_rule 'PATH-SPEC' TYPE   a local file-context rule exists
  semanage fcontext -l -C 2>/dev/null | awk -v s="$1" -v t=":$2:" '$1==s && index($NF, t) {f=1} END{exit !f}' \
    || fail "there is no local file-context rule '$1' with type $2"
}

# ------------------------------------------------------------------ network and time
http_has()   { # http_has URL TEXT
  local o; o=$(curl -fsS --max-time 10 "$1" 2>/dev/null) || { fail "could not fetch $1"; return 1; }
  grep -qF -- "$2" <<<"$o" || fail "$1 does not return the expected content"
}
port_open()  { timeout 6 bash -c "exec 3<>/dev/tcp/$1/$2" 2>/dev/null || fail "cannot connect to $1 port $2"; }
from_other() { # from_other "REASON IF IT FAILS" command...   runs the command on the other node
  local msg=$1; shift
  other_reachable || { fail "could not reach $(other_role) to test this"; return 1; }
  on_other "$@" >/dev/null 2>&1 || fail "$msg"
}
resolves()   { # resolves NAME ADDRESS   looked up in the address family of ADDRESS (IPv4 or IPv6)
  local fam=ahostsv4 a
  [[ $2 == *:* ]] && fam=ahostsv6
  a=$(getent "$fam" "$1" 2>/dev/null | awk '{print $1; exit}')
  [[ $a == "$2" ]] || fail "$1 resolves to ${a:-nothing}, expected $2"
}
hostname_is(){ local h; h=$(hostnamectl --static 2>/dev/null); [[ $h == "$1" ]] || fail "the static host name is '${h}', expected $1"; }
has_addr()   { ip -o addr show | awk '{print $4}' | grep -qixF -- "$1" || fail "the address $1 is not active on any interface"; }
nm_addr()    { # nm_addr ADDRESS/PREFIX   a connection profile that starts at boot carries this static address
  local c
  while IFS= read -r c; do
    [[ $(nmcli -g connection.autoconnect con show "$c" 2>/dev/null) == yes ]] || continue
    nmcli -f ipv4.addresses,ipv6.addresses con show "$c" 2>/dev/null | awk '{$1=""; print}' | tr ', ' '\n\n' | grep -qixF -- "$1" && return 0
  done < <(nmcli -t -f NAME con show | sed 's/\\:/:/g')
  fail "no connection profile that starts at boot has the static address $1"
}
tz_is()      { local z; z=$(timedatectl show -p Timezone --value); [[ $z == "$1" ]] || fail "the time zone is $z, expected $1"; }
_chrony_conf() { cat /etc/chrony.conf /etc/chrony.d/*.conf 2>/dev/null; true; }
chrony_uses(){ # chrony_uses NAME-OR-IP [ALTERNATIVE]
  _chrony_conf | grep -Eq "^[[:space:]]*(server|pool|peer)[[:space:]]+($1${2:+|$2})([[:space:]]|\$)" \
    || fail "chrony is not configured with the time source ${1//\\/}"
}
chrony_only(){ # chrony_only NAME-OR-IP [ALTERNATIVE]   no other server or pool lines
  ! _chrony_conf | grep -E "^[[:space:]]*(server|pool)[[:space:]]+" | grep -Evq "[[:space:]]($1${2:+|$2})([[:space:]]|\$)" \
    || fail "chrony still has other time sources configured"
}
chrony_sees(){ chronyc -n sources 2>/dev/null | awk '{print $2}' | grep -qxF -- "$1" || fail "'chronyc sources' does not list $1"; }

# ------------------------------------------------------------------ scheduling
_cron_find() { # stdin: crontab lines without a user field; _cron_find 'M H DOM MON DOW' COMMAND-REGEX
  python3 -c '
import re, sys
want, cmdre = sys.argv[1], sys.argv[2]
NAMES = [{}, {}, {},
         {m: i + 1 for i, m in enumerate("jan feb mar apr may jun jul aug sep oct nov dec".split())},
         {d: i for i, d in enumerate("sun mon tue wed thu fri sat".split())}]
RANGE = [(0, 59), (0, 23), (1, 31), (1, 12), (0, 7)]
MACROS = {"@hourly": "0 * * * *", "@daily": "0 0 * * *", "@midnight": "0 0 * * *", "@weekly": "0 0 * * 0",
          "@monthly": "0 0 1 * *", "@yearly": "0 0 1 1 *", "@annually": "0 0 1 1 *"}
def field(text, idx):
    lo, hi = RANGE[idx]
    out = set()
    for part in text.lower().split(","):
        step = 1
        if "/" in part:
            part, st = part.split("/", 1)
            step = int(st)
        if part == "*":
            a, b = lo, hi
        else:
            ends = [int(NAMES[idx].get(x, x)) for x in part.split("-", 1)]
            a = ends[0]
            b = ends[1] if len(ends) > 1 else (hi if step > 1 else a)
        out.update(range(a, b + 1, step))
    if idx == 4 and 7 in out:
        out.discard(7)
        out.add(0)
    return frozenset(out)
def sched(fields):
    return tuple(field(f, i) for i, f in enumerate(fields))
target = sched(want.split())
seen = False
for line in sys.stdin:
    line = line.strip()
    if not line or line.startswith("#") or re.match(r"^[A-Za-z_][A-Za-z0-9_]*\s*=", line):
        continue
    first = line.split(None, 1)
    if first[0].lower() in MACROS:
        line = MACROS[first[0].lower()] + " " + (first[1] if len(first) > 1 else "")
    p = line.split(None, 5)
    if len(p) < 6:
        continue
    try:
        if sched(p[:5]) != target:
            continue
    except ValueError:
        continue
    seen = True
    if re.search(cmdre, p[5]):
        sys.exit(0)
print("the entry with that schedule does not run the requested command" if seen else "no entry with the schedule: " + want)
sys.exit(1)
' "$1" "$2"
}
cron_job()   { # cron_job USER 'M H DOM MON DOW' COMMAND-REGEX   (1-5, mon-fri and 1,2,3,4,5 are the same)
  local msg
  msg=$(crontab -l -u "$1" 2>/dev/null | _cron_find "$2" "$3") && return 0
  fail "crontab of $1: ${msg:-there is no crontab}"
}
crond_job()  { # crond_job USER 'M H DOM MON DOW' COMMAND-REGEX   an entry in /etc/cron.d/* (or /etc/crontab) that runs as USER
  local msg
  msg=$(cat /etc/cron.d/* /etc/crontab 2>/dev/null | awk -v u="$1" '
      /^[[:space:]]*(#|$)/ { next }
      /^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*[[:space:]]*=/ { next }
      $1 ~ /^@/ { if ($2 == u) { $2 = ""; print }; next }
      { if ($6 == u) { $6 = ""; print } }' | _cron_find "$2" "$3") && return 0
  fail "system cron files (/etc/cron.d): for the user $1, ${msg:-no entry found}"
}
at_job()     { # at_job HH:MM COMMAND-REGEX [USER]   a pending at job at that time of day runs that command
  local id rest t u
  while read -r id rest; do
    t=$(awk '{print $4}' <<<"$rest"); u=$(awk '{print $NF}' <<<"$rest")
    [[ $t == "$1:00" ]] || continue
    [[ -z ${3:-} || $u == "$3" ]] || continue
    at -c "$id" 2>/dev/null | grep -Eq -- "$2" && return 0
  done < <(atq 2>/dev/null)
  fail "no pending 'at' job at $1 that runs the requested command"
}
at_job_on()  { # at_job_on 'YYYY-MM-DD HH:MM' COMMAND-REGEX [USER]   a pending at job for that moment runs that command
  local id rest when u want
  want=$(date -d "$1" +%s 2>/dev/null) || { fail "bad date $1"; return 1; }
  while read -r id rest; do
    when=$(awk '{print $1, $2, $3, $4, $5}' <<<"$rest"); u=$(awk '{print $NF}' <<<"$rest")
    [[ $(date -d "$when" +%s 2>/dev/null) == "$want" ]] || continue
    [[ -z ${3:-} || $u == "$3" ]] || continue
    at -c "$id" 2>/dev/null | grep -Eq -- "$2" && return 0
  done < <(atq 2>/dev/null)
  fail "no pending 'at' job${3:+ of $3} for $1 that runs the requested command"
}
_usec()      { systemd-analyze timespan "$1" 2>/dev/null | awk 'NR==2 {print $NF}'; }
timer_monotonic() { # timer_monotonic UNIT.timer OnBootSec|OnUnitActiveSec|OnStartupSec|OnActiveSec|OnUnitInactiveSec TIMESPAN
  local key=${2%Sec}USec want v
  want=$(_usec "$3")
  while IFS= read -r v; do
    [[ -n $v && $(_usec "$v") == "$want" ]] && return 0
  done < <(systemctl show -p TimersMonotonic "$1" 2>/dev/null | sed -n "s/.*{ $key=\\([^;]*\\) ;.*/\\1/p")
  fail "$1 has no $2 of $3"
}
_calnorm()   { systemd-analyze calendar "$1" 2>/dev/null | sed -n 's/^[[:space:]]*Normalized form: //p'; }
timer_calendar() { # timer_calendar UNIT.timer 'CALENDAR EXPRESSION'
  local have want
  have=$(systemctl cat "$1" 2>/dev/null | sed -n 's/^[[:space:]]*OnCalendar=//p' | tail -1)
  [[ -n $have ]] || { fail "$1 has no OnCalendar= setting"; return 1; }
  want=$(_calnorm "$2")
  [[ $(_calnorm "$have") == "$want" ]] || fail "$1 runs at '$have', expected '$2'"
}
timer_setting()  { # timer_setting UNIT.timer KEY VALUE-REGEX     e.g. timer_setting x.timer OnBootSec '^(5min|300s?|5m)$'
  local v; v=$(systemctl cat "$1" 2>/dev/null | sed -n "s/^[[:space:]]*$2=//p" | tail -1)
  grep -Eq -- "$3" <<<"$v" || fail "$1 has $2='${v}'"
}
unit_setting()   { # unit_setting UNIT KEY VALUE-REGEX
  local v; v=$(systemctl cat "$1" 2>/dev/null | sed -n "s/^[[:space:]]*$2=//p" | tail -1)
  grep -Eq -- "$3" <<<"$v" || fail "$1 has $2='${v}'"
}

# ------------------------------------------------------------------ processes, boot, logs
tuned_is()   { local p; p=$(tuned-adm active 2>/dev/null | sed -n 's/^Current active profile: //p'); [[ $p == "$1" ]] || fail "the active tuned profile is '${p:-none}', expected $1"; }
no_process() { ! pgrep -f -- "$1" >/dev/null || fail "a process matching '$1' is still running"; }
kernel_arg() { # kernel_arg ARG   every boot entry has it, and so does the running kernel if the node was rebooted
  local a bad=0
  while IFS= read -r a; do grep -qwF -- "$1" <<<"$a" || bad=1; done < <(grubby --info=ALL 2>/dev/null | sed -n 's/^args="\(.*\)"$/\1/p')
  (( bad == 0 )) || { fail "not every boot entry has the kernel argument $1"; return 1; }
  if rebooted_since_start; then grep -qwF -- "$1" /proc/cmdline || fail "the running kernel was not started with $1"; fi
}
no_kernel_arg() {
  ! grubby --info=ALL 2>/dev/null | sed -n 's/^args="\(.*\)"$/\1/p' | grep -qwF -- "$1" || fail "a boot entry still has the kernel argument $1"
}
grub_timeout() { # grub_timeout SECONDS
  local a b
  a=$(sed -n 's/^GRUB_TIMEOUT=//p' /etc/default/grub | tr -d '"' | tail -1)
  [[ $a == "$1" ]] || { fail "GRUB_TIMEOUT in /etc/default/grub is '${a}', expected $1"; return 1; }
  b=$(grep -m1 -E '^[[:space:]]*set timeout=' /boot/grub2/grub.cfg | sed 's/.*=//')
  [[ $b == "$1" ]] || fail "/boot/grub2/grub.cfg still says timeout=$b (regenerate it with grub2-mkconfig)"
}
journal_persistent() {
  [[ -d /var/log/journal/$(cat /etc/machine-id) ]] && journalctl --header 2>/dev/null | grep -q '/var/log/journal/' \
    || fail "the journal is not being written to /var/log/journal"
}
rebooted_since_start() {
  local st boot
  st=$(cat "$LAB_STATE/started_at" 2>/dev/null) || return 1
  boot=$(( $(date +%s) - $(cut -d. -f1 /proc/uptime) ))
  (( boot > st ))
}

# ------------------------------------------------------------------ behaviour
run_gives()  { # run_gives EXPECTED-OUTPUT command...   exact standard output, ignoring trailing blanks
  local want=$1 got; shift
  got=$(timeout 10 "$@" 2>/dev/null </dev/null | _norm); want=$(_norm <<<"$want")
  [[ $got == "$want" ]] || fail "'$*' printed '$(head -c 100 <<<"$got" | tr '\n' '|')' instead of '$(head -c 100 <<<"$want" | tr '\n' '|')'"
}
run_exits()  { # run_exits STATUS command...
  local want=$1 rc=0; shift
  timeout 10 "$@" >/dev/null 2>&1 </dev/null || rc=$?
  [[ $rc == "$want" ]] || fail "'$*' ended with exit status $rc, expected $want"
}
as_user()       { timeout 20 runuser -l "$1" -c "$2" >/dev/null 2>&1 </dev/null || fail "as user $1 this does not work: $2"; }
as_user_fails() { ! timeout 20 runuser -l "$1" -c "$2" >/dev/null 2>&1 </dev/null || fail "as user $1 this works but should not: $2"; }

# ------------------------------------------------------------------ more file checks
perm_bits()  { # perm_bits PATH MASK EXPECTED   (octal) e.g. perm_bits /srv/x 7007 3000 = setgid+sticky set, nothing for others
  local m; m=$(stat -c %a "$1" 2>/dev/null) || { fail "$1 does not exist"; return 1; }
  (( (8#$m & 8#$2) == 8#$3 )) || fail "permissions of $1 are $m, which is not what was asked for"
}
umask_is()   { # umask_is USER 027   the umask of the user's login shell
  local u want
  u=$(timeout 15 runuser -l "$1" -c umask 2>/dev/null </dev/null | tail -1)
  [[ -n $u ]] || { fail "could not start a login shell for $1"; return 1; }
  (( 8#$u == 8#$2 )) || fail "the umask of $1 is $u, expected $2"
}
file_lines() { local n; is_file "$1" || return 1; n=$(grep -c '' "$1"); [[ $n == "$2" ]] || fail "$1 has $n line(s), expected $2"; }
tar_kind()   { # tar_kind FILE gzip|bzip2|xz
  is_file "$1" || return 1
  local magic kind=unknown
  magic=$(head -c 6 "$1" | od -An -tx1 | tr -d ' \n')
  case $magic in 1f8b*) kind=gzip ;; 425a68*) kind=bzip2 ;; fd377a585a00) kind=xz ;; esac
  [[ $kind == "$2" ]] || { fail "$1 is not compressed with $2"; return 1; }
  tar -tf "$1" >/dev/null 2>&1 || fail "$1 is not a readable tar archive"
}
tar_has()    { tar -tf "$1" 2>/dev/null | grep -Eq -- "$2" || fail "the archive $1 has no member matching $2"; }
tar_files()  { # tar_files ARCHIVE COUNT   number of regular files in the archive
  local n; n=$(tar -tvf "$1" 2>/dev/null | grep -c '^-')
  [[ $n == "$2" ]] || fail "the archive $1 holds $n regular file(s), expected $2"
}

# ------------------------------------------------------------------ Flatpak
_flatpak()   { # _flatpak SCOPE args...   SCOPE is "system" or a user name
  local scope=$1; shift
  command -v flatpak >/dev/null 2>&1 || { echo "flatpak-missing"; return 1; }
  if [[ $scope == system ]]; then timeout 30 flatpak "$@" --system 2>/dev/null </dev/null
  else timeout 30 runuser -l "$scope" -c "flatpak $* --user" 2>/dev/null </dev/null; fi
}
flatpak_remote() { # flatpak_remote NAME URL-REGEX [system|USER]
  local scope=${3:-system} out
  out=$(_flatpak "$scope" remotes --columns=name,url)
  [[ $out != flatpak-missing ]] || { fail "flatpak is not installed"; return 1; }
  awk -v n="$1" '$1==n{print $2}' <<<"$out" | grep -Eq -- "$2" \
    || fail "there is no Flatpak remote '$1' with the requested address ($([[ $scope == system ]] && echo system-wide || echo "for user $scope"))"
}
flatpak_no_remote() {
  local scope=${2:-system} out
  out=$(_flatpak "$scope" remotes --columns=name)
  ! grep -qxF -- "$1" <<<"$out" || fail "the Flatpak remote '$1' still exists"
}
flatpak_app()    { # flatpak_app APP-ID [system|USER]
  local scope=${2:-system} out
  out=$(_flatpak "$scope" list --app --columns=application)
  [[ $out != flatpak-missing ]] || { fail "flatpak is not installed"; return 1; }
  grep -qxF -- "$1" <<<"$out" || fail "the Flatpak application $1 is not installed ($([[ $scope == system ]] && echo system-wide || echo "for user $scope"))"
}
flatpak_no_app() {
  local scope=${2:-system} out
  out=$(_flatpak "$scope" list --app --columns=application)
  ! grep -qxF -- "$1" <<<"$out" || fail "the Flatpak application $1 is still installed"
}

# ------------------------------------------------------------------ more SELinux, SSH, processes
se_relabel_safe() { # se_relabel_safe PATH   a relabel (restorecon) would not change anything below PATH
  [[ -e $1 ]] || { fail "$1 does not exist"; return 1; }
  [[ -z $(restorecon -Rnv "$1" 2>/dev/null) ]] || fail "restorecon would change the labels under $1, so the fix would not survive a relabel"
}
ssh_login()  { # ssh_login LOCAL-USER TARGET-USER@HOST   key-based login works without a password
  timeout 25 runuser -l "$1" -c "ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=8 $2 true" \
    >/dev/null 2>&1 </dev/null || fail "$1 cannot log in to $2 with a key (without a password)"
}
sshd_setting() { # sshd_setting KEY VALUE-REGEX   the value the running configuration resolves to
  local v; v=$(sshd -T 2>/dev/null | awk -v k="${1,,}" '$1==k{$1=""; sub(/^ /, ""); print; exit}')
  grep -Eqi -- "^($2)\$" <<<"$v" || fail "sshd uses $1 '${v}'"
}
unit_nice()  { # unit_nice UNIT NICE   the main process of the running unit has this nice value
  local pid n
  pid=$(systemctl show -p MainPID --value "$1" 2>/dev/null)
  [[ -n $pid && $pid != 0 ]] || { fail "$1 is not running"; return 1; }
  n=$(ps -o ni= -p "$pid" | tr -d ' ')
  [[ $n == "$2" ]] || fail "$1 runs with nice value $n, expected $2"
}
proc_nice()  { # proc_nice PATTERN NICE   every matching process has this nice value
  local pids p n
  pids=$(pgrep -f -- "$1") || { fail "no process matching '$1' is running"; return 1; }
  for p in $pids; do
    n=$(ps -o ni= -p "$p" 2>/dev/null | tr -d ' ')
    [[ -z $n || $n == "$2" ]] || { fail "process $p ($1) has nice value $n, expected $2"; return 1; }
  done
}
is_running() { pgrep -f -- "$1" >/dev/null || fail "no process matching '$1' is running"; }
automount_point() { findmnt -rn -t autofs --mountpoint "$1" >/dev/null || fail "$1 is not managed by the automounter"; }
reads()      { # reads PATH   the file can be read right now (also triggers an automount)
  timeout 20 cat "$1" >/dev/null 2>&1 </dev/null || fail "cannot read $1"
}
hash_kept()  { # hash_kept USER NAME   the password hash is still the one remembered as NAME at setup
  local now; now=$(_sh "$1" 2); now=${now#!}; now=${now#!}
  [[ -n $now && $now == "$(recall "$2")" ]] || fail "the password of $1 was changed (it had to stay the same)"
}
acct_never_expires() { local v; v=$(_sh "$1" 8); [[ -z $v ]] || fail "the account $1 has an expiry date"; }
journald_setting() { # journald_setting KEY VALUE-REGEX   as systemd reads it (journald.conf and drop-ins)
  local v; v=$(systemd-analyze cat-config systemd/journald.conf 2>/dev/null | sed -n "s/^[[:space:]]*$1=//p" | tail -1)
  grep -Eqi -- "^($2)\$" <<<"$v" || fail "journald has $1='${v}'"
}

no_other_access() { # no_other_access PATH   nothing at or below PATH gives any permission to "others"
  [[ -e $1 ]] || { fail "$1 does not exist"; return 1; }
  local f; f=$(find "$1" -perm /007 2>/dev/null | head -1)
  [[ -z $f ]] || fail "$f gives permissions to all other users"
}
fw_gone()    { # fw_gone SERVICE   not allowed permanently, and not allowed right now
  ! firewall-cmd -q --permanent --query-service="$1" 2>/dev/null || { fail "service $1 is still in the permanent firewall configuration"; return 1; }
  ! firewall-cmd -q --query-service="$1" 2>/dev/null || fail "service $1 is still allowed by the running firewall (reload it)"
}
pt_is()      { # pt_is N gpt|dos   the partition table type of exam disk N
  local d t
  d=$(lab_disk "$1") || { fail "exam disk $1 is missing"; return 1; }
  t=$(lsblk -dno PTTYPE "$d" 2>/dev/null)
  [[ $t == "$2" ]] || fail "exam disk $1 ($d) has a '${t:-missing}' partition table, expected $2"
}
dnf_sees()   { # dnf_sees PACKAGE...   the configured repositories really offer these packages
  local p out
  out=$(timeout 140 dnf -q repoquery --available --qf '%{name}' "$@" 2>/dev/null | tr -s ' \n' '\n' | sort -u)
  for p in "$@"; do
    grep -qxF -- "$p" <<<"$out" || { fail "dnf does not find the package '$p' in the configured repositories (try: dnf repolist; dnf info $p)"; return 1; }
  done
}
flatpak_remote_verified() { # flatpak_remote_verified NAME [system|USER]   signatures of the remote are checked
  local scope=${2:-system} out
  out=$(_flatpak "$scope" remotes --columns=name,options)
  awk -v n="$1" '$1==n{f=1; if ($0 ~ /no-gpg-verify/) bad=1} END{exit !(f && !bad)}' <<<"$out" \
    || fail "the Flatpak remote '$1' is missing or does not verify signatures"
}
sudo_as_allows()  { local u=$1 r=$2; shift 2; sudo -l -U "$u" -u "$r" "$@" >/dev/null 2>&1 || fail "$u is not allowed to run as $r: sudo -u $r $*"; }
sudo_as_forbids() { local u=$1 r=$2; shift 2; ! sudo -l -U "$u" -u "$r" "$@" >/dev/null 2>&1 || fail "$u may run 'sudo -u $r $*' but should not be able to"; }
sudo_as_runs()    { # sudo_as_runs USER RUNAS command...   allowed as that user, and no password is asked
  local u=$1 r=$2; shift 2
  sudo_as_allows "$u" "$r" "$@" || return 1
  ! timeout 15 runuser -u "$u" -- sudo -n -u "$r" -- "$@" 2>&1 >/dev/null </dev/null | grep -q 'password is required' \
    || fail "$u is asked for a password for: sudo -u $r $*"
}
sudo_as_asks()    { # sudo_as_asks USER RUNAS command...   allowed as that user, but only after typing the password
  local u=$1 r=$2; shift 2
  sudo_as_allows "$u" "$r" "$@" || return 1
  timeout 15 runuser -u "$u" -- sudo -n -u "$r" -- "$@" 2>&1 >/dev/null </dev/null | grep -q 'password is required' \
    || fail "$u can run 'sudo -u $r $*' without a password; a password should be required"
}
sudo_default()    { # sudo_default USER REGEX   a Defaults setting that applies to USER (as shown by sudo -l -U USER)
  sudo -l -U "$1" 2>/dev/null | sed -n '/^Matching Defaults/,/^$/p' | grep -Eq -- "$2" || fail "no sudo Defaults setting matching '$2' applies to $1"
}
cron_denied()     { # cron_denied USER   the user is not allowed to use crontab
  user_exists "$1" || return 1
  timeout 10 runuser -u "$1" -- crontab -l 2>&1 </dev/null | grep -q 'not allowed to use this program' || fail "$1 is still allowed to use crontab"
}
cron_permitted()  { ! timeout 10 runuser -u "$1" -- crontab -l 2>&1 </dev/null | grep -q 'not allowed to use this program' || fail "$1 is no longer allowed to use crontab"; }
