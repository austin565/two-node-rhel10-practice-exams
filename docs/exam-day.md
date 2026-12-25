# From this lab to the exam room

## What Red Hat says about the exam

These points are taken from Red Hat's public page for the RHCSA exam on
RHEL 10. Read
that page and the Red Hat Certification Program Guide yourself before you
book: they are the authority, and they change.

- The exam is hands-on. You carry out real tasks on real systems.
- There is no internet access during the exam.
- You may not bring notes, books or any other material. The documentation
  that ships with the product (manual pages, `/usr/share/doc`) is normally
  available.
- "Configurations must persist after reboot without intervention." Work that
  is gone after a restart earns nothing.

The current price, length and passing score are on Red Hat's page. This
product does not repeat them, because it cannot keep them current for you.

## What this lab holds you to

- Hands-on work on real systems, against a clock.
- Work that must survive a restart: the grade that counts is the one after
  `lab reboot`.
- Only the system's own documentation. Get used to it: `man -k keyword`
  finds the page, and the EXAMPLES section at the end of a manual page is
  often all you need (`man nmcli-examples`, `man semanage-fcontext`,
  `man systemd.timer`, `man 5 autofs`, `man lvextend`).

## What is this lab's own

- Two machines, three hours, 300 points, a pass mark of 70% and tasks that
  earn all of their points or none: these are the rules of this lab, chosen
  to be strict. How the real exam is laid out and scored is for Red Hat to
  tell you.
- The names, addresses, package names and the number of tasks in the real
  exam are Red Hat's own and are not known to this product. Nothing here is
  a copy of exam content. What carries over is the skill, not the answer.
- Here node2 is also the server for node1. If you break node2 badly, node1
  loses its packages. In return you learn early to be careful with the
  machine everything else depends on.
- Here you can look at the grader's reasons after every attempt. Use them:
  a failed check tells you what a careful administrator would have tested.

## How to use three hours

1. **Read every task first** (five minutes). Mark what you can do at once.
2. **Do the tasks that other tasks need before anything else**: package
   repositories on both machines, and access to the second machine. In
   this lab those are task 1 and the task about node2's root password.
3. **Test each task the way a user would**, not the way you configured it.
   Log in as the user. Fetch the page from the other machine. Read the file
   through the mount point.
4. **Never leave `/etc/fstab` untested.** After every change: `mount -a`,
   then `findmnt --verify`. A machine that stops in emergency mode at the
   final restart can cost every point on it.
5. **Restart both machines with 30 minutes left**, not at the end. Fix what
   did not come back.
6. **A task you cannot solve in ten minutes is postponed**, not fought.
   In this lab 70% is a pass, and every task you skip leaves time for two
   that you can do.

## A study plan with these six exams

- Exam 01: take it cold, with the timer. The score tells you where you are.
- Read the worked solutions for every task, including the ones you passed.
- Repeat the failed tasks on fresh snapshots until you can do them without
  the solutions.
- Exams 02 to 05: one every few days. Each mixes the same objectives with
  different faults to find.
- Exam 06 is the hardest. Keep it for the week before your date.
- A good sign that you are ready: two different exams in a row above 85%,
  each finished with half an hour to spare.
