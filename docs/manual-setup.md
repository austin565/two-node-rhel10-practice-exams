# Building the two machines by hand

Use this when you do not want Vagrant and VirtualBox: VMware, Hyper-V,
KVM/virt-manager, Parallels, UTM and Proxmox all work, because the kit only
cares about what is inside the machines.

It takes about 40 minutes, most of it waiting for the installer.

## 1. Create two virtual machines

Create `node1` and `node2` with these settings.

| Setting | node1 | node2 |
| --- | --- | --- |
| Processors | 2 | 2 |
| Memory | 2 GB | 2 GB |
| System disk | 20 GB | 20 GB |
| Extra empty disks | two, 5 GB each | one, 5 GB |
| Network adapter 1 | NAT (internet access) | NAT (internet access) |
| Network adapter 2 | private network "lab" | private network "lab" |

"Private network" has a different name in every program: *Internal Network*
in VirtualBox, *LAN segment* or *Host-only* in VMware, *Private switch* in
Hyper-V, an *isolated network* in virt-manager. The only requirement is that
both machines are attached to the same one. Nothing else should be on it,
and it needs no DHCP server: the kit gives the machines fixed addresses
(192.168.56.11 and 192.168.56.12).

The extra disks must be empty and between 1 and 64 GB. The kit only ever
writes to disks that were empty when it was installed.

## 2. Install the operating system

Install **AlmaLinux 10** or **Rocky Linux 10** on both machines from the
"minimal" or "boot" installation image. In the installer:

- Software selection: *Minimal Install*.
- Installation destination: select **only the 20 GB system disk**. Leave the
  extra disks unselected, so that they stay empty.
- Create a user for yourself and make it an administrator, or set a root
  password. Either is fine; the kit sets root's password to `practice`.
- Network: switch both adapters on. Adapter 1 gets its address from NAT;
  adapter 2 may stay without an address.

## 3. Copy the kit into both machines

The folder `kit` of this product has to get into each machine. Any way will
do. Two that always work:

**With scp**, if your program forwards a port to the machine or the machine
has an address you can reach from your computer:

    scp -r kit youruser@ADDRESS:/tmp/labkit

**With a download from inside the machine**: pack the folder (`kit.tar.gz`),
put it anywhere the machine can download it from, and unpack it there:

    curl -O http://ADDRESS/kit.tar.gz
    mkdir /tmp/labkit && tar -xzf kit.tar.gz -C /tmp/labkit --strip-components=1

## 4. Run the installer

On node2 first, then on node1, as root:

    sudo bash /tmp/labkit/install.sh node2
    sudo bash /tmp/labkit/install.sh node1

The installer shows what it is going to do and which disks it will use for
the exams, and waits for you to type `YES`. It then installs the standard
tools (a few minutes), gives the second network adapter its lab address and
sets up node2 as the server for node1.

If it says that it cannot tell which network interface is the lab network,
it lists the interfaces. Run it again and name the private one:

    sudo LAB_IF=enp0s8 bash /tmp/labkit/install.sh node1

## 5. Check and take snapshots

On node1:

    sudo lab doctor

Every line must say `ok`. Then shut both machines down and take a snapshot
of each, called `clean`. Every exam starts from these snapshots.

## 6. Take an exam

Restore both `clean` snapshots, start node2 and then node1, log in to node1
as root and run `lab start 01`. Continue with "Taking an exam" in
`README.md`.

## Notes for particular setups

- **Apple computers with an M-series processor**: the kit itself does not
  depend on the processor type (its packages are architecture-independent,
  and the Flatpak applications are built for x86-64 and for 64-bit ARM),
  but it has been tested on x86-64 only. Use the ARM (aarch64) image of
  AlmaLinux 10 or Rocky Linux 10 in UTM, Parallels or VMware Fusion.
- **Disk names**: depending on the program the extra disks are `/dev/sdb`,
  `/dev/vdb` or `/dev/nvme0n2`. The task sheets never name a device; they
  say "exam disk 1", and `lab status` tells you which device that is on
  your machine.
- **Console access**: you need to see the boot menu of the machines for a
  few tasks. Every program has a console window; with headless setups
  (Proxmox, a remote KVM host) use the built-in console viewer.
