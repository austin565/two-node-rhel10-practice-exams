# -*- mode: ruby -*-
# vi: set ft=ruby :
#
# Two practice machines for the lab kit, on VirtualBox.
#
# Provider: VirtualBox, on Windows, Linux and macOS. On Windows, VirtualBox
# also runs when Hyper-V is switched on (it then uses Hyper-V underneath).
# Vagrant's own Hyper-V provider (--provider hyperv) is NOT supported: it
# connects each machine to a single virtual switch and ignores further
# network adapters, and the lab needs two (internet plus the private lab
# network). For Hyper-V, build the machines by hand: docs/manual-setup.md.
#
#     vagrant up                  creates node2 and node1 and installs the kit (10 to 20 minutes)
#     vagrant snapshot save clean keeps the untouched state; do this once, right after "vagrant up"
#     vagrant ssh node1           then:  sudo -i   and:  lab start 01
#     vagrant snapshot restore clean   before every new exam
#
# Choose the distribution with LAB_BOX (default almalinux/10):
#     LAB_BOX=rockylinux/10 vagrant up
#     LAB_BOX=almalinux/10-x86_64_v2 vagrant up   (if the machine stops with
#                                                 "CPU does not support x86-64-v3")
#
# Where the images come from: the public Vagrant registry (HCP Vagrant,
# formerly Vagrant Cloud) shuts down on 31 December 2026. AlmaLinux boxes are
# therefore fetched from AlmaLinux's own catalogue, vagrant.almalinux.org,
# and the Rocky Linux 10 VirtualBox image straight from dl.rockylinux.org.
# Any other LAB_BOX value (a box name or a box file URL) is passed to Vagrant
# unchanged.
#
# The machines get: 2 processors and 2 GB of memory each, a NAT adapter for the
# internet, a second adapter on a private network that only the two machines
# share, and spare 5 GB disks for the storage tasks (two on node1, one on node2).

BOX = ENV.fetch("LAB_BOX", "almalinux/10")
ROCKY10_VBOX = "https://dl.rockylinux.org/pub/rocky/10/images/x86_64/"                "Rocky-10-Vagrant-Vbox.latest.x86_64.vagrant.virtualbox.box"

NODES = {
  # node2 first: it hands out packages, time and files to node1
  "node2" => { ip: "192.168.56.12", disks: 1 },
  "node1" => { ip: "192.168.56.11", disks: 2 },
}

Vagrant.configure("2") do |config|
  if BOX.start_with?("almalinux/")
    config.vm.box = BOX
    config.vm.box_server_url = "https://vagrant.almalinux.org"
  elsif BOX == "rockylinux/10"
    config.vm.box = ROCKY10_VBOX
  else
    config.vm.box = BOX
  end
  config.vm.box_check_update = false
  # The kit is copied in by the provisioner below; no shared folder is needed.
  config.vm.synced_folder ".", "/vagrant", disabled: true
  config.vm.boot_timeout = 600

  NODES.each do |name, opt|
    config.vm.define name do |node|
      # No "node.vm.hostname" here on purpose: the kit's installer sets the host name
      # itself. Vagrant would put it back at every "vagrant reload", also after an exam
      # task has changed it, and would add a 127.0.1.1 line to /etc/hosts.

      # The lab network. Vagrant must not configure it inside the machine
      # (auto_config: false); the kit's installer does that itself.
      node.vm.network "private_network", ip: opt[:ip], virtualbox__intnet: "labkit-net", auto_config: false

      # Spare disks for the storage tasks.
      (1..opt[:disks]).each do |i|
        node.vm.disk :disk, size: "5GB", name: "#{name}-exam#{i}"
      end

      node.vm.provider "virtualbox" do |vb|
        vb.name = "labkit-#{name}"
        vb.memory = 2048
        vb.cpus = 2
        # Some tasks are done at the console (boot menu). Open the machine's
        # window from the VirtualBox Manager ("Show") when a task says so.
        vb.gui = false
      end

      # Start from an empty place, also when "vagrant provision" is run again:
      # into an existing folder the upload below would land one level too deep.
      node.vm.provision "shell", inline: "rm -rf /tmp/labkit"
      node.vm.provision "file", source: "kit", destination: "/tmp/labkit"
      node.vm.provision "shell", inline: "bash /tmp/labkit/install.sh #{name} --yes && rm -rf /tmp/labkit"
    end
  end
end
