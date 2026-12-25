# shellcheck shell=bash
# Prepares a fresh AlmaLinux 10 / Rocky Linux 10 virtual machine as node1 or node2.
# Called through:  lab bootstrap node1|node2 [--yes]      Safe to run again.

BASE_PKGS=(firewalld lvm2 policycoreutils-python-utils bzip2 gzip tar vim-enhanced man-db man-pages
           bash-completion at cronie chrony tuned rsyslog parted dosfstools e2fsprogs xfsprogs
           nfs-utils psmisc lsof rsync openssh-clients sudo curl grubby httpd flatpak)
NODE2_PKGS=(mod_ssl)

dnf_retry() {
  local n
  for n in 1 2 3; do
    dnf -y "$@" && return 0
    (( n == 3 )) && break
    note "dnf failed (attempt $n of 3); retrying in 10 s"
    sleep 10
    dnf clean metadata >/dev/null 2>&1 || true
  done
  return 1
}

bs_detect_lab_if() {
  [[ -n ${LAB_IF:-} ]] && { echo "$LAB_IF"; return; }
  [[ -s $LAB_ETC/lab_if ]] && { cat "$LAB_ETC/lab_if"; return; }
  local def ifc cand=()
  def=$(ip -4 route show default | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
  for ifc in $(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="ethernet"{print $1}'); do
    [[ $ifc == "$def" ]] || cand+=("$ifc")
  done
  if (( ${#cand[@]} == 1 )); then echo "${cand[0]}"; return; fi
  {
    echo "lab: cannot tell which network interface is the lab network."
    echo "     The machine needs two network adapters: one with internet access and one on a"
    echo "     private network shared with the other node. Interfaces found:"
    nmcli -t -f DEVICE,TYPE,STATE device | sed 's/^/       /'
    echo "     Name the private one and run again, for example:  LAB_IF=enp0s8 lab bootstrap $1"
  } >&2
  return 1
}

bs_network() {
  local role=$1 ifc=$2 ip c v6
  if [[ $role == node1 ]]; then ip=$NODE1_IP; v6=(ipv6.method link-local)
  else ip=$NODE2_IP; v6=(ipv6.method manual ipv6.addresses "$NODE2_IP6/64"); fi
  echo "$ifc" >"$LAB_ETC/lab_if"
  nmcli con delete labnet >/dev/null 2>&1 || true
  nmcli con add type ethernet ifname "$ifc" con-name labnet ipv4.method manual \
        ipv4.addresses "$ip/24" ipv4.never-default yes "${v6[@]}" \
        connection.autoconnect yes >/dev/null
  nmcli con up labnet >/dev/null
  # remove any other profile for that interface (the automatic "Wired connection N")
  while read -r c; do
    [[ $(nmcli -g connection.id con show "$c" 2>/dev/null) == labnet ]] && continue
    [[ $(nmcli -g connection.interface-name con show "$c" 2>/dev/null) == "$ifc" ]] && nmcli con delete "$c" >/dev/null 2>&1
  done < <(nmcli -t -f UUID con show)
  hostnamectl set-hostname "$role.$LAB_DOMAIN"
  sed -i '/# labkit$/d' /etc/hosts
  printf '%s %s %s # labkit\n' "$NODE1_IP" "node1.$LAB_DOMAIN" node1 "$NODE2_IP" "node2.$LAB_DOMAIN" node2 >>/etc/hosts
}

bs_access() {
  local f=/etc/ssh/sshd_config.d/00-labkit.conf
  printf 'PermitRootLogin yes\nPasswordAuthentication yes\n' >"$f"
  # The SSH server refuses an address for a while after a few failed logins. Inside the lab that
  # would lock the grader (and you) out after some wrong attempts, so the lab network is exempt.
  printf 'PerSourcePenaltyExemptList %s.0/24,fd00:56::/64\n' "$LAB_NET_PREFIX" >>"$f"
  sshd -t >/dev/null 2>&1 || sed -i '/^PerSourcePenaltyExemptList/d' "$f"
  chmod 600 "$f"
  install -d -m 700 /root/.ssh
  touch /root/.ssh/authorized_keys
  grep -qF "$(cut -d' ' -f2 "$LAB_KEY.pub")" /root/.ssh/authorized_keys || cat "$LAB_KEY.pub" >>/root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys "$LAB_KEY"
  restorecon -R /root/.ssh /etc/ssh/sshd_config.d >/dev/null 2>&1 || true
  echo "root:$LAB_ROOT_PASSWORD" | chpasswd
  # some images ship sudoers files with a mode that makes "visudo -c" complain; put that right
  find /etc/sudoers.d -type f ! -perm 0440 -exec chmod 0440 {} + 2>/dev/null || true
  systemctl restart sshd
}

bs_boot_menu() {
  # Show the boot menu for 5 seconds so the boot process can be interrupted during an exam.
  if grep -q '^GRUB_TIMEOUT=' /etc/default/grub; then
    sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/' /etc/default/grub
  else
    echo 'GRUB_TIMEOUT=5' >>/etc/default/grub
  fi
  grub2-editenv - unset menu_auto_hide || true
  grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1
}

bs_node2_services() {
  local id ver arch up key
  id=$(. /etc/os-release; echo "$ID"); ver=$(. /etc/os-release; echo "${VERSION_ID%%.*}")
  arch=$(python3 -c 'import dnf; print(dnf.Base().conf.substitutions["basearch"])' 2>/dev/null || uname -m)
  case $id in
    almalinux) up="https://repo.almalinux.org/almalinux/$ver"; key=/etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-$ver ;;
    rocky)     up="https://dl.rockylinux.org/pub/rocky/$ver";  key=/etc/pki/rpm-gpg/RPM-GPG-KEY-Rocky-$ver ;;
    *)         up=""; key="" ;;
  esac
  # static content: the kit's own package repository, Flatpak repository and a download area
  www_sync
  [[ -n $key && -f $key ]] && install -m 644 "$key" "$LAB_WWW/repo/RPM-GPG-KEY-os"
  {
    echo "# Written by the lab kit. node2 hands out packages to node1."
    echo "Alias /repo/extras $LAB_WWW/repo/extras"
    echo "Alias /repo/RPM-GPG-KEY-labkit $LAB_WWW/repo/RPM-GPG-KEY-labkit"
    echo "Alias /repo/RPM-GPG-KEY-os $LAB_WWW/repo/RPM-GPG-KEY-os"
    echo "Alias /flatpak $LAB_WWW/flatpak"
    echo "Alias /pub $LAB_WWW/pub"
    echo "<Directory $LAB_WWW>"
    echo "  Options Indexes FollowSymLinks"
    echo "  AllowOverride None"
    echo "  Require all granted"
    echo "</Directory>"
    if [[ -n $up ]]; then
      echo "# The distribution's own repositories, passed through from the internet."
      echo "SSLProxyEngine on"
      echo "ProxyRequests Off"
      echo "ProxyPass        /repo/baseos/    $up/BaseOS/$arch/os/"
      echo "ProxyPassReverse /repo/baseos/    $up/BaseOS/$arch/os/"
      echo "ProxyPass        /repo/appstream/ $up/AppStream/$arch/os/"
      echo "ProxyPassReverse /repo/appstream/ $up/AppStream/$arch/os/"
    fi
  } >/etc/httpd/conf.d/labkit.conf
  restorecon -R "$LAB_WWW" /etc/httpd/conf.d >/dev/null 2>&1 || true
  setsebool -P httpd_can_network_connect on
  systemctl enable --now httpd >/dev/null 2>&1
  systemctl reload httpd 2>/dev/null || systemctl restart httpd

  # time server for the lab network
  sed -i '/^# labkit begin$/,/^# labkit end$/d' /etc/chrony.conf
  printf '# labkit begin\nallow %s.0/24\nlocal stratum 10\n# labkit end\n' "$LAB_NET_PREFIX" >>/etc/chrony.conf
  systemctl restart chronyd

  # file server (each exam writes its own exports)
  install -d -m 755 /etc/exports.d
  systemctl enable --now nfs-server >/dev/null 2>&1

  local s
  for s in http ntp nfs mountd rpc-bind; do firewall-cmd -q --permanent --add-service="$s"; done
  firewall-cmd -q --reload
}

bootstrap_main() {
  local role=${1:-} yes=${2:-} ifc want found=() d
  [[ $role == node1 || $role == node2 ]] || die "usage: lab bootstrap node1|node2 [--yes]"
  need_root bootstrap
  if [[ -z ${LAB_FORCE:-} ]]; then
    case "$(. /etc/os-release; echo "$ID:${VERSION_ID%%.*}")" in
      almalinux:10|rocky:10) ;;
      *) die "this kit is written for AlmaLinux 10 and Rocky Linux 10 (found: $(. /etc/os-release; echo "$PRETTY_NAME")). Set LAB_FORCE=1 to try anyway." ;;
    esac
  fi
  [[ -f $LAB_ETC/role && $(cat "$LAB_ETC/role") != "$role" ]] && die "this machine was already set up as $(cat "$LAB_ETC/role")"
  install -d -m 755 "$LAB_ETC" "$LAB_STATE"

  ifc=$(bs_detect_lab_if "$role") || exit 1
  [[ $role == node1 ]] && want=2 || want=1
  if [[ ! -s $LAB_ETC/disks ]]; then
    mapfile -t found < <(candidate_disks)
    if (( ${#found[@]} < want )); then
      die "$role needs $want extra empty disk(s) of 1 GiB or more (5 GiB each is right); found ${#found[@]}. Add them to the virtual machine and run this again."
    fi
    found=("${found[@]:0:want}")
  fi

  if [[ $yes != --yes && ! -f $LAB_STATE/bootstrapped ]]; then
    cat <<EOF

This turns the machine into practice $role. It will:
  - set root's password to '$LAB_ROOT_PASSWORD' and allow root to log in over SSH with a password
  - authorise a publicly known SSH key for root (the kit uses it to reach the other node)
  - give network interface '$ifc' the address $([[ $role == node1 ]] && echo "$NODE1_IP" || echo "$NODE2_IP")
  - use and repeatedly ERASE these disks during exams: ${found[*]/#//dev/}
Only do this inside a throwaway virtual machine, never on a computer you care about.

EOF
    read -r -p "Type YES to continue: " d
    [[ $d == YES ]] || die "stopped; nothing was changed"
  fi

  echo "$role" >"$LAB_ETC/role"
  if [[ ! -s $LAB_ETC/disks ]]; then
    for d in "${found[@]}"; do stable_path "/dev/$d"; done >"$LAB_ETC/disks"
  fi

  note "[1/6] installing the standard tools (needs internet; a few minutes on a first run)"
  dnf_retry install "${BASE_PKGS[@]}" >"$LAB_STATE/bootstrap-dnf.log" 2>&1 \
    || die "package installation failed; see $LAB_STATE/bootstrap-dnf.log"
  if [[ $role == node2 ]]; then
    dnf_retry install "${NODE2_PKGS[@]}" >>"$LAB_STATE/bootstrap-dnf.log" 2>&1 \
      || die "package installation failed; see $LAB_STATE/bootstrap-dnf.log"
  fi

  note "[2/6] services and security settings"
  [[ -d /etc/cloud ]] && touch /etc/cloud/cloud-init.disabled
  systemctl enable --now firewalld chronyd crond atd tuned rsyslog >/dev/null 2>&1
  [[ $(getenforce) == Enforcing ]] || note "      warning: SELinux is not enforcing on this machine; SELinux tasks will not behave as intended"

  note "[3/6] lab network on $ifc"
  bs_network "$role" "$ifc"

  note "[4/6] root access"
  bs_access

  note "[5/6] boot menu"
  bs_boot_menu

  note "[6/6] $([[ $role == node2 ]] && echo 'package, time and file services for node1' || echo 'finishing')"
  [[ $role == node2 ]] && bs_node2_services
  printf 'Practice %s. Type: lab help\n' "$role" >/etc/motd.d/labkit 2>/dev/null || true

  printf '%s %s\n' "$LAB_VERSION" "$(date -u +%FT%TZ)" >"$LAB_STATE/bootstrapped"
  cat <<EOF

$role is ready (kit $LAB_VERSION).
  address on the lab network : $([[ $role == node1 ]] && echo "$NODE1_IP" || echo "$NODE2_IP")  ($role.$LAB_DOMAIN)
  root password              : $LAB_ROOT_PASSWORD
  exam disks                 : $(while read -r d; do printf '%s ' "$(readlink -f "$d")"; done <"$LAB_ETC/disks")
When both nodes are ready, take a snapshot of each (call it "clean"), then on node1 run:  lab start 01
EOF
}
