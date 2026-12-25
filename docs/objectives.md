# Where each exam objective is practised

TwoNode Labs: Two-Node Practice Exams

Red Hat publishes the list of objectives for the RHCSA exam on RHEL 10 on its web
site. That list is the authority, and it changes from time to time: read it
there. This page takes the list as it stood on 24 December 2026 (RHEL 10),
names each objective in a few words of our own, and says which tasks of
this kit practise it.

`03/13` means exam 03, task 13. Use the table two ways: to check that
nothing on Red Hat's list is new to you, and to find tasks to repeat when a
topic keeps costing you points.

Some objectives come up in almost every exam here, a few only once. The
ones that come up once are marked with *(once)*: make sure you can do them
without help, because one practice task is not much.

## Essential tools

| Objective, in short | Practised in |
| --- | --- |
| Shell prompt, correct command syntax | every task |
| Redirection and pipes | 02/8, 04/9, 05/9, 06/8, and every task that asks for a result file |
| grep and regular expressions | 01/9, 02/9, 03/9, 05/9, 06/8 |
| Remote systems over SSH | every node2 task, 01/20, 03/16, 03/21, 04/22, 05/21 |
| Log in as and switch between users | 03/5, 03/16, and whenever you test a user or sudo task as that user |
| tar with gzip and bzip2 (and xz) | 01/9, 03/8, 06/7 |
| Create and edit text files | nearly every task |
| Create, delete, copy and move files and directories | 01/8, 03/21, 04/4 |
| Hard and symbolic links | 02/8 *(once)* |
| Standard permissions (user, group, others) | 01/7, 02/7, 03/7, 05/7, 06/13 |
| System documentation: man, info, /usr/share/doc | 02/2, 03/2, 05/2, 06/6 |

## Software

| Objective, in short | Practised in |
| --- | --- |
| Access to RPM repositories | task 1 of every exam, 01/2, 04/2, 06/1, 06/2 |
| Install and remove RPM packages | 01/2, 02/2, 02/13, 03/2, 04/2, 05/2, 06/2 |
| Access to Flatpak repositories | 01/3, 02/3, 03/3, 04/3, 05/3, 06/3 |
| Install and remove Flatpak packages | 01/3, 02/3, 03/3, 04/3, 05/3, 06/3 |

## Shell scripts

| Objective, in short | Practised in |
| --- | --- |
| Conditions (if, test) | 01/10, 02/10, 03/10, 04/10, 05/10, 06/9 |
| Loops over files and arguments | 01/10, 02/10, 03/10, 04/10, 06/9 |
| Script arguments ($1, $2 ...) | 01/10, 02/10, 03/10, 04/10, 05/10, 06/9 |
| Use the output of commands in a script | 01/10, 02/10, 03/10, 04/10, 05/10 |

## Running systems

| Objective, in short | Practised in |
| --- | --- |
| Boot, restart and shut down normally | every exam (the final restart) |
| Boot into another target by hand | 03/19 |
| Interrupt the boot process to get access | 01/21, 03/19, 05/19, 06/19 |
| Find and stop processes that use too much CPU or memory | 01/19, 05/22 |
| Process scheduling (nice values) | 03/13 *(once)* |
| Tuning profiles | 01/23, 03/22, 05/13 |
| Log files and the journal | 02/21, 04/7, 04/23, 05/21, 06/13, 06/17 |
| Keep the journal across restarts | 01/23, 03/22 |
| Start, stop and check network services | 01/17, 02/13, 02/18, 03/17, 04/18, 06/12, 06/17 |
| Copy files securely between systems | 03/21 *(once)* |

## Local storage

| Objective, in short | Practised in |
| --- | --- |
| Partitions on GPT disks | 01/15, 02/15, 04/15, 05/14, 05/15, 06/15 |
| Create and remove physical volumes | 01/14, 02/16, 03/15, 04/16, 05/14, 06/14 |
| Volume groups from physical volumes | 01/14, 02/16, 03/15, 05/14, 06/14 |
| Create and delete logical volumes | 01/14, 02/22, 03/15, 04/16, 04/21, 05/14, 06/14 |
| Mount at boot by UUID or label | 01/15, 02/15, 04/15, 04/21, 05/15, 06/14, 06/15 |
| Add partitions, logical volumes and swap without damage to what is there | 01/15, 02/16, 02/22, 03/15, 05/15, 06/15 |

## File systems

| Objective, in short | Practised in |
| --- | --- |
| VFAT, ext4 and XFS | 01/14, 02/15, 03/15, 04/15, 04/21, 05/14, 06/14 |
| NFS mounts | 02/17, 05/16 |
| autofs | 01/16, 03/16, 04/17, 06/16 |
| Extend logical volumes | 01/22, 02/16, 06/21 |
| Find and repair permission problems | 02/7, 04/7, 05/21, 06/13, 06/17 |

## Deploy, configure and maintain

| Objective, in short | Practised in |
| --- | --- |
| at | 02/11, 04/13 |
| cron | 01/12, 03/12, 05/12, 06/11 |
| systemd timer units | 01/11, 02/12, 03/11, 04/12, 05/11, 06/10 |
| Start and stop services, start them at boot | 02/13, 04/7, 04/12, 06/12, 06/13, and every web server task |
| Default boot target | 02/13, 03/19 |
| Time service clients | 01/13, 02/14, 03/14, 04/11, 06/12 |
| Install and update packages from a repository or from a file | 01/2, 02/2, 04/2, 05/2 |
| Boot loader | 02/20, 04/20, 06/20 |

## Networking

| Objective, in short | Practised in |
| --- | --- |
| IPv4 and IPv6 addresses | 01/18, 03/18, 04/19, 06/18 |
| Host name resolution | 01/18, 03/18, 04/19, 06/18 |
| Network services and connections that start at boot | 05/20, and every web server and SSH server task |
| Restrict access with firewalld | 02/19, 03/20, 05/18, and 01/17, 03/17, 04/18, 06/17 |

## Users and groups

| Objective, in short | Practised in |
| --- | --- |
| Create, delete and change user accounts | 01/4, 02/4, 03/4, 03/5, 04/4, 05/4, 06/4 |
| Passwords and password ageing | 01/5, 02/5, 03/5, 04/5, 05/5 |
| Groups and memberships | task 4 of every exam |
| Privileged access (sudo) | task 6 of every exam |

## Security

| Objective, in short | Practised in |
| --- | --- |
| Firewall settings | 02/19, 03/20, 05/18, and 01/17, 03/17, 04/18, 06/17 |
| Default file permissions (umask) | 03/7, 06/5 |
| SSH key authentication | 01/20, 03/16, 04/22, 05/21 |
| SELinux enforcing and permissive modes | 02/18, 05/19, 06/20 |
| See SELinux contexts of files and processes | 05/17, and the diagnosis in 01/17, 04/7, 06/17 |
| Restore default file contexts | 02/18, 04/7, 05/17, 05/21, 06/17 |
| SELinux port labels | 01/17, 03/17, 06/17 |
| SELinux booleans | 02/18, 03/16, 04/18 |

---

Red Hat, Red Hat Enterprise Linux, and RHCSA are trademarks of Red Hat, LLC, registered in the United States and other countries.

TwoNode Labs has no affiliation with Red Hat, LLC. The Red Hat, Red Hat Enterprise Linux, and RHCSA trademarks are used for identification purposes only and are not intended to indicate affiliation with or approval by Red Hat.

This page is not Red Hat's list and not a copy of it; it is this product's
own index.
