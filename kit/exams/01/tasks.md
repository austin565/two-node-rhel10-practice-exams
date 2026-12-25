# Practice exam 01 - Clinic front office

Time: 3 hours. Points: 300. Pass mark: 210 (70%).

## The systems

    node1   node1.lab.test   192.168.56.11   root password: practice
    node2   node2.lab.test   192.168.56.12   root password: nobody knows it (task 21)

- Work as root. Each task says which node it is about.
- Everything you set up must still work after both nodes have been restarted.
  When you are done, run `lab reboot` on node1, wait until both nodes are up
  again, and then run `lab grade` on node1.
- SELinux must be enforcing and the firewall must be running on both nodes
  when you finish.
- The spare disks you may use are listed by `lab status` as "exam disk 1" and
  "exam disk 2". Never touch the disk that holds the operating system.
- A task is worth its points only when everything it asks for is in place.

## What node2 offers

The distribution's internet repositories have been switched off on both
nodes. Everything you need comes from node2:

    http://node2.lab.test/repo/baseos/              operating system packages (BaseOS)
    http://node2.lab.test/repo/appstream/           operating system packages (AppStream)
    http://node2.lab.test/repo/RPM-GPG-KEY-os       the key those packages are signed with
    http://node2.lab.test/repo/extras/              additional packages
    http://node2.lab.test/repo/RPM-GPG-KEY-labkit   the key the additional packages are signed with
    http://node2.lab.test/flatpak/lab.flatpakrepo   description of a Flatpak repository

---

## Task 1 (15 points) - node1 and node2 - Package repositories

Configure both nodes to install software from these two repositories. Both
must be enabled.

- http://node2.lab.test/repo/baseos/
- http://node2.lab.test/repo/appstream/

## Task 2 (15 points) - node1 - Install, update and remove packages

- Configure the repository http://node2.lab.test/repo/extras/ as well.
  Signature checking (gpgcheck) must be switched on for it.
- Install the package `quillpad`.
- The package `tallyho` is installed in an old version. Update it to the
  newest version that the repository offers.
- Remove the package `oldmill`.

## Task 3 (10 points) - node1 - Flatpak application

- Install the package `flatpak`.
- Add the Flatpak repository that is described by
  http://node2.lab.test/flatpak/lab.flatpakrepo for the whole system, under
  the name `labapps`.
- Install the application `test.lab.Lantern` from it for the whole system.

## Task 4 (15 points) - node1 - Groups and users

Create these groups and users.

- group `frontdesk` with GID 3100
- group `records` with GID 3200
- user `odalys`, UID 3101, additionally a member of `frontdesk`
- user `bram`, UID 3102, additionally a member of `frontdesk` and `records`
- user `keziah`, UID 3103, additionally a member of `records`; this account
  must not have an interactive login shell (use /sbin/nologin)
- All three users have the password `Clinic-pass7`

## Task 5 (10 points) - node1 - Password rules

- Accounts that are created from now on must get a maximum password age of
  90 days by default.
- `odalys` must change the password every 45 days at the latest and is
  warned 10 days in advance.
- `bram` must be forced to choose a new password at the first login.
- The account `keziah` expires on 31 December 2027.

## Task 6 (15 points) - node1 - Administrator rights

The users `torvald` and `leontine` and the group `itsupport` exist already.

- `torvald` must be able to run exactly these two commands as root with
  sudo, without being asked for a password, and no other command:
  `/usr/bin/systemctl restart crond` and `/usr/bin/systemctl status crond`
- Members of the group `itsupport` must be able to run any command as any
  user with sudo, after typing their own password.

## Task 7 (10 points) - node1 - Shared directory

Create the directory `/srv/clinic/frontdesk`.

- It belongs to the group `frontdesk`. Members of the group can create,
  read and change files in it.
- Files that are created in it belong to the group `frontdesk`
  automatically.
- Users who are not in the group (apart from root) cannot enter or list it.
- A member cannot delete or rename files that belong to somebody else.

## Task 8 (10 points) - node1 - Find and copy files

Under `/opt/clinic` some regular files belong to the user `torvald`. Copy
all of them into the new directory `/root/torvald-files`. The copies must
keep their owner, permissions and modification time. (All file names are
different, so you do not need to keep the sub-directories.)

## Task 9 (15 points) - node1 - Search text and make an archive

- `/var/log/clinic/visits.log` has one line per appointment. Write every
  line that contains `cancelled`, in any mix of capital and small letters,
  to `/root/cancelled.txt`. Keep the order of the log. Lines that begin
  with `#` are comments and must be left out.
- Create `/root/clinic-config.tar.bz2`, a tar archive of the directory
  `/etc/clinic` with everything in it, compressed with bzip2.

## Task 10 (15 points) - node1 - Shell script

Create the executable script `/usr/local/bin/homesize`.

- It takes one or more user names as arguments and prints one line for each
  name, in the order given.
- For a user that exists the line is `NAME: N`, where N is the number of
  regular files in that user's home directory, counted at any depth.
- For a name that is not a user of this system the line is
  `NAME: no such user`.
- Called without arguments it prints nothing on standard output, prints
  `usage: homesize USER...` on standard error and ends with exit status 2.
- In all other cases the exit status is 0.

Example (your numbers will be different):

    # homesize torvald nobody-here leontine
    torvald: 5
    nobody-here: no such user
    leontine: 8

## Task 11 (15 points) - node1 - Scheduled backup with a systemd timer

The program `/usr/local/bin/clinic-backup` exists. Create two units in
`/etc/systemd/system`:

- `clinic-backup.service` runs `/usr/local/bin/clinic-backup` once every
  time the service is started.
- `clinic-backup.timer` starts that service every day at 21:15.

The timer must be running now and must be started automatically at boot.

## Task 12 (10 points) - node1 - Scheduled report with cron

The user `torvald` must run `/usr/local/bin/clinic-report` at 07:40 on every
day from Monday to Friday, from his own crontab.

## Task 13 (10 points) - node1 - Time zone and time server

- Set the time zone of node1 to `America/Denver`.
- node1 must synchronise its clock with `node2.lab.test` and with no other
  time server.

## Task 14 (15 points) - node1 - Logical volume

Use exam disk 1 for this task.

- Create the volume group `clinicvg` with a physical extent size of 8 MiB.
- Create the logical volume `charts` in it with a size of exactly
  75 extents.
- Format it with ext4 and mount it on `/srv/charts`. It must be mounted
  automatically at boot.

## Task 15 (10 points) - node1 - Swap space

Add a swap area of 400 MiB on a new partition of exam disk 2 (380 to
420 MiB are accepted). It must be active after a restart, and `/etc/fstab`
must refer to it by its UUID.

## Task 16 (15 points) - node1 - Automatic network mount

node2 exports the directory `/exports/scans` with NFS. Configure the
automounter on node1 so that this directory is mounted read-write on
`/shares/scans` whenever somebody accesses that path. It must not be
mounted through `/etc/fstab`.

## Task 17 (20 points) - node1 - Web site on port 8085

The pages of the clinic's intranet are in `/srv/clinic/intranet` on node1.
Apache (httpd) is installed, and `/etc/httpd/conf.d/clinic.conf` tells it to
serve that directory on TCP port 8085, but the web server does not start.

- http://node1.lab.test:8085/ must deliver the intranet page to node2.
- The web server must be started automatically at boot.
- Do not move or copy the pages to another place, do not change
  `/etc/httpd/conf.d/clinic.conf`, and leave SELinux enforcing.
- The pages must remain readable for the web server when the whole file
  system is relabelled one day.

## Task 18 (15 points) - node1 - Network addresses and names

The connection profile of the lab network on node1 is called `labnet`.

- Keep its present address and add a second IPv4 address,
  `192.168.56.111/24`, and the IPv6 address `fd00:56::11/64`.
- node1 must resolve the name `records.clinic.test` to `192.168.56.12`.

The settings must survive a restart. (node2 already has the IPv6 address
`fd00:56::12`, so you can test with ping.)

## Task 19 (10 points) - node1 - Runaway program

A program on node1 keeps one processor core busy all the time. Nobody needs
it. Find it, stop it and make sure that it is not started again when node1
boots. Do not delete or edit any files.

## Task 20 (10 points) - node1 - SSH key login

The user `torvald` on node1 must be able to log in to node2 as the user
`archive` with an SSH key, without being asked for a password. The password
of `archive` on node2 is `Archive-box5`.

## Task 21 (15 points) - node2 - Lost root password

Nobody knows the root password of node2. Get access to node2 at its console
and set the root password to `Clinic-root9`. You need this access for the
other tasks on node2 as well.

## Task 22 (15 points) - node2 - Grow a file system

The file system that is mounted on `/srv/visits` on node2 is too small.
Enlarge it to 800 MiB without losing the files in it (780 to 820 MiB are
accepted for the logical volume).

## Task 23 (10 points) - node2 - Tuning profile and persistent journal

- Activate the tuned profile that tuned itself recommends for node2.
- The systemd journal of node2 must be stored on disk, so that old entries
  are still there after a restart.
