# TwoNode Labs: Two-Node Practice Exams for the RHCSA (RHEL 10 objectives)

> **Free edition.** This archive contains practice exam 01, complete: all 23 tasks,
> the grader and the worked solutions. Wherever this text speaks of six exams, the
> other five (02 to 06) are in the full set (** one-time**, 14-day refund):
> [Get all 6 exams on Gumroad](https://twonodelabs.gumroad.com/l/rhel10-practice-exams).

Six timed, hands-on practice exams that grade themselves. You work on two
real virtual machines: no multiple choice, no simulator. When you are done,
one command restarts both machines and tells you, task by task, what earned
points and why the rest did not.

*TwoNode Labs has no affiliation with Red Hat, LLC. The Red Hat, Red Hat Enterprise Linux, and RHCSA trademarks are used for identification purposes only and are not intended to indicate affiliation with or approval by Red Hat.*

## What is in the box

| Path | What it is |
| --- | --- |
| `Vagrantfile` | Creates the two machines on VirtualBox with one command |
| `kit/` | Everything that is installed inside the machines |
| `kit/exams/NN/tasks.md` | The task sheet of exam NN |
| `kit/exams/NN/solutions.md` | Worked solutions, with the reasoning |
| `docs/manual-setup.md` | Building the two machines by hand in any virtual machine program |
| `docs/exam-day.md` | What Red Hat says about the exam, which rules are this lab's own, and how to use your three hours |
| `docs/objectives.md` | Which tasks practise which exam objective |

Each exam has 22 or 23 tasks worth 300 points; 210 points (70%) is a pass.
The tasks are written from the exam objectives that Red Hat publishes for
the RHCSA exam on RHEL 10, including the topics that are new there: Flatpak
repositories and packages, and systemd timer units.

## What you need

- A computer with an x86-64 processor, 8 GB of memory or more, and about
  12 GB of free disk space. (Each machine uses 2 GB of memory.) The
  processor must support the "x86-64-v3" level that RHEL 10 and its
  rebuilds require: roughly Intel from 2013 and AMD from 2015 onwards.
- An internet connection while you set up and while you practise. The
  machines download their packages on demand.
- **Either** VirtualBox 7 and Vagrant 2.4 (the quick way), **or** any
  virtual machine program you like and an AlmaLinux 10 or Rocky Linux 10
  installation image (see `docs/manual-setup.md`). AlmaLinux and Rocky Linux
  are free rebuilds of Red Hat Enterprise Linux 10 and behave the same for
  everything the exam covers.
- **Windows with Hyper-V switched on** (Windows 10/11 Pro, or a computer
  with WSL 2, Docker Desktop or another Hyper-V feature): VirtualBox still
  runs, but it then uses Hyper-V underneath and can be slower. The quick
  way uses VirtualBox; Vagrant's own Hyper-V provider is not supported,
  because it gives each machine only one network adapter and the lab needs
  two. If you would rather stay with Hyper-V, build the two machines by
  hand in Hyper-V Manager (`docs/manual-setup.md`).

## Quick start with Vagrant

    cd <this folder>
    vagrant up
    vagrant snapshot save clean

The `Vagrantfile` downloads the AlmaLinux 10 image from AlmaLinux's own
box catalogue (`vagrant.almalinux.org`), so nothing has to be changed after
the old public Vagrant registry shuts down on 31 December 2026. The first
command downloads that image (about 1 GB, once),
creates `node2` and `node1`, and installs the kit in both. It takes 10 to 20
minutes. The second command remembers the untouched state. **Do not skip
it**: every exam starts from that snapshot.

If Vagrant refuses the spare disks with a message about an experimental
feature, switch that feature on first.

Linux and macOS:

    VAGRANT_EXPERIMENTAL=disks vagrant up

Windows PowerShell:

    $env:VAGRANT_EXPERIMENTAL = "disks"
    vagrant up

Windows Command Prompt:

    set VAGRANT_EXPERIMENTAL=disks
    vagrant up

## Taking an exam

1. Put both machines back into the clean state:

       vagrant snapshot restore clean

2. Log in to node1, become root and prepare the exam:

       vagrant ssh node1
       sudo -i
       lab start 01

3. Read the task sheet with `lab tasks` (or open `kit/exams/01/tasks.md` on
   your own computer). Start a three-hour timer. Work.
4. When you are done, on node1:

       lab reboot

   Wait until both machines are up again, log in to node1 and run:

       lab grade

5. Read the report. Then, and only then, open `kit/exams/01/solutions.md`.

`lab grade` can be run at any time and as often as you like. It only reads.
The result that counts is the one after `lab reboot`: Red Hat states that in
its exams configurations must persist after a reboot without intervention.

### The console

Some tasks cannot be done over SSH: resetting a lost root password, or
repairing a machine that no longer boots. For those you need the screen and
keyboard of the virtual machine. In VirtualBox: open the VirtualBox Manager,
select `labkit-node2` (or `labkit-node1`) and click "Show".

### Practise honestly

The lab cannot stop you from taking shortcuts. Avoid these three, or the
score means nothing:

- `vagrant ssh node2` followed by `sudo` gets you into node2 without the root
  password. When a task says that the root password of node2 is lost, use
  the console and the boot menu.
- The kit keeps an SSH key of its own (`/opt/labkit/lib/labkey`) to prepare
  and grade node2 from node1. Do not use it yourself.
- `/var/lib/labkit` holds the values the grader compares your answers with.

## The `lab` command

    lab list             the exams in this kit
    lab start NN         prepare both nodes for exam NN (on node1, from the clean snapshots)
    lab tasks            show the task sheet of the running exam
    lab grade            check your work on both nodes and print the score
    lab reboot           restart node2, wait for it, then restart node1
    lab status           which node this is, which exam is running, which disks are yours
    lab doctor           test the connections the lab depends on
    lab repos restore    put the distribution's own repository files back (if you are stuck)

## The lab in one picture

    your computer
      |
      +-- node1  192.168.56.11  node1.lab.test   2 spare disks   <- most tasks
      |     |
      |     +---- private lab network (192.168.56.0/24, fd00:56::/64)
      |     |
      +-- node2  192.168.56.12  node2.lab.test   1 spare disk    <- some tasks, and the server

node2 has two jobs. It is the second exam machine, and it is the server that
node1 depends on: it passes the BaseOS and AppStream packages through from
the internet, offers a small repository of signed practice packages and a
small Flatpak repository, serves time (chrony) and exports directories (NFS).

## When something does not work

Run `lab doctor` on node1 first. It tests every connection the lab needs and
names the one that fails.

- **"cannot reach node2 with the kit key"**: node2 is off, still starting,
  or the two machines are not on the same private network.
- **Packages cannot be downloaded on node1**: node2 passes them through from
  the internet, so node2 needs a working internet connection.
  `lab repos restore` on node1 brings the distribution's own repository
  files back as a way out; the repository task is still graded on what you
  configured yourself.
- **A node does not come back after `lab reboot`**: open its console. Most
  often a line in `/etc/fstab` is wrong and the machine waits in emergency
  mode. Log in there as root, repair the line, and restart. That is a skill
  the exam expects.
- **A machine does not start at all and its console shows
  `CPU does not support x86-64-v3`**: the processor is too old for RHEL 10
  and its rebuilds, or the virtual machine program does not pass the
  processor's features through to the machine. On Windows this can happen
  while Hyper-V is switched on. In that case, destroy the machines
  (`vagrant destroy -f`) and try the AlmaLinux 10 build for older
  processors, which does not need that processor level:

      $env:LAB_BOX = "almalinux/10-x86_64_v2"     (Windows PowerShell)
      LAB_BOX=almalinux/10-x86_64_v2 vagrant up   (Linux, macOS, Git Bash)

- **`vagrant up` cannot find or download the box**: check the internet
  connection and any proxy. To use Rocky Linux 10 instead of AlmaLinux 10,
  the `Vagrantfile` accepts `LAB_BOX=rockylinux/10`; it downloads the
  VirtualBox image straight from Rocky Linux's download server.
- **You are locked out of everything**: restore the `clean` snapshots.
  Nothing outside the two machines is ever changed.

## A newer version of the kit

When you receive a newer version, or move from the free edition to the
full set, the machines need the new `kit` folder.

- **With Vagrant** the simplest way is to start over: run
  `vagrant destroy -f` in the old folder, unpack the new archive, and
  follow the quick start again (`vagrant up`, then
  `vagrant snapshot save clean`). The operating system image is already on
  your computer, so only the setup itself is repeated.
- **With machines you built by hand**: restore the `clean` snapshots, copy
  the new `kit` folder into both machines, and run the installer again, on
  node2 first and then on node1. It is safe to run it a second time. Then
  take new `clean` snapshots.

## Good to know

- The installer only works inside a machine that it recognises as AlmaLinux
  10 or Rocky Linux 10, and it tells you what it is going to do before it
  does it. The exams erase the spare disks again and again; the disk with
  the operating system is never touched.
- The practice machines are deliberately easy to get into (root password
  `practice`, a publicly known SSH key). Keep them on a private network of
  your own computer and never expose them to the internet.
- Graders check results, not commands. If you solve a task in a different
  way from the worked solution and it does what the task asks, it passes.
  If you think a check is wrong, write to TwoNode Labs at
  `justphofun@hotmail.com`; every confirmed report is fixed in the next
  version, which you get for free.

## Notices

TwoNode Labs: Two-Node Practice Exams. Contact: `justphofun@hotmail.com`.

Red Hat, Red Hat Enterprise Linux, and RHCSA are trademarks of Red Hat, LLC, registered in the United States and other countries. Linux is the registered trademark of Linus
Torvalds. AlmaLinux and Rocky Linux are trademarks of their respective
owners.

TwoNode Labs has no affiliation with Red Hat, LLC. The Red Hat, Red Hat Enterprise Linux, and RHCSA trademarks are used for identification purposes only and are not intended to indicate affiliation with or approval by Red Hat.

This is not official Red Hat training and it contains no real exam
content: every task was written for this product from the publicly listed
exam objectives. Passing these practice exams does not guarantee passing
the certification exam.

Copyright and licence: see `LICENSE.txt`.
