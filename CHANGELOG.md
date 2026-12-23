# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning is MAJOR.MINOR.PATCH. The history before 7.308.0 is condensed, so
not every release before it has an entry. A release that was not published by
itself has the date and the link of the next one.

## Unreleased

### Added

- Link the [installation and recovery guide](README.pdf) from the README.
- Diagram the checks and rebuild paths for single boot-file updates.
- Add a recovery table for failed or skipped upgrades, including the case
  where no pre-upgrade snapshot exists.

### Changed

- Clarify when sudo can prompt, how package conflicts are resolved and how
  the installer and verifier handle session variables.
- Place boot-entry backup and stale-lock checks before recovery commands.
  Explain how to protect the loader configuration and fstab during rollback.

## [7.312.0] - 2026-12-22

### Added

- logging: new BACKUP_ORIG_LAPSE, BACKUP_ORIG_UNPROBED, DISK_CHECK_PACKAGES,
  INSTALL_FILE_PACMAN_LOCKED, MKINITCPIO_SNAPSHOT_GONE, NET_CHECK_LAPSE,
  NFT_PRE_ENABLE_NOT_ENABLED, PKG_ERROR, PKG_INTERRUPTED, PKG_REINSTALL_FAIL,
  PKG_REINSTALL_LAPSE, PKG_REINSTALL_OK, PKG_REINSTALL_SKIP, PKG_REMOVE_ERROR,
  PKG_UNWRITTEN, and POST_BOOT_REBUILD_LOCKED keys, _NORUN keys of steps that
  never ran, such as NET_CHECK_NORUN, and _TIMEOUT keys of systemctl calls cut
  off, such as NM_RESTART_TIMEOUT
- readme: Requirements lists sh and has a Disk space row, which says that
  btrfs skips the check of the room for the packages

### Changed

- readme: Usage says to start no package manager while ry-install runs
- readme: Exit Codes names under 2 the --install-file argument that only leads
  to a file several managed paths link to
- readme: Install Flow and Packages follow the changes to the network gate,
  the conflict swap, the reinstall of a package left incomplete, the explicit
  re-mark, the ufw mask, the boot sanity check, and pending-apply
- readme: Session Environment says an ENV_VARS value must be UTF-8 without
  noncharacters, and names the private-use characters refused, U+F600 to
  U+F6FF, and from U+F500 under fish 4; it named none of them
- readme: the cpu_temp note says that MangoHud up to 0.8.4 shows 0 on this
  APU, whatever cpu_custom_temp_sensor names, and that 0.8.5 is the first to
  fall back to that sensor or k10temp; it told how to turn cpu_temp on and not
  what it shows
- readme: Kernel Parameter Notes says that ry-verify faults a token that is
  missing or that another value of its key follows; it said that ry-verify
  checks only presence
- changelog: follows Keep a Changelog 1.1.0: each release has a dated section
  of its own, with its changes grouped by type and a link to its diff; the
  releases before 7.308.0 shared undated blocks

### Fixed

- configuration: under BLACKLIST_AMDXDNA=true, the 60-ry-modules.conf comment
  says the XDNA NPU needs the IOMMU, which amd_iommu=off turns off, so an
  installed copy reads MISMATCH in ry-verify until it is re-deployed; it and
  the IOMMU gate's comment named -ENODEV (ret -19), which the driver's probe
  no longer returns there from kernel 6.16 on
- configuration: a failed mktemp keeps its reason, such as Read-only file
  system or No space left on device, in the FAIL, ERR, or log line of the
  write, restore, fstab rewrite, mkinitcpio.conf snapshot or revert, or
  command it stops; it was dropped, though DO NOT REBOOT says the JSONL log
  captures the exact failure
- configuration: under a HOME below /boot on a file system that records modes,
  a user file whose mode drifted is put back to 0600; the exemption for the
  vfat ESP took in every path below /boot
- packages: a -Syu pass that stops on a signing key pacman cannot fetch, a
  missing package signature, a repository with no server, or a download
  directory it cannot set up, or that a signal or the RY_RUN_TIMEOUT cap ends
  during a download, reads as nothing committed; it read as failed
  mid-transaction, so a -Syyu retry that passed left the -Syu row WARN and DO
  NOT REBOOT owed on a signal until Boot's sanity check
- packages: a -Syu, conflict swap, or PKGS_DEL removal that a signal to pacman
  alone cut short, which pacman ends with exit 0, runs again, and its row
  reads WARN, with DO NOT REBOOT owed on a signal until Boot's sanity check;
  it read PASS, with packages left out and every post-transaction hook skipped
- packages: a package whose files pacman could not all write, as on a full
  disk, is installed again in the version it has, from the repository or
  pacman's cache, also when an earlier run left it so; when that fails, the
  -Syu row reads FAIL, incomplete: and its name, and a by-hand command prints.
  pacman records such a package as installed, so the -Syyu retry and every
  re-run skipped it, and the run read All packages verified installed
- packages: pacman queries run through sudo when only root can read
  pacman.conf or a file it includes, and a failed pacman -Qq prints pacman's
  reason; every member read as missing there, so -Syu upgraded one that
  IgnorePkg holds, no conflict was swapped, and every run ended
  FAIL-BOOT-CRITICAL
- packages: a dependency conflict that an installed package with an upgrade
  pending declares holds the member that pulls the other package for the swap;
  pacman names the declaring package first there, and only the first name was
  read, so -Syu and its -Syyu retry both failed
- packages: a conflict swap that pacman refuses because other packages need
  what the replaced one provides, such as mesa from mesa-git, runs again with
  the repository packages of those names, and the by-hand hints name them too;
  it failed, so a host with mesa-git ended every run FAIL-BOOT-CRITICAL
- packages: a conflict swap that fails once pacman has recorded its package
  turns the Packages: pacman -Syu row FAIL, as one that leaves the member
  missing does; the row read PASS, so a run ended FAIL-BOOT-CRITICAL with 0
  FAIL rows and pointed to one
- packages: a conflict swap that fails past its removal names what it removed,
  in a Packages: conflict swap row that reads FAIL and in its log line; the
  package was gone, and neither the summary nor that log line named it
- packages: the PKGS_ADD explicit re-mark takes installed members by name; it
  also marked an installed package that only provides a missing member, such
  as lib32-mesa-git for lib32-mesa
- packages: an rc-0 pacman run whose error lines come from no hook or
  scriptlet, such as a file it cannot remove, reads pacman error in its row
  and logs PKG_ERROR or PKG_REMOVE_ERROR; it read pacman hook error
- packages: the pacman lock messages say to remove the lock file if no package
  manager is running, as Shelly and others on libalpm take that lock too; they
  said if no pacman process is active
- guard: under fish 3.0 to 3.5 a run prints one line that names the fish
  version and exits 3, as the version check comes before the first builtin
  option older fish lacks; under 3.0 to 3.3 it printed 17 or more lines of
  fish errors first, and 3.0 blamed a missing id(1)
- guard: a function or alias of the user's that is named like a builtin, from
  config.fish or ~/.config/fish/functions, no longer runs in place of it; an
  exit function that detaches tmux let a refused run (wrong hardware, btrfs
  root, held lock) deploy and exit 0, and --help start the install, and a path
  function that prints PATH failed the boot sanity check of a healthy machine
- signals: a Ctrl-C typed while a sudo probe runs ends the run, and what is
  typed during a run stays for the shell, as sudo no longer gets the terminal
  as its stdin; there its use_pty default handed each key to the command it
  ran, so the Ctrl-C was lost, or only killed the probe
- signals: a run started with SIGHUP ignored, as under nohup, goes on after
  its terminal closes, and so does the pacman pass or query in progress; the
  run's handler undid nohup, so pacman stopped before its mkinitcpio hook and
  /boot was left with a kernel and no initramfs
- signals: DO NOT REBOOT also prints when a signal ends the run after a pacman
  pass, conflict swap, or PKGS_DEL removal whose hook or scriptlet failed and
  before the boot rebuild; the run ended with Caught SIGINT alone, though the
  failed mkinitcpio hook had left no initramfs
- signals: DO NOT REBOOT names the removal of pacman's lock only when no
  process holds that lock open, and otherwise says to wait for it; it took the
  lock for a dead pacman's when no process was named pacman, as while Shelly
  or another program on libalpm is at work
- signals: when the /run snapshot of mkinitcpio.conf is gone at a signal or
  after a failed -Syu, the hint says so and names this run's .ry.bak to
  restore from; it called the missing snapshot preserved, and the sudo cp it
  printed could only fail
- signals: a signal that lands as the JSONL footer is written waits for it, so
  the log ends in its footer; the log ended in the record before it, as after
  a SIGKILL
- preflight: the run moves from the directory it was started in to /; from one
  its user cannot return to, such as root's /root through sudo -u, it exited 3
  with find(1) lacks -maxdepth/-printf, though GNU find has both, and from one
  root may not enter, such as the user's own sshfs or gocryptfs mount, it
  ended in DO NOT REBOOT, as root's find and mkinitcpio fail when they cannot
  return there
- preflight: a missing sh(1), or a missing coreutils program that a run uses
  before or without its dependency check, such as mv or seq, exits 3 with one
  line that names it, and pacman-conf(8), sort(1), and truncate(1) join that
  check; fish printed its own unknown-command errors, and without seq, for
  example, an install skipped pacman -Syu and ended in DO NOT REBOOT
- preflight: a run whose new log directories another run's early exit removes
  makes them again, up to 5 times; it exited 3 with State tree directory mode
  is (expected 700), Cannot create log directory, or State tree is not yours
- preflight: under fish 3 a HOME that holds a UTF-8-shaped byte sequence past
  U+10FFFF gives way to the passwd home, and a passwd home that holds one
  exits 3, as under fish 4; the run used it and printed its raw bytes
- preflight: an ENV_VARS value with a byte that is not UTF-8, such as an
  accented letter saved as ISO-8859-1, or with a Unicode noncharacter, such as
  U+FFFE, exits 3, as does a private-use character fish cannot tell from such
  a byte; it deployed with [OK], and systemd 262's environment.d generator
  aborted on the file, so none of its variables was set
- preflight: the sudo gate passes once sudo -n runs a command, so a user with
  a NOPASSWD rule beside the installer's %wheel password rule gets no prompt
  and may run without a TTY; it asked sudo -v first, which wants a password
  unless every sudoers entry of the user is NOPASSWD, so that user was
  prompted, or exited 3 without a TTY
- preflight: the disk gate exits 3 when the files of the missing PKGS_ADD and
  EXPECTED_VULKAN_PKGS members, with what they pull, cannot fit on the
  filesystem of /usr, or their downloads on the one of pacman's cache, by the
  sizes in pacman's databases; it passed a first run from 5 GiB up, which
  takes about 9.5, so -Syu could fill the disk mid-transaction
- preflight: the ESP that the findmnt fallback finds is named by its resolved
  path, as bootctl prints it, so a /boot symlink to it passes the ESP gate;
  the full install and an --install-file of a boot file exited 3 and said to
  link /boot to the ESP
- preflight: when a cut-short -Syu skipped a kernel's pacman hooks, the pacman
  lock refusal and the one for a missing amdgpu module name that kernel and
  the command that reinstalls it; the first said only to remove the lock, so
  the next boot would have failed, and the second named no way out, so every
  re-run ended there
- preflight: the network gate probes with curl under sudo, as pacman runs, and
  a probe that never ran reads not checked, with the reason; a proxy or CA
  variable exported in the caller's shell, which sudo drops, decided it, so a
  stale https_proxy exited 3 on a working network, and a proxy only the caller
  could use passed one that root had no way out of
- preflight: the network gate passes a host that answers with an HTTP error
  status over verified TLS, as DNS, routing, port 443, and the clock then work
  and pacman's mirrors are other hosts; with archlinux.org and cloudflare.com
  both answering 503 the run exited 3 with HTTPS or DNS unreachable
- backup: a probe of a boot file, the fstab, or a backup copy that a signal
  kills no longer reads as an absent file, so the original still gets its
  copies, and a .ry.orig, or a .ry.bak that may be the only original, is kept,
  the latter with a WARN; an existing boot file got a .ry.absent marker and
  was replaced with no copy of the original left, or a newer .ry.bak replaced
  the .ry.orig
- backup: a .ry.orig copy that sudo refused reads not run (sudo cache lapsed),
  as a refused .ry.bak copy does, and logs BACKUP_ORIG_LAPSE; it read failed
  and logged BACKUP_ORIG_FAIL
- backup: a first write of a boot file that fails, or that a signal cuts off,
  leaves no .ry.absent marker; with the marker left behind, a file the user
  then made there got no .ry.orig, and the second rewrite replaced its last
  copy
- backup: the .ry.absent marker is flushed to disk before the file it marks
  lands; with HOME on another filesystem than /etc a power cut could lose it,
  and the next rewrite kept ry-install's own file as the .ry.orig
- backup: the WARN that neither copy of a file could be written says no copy
  of the original remains once the rewrite lands, and the one for a failed
  .ry.absent marker says to treat the file as marked on uninstall; the first
  said none remains, also when the rewrite then failed, and the second said to
  remove the file, though Uninstall step 5 needs loader.conf and
  mkinitcpio.conf
- fstab: the rewrite changes column 4 alone in an ext4 row that holds a byte
  that is not UTF-8, such as an accented letter saved as ISO-8859-1; in a
  UTF-8 locale awk repeated one in column 4 after commit=10, so mount refused
  the row, or put U+FFFD for one in the label or mount point where the row
  also held UTF-8 text, and the fstab row read PASS
- fstab: when the findmnt --verify of the original /etc/fstab times out, is
  killed, or is refused by sudo, the run says so and refuses the rewrite, as
  it does for the new file's; its status went unread, so the original's own
  errors were reported as the rewrite's
- services: when pacman dies holding its lock during the PKGS_DEL removal, a
  per-package retry included, the removal ends there, and its FAIL row and
  PKG_REMOVE_BATCH_GONE lines state what is gone, so Finalize trims the
  package cache; after the batch the row read 0 of N removed whatever was
  gone, and a retry went on against the held lock and read as failed
- services: a PKGS_ADD explicit re-mark that is still not confirmed when no
  PKGS_DEL member is left to remove is tried again there, and turns the
  PKGS_DEL removal row WARN with the reason when it fails; it reached no row,
  and the verdict read PASS
- services: with nftables down, or live but not enabled, a host whose ufw is
  inactive, masked, or not installed gets the SECURITY WARN, and its mask row
  says no firewall or nftables not enabled; with ufw inactive the run said
  masking it would leave the host unfirewalled, though nothing filtered, and
  without ufw the row read PASS and nothing on screen said that no firewall
  was live
- services: the enable row and ENABLE_PRE_ENABLED count the already-enabled
  NetworkManager.service that is left as is; a complete re-run read all 4
  already enabled for 5 units, and a host without cpupower 3 enabled for 4
- services: a mask, enable, restart, removal, or iw reg set that never ran
  because /tmp had no room for its capture directory or files reads not run
  (no capture directory), as do the Packages and Finalize steps and the
  post-hooks of --install-file, and a batch that never ran gets no per-unit
  retry; each read failed, such as Enabled but failed to start for a unit that
  was running
- services: a systemctl restart, start, stop, or reload cut off at the
  RY_RUN_TIMEOUT cap reads did not finish within N s, with systemd going on
  with it, in Services, Finalize, and the post-hooks; it read failed and left
  to the next boot or login, though only the systemctl client ends at the cap
- services: the mask row reads not stopped: and the name for a masked unit
  that did not stop, whether its stop failed or was cut off at the
  RY_RUN_TIMEOUT cap; it read stop failed:
- boot: sdboot-manage gen runs with LC_ALL=C.UTF-8; in a multibyte locale that
  is not UTF-8, such as ja_JP.EUC-JP, it deleted the boot entries and wrote
  none, so a run, or an --install-file of a boot file, ended in DO NOT REBOOT
  with no entry left, as did every re-run
- boot: in a multibyte locale that is not UTF-8, such as ja_JP.EUC-JP, the
  pacman and sdboot-manage gen commands printed to be typed carry
  LC_ALL=C.UTF-8; typed there without it, they deleted the boot entries and
  wrote none, as the grep -P in sdboot-manage, which pacman's kernel hooks
  run, refuses such a locale
- boot: when a cut-short -Syu, or a full or read-only ESP, has left an
  installed kernel without its modules.dep, mkinitcpio preset, or current
  image in $BOOT, the DO NOT REBOOT steps name the command that reinstalls it,
  as only its pacman hooks make the three, with a dead pacman's lock and
  half-written database entry removed first; they named sudo pacman -Syu or
  mkinitcpio -P, which left the machine without a bootable kernel
- boot: the DO NOT REBOOT steps make a lost /boot/loader/entries again with
  sudo mkdir -p, and a lost loader.conf with --install-file
  /boot/loader/loader.conf, as sdboot-manage gen and pacman's kernel hooks
  stop without either; they named sdboot-manage gen alone, so every re-run
  ended in the same banner
- boot: step 2 of DO NOT REBOOT runs mkinitcpio -P through env -C /; typed in
  a directory root may not enter, such as the user's own sshfs or gocryptfs
  mount, mkinitcpio built no image and exited 1, so the && after it skipped
  sdboot-manage gen
- boot: the post-rebuild sanity check fails, with exit 4, and names an
  installed kernel that lacks its modules.dep, mkinitcpio preset, current
  image in $BOOT, or boot entry, unless its preset builds a UKI; a -Syu that
  upgraded one of two kernels, then failed on a later package, left it with
  none of them, and when the -Syyu retry passed, the check read PASS and the
  run said reboot
- boot: the sanity check reads a boot entry as systemd-boot does, up to its
  first NUL and without the quotes around a value, and fails one that
  systemd-boot drops, for no linux, uki, uki-url, or efi line or for more than
  one of them; an empty entry and one whose initrd line was lost to NUL bytes
  passed, and a quoted one ended in DO NOT REBOOT
- boot: mkinitcpio -P does not start while another package manager holds
  pacman's lock, and the sanity check fails when one made a transaction beside
  it, both with exit 4; two image builds at once can leave a corrupt image,
  and passed that check whatever they left
- finalize: a multipath default route with a Wi-Fi path defers the
  NetworkManager restart, as every device of the route is read, and an
  --install-file of the drop-in defers it too; the probe read only the route's
  first line, which names no device, so NetworkManager restarted over Wi-Fi
- finalize: with XDG_RUNTIME_DIR unset or another user's, as after su - user,
  the user daemon-reload, PowerDevil re-apply, and WirePlumber restart, and
  those of --install-file, find the user's bus in /run/user/UID; each was
  skipped as no active user bus, and its change waited for the next login
- finalize: when the user's systemd manager gives no answer within 5 s, the
  WirePlumber row reads WARN with user manager query failed, as does the
  PowerDevil row when the user daemon-reload before it passed, and an
  --install-file says so and keeps the restart owed; the unit read not
  installed, after up to 90 s, and the --install-file dropped the owed restart
- finalize: a masked wireplumber.service or plasma-powerdevil.service, and
  after an --install-file a masked bluetooth.service, reads not restarted, and
  the --install-file keeps the restart owed; try-restart leaves a masked unit
  as it is and exits 0, so each read as restarted
- finalize: when the user daemon-reload does not finish, or never ran, the
  PowerDevil row of a changed or owed environment.d reads WARN, applies next
  boot, as no re-run makes that restart; it read SKIP
- install-file: pending-apply also records an nftables.conf, sysctl, udev,
  cpupower, Bluetooth, NetworkManager-dispatcher, or iw-regdomain file from
  the moment it lands until its live-apply, so the same command makes an apply
  that failed, was cut short, or was never reached; it printed [OK]
  (unchanged) and exited 0, with the old firewall, for example, still live
- install-file: with several managed paths symlinked to one target, such as
  /dev/null, the run deploys the one named, and the startup gates judge that
  one; it rewrote the first of them and exited 0. An argument that only leads
  to a file several of them link to exits 2 and lists them
- install-file: a boot file exits 3 before the write while pacman's lock is
  there, as a full run does; its mkinitcpio -P ran beside the one of pacman's
  hooks, which could leave a corrupt image with Boot sanity OK and exit 0
- install-file: an unchanged system file whose sudo ticket lapses between the
  size probe and the mode or owner probe prints a WARN that its mode or owner
  was not checked; only a MODE_DRIFT_UNPROBED log line said so beside the [OK]
- install-file: the warnings for a cpupower, bluez, or NetworkManager that is
  not installed, Finalize's included, say to install the package and that the
  full install then enables its unit; they said the config applies once the
  package is installed, or at next boot, though none of the three packages
  enables its unit
- install-file: the warnings after a NetworkManager, systemd-resolved, or
  Bluetooth restart, or an nft -c, that failed, that sudo refused, or that
  Wi-Fi deferred say not applied, or not loaded, at boot for a unit that is
  not enabled, and a full run's restart rows then read unit not enabled; they
  promised the next boot, or offered a reboot, in every state
- install-file: for a unit masked with --runtime, or one whose enable state
  systemctl does not give, the warnings say the config applies at next boot if
  the unit is enabled, and name sudo systemctl unmask --runtime for that mask;
  the cpupower and nftables ones read as for a disabled unit, and the nftables
  retry was one systemd refuses
- install-file: the nftables retry for a masked nftables.service enables and
  restarts the unit once it is unmasked; it ended in enable --now, which
  starts nothing for a unit that is still active, as one with a drop-in that
  sets RemainAfterExit=yes can be, so it exited 0 with the old firewall still
  live
- install-file: the MangoHud hook says that running games and Vulkan apps that
  use the file read it now; it said the next launch reads it, but MangoHud
  re-reads the file it was started with as soon as it is replaced
- install-file: a C1 control character in the target of a symlink prints as ?
  in the Not a managed file error, as in the other argument errors; it reached
  the terminal raw
- install-file: without systemctl(1) the udev, nftables, cpupower, and
  WirePlumber hooks print their own words alone; fish printed an
  unknown-command trace beside them
- cleanup: a .ry-install.* temp file carries the run's PID, and the exit sweep
  deletes this run's own at any age; since 7.311.0 a signal during its mktemp
  left an empty one in the system directory for a later run to sweep
- cleanup: under a HOME with a colon the exit sweep covers the three user
  directories on fish 4.10 and later too, which split any variable named
  `*_DIRS` at colons; it deleted .ry-install.* files in the directory named
  before the colon and left this HOME's own
- logging: the log directory, the log name, and every JSONL ts keep Gregorian
  dates in every locale; under th_TH, fa_IR, or am_ET, date(1) from coreutils
  9.8 and later printed that country's calendar, such as logs/2569-12-22 or a
  ts of 1405-10-01
- logging: a JSONL record a full disk cuts short is dropped, so every line is
  one JSON object; the cut line stayed, and the footer landed on it once there
  was room again, so no reader saw the exit code
- logging: under fish 3.6 to 4.1 in a multibyte locale that is not UTF-8, such
  as ja_JP.EUC-JP or zh_CN.GB18030, every JSONL line is UTF-8, as under fish
  4.2 and later; a line with a dash or an arrow, for example, was not, so no
  JSON parser read it
- progress: a terminal window made taller takes the old bar with it; in
  Konsole and xterm, among others, the bar drawn before the resize stayed
  above every later message as a stale line
- summary: a run that cannot repair a managed file's mode or owner, or cannot
  write a .ry.bak or .ry.absent, or a .ry.orig from an older .ry.bak, reads
  WARN with see [WARN] above in the row of the step that wrote the file,
  Configuration or fstab, and ends PASS-WITH-WARNINGS; both rows and the
  verdict read PASS beside the printed [WARN]
- summary: a list of swapped-out packages longer than its 50-column cell
  prints in full on a Swap line under the matrix; the cell cut it, and only
  the JSONL log named the rest
- summary: a FAIL run that left nftables.conf undeployed because the running
  kernel's modules are gone says reboot before re-run install on its Next
  line, as its own manual step and the README do; it said re-run install
  alone, and a re-run before the reboot fails the same row
- summary: under fish 3.6 to 4.1 in a GB18030 or GBK locale the run summary
  shows and counts every row; it printed regular expression errors and no row,
  and Totals read 0 PASS beside Verdict: PASS
- consistency: the CPUPOWER_GOVERNOR comment puts the CPPC floor under
  powersave at the lowest nonlinear level, where amd-pstate sets it from
  kernel 6.13 on, and the control-character check's comment says a ry-verify
  row label would show one as ?; they put the floor at the minimum and said a
  label prints it raw
- readme: Requirements says the run prompts when sudo needs a password and
  none is cached; it said whenever no credential is cached
- readme: Usage and Exit Codes say that an --install-file whose file, a boot
  file included, cannot be written or read back exits 1 with nothing rebuilt
  and wants putting right before a reboot; they gave 4 to any boot-file
  failure
- readme: Exit Codes names under 128+N the run's .ry.bak as the copy to
  restore by hand once the /run/ry-install snapshot is gone, and a failed
  pacman hook among the causes of DO NOT REBOOT; it named only the snapshot,
  and said the boot rebuild redid pacman's hooks
- readme: Exit Codes says that a run under nohup outlives its terminal while
  sudo's cached credential does not, and that without a terminal a signal to
  the run's whole process group ends it while a mkinitcpio or sdboot-manage it
  started as root goes on, and how to wait for that one; it said a run ends
  once the running command does
- readme: the RY_RUN_TIMEOUT note, like the code comment beside the signal,
  says that in a terminal session the SIGINT at pacman's cap also kills the
  hook or install scriptlet pacman is running, which no retry repeats, and
  that a systemctl job cut off at the cap goes on in systemd; both said pacman
  finishes the hook in progress, which holds only without a terminal
- readme: Embedded Values lists what adding or dropping a managed file takes
  besides its array's pin, such as _RY_MANAGED_FILE_COUNT in both scripts and
  _RY_POST_HOOKS in ry-install.fish, and names the files that cannot be
  dropped; it named only that pin, with which the run still exited 3
- readme: the SDBOOT_DEFAULT_ENTRY entry says sdboot-manage ignores that key
  in systemd-boot-manager 21 to 25 and that LOADER_DEFAULT chooses the default
  entry; it said neither, so a changed value looked effective
- readme: Service Keys puts the CPPC floor under powersave at the lowest
  nonlinear performance level, unless the BIOS programs a CPPC minimum; it
  said the floor drops to minimum at idle
- readme: the LINUX_FALLBACK_OPTIONS note says no systemd-boot-manager from 17
  on writes a fallback entry here: 17 to 21 look for the fallback initramfs
  image in / instead of in the ESP, and 22 and later write none; it said that
  21 and earlier write one when that image exists. The timeout 0 note no
  longer says that 21 can boot the fallback unseen
- readme: the BIOS section calls the 85 W limits the profile's own choice and
  says gtr9pro-bios-reference, which lists each setting's options and codes,
  advises Auto for all of them but TjMax; it called that reference the
  per-setting walkthrough
- readme: Boot failure makes a lost /boot/loader/entries and loader.conf again
  and reinstalls the installed kernels before mkinitcpio -P, and names the two
  commands that do it when pacman was killed while it unpacked the kernel
  package; the steps began at mkinitcpio -P, which finds no preset after an
  upgrade cut short at or past the kernel package
- readme: Backups and Uninstall step 3 say that on a host first deployed
  before 7.309.0 any .ry.orig or .ry.bak can hold ry-install's own content,
  wherever ry-install had already written the file when the copy was taken;
  they named only releases 7.176.0 to 7.308.x, and only where no older copy
  lies beside the file
- readme: Uninstall step 3 removes a file with a .ry.absent marker even when a
  .ry.bak, ry-install's own file, lies beside it, but keeps a marked
  loader.conf, to be edited by hand, and reinstalls mkinitcpio after removing
  a marked mkinitcpio.conf, as step 5 needs both; it removed the two, so step
  5 stopped, and it read as if that .ry.bak were to be restored
- readme: Uninstall step 4 says step 5's mkinitcpio -P fails when HOOKS lists
  plymouth without its package, and names the PKG_CONFLICT_SWAP_FAIL, _LAPSE,
  and _NORUN log lines too, which can hold a package the swap removed; it said
  exits 1, but mkinitcpio -P exits with the number of presets that failed
- readme: Uninstall step 5's rebuild command stands in a fenced block after
  the list, so README.pdf keeps it whole on one line; it broke after the
  second &&
- readme: Uninstall step 5's command runs mkinitcpio -P through env -C / and
  sdboot-manage gen with LC_ALL=C.UTF-8, and SDBOOT_REMOVE_EXISTING says that
  a kernel upgrade in a multibyte locale that is not UTF-8 needs that setting
  too; in a directory root may not enter the command stopped at mkinitcpio,
  and in such a locale it left no boot entry
- changelog: the 7.311.0 fish_read_limit bullet says the guard prints no fish
  error on a file run; it said a file run prints none, though fish's own
  startup files can print one under such a limit
- changelog: GitHub shows the 7.311.0 bullets on `/dev/mapper/<name>` and on
  _RY_DPM_LEVELS as written; it dropped `<name>`, and took `*` and `_` for
  italics
- changelog: the 7.310.0 backup bullet says that the first of its two cases
  printed the WARN of the failed .ry.bak; it said that both were logged only
- changelog: the history dates the governor's return to performance to
  7.209.0, the refusal of -hV to 7.210.0, the nftables.service condition of
  the ufw mask to 7.196.0, and the dead-PID-only lock reclaim to 7.107.0; it
  dated the first two to 7.211.0, the third to 7.197.0, and the last to
  7.108.0 - 7.117.0
- changelog: the history files the mkinitcpio.conf snapshot, the fstab gates,
  the post-hook table, the atomic deploy of 17 configs, and exit 4 for a boot
  failure under 7.99.1; it dated the first three to 7.108.0 - 7.117.0 and the
  other two to 7.100.0 - 7.107.3
- changelog: the history drops a 7.177.3 fix of --install-file that was made
  in ry-verify.fish, and names only what 7.195.0, 7.257.0, and 7.265.0
  changed; it also gave them MangoHud's cpu_temp off, the FAIL on a sudo
  lapse, and the 7200 s floor in --help, all three older
- changelog: the history dates governor and EPP performance and GPU DPM level
  high to 7.128.0; it dated them to 7.130.0 - 7.131.1

### Security

- preflight: a logs, dated log, or backups directory in ~/ry-install that
  another user owns, or another user's link there, exits 3 with State tree is
  not yours, as ~/ry-install itself does; chmod 700 and the log followed such
  a link, root wrote the backup copies there, and a .ry.bak that lay there
  became the .ry.orig
- services: ufw is disabled and masked only once nftables.service is enabled,
  not just its ruleset live, and the WARN names the unit when enabling it
  fails; on a host with ufw where --install-file had loaded nftables.conf, a
  full run masked ufw first, so when the enable step then failed, or a signal
  ended the run there, the next boot had no firewall
- services: an inet filter table made dormant, which filters nothing, no
  longer reads as a live default-deny ruleset, so nftables.service loads it
  again before ufw is flushed and masked; the probe listed only the input
  chain, which does not show the flag

## [7.311.0] - 2026-12-16

### Added

- logging: new BACKUP_KEPT, INSTALL_FILE_ESP_LAYOUT_LAPSE,
  LOCK_CLAIM_SUPERSEDE, PKG_REMOVE_HELD_EXPLICIT, POST_HOOK_OWED_RERUN, and
  POST_SYSCTL_APPLY_NORUN keys

### Changed

- cli: --help and the README say NO_COLOR also turns off the pinned progress
  bar, and the README says TERM=dumb does too; they named only color
- backup: _awf_make_backup sets no sudo prefix of its own; it set _sp and
  never read it, as every escalated call there goes through _as or
  _awf_copy_whole
- logging: a ROOT_LAYOUT_REFUSED line gives dev= as the source findmnt names
  when realpath is absent or cannot resolve it
- readme: Exit Codes names the embedded-values gate under exit 3, and exit 5
  says the lock lives in ~/ry-install, so a run under another HOME or user is
  not excluded; neither row said so
- readme: Install Flow says the package removal is also held when the PKGS_ADD
  re-mark fails; it named only an earlier package or boot-file failure
- readme: Install Flow's Finalize step says an --install-file of an owed file
  applies it even when unchanged, and that a default route on a device whose
  name starts with one of the 16 prefixes it lists, such as tun, wg, or br,
  defers the NetworkManager restart while any Wi-Fi interface is up; it named
  only the next full run, and only Wi-Fi carrying the route
- readme: Backups says a failed .ry.orig copy from an earlier .ry.bak keeps
  that .ry.bak, with a WARN, for the next rewrite to retry; it said each
  rewrite replaced the previous .ry.bak
- readme: the SDBOOT_REMOVE_EXISTING note says PRESERVE_FOREIGN keeps no entry
  in systemd-boot-manager 25 either; it named 24 alone
- readme: the amd_pstate=active entry says passive and guided load amd-pstate,
  so ry-verify's EXPECTED_SCALING_DRIVER must then match; it named neither
- readme: the Initramfs note says an --install-file of /etc/kernel/cmdline,
  like one of sdboot-manage.conf or loader.conf, runs sdboot-manage gen and
  bootctl update without mkinitcpio -P or the HOOKS and MODULES checks; it
  named only the other two
- readme: Session Environment says an ENV_VARS value must be non-empty, with
  no quote, backslash, $, or leading or trailing blank, which environment.d
  can drop or rewrite, and no entry may hold an ASCII control character, or
  both scripts exit 3; it named no such rule
- readme: the ipv6.disable=1 note says that while the token is absent both
  scripts print a Dual-stack reminder WARN on every run but ry-verify --check,
  and that ry-verify counts it in its Combined line; it named no such WARN

### Removed

- logging: the PKG_REMOVE_NO_CASCADE key is gone; PKG_REMOVE_HELD_EXPLICIT
  replaces it

### Fixed

- configuration: the nftables.conf ICMPv6 comment names inbound ping and calls
  the accepted types a desktop host's subset of RFC 4890 4.4.1, so an
  installed copy reads MISMATCH in ry-verify until it is re-deployed; it named
  no ping and called them the RFC 4890 host minimum
- packages: a -Syu pass whose package download failed (download library error,
  invalid url for server, error invoking external downloader) reads as nothing
  committed; it read as failed mid-transaction, so a -Syyu retry that passed
  left the -Syu row WARN and DO NOT REBOOT owed on a signal until Boot's
  sanity check
- packages: a failed mkinitcpio.conf seed with no pre-seed snapshot (the file
  absent, or its copy refused or failed) holds the file in Configuration, as a
  failed seed with a snapshot does, and DEPLOY_HELD names that case;
  Configuration deployed the seed with -Syu never run
- packages: a PKGS_ADD explicit re-mark that sudo refused reads not run (sudo
  cache lapsed), as a refused -Syu, swap, or PKGS_DEL removal does; it read
  Could not mark PKGS_ADD packages explicit
- guard: a top-level eval of the script from another fish file exits 1 at the
  guard, as a sourced run does; status filename named the caller's file, with
  an empty stack trace, so the run went on with the caller's argv, and its
  exit ended the caller
- guard: under an inherited or universal fish_read_limit shorter than the
  script's path, a script read from a FIFO exits 1 and the guard prints no
  fish error on a file run; the guard's command substitutions failed, so the
  FIFO run went on and the file run printed Too much data emitted by command
  substitution at line 5
- cli: the install and --install-file steps, and the exit-time mkinitcpio.conf
  revert and tmpfile sweep, run with stdout on /dev/null, so sudo's
  pam_systemd writes no OSC 3008 session markers to the terminal; it wrote a
  start and an end marker for each sudo call
- cli: RY_RUN_TIMEOUT clamps only values above 2147483647, and its WARN says
  exceeds 2147483647; a value past 9 significant digits warned exceeds 9
  digits, and 1000000000 to 2147483646 were raised to 2147483647
- preflight: the ESP gate finds the ESP and $BOOT with bootctl run without an
  exported SYSTEMD_ESP_PATH, SYSTEMD_XBOOTLDR_PATH, SYSTEMD_RELAX_ESP_CHECKS,
  or SYSTEMD_RELAX_XBOOTLDR_CHECKS, as sudo and sdboot-manage's pacman hooks
  run it; the caller's variables chose them, so a stale
  SYSTEMD_ESP_PATH=/boot, or a relaxed check on an ext4 /boot, passed the
  gate, and loader.conf deployed where systemd-boot never reads it
- preflight: a root on `/dev/mapper/<name>`, `/dev/dm-*`, or `/dev/md*` exits
  3 when realpath is absent or cannot resolve it, judged by the source findmnt
  names, as does one on a `/dev/mapper/<name>` node that is not a symlink; the
  device-mapper and md RAID gate passed them, and the run deployed HOOKS that
  could not assemble the root
- preflight: an ENV_VARS entry whose value is empty or holds a quote, a
  backslash, a $, or a leading or trailing blank exits 3; such an entry
  deployed as written, environment.d could drop or rewrite its value, and
  ry-verify, which compared the value as written, could FAIL or WARN a correct
  install
- preflight: an ASCII control character in a SYSCTL_VALUES or ENV_VARS entry
  exits 3 with a refusal that prints the entry through string escape, with ?
  for a control byte string escape leaves raw, as the ENV_VARS value refusal
  and the generator-failure message's list of malformed entries now do; config
  validation refused such an entry only as a failed content generator, naming
  no entry, and that list printed raw
- preflight: a HOME that ends in a space keeps it, as only trailing slashes
  are trimmed; the space was trimmed too, so the state tree and the user
  configs moved to a sibling directory, or the run exited 3
- preflight: SYSTEMD_COLORS is pinned to 0, so an inherited or universal
  SYSTEMD_COLORS=1 no longer colors systemctl --version in a pipe; its escape
  codes left the systemd version unparsed, and the run exited 3 refusing to
  install
- preflight: a low-disk, missing-expected-tool, or unknown-module warning
  turns its preflight row WARN (see [WARN] above), so the verdict reads
  PASS-WITH-WARNINGS; the row read PASS, and the verdict PASS beside the
  printed [WARN]
- preflight: uncached sudo with stdin or stderr not a TTY prints and logs
  sudo's own reason after the pre-cache hint, such as a user not in sudoers;
  only the hint showed, which pre-caching cannot fix for that user
- preflight: the device-mapper and md RAID refusal names the resolved node in
  parentheses only where it differs from the source; a root on /dev/md127 read
  Root is on /dev/md127 (/dev/md127)
- preflight: the btrfs-subvolume refusal says such a root mounts where
  sdboot-manage's own root probe adds rootflags=subvol= to the entries, as
  systemd-boot-manager 25 does, while a UKI built from /etc/kernel/cmdline
  mounts the default subvolume, the top level unless btrfs subvolume
  set-default changed it; it said the next boot would mount the default
  subvolume, untrue under systemd-boot-manager 25
- preflight: the ESP gate's refusal says the ESP must be mounted at /boot, or
  /boot link to it, as a /boot symlink to the ESP's mount point passes the
  gate; it named the mount alone
- preflight: the Dual-stack WARN says the shipped ruleset accepts only the
  ICMPv6 base set over IPv6 and that it repeats while KERNEL_PARAMS lacks
  ipv6.disable=1; it said the ruleset accepted only that set, so once a
  service rule was added as it advised, every run repeated a claim no longer
  true
- preflight: the _RY_DPM_LEVELS comment says amdgpu's write parser also takes
  profile_exit, which only leaves a `profile_*` level and is left out; it
  called the list the accepted set
- lock: a lock claim left by a dead or reused PID is superseded with a
  LOCK_CLAIM_SUPERSEDE line naming the claimant's record, and
  LOCK_RECLAIM_ABORT names the record of the claimant it met; the claim check
  logged pidfile lines, such as LOCK_HELD or a second LOCK_STALE_CLAIM, that
  named the claimant as the lock holder
- backup: a .ry.orig seed from the earlier .ry.bak that fails keeps that
  .ry.bak, with a WARN and a BACKUP_KEPT line, for the next rewrite to retry
  from; the rewrite replaced it with the current file unannounced, so the
  original was lost and the retry seeded .ry.orig with ry-install's own
  content
- backup: a post-write restore that fails, or that sudo refuses, prints its
  ERR without a second count, so the mismatch FAIL counts the file once in the
  footer, as a lapsed backup probe or a missing backup does; it counted the
  file twice
- services: a PKGS_DEL removal whose PKGS_ADD re-mark failed is held under a
  WARN row, and a re-run whose re-mark passes removes the members with -Rns;
  it ran -Rn under a PASS row, which left the dependencies -Rns takes, such as
  ModemManager, orphaned for good
- services: the enable row beside a unit not installed counts every enabled
  unit; it counted only those this run enabled, so each re-run on a host
  without bluez or cpupower read 0 enabled
- services: with ufw.service withheld and nothing else left to mask, the mask
  row reads rest masked/absent; it read rest already masked, though a unit not
  installed was skipped too
- services: with no /etc/systemd/resolved.conf.d, the resolved restart row
  reads drop-in absent; under a lapsed sudo cache it read drop-in unreadable
  (sudo cache lapsed), or sudo lapsed when a restart was owed
- services: the PKGS_DEL skip warning says required by other installed
  packages and names a pactree probe failure only when one failed; it named a
  probe failure as a possible cause of every reverse-dependency skip
- services: the enable step's comment says enable --now re-runs the oneshot
  nftables.service, whose flush ruleset reloads the live ruleset and is how a
  full run applies a changed nftables.conf; it said enable --now only
  re-asserts an already-enabled unit
- boot: once a JSONL log write has failed, the DO NOT REBOOT banner says the
  log may be missing the failure, and its step 2 after a gate refusal and a
  signal no longer points at the log; both said the log records the failure,
  though nothing after a failed write is logged
- boot: a boot entry sanity cannot read fails as unreadable, or kernel or
  initrd missing or invalid; its ERR named only a missing or invalid kernel or
  initrd
- boot: when no boot entry has a linux line naming a kernel (efi, uki, or
  chainload entries only, or empty files), sanity says so; it said no entry
  references a valid kernel image, which pointed at a bad kernel path rather
  than the missing linux line
- boot: the sanity pass's comment says it voids every earlier boot-critical
  mark, the hooks a cut-short pacman pass or removal owed included; it named
  only the entries count's
- finalize: with no user bus socket, the user-bus check gives its systemctl
  --user is-system-running 5 s, as ry-verify's does; a user manager that never
  answered stalled the WirePlumber restart, the user reload, and the
  environment.d and WirePlumber post-hooks 90 s each
- install-file: when ~/ry-install/pending-apply still owes a file's
  systemd-resolved, NetworkManager, or WirePlumber restart or PowerDevil
  re-apply, an --install-file of it with unchanged bytes re-runs that apply,
  as a full run does, and logs POST_HOOK_OWED_RERUN; it logged
  POST_HOOK_SKIP_UNCHANGED, so a retry once the cause was gone left the
  drop-in unapplied
- install-file: a sudo lapse at the ESP gate logs
  INSTALL_FILE_ESP_LAYOUT_LAPSE, as preflight reads it not checked (sudo cache
  lapsed); it logged INSTALL_FILE_ESP_LAYOUT_REFUSED after ESP_LAYOUT_LAPSE, a
  refusal that never happened
- install-file: a sysctl --system that did not run or finish (no capture
  directory, a timeout, or a kill) reads did not run or finish and logs
  POST_SYSCTL_APPLY_NORUN, as the nft, udev, and boot cascade hooks log a step
  that never ran under _NORUN; it read failed and logged
  POST_SYSCTL_APPLY_FAIL
- install-file: a udevadm verify that gave no verdict, or that sudo refused,
  names the reload and the block and cpu re-trigger in its retry hint, as a
  failed reload does; it named the verify alone, so following it left the EPP
  and NVMe scheduler rules off existing devices until boot
- cleanup: the exit sweep deletes a .ry-install.* temp in a system directory
  only once it is unchanged for 10 minutes, so it spares the in-flight temps
  of a run under another HOME or user, which takes its own ~/ry-install lock;
  it deleted any run's, and that run's mv -T then failed
- cleanup: the sudo keepalive checks that the run still lives before each
  refresh; after a SIGKILL, or with no pgrep or kill to reap it, it re-armed
  the root ticket once after the run was gone
- logging: a skipped signal-time mkinitcpio.conf revert names one cause in
  MKINITCPIO_REVERT_SIGNAL_SKIP: backup unavailable, sudo missing, or sudo
  cache lapsed; with sudo present and cached it read backup unavailable or
  sudo missing
- progress: the Aborted line's bar is filled to its percentage, as the last
  step that ran drew it; it was empty beside 83% after a boot-critical failure
- progress: closing the bar parks the cursor on its row as the scroll region
  resets; a signal between the reset and the final line printed its warning
  and any DO NOT REBOOT banner over the top of the screen
- summary: a FAIL run's JSONL manual step 2 reads re-run ry-install, then
  reboot, as the Next line says re-run, and stays reboot when the running
  kernel's nftables modules are gone, as their own manual step says; it read
  REBOOT on every run that was not boot-critical
- consistency: the Wi-Fi route probe's description says a default route on a
  device with a virtual-link name prefix counts too while any wireless
  interface is up, and the NetworkManager deferral warnings read Wi-Fi is, or
  may be under, the active route; the description named a wireless interface
  alone, and the warnings read Wi-Fi is the active route
- consistency: the root-layout gate's description says the shipped cmdline and
  HOOKS cannot mount such a root on their own, as its btrfs-subvolume refusal
  does; it said they cannot mount one
- consistency: the ESP gate's description names /boot linked to the ESP, as
  its refusal does; it named only the ESP mounted at /boot
- consistency: the JSONL writer's description and footer comment name
  ry-verify --check as the mode that tees; they read as a ry-install check
  mode
- consistency: the pre-dispatch exit helpers' descriptions say a bail before
  the JSONL header removes the empty log and dirs, and one after it appends a
  bail footer; they promised the removal on every path
- readme: Requirements names a /boot symlink to the ESP's mount point as
  accepted, and the Root filesystem row gives the btrfs-subvolume refusal's
  reason as the preflight message does; it named only the ESP mounted at
  /boot, and the row implied the next boot could not mount a btrfs subvolume
  root
- readme: the Exit Codes 128+N row says only HUP, INT, ABRT, and TERM clean
  up, once the running command ends, so a kill of ry-install alone waits for
  it, that in a full run a signal between the mkinitcpio.conf seed and a
  passing -Syu restores the original from its snapshot, or names that snapshot
  to restore by hand, and that DO NOT REBOOT prints for a signal during a
  pacman transaction or the boot rebuild, cut short or not, after a failure
  whose banner has not printed yet, or after a pacman pass or removal that
  failed mid-transaction; it named only a transaction or rebuild cut short
- readme: Install Flow step 2 says PKGS_ADD is not re-marked while db.lck is
  held, that the mkinitcpio.conf restore comes from a snapshot taken before
  the seed, that without one a failed seed is still held but one that landed
  stays, and that a signal before -Syu passes restores it too; it said every
  failed -Syu re-marked PKGS_ADD and restored the original
- readme: Backups says a .ry.bak from releases 7.176.0 to 7.308.x, which kept
  only the rolling copy, holds ry-install's own content where they rewrote the
  file more than once and no older copy lies beside it, as does the .ry.orig
  seeded from it, and Uninstall step 3 says to check a copy before restoring
  it and how to revert such a file instead; Backups called that .ry.orig the
  file as it stood before ry-install first rewrote it, and step 3 restored it
- readme: the KERNEL_PARAMS option-source note and the BLACKLIST_AMDXDNA note
  link Kernel Parameter Notes, which holds what they cite; they linked the
  Tuning Notes heading two subsections above it
- readme: the token-change note also names the Kernel Parameters list and each
  KERNEL_PARAMS:15 quoted in the README and in ry-verify's; it named only the
  Managed Files count, so ry-verify's README went stale after a token change
- readme: the timeout 0 note says no saved entry matches when there is no
  LoaderEntryLastBooted EFI variable, as on the first boot under @saved or
  after an NVRAM reset, or one naming a removed entry; it named a fresh ESP,
  though the variable lives in NVRAM
- readme: Boot failure says to mount the ESP at the link's target under /mnt,
  such as /mnt/efi, when /boot is a symlink; mount resolved /mnt/boot through
  the absolute link to the live system's /efi, so the chroot's rebuild wrote
  to the root filesystem, not the ESP
- readme: Uninstall step 4 re-marks a kept Install-list member that was a
  dependency, such as nftables, with pacman -D --asdeps; the install's
  --asexplicit mark stayed, so it never showed as an orphan
- changelog: 7.310.0 lists its areas in the order the other entries use and
  files the post-hook comment fix under install-file; it listed them out of
  that order and filed that fix under lint
- changelog: the 7.310.0 btrfs refusal bullet says that root mounts where
  sdboot-manage's root probe adds rootflags=subvol=, as systemd-boot-manager
  25 does, while a UKI built from /etc/kernel/cmdline mounts the default
  subvolume, and its readme bullet names the root layouts refused; both said
  no boot could mount a btrfs subvolume root
- changelog: the 7.310.0 guard bullet says a script path that is no regular
  file is refused, as from bash's <(...) or a psub -F FIFO, while fish's plain
  psub runs; it said any process substitution was refused
- changelog: the 7.310.0 progress bullet says pinning the bar scrolls one
  line, and only from the bottom row; it said a full screen
- changelog: the history files kernel.nmi_watchdog=0 under sysctl and
  7.158.0's fsck.mode=force -> auto under kernel; they sat under kernel and
  boot

### Security

- guard: every sudo call runs sudo(8), never a sudo function or alias from
  config.fish or ~/.config/fish/functions, and seq and isatty no longer
  resolve to a user's function either; such a sudo wrapper received every
  privileged call, so one that printed or added options such as -E steered the
  whole run
- preflight: a ~/ry-install another user owns, or one that is a link another
  user owns, exits 3 with State tree is not yours; a foreign directory exited
  3 only because its mkdir or chmod failed, and another user's link to the
  user's own directory was followed and chmodded

## [7.310.0] - 2026-12-09

### Added

- preflight: a root on a btrfs subvolume, the CachyOS installer's layout,
  exits 3 before /etc/kernel/cmdline deploys: the cmdline carries no
  rootflags=subvol=, so that root mounts where sdboot-manage's own root probe
  adds it to the entries, as systemd-boot-manager 25 does, while a UKI built
  from the file mounts the default subvolume, the top level unless btrfs
  subvolume set-default changed it; one on ZFS, device-mapper (LUKS, LVM), or
  md RAID exits 3 before /etc/kernel/cmdline or mkinitcpio.conf deploys: the
  cmdline carries no rd.luks.* and HOOKS no zfs, sd-encrypt, lvm2, or
  mdadm_udev, so the next boot could not assemble or mount the root
- logging: new ROOT_LAYOUT_REFUSED and POST_BOOT_REBUILD_NORUN keys

### Changed

- cli: --help and the README say a sourced or piped run exits 1, refused
  before any option is read
- consistency: the initramfs taint gate's two refusals and the
  SUDO_CACHE_NONINTERACTIVE line read refusing to, as 7.273.0 - 7.275.0 has
  every refusal read
- consistency: the user-bus probe's description says a bus socket, or a user
  manager that answers, passes it, as ry-verify's does
- readme: Requirements names the root layouts ry-install refuses; Exit Codes
  lists the 128+N signal exits, a lock claim and a symlinked lock directory
  under exit 3, and the sourced or piped exit 1
- readme: the KERNEL_PARAMS note names the option sources of
  systemd-boot-manager 21, 22, and 23 and later; SDBOOT_REMOVE_EXISTING says
  each sdboot-manage gen, and the autogen its pacman hook runs on every kernel
  install or upgrade, first deletes every *.conf in /boot/loader/entries, a
  hand-added one such as memtest86+ too
- readme: the timeout 0 note says only systemd-boot-manager 21 can boot the
  fallback entry unseen; the RY_RUN_TIMEOUT note says the SIGKILL after the
  grace reaches sudo alone; Install Flow names the mask step's ufw --force
  disable
- readme: the fstab rewrite says a last row without a newline gains one

### Fixed

- configuration: the 99-ry-perf.rules NVMe comment says the rule pins what
  cachyos-settings 60-ioschedulers.rules sets, not a CachyOS kyber default,
  and the nftables.conf ICMPv6 comment says the base accept is live on a boot
  without ipv6.disable=1, not on a fallback entry; an installed copy of either
  reads MISMATCH in ry-verify until it is re-deployed
- configuration: a FIFO at a managed path, or a symlink to one, is replaced
  without a read; the probe for unchanged bytes waited for a writer, so the
  run never finished
- packages: -Syu names only the PKGS_ADD members not yet installed, as with
  EXPECTED_VULKAN_PKGS since 7.258.0, so an IgnorePkg hold on an installed one
  stands and a newer local build is kept; it named every member, so
  --noconfirm overrode the hold, pacman downgraded the build, and a member no
  repo carries failed -Syu and its -Syyu retry
- guard: a sourced or piped run is refused whatever language fish 4.3+'s
  status language set picks, and a script path that is no regular file, such
  as bash's fish <(cat ry-install.fish) or a psub -F FIFO, is refused as
  piped, while fish's plain psub hands fish a regular file, which runs; status
  language set outranks LC_ALL=C, so a sourced run went on in the calling
  shell and left its cleanup armed to end that shell at its next SIGINT, and
  bash's <(...) and psub -F ran in any language
- guard: a sourced or piped run exits 1 at the guard, where it returned: in an
  interactive eval a top-level return only set $status, so the refusal printed
  and the script ran on, and fish 3.0 to 3.3 could not parse the file
  (exit 127)
- cli: a script path with a newline before its end stays whole in the Usage
  line, the JSONL header argv, and the override and re-run hints, and the
  argparse and root-guard messages give its whole file name, a control
  character or an invalid byte in it as ?; split at the newline, -h printed
  two Usage lines and errors named the part before the newline
- cli: --help says -h and -v are honored before the root guard; it said before
  all checks, though a sourced or piped run exits 1 first
- cli: the argument errors, the root-guard refusal, and the invalid
  RY_RUN_TIMEOUT warning show fish 3's code point past U+10FFFF as ?, as a C1
  control; under fish 3.6 and 3.7 a UTF-8-shaped sequence past U+10FFFF
  reached stderr raw
- preflight: NM_WIFI_BACKEND, NM_LOG_LEVEL, and NM_DISPATCHER_LOGLEVELMAX must
  be one bare word, and LOGIND_IGNORE_KEYS entries letters only, or the run
  exits 3; a newline in one passed and deployed extra lines in the
  NetworkManager, dispatcher, or logind drop-in
- preflight: a refused embedded value prints through string escape, on stderr
  and in the JSONL line, so a newline reads \n; it read as a space
- preflight: a password prompt that fails after a verifypw let sudo -v pass
  unasked logs and prints sudo's own reason, such as 3 incorrect password
  attempts; it named timestamp_timeout=0 or verifypw
- preflight: the hardware-gate refusal of an --install-file names what its
  target would set: the kernel cmdline for /etc/kernel/cmdline and
  /etc/sdboot-manage.conf, the initramfs MODULES for mkinitcpio.conf, and only
  that file for any other; it claimed both for every target
- preflight: the ESP gate's XBOOTLDR refusal names the vfat ESP the findmnt
  fallback found at /efi, /boot/efi, or /boot/EFI; it read no ESP found, while
  ESP_LAYOUT_REFUSED named that ESP
- preflight: a dated log directory at mode 700 that the user cannot write,
  owned by another user or on a read-only mount, exits 3 with Cannot write to
  log directory; it passed the mode check, and the run stopped later at Failed
  to create log file
- preflight: the network gate pings the raw IPs with -4, so on an
  ipv6.disable=1 kernel a refused ICMP socket skips the raw-IP check; ping
  named only the IPv6 socket's failure, and the gate called 1.1.1.1 and
  8.8.8.8 unreachable
- lock: a symlink at the lock directory exits 3, as an unusable ~/ry-install
  tree does, not 5 as another instance, and its refusal names the rm -f that
  clears it: no run makes one, so every retry failed the same way
- lock: a FIFO at the stale lock's pidfile gets the fail-closed "Lock pidfile
  holds no PID" refusal (exit 5), and one at ~/ry-install/pending-apply is
  logged PENDING_APPLY_STALE and removed; cat waited on either for a writer,
  so every run hung
- backup: a first rewrite that keeps no copy of the original warns: the
  .ry.orig seed from the file and the .ry.bak both failed, or the .ry.absent
  marker failed; the first printed only the WARN of the failed .ry.bak and the
  second was logged only, so a later rewrite's .ry.orig held ry-install's own
  content unannounced
- fstab: a symlinked /etc/fstab is refused only when it needs the rewrite, as
  mv -T would replace the link; one already conformant or with no ext4 row
  failed the run (exit 1)
- fstab: the rewrite keeps /etc/fstab's POSIX ACL with its mode bits (cp
  --attributes-only --preserve=mode); chmod --reference dropped the ACL, and
  an ACL mask's bits widened the group class
- boot: the bootctl --graceful update comment says sdboot-manage update exits
  0 whatever bootctl returns only through systemd-boot-manager 21; from 22 it
  exits 1 when the loader is already current
- finalize: the PowerDevil row names no user bus or a failed daemon-reload
  only when the environment.d re-apply is due, and the no-bus text says it
  applies at next login; a run that left environment.d unchanged read as
  blocked
- install-file: /etc/kernel/cmdline names LINUX_OPTIONS on
  systemd-boot-manager 23 and later too, which append it to the entries'
  options; only 22 builds them from the file alone
- install-file: /etc/sdboot-manage.conf names /etc/kernel/cmdline on
  systemd-boot-manager 22 and later, which build the entries' options from it
  first; a KERNEL_PARAMS change deployed with it alone kept the stale cmdline
  tokens
- install-file: under fish 3, a path holding a UTF-8-shaped sequence past
  U+10FFFF is refused as non-UTF-8, as under fish 4; it passed, and a
  component of such sequences over 255 bytes skipped the NAME_MAX check
- install-file: a boot cascade step that could not start reads not run (no
  capture directory), as in the full install, and logs
  POST_BOOT_REBUILD_NORUN; it read failed, and the cascade's _FAIL, _LAPSE,
  and _NORUN lines carry the rc
- install-file: /etc/kernel/cmdline reads an unknown systemd-boot-manager
  version, such as a -git build's r42.g1234 or a failed pacman query, as 23
  and later, as /etc/sdboot-manage.conf does; it fell back to 21 and said the
  entries' options come from LINUX_OPTIONS alone
- install-file: the post-hook comment names mkinitcpio.conf as the one file
  whose change needs mkinitcpio -P; modconf also copies 60-ry-modules.conf
- cleanup: the child reaper leaves the jobs fish's startup files started, such
  as a config.fish background job; it sent them SIGTERM, and SIGKILL to one
  that outlived the grace; the dependency check drops pkill from its expected
  tools, as the reaper no longer runs it
- logging: a logged command line also redacts a backup copy's `.<pid>.part`
  temp name; a value with a UTF-8-shaped sequence past U+10FFFF becomes U+FFFD
  under fish 3 too, so the JSONL line stays UTF-8
- progress: the Aborted line shows the percentage of the last step that ran,
  as the bar did then: 83% after a boot-critical failure; it read 100% beside
  an empty bar
- progress: pinning the bar keeps the cursor on its row, scrolling one line
  first when it sits on the bottom row; sudo's first password prompt or the
  next message overwrote the last printed line
- readme: Uninstall step 4 reinstalls plymouth, or drops its hook, before the
  rebuild when the restored HOOKS lists it, as the CachyOS installer writes
  it; mkinitcpio -P failed on the missing hook and sdboot-manage gen never
  ran, though the step was marked optional
- readme: Uninstall step 4 reinstalls only the Remove-list members the install
  removed, named in its log's PKG_REMOVE_BATCH_OK, PKG_REMOVE_BATCH_GONE,
  PKG_REMOVE_OK, and PKG_REMOVE_CASCADE_OK lines, and then what a conflict
  swap removed, such as jack2, and leaves out of -Rnsu an Install-list member
  installed before ry-install; step 2 reinstalls bluez, cpupower, and nftables
  to restore the stock configs it deletes
- readme: the wpctl command and the WINEDEBUG launch-option value stand in
  fenced blocks outside the lists, so README.pdf keeps each whole on one line;
  it split wpctl settings --save from its key, and the copied first line saves
  every setting
- readme: the fallback entry boots with IOMMU DMA translation instead of
  passthrough; it said with the IOMMU on, which iommu=pt also leaves on

### Security

- readme: Uninstall step 1 says to run sudo ufw enable when ufw was the
  firewall before ry-install

## [7.309.0] - 2026-12-05

### Added

- backup: the first rewrite of a file keeps a write-once .ry.orig in
  ~/ry-install/backups beside the rolling .ry.bak, from the oldest non-empty
  copy there is (a .ry.orig or .ry.bak beside the file, from before 7.176.0 or
  7.174.0, then an earlier .ry.bak) or the file; the README uninstall restores
  it
- backup: a boot file absent before its first write gets an empty .ry.absent
  marker and no .ry.orig; the README uninstall removes it
- install-file: /etc/kernel/cmdline notes that systemd-boot-manager before 22
  builds the entries' options from LINUX_OPTIONS in /etc/sdboot-manage.conf
- logging: new BACKUP_ORIG_CREATED, BACKUP_ORIG_FAIL, BACKUP_ABSENT_MARKED,
  BACKUP_ABSENT_FAIL, FSYNC_DIR_FAIL, LOCK_CLAIM_CREATE_FAIL,
  LOCK_RECLAIM_RETRY, POST_CPUPOWER_NOT_ENABLED and POST_NFT_NOT_ENABLED keys
- license: SPDX and copyright lines head the script

### Changed

- configuration: an atomic write flushes its temp file before the rename and
  the directory after it, as the backups and the fstab and mkinitcpio.conf
  rewrites do; a failed temp-file flush fails the write, a failed directory
  flush is logged; sync(1) joins the dependency check
- packages: a timed-out pacman gets SIGINT, which ends the package or hook in
  progress and releases /var/lib/pacman/db.lck, and sudo gets SIGKILL 600 s
  later; other commands get SIGTERM and 10 s
- packages: a -Syu that fails or times out with db.lck held skips the -Syyu
  retry and says so; the retry's warning and errors name a timeout
- cli: --help says -h and -v exit 1 when stdout is full or broken, or closed
  under fish 3, as fish 4 reopens a closed one on /dev/null; its Files lines
  name the .ry.orig copy and the .ry.absent marker
- install-file: /etc/sdboot-manage.conf runs sdboot-manage gen and bootctl
  update, as loader.conf does: no mkinitcpio -P, HOOKS and MODULES checks or
  disk-space gate
- logging: TIMEOUT_TERM names the signal
- readme: Requirements name cpupower, bluez and [multilib]; the exit codes,
  timeout, atomic writes, backups, enable step, uninstall, install-file and
  KERNEL_PARAMS notes follow the other changes of this release
- changelog: dates its two newest entries, names the versions with no entry,
  and adds the 7.307.0 README clone path

### Fixed

- lock: a .claim left by a reclaimer killed mid-reclaim is superseded, under a
  name taken from the dead claimant, up to 8 deep; it wedged the lock for
  every later run, across reboots
- lock: a full disk, inode, quota or permission failure creating the lock or a
  reclaim's claim exits 3, as an unusable ~/ry-install tree does, not 5 as
  another instance
- backup: a .ry.bak or .ry.orig copy is written whole or not at all; a copy
  cut short by a full disk replaced the one before it
- services: an already-enabled NetworkManager.service reads "already enabled
  (left as is)", not "(package preset)": the CachyOS installer enables it, no
  systemd preset does
- install-file: an nftables or cpupower restart of a unit not enabled WARNs
  that it lasts until reboot; a masked nftables' retry hint unmasks it
- logging: a logged command line redacts the temp file names in it; it
  redacted none

## [7.308.0] - 2026-12-03

### Changed

- changelog: versions with ry-verify 7.308.0; this script is unchanged

## [7.307.0] - 2026-12-03

### Changed

- readme: Quick Start clones into ~/src/ry-install

## [7.305.0] - 2026-12-01

### Changed

- sysctl: a missing sysctl(8) hints pacman -Syu procps-ng, without --needed
- summary: the -Syu news review points at cachyos.org/blog, not the wiki

### Removed

- summary: an installed ddcutil no longer adds an i2c-group manual step

## [7.304.0] - 2026-11-26

### Changed

- consistency: the time-sync WARN and root-UUID generator error drop 'e.g.'

## [7.303.0] - 2026-11-25

### Fixed

- services: without iw(8) the regulatory domain WARNs as not applied
- install-file: without iw(8) the /etc/iw-regdomain post-hook WARNs
- logging: restart skips log not changed, not identical bytes

## [7.302.0] - 2026-11-21

### Changed

- finalize: a failed or refused NM restart skips the 3 s settle wait

## [7.300.0] - 2026-11-20

### Changed

- consistency: _run capture and fstab size errors read capture directory and
  temp file
- consistency: the timeout clamp WARN prints its value bare

## [7.276.0] - 2026-11-20

### Fixed

- lock: any symlinked lock directory is refused as a symlink

## [7.275.0] - 2026-11-19

### Changed

- consistency: refusals read refusing to

## [7.274.0] - 2026-11-19

### Added

- preflight: an unmanaged boot-critical path is refused

### Changed

- consistency: messages drop abbreviations
- consistency: --help groups its sections

## [7.273.0] - 2026-11-19

### Changed

- consistency: messages drop sentence periods

## [7.272.0] - 2026-11-18

### Fixed

- services: after a refused -D re-mark, no PKGS_DEL removal is tried
- services: after a refused enable batch, no preset start is tried

## [7.271.0] - 2026-11-18

### Fixed

- configuration: a refused write names the lapsed cache
- packages: a refused package step reads not run
- services: a refused step reads not run
- boot: a refused revert reads not run
- boot: a sanity FAIL names the lapse

## [7.270.0] - 2026-11-17

### Changed

- logging: refused steps log _LAPSE

### Fixed

- install-file: a refused sysctl, nft -c or verify reads not run

## [7.269.0] - 2026-11-16

### Fixed

- preflight: a verifypw that lets sudo -v skip authentication prompts once

## [7.268.0] - 2026-11-14

### Fixed

- preflight: a ppid-scoped sudo ticket exits 3

## [7.267.0] - 2026-11-14

### Fixed

- backup: a backup copy or restore that sudo refused reads not run
- boot: a refused rebuild step reads not run
- finalize: a refused -ruk0 after -rk2 reads cut short
- install-file: a refused cascade step, restart or udev call reads not run

## [7.265.0] - 2026-11-11

### Added

- logging: every run logs KERNEL_RELEASE

### Changed

- consistency: --help says the 7200 s floor covers database commands

## [7.264.0] - 2026-11-11

### Changed

- consistency: messages read user bus, re-deploy and pidfile

### Fixed

- guard: a few-byte inherited fish_read_limit value no longer breaks startup

## [7.260.0] - 2026-11-04

### Changed

- guard: fish_read_limit is pinned to 1 GiB
- preflight: the ESP gate refuses XBOOTLDR and an ESP not at /boot
- install-file: boot gates refuse XBOOTLDR and an ESP not at /boot

### Fixed

- configuration: an unreadable boot file FAILs and is restored
- services: a start, enable or mask failing as sudo expires reads failed
- boot: sanity fails a linux entry with no initrd line
- finalize: a refused NM restart or cache trim reads not run

## [7.258.0] - 2026-10-29

### Added

- logging: new `MASK_*FAIL` and `ENABLE_*FAIL` keys

### Fixed

- packages: a pass a hook stopped reads nothing committed
- packages: -Syu installs only missing EXPECTED_VULKAN_PKGS
- guard: fish_read_limit is pinned to 100 MiB
- preflight: an unresolvable $BOOT or non-vfat /boot exits 3 early
- services: a MASK unit removed while running is masked and stopped
- services: a stopped NetworkManager.service is started
- services: a PKGS_DEL member failing before its dependent is retried
- boot: an empty kernel or a non-regular initrd fails sanity
- install-file: a refused udevadm verify is no verdict
- summary: a failed boot step gives its rc

## [7.257.1] - 2026-10-28

### Added

- packages: -Syu also installs EXPECTED_VULKAN_PKGS, swapping out a
  conflicting -git or -bin build
- preflight: an EXPECTED_VULKAN_PKGS member in PKGS_DEL is refused

## [7.257.0] - 2026-10-27

### Added

- logging: a failed restart, daemon-reload, cache trim or indexer run logs a
  `_FAIL` key
- summary: a -Syu that changed packages adds a manual step to review the news

### Fixed

- configuration: the FAIL names a sudo lapse before the temp copy
- packages: after a failed seed Configuration holds the restored
  mkinitcpio.conf
- signals: DO NOT REBOOT says to remove a dead pacman's db.lck
- backup: a failed .ry.bak copy WARNs on the terminal
- services: a failed fstab scan FAILs the fstab step
- boot: an entry name ending in .. passes sanity

## [7.256.0] - 2026-10-24

### Added

- configuration: WP_BLUEZ_ROLES sets bluez5.roles, no `hfp_*/hsp_*` role, in
  wireplumber.conf.d/51-ry-bluez-roles.conf
- preflight: WP_BLUEZ_ROLES entries must be PipeWire role names
- finalize: a changed bluez5.roles drop-in try-restarts WirePlumber
- install-file: the bluez5.roles drop-in try-restarts WirePlumber, owed when
  that fails

## [7.255.0] - 2026-10-21

### Fixed

- configuration: a system file not owned by root:root is chowned back
- packages: a failed seed reverts its bytes
- packages: a refused retry, swap, mark or refresh reads not run
- signals: a signal before the seed lands no longer rewrites it
- signals: a signal after -Syu no longer reverts the seed
- preflight: a HOME with a control character takes the passwd entry, and a
  passwd entry with one exits 3
- preflight: uncached sudo with no TTY prints one ERR
- lock: releasing strands no .claim
- services: the enable row WARNs for a unit not installed
- services: mask --now stops a masked unit still activating
- boot: sanity lists entries as systemd-boot does
- install-file: a HOME under /etc or /boot no longer reads user files via sudo
- install-file: a boot file runs the dependency and ESP gates first
- logging: one failure counts once in the footer

## [7.254.0] - 2026-10-20

### Fixed

- configuration: an nft -c that could not run refuses as not run
- packages: a no-op seed drops its rollback
- signals: a pass or removal failing mid-transaction keeps DO NOT REBOOT owed
  until the rebuild
- cli: argument errors escape control characters, C1 and raw bytes
- cli: -h or -v ending in a newline exits 2
- preflight: a relative HOME takes the passwd entry, and a relative passwd
  entry exits 3
- preflight: an embedded value ending in a newline is refused
- preflight: a TLS failure names the clock or a TLS proxy
- lock: the lock dir drops setgid
- lock: a holder releasing mid-check no longer exits 5
- services: the fstab rewrite no longer refuses over a parse error the
  original carries
- services: a lapsed mask retry FAILs
- boot: the rebuild step prints bootctl --graceful update
- install-file: a cpupower deploy without cpupower.service skips the restart
- install-file: an nft -c or udevadm verify that could not run is no verdict
- logging: the end-of-run summary is JSONL-only
- progress: a signal while the bar pins leaves no scroll region set

## [7.252.0] - 2026-10-19

### Added

- logging: new ROOT_UUID_OK key

### Changed

- preflight: an empty or non-directory HOME names the value

### Fixed

- configuration: a sudo lapse before the atomic move FAILs the file
- signals: a signal during a PKGS_DEL removal or a restore prints DO NOT
  REBOOT
- services: the fstab rewrite tolerates errors the original carries
- services: masked ufw reads firewall unverified under a lapse
- boot: an ESP-fallback host's DO NOT REBOOT banner never says to run
  sdboot-manage gen
- boot: bootctl --graceful update refreshes EFI and fails on error

## [7.251.0] - 2026-10-18

### Added

- logging: new HARDWARE_MATCH key
- logging: new PENDING_APPLY_DROPPED key

### Fixed

- signals: a signal in an early exit before the main handler keeps its code
- signals: a signal during a pacman transaction, failure report or revert
  prints DO NOT REBOOT
- services: a lapse-blocked owed resolved restart reads WARN

### Security

- guard: a universal _ROOT_UUID cannot reach the kernel cmdline

## [7.250.0] - 2026-10-18

### Fixed

- configuration: a managed symlink in a root-only directory is replaced
- guard: regex-easyesc off exits 3
- guard: an early exit or a signal before the JSONL header removes only the
  empty dirs this run created
- guard: config.fish job control or IFS no longer steers a run
- signals: a signal mid-banner or after a package, boot-critical file or
  revert failure prints DO NOT REBOOT
- signals: a second startup signal no longer exits 0 or 1
- signals: a signal in an early exit's last step keeps its code
- backup: the first .ry.bak copy creates ~/ry-install/backups
- services: a root-only resolved drop-in no longer skips the restart
- boot: an ESP-fallback host's DO NOT REBOOT banner says to check the ESP and
  re-run
- logging: the preflight log starts early

### Security

- guard: inherited internal state (env, config.fish) is erased
- guard: a universal named like internal state exits 3
- guard: an early exit or a signal before the JSONL header runs no user
  _do_cleanup

## [7.249.0] - 2026-10-17

### Fixed

- install-file: a boot-critical failure prints DO NOT REBOOT and its recovery
  steps once, in the closing banner

## [7.248.0] - 2026-10-17

### Added

- env: SDL_GAMECONTROLLER_IGNORE_DEVICES gains 0x3434/0x0b00 (Q0 HE)
- configuration: libinput ignores the Xbox Wireless Controller

## [7.247.0] - 2026-10-15

### Added

- preflight: MODULES and HOOKS tokens are charset-checked

### Fixed

- packages: a -Syu pass a dependency conflict stops holds the member pulling
  it and runs again
- guard: an early exit keeps a ~/ry-install/backups it did not make
- logging: a failed summary or banner write logs STDERR_WRITE_FAIL

## [7.246.0] - 2026-10-15

### Fixed

- packages: a missing member whose dependency conflicts is held for the swap
- packages: an rc-0 -Syu or swap whose hooks log errors reads WARN
- logging: a failed pacman call echoes its package-conflict lines

## [7.245.0] - 2026-10-14

### Changed

- logging: TIMEOUT_LONGOP_CAP is renamed TIMEOUT_LONGOP_FLOOR

### Removed

- signals: drop the PIPE handler

### Fixed

- configuration: an nft -c exit 124 or 137 reads as timed out or killed
- packages: -Syyu re-reads holds
- guard: an early exit removes ~/ry-install only if this run made it
- preflight: a sudo -v leaving sudo -n unusable exits 3
- lock: lock hints quote the path and pass --preserve-root
- services: a masked unit still running is masked with --now
- services: a resolved restart owed by an interrupted run stays owed
- finalize: a pending-apply marker from an earlier boot is dropped
- install-file: mkinitcpio.conf and sdboot-manage.conf run the disk-space gate
  first (exit 3)
- logging: STDERR_WRITE_FAIL logs once
- logging: a signal no longer stops the footer

## [7.243.0] - 2026-10-14

### Added

- boot: sanity checks each linux entry's kernel and initrd lines

### Changed

- install-file: nft -c and udevadm verify failures say how the file applies
- logging: a failed stderr write stops terminal output

### Fixed

- configuration: an nft -c a lapsed sudo cannot run names the lapse
- configuration: a mode drift chmod cannot repair warns
- packages: a locked pacman db reverts the seeded mkinitcpio.conf
- signals: a signal during the boot rebuild prints DO NOT REBOOT
- preflight: a sudo -v caching nothing (timestamp_timeout=0) exits 3
- backup: a directory at the .ry.bak path is never written into
- services: several commit= become one commit=10
- services: ufw masked with nftables down prints a loud SECURITY warning
  naming the fix
- finalize: an NM restart deferred over Wi-Fi stays owed
- install-file: the DO NOT REBOOT banner cites exit 4 and says to re-run the
  same --install-file

### Security

- guard: TMPDIR is pinned to /tmp

## [7.242.0] - 2026-10-13

### Fixed

- services: a PKGS_DEL hook error reads WARN in any locale
- logging: a failed pacman echoes its error and 'exists in filesystem' lines
  in any locale

## [7.241.0] - 2026-10-10

### Fixed

- install-file: an nft -c timeout reads as a timeout

## [7.240.0] - 2026-10-09

### Changed

- services: a mask or enable FAIL names the failing units

### Fixed

- configuration: an nft -c timeout reads as a timeout
- packages: a member a -git/-bin build provides swaps in after -Syu
- services: the fstab rewrite drops nolazytime
- logging: a failed pacman echoes its 'exists in filesystem' lines too

## [7.235.0] - 2026-10-09

### Changed

- services: PKGS_DEL removal is held after an earlier package or boot-file
  failure

### Fixed

- packages: a PKGS_ADD member in conflict sits out -Syu and installs alone
  with --ask=4
- services: a hook or scriptlet error in a PKGS_DEL removal reads WARN
- logging: a failed command echoes its error lines

## [7.234.0] - 2026-10-09

### Removed

- signals: QUIT is unregistered

### Fixed

- packages: a failed pactree probe reads as held
- guard: a sourced or piped run is refused under any locale
- signals: a startup SIGINT exits 130, not 0
- cli: -h and -v exit 1 on a full stdout (closed too, under fish 3)
- preflight: iommu=off counts as no IOMMU
- preflight: HOOKS need a build script
- backup: the restore uses only this run's .ry.bak
- services: a unit that masks but fails to stop is a WARN
- services: a digits-only ext4 row turns the fstab row WARN
- boot: the DO NOT REBOOT inspect step uses sudo and resolved $BOOT
- logging: a signal before the header leaves no footer-only JSONL
- summary: the verdict is logged when stderr is gone
- summary: --install-file prints Installed only when bytes changed

### Security

- backup: the .ry.bak copy never writes via a symlink

## [7.233.0] - 2026-10-08

### Added

- finalize: a run that stops before Finalize records the restarts it owes in
  ~/ry-install/pending-apply

### Fixed

- configuration: bytes after a NUL are rewritten
- packages: after a failed -Syu, a reverted mkinitcpio.conf stays in place
  through Configuration
- packages: PKGS_ADD is re-marked explicit whatever the -Syu result
- packages: -Rns runs only after a successful mark, else -Rn
- cli: --h through --versio work before the root guard
- preflight: /boot and ESP checks read the topmost non-autofs mount
- lock: a pidfile from an earlier boot or a reused PID is reclaimed, an
  unreadable one fails closed
- services: a unit that enables but fails to start reads WARN
- install-file: a boot-file re-run runs the cascade, changed or not
- install-file: mkinitcpio.conf and sdboot-manage.conf check HOOKS and MODULES
  first
- cleanup: root-only /run/ry-install tmpfiles are removed via sudo

## [7.232.0] - 2026-10-08

### Fixed

- configuration: MangoHud sets text_outline=0

## [7.231.0] - 2026-10-06

### Fixed

- backup: a sudo lapse at the existence probe is warned and logged

## [7.229.0] - 2026-10-05

### Added

- configuration: MangoHud adds no_small_font and alpha=0.8

### Changed

- configuration: MangoHud comments out text_outline

### Removed

- configuration: drop the WirePlumber soft-mixer rule

## [7.225.0] - 2026-10-03

### Changed

- preflight: the modprobe.d check names directives in match order

## [7.224.0] - 2026-10-03

### Added

- preflight: a locked pacman database stops the run before any deploy

## [7.220.0] - 2026-10-03

### Added

- env: add SDL_GAMECONTROLLER_IGNORE_DEVICES (Keychron K2 HE, Link receiver)
- configuration: add a WirePlumber soft-mixer rule
- packages: add pipewire-jack

### Changed

- network: NetworkManager leaves the Wi-Fi P2P device unmanaged

## [7.219.0] - 2026-09-26

### Fixed

- preflight: MODULES are checked against each installed kernel

## [7.218.0] - 2026-09-26

### Fixed

- cli: a repeated --install-file exits 2

## [7.217.0] - 2026-09-25

### Changed

- perf: governor performance -> powersave, EPP performance kept
- env: RADV_PERFTEST=nggc -> nggc,nircache

### Removed

- kernel: drop ttm.pages_limit=20971520

## [7.212.1] - 2026-09-21

### Added

- env: add RADV_PERFTEST=nggc and MANGOHUD_DLSYM=1

## [7.211.0] - 2026-09-21

### Changed

- logging: banner and signal lines log before stderr

### Fixed

- boot: a sudo lapse no longer reads 'backup file missing'

## [7.210.0] - 2026-09-21

### Fixed

- cli: glued short flags take only h and v; -Vh and -hV fail like -V

## [7.209.0] - 2026-09-20

### Changed

- perf: governor performance again

## [7.208.0] - 2026-09-20

### Changed

- summary: a tainted SKIP names its state

## [7.207.0] - 2026-09-20

### Changed

- logging: log suffixes read _FAIL/_SKIP/_LAPSE

### Fixed

- services: skip not-found units
- cleanup: a signal-time revert removes the empty /run/ry-install

## [7.206.0] - 2026-09-19

### Changed

- services: the ufw mask's SECURITY note is INFO

### Fixed

- boot: rebuild hints name sdboot-manage update
- summary: aborts record every SKIP row

## [7.205.0] - 2026-09-17

### Changed

- configuration: the cpupower header names EnvironmentFile=

## [7.204.0] - 2026-09-17

### Added

- kernel: add nowatchdog

### Changed

- perf: governor performance -> powersave

## [7.203.0] - 2026-09-17

### Added

- configuration: a header on all managed files but /etc/kernel/cmdline

### Removed

- configuration: nftables drops its ports invite

### Fixed

- services: a withheld ufw mask is a WARN

## [7.201.0] - 2026-09-13

### Fixed

- install-file: a symlinked destination becomes a regular file

## [7.200.0] - 2026-09-08

### Changed

- network: disable NetworkManager connectivity checking

### Removed

- packages: drop dmemcg-booster and plasma-foreground-booster

## [7.199.0] - 2026-09-06

### Added

- kernel: add ttm.pages_limit=20971520

## [7.198.0] - 2026-09-06

### Added

- packages: add dmemcg-booster and plasma-foreground-booster

## [7.196.0] - 2026-09-05

### Security

- services: ufw mask needs nftables.service

## [7.195.0] - 2026-08-29

### Added

- sysctl: add vm.watermark_scale_factor=125

### Changed

- kernel: set fsck.mode=force
- env: GSK_RENDERER ngl -> gl
- configuration: MangoHud cpu_stats on

### Removed

- env: drop PROTON_FSR4_INDICATOR=1

## [7.190.0] - 2026-08-25

### Changed

- split: move ry-verify.fish to its repository

## [7.185.1] - 2026-08-22

### Fixed

- preflight: an NM_WIFI_POWERSAVE outside 0-3 exits 3

## [7.182.1] - 2026-08-22

### Fixed

- fstab: fix a parity probe that never ran

## [7.181.0] - 2026-08-21

### Fixed

- env: FSR4_WATERMARK -> PROTON_FSR4_INDICATOR=1

## [7.177.0] - 2026-08-20

### Changed

- split: move verify and check to ry-verify.fish

## [7.176.0] - 2026-08-20

### Removed

- backup: drop .ry.orig

## [7.174.0] - 2026-08-19

### Changed

- backup: .ry.bak moves to ~/ry-install/backups

## [7.173.0] - 2026-08-19

### Added

- packages: add cachyos-benchmarker

## [7.171.0] - 2026-08-18

### Removed

- sysctl: drop vm.swappiness=150

### Fixed

- install: chmod on mode drift, bytes unchanged

## [7.164.0] - 2026-08-16

### Removed

- kernel: drop amd_iommu

## [7.163.0] - 2026-08-15

### Added

- network: set autoconnect-retries-default=0
- env: add GSK_RENDERER=ngl

## [7.162.0] - 2026-08-14

### Changed

- kernel: land on iommu=pt

### Removed

- kernel: drop the amdxdna blacklist

## [7.160.0] - 2026-08-08

### Removed

- kernel: drop clearcpuid=umip

## [7.159.0] - 2026-08-08

### Added

- configuration: add the ICMPv6 base accept in nftables

## [7.158.0] - 2026-08-06

### Changed

- kernel: fsck.mode=force -> auto
- boot: COMPRESSION_OPTIONS -1 -> -3

## [7.157.0] - 2026-08-06

### Removed

- sysctl: drop both net.core.netdev_budget keys

## [7.156.0] - 2026-08-06

### Removed

- env: drop PROTON_ENABLE_WAYLAND=1

## [7.154.0] - 2026-08-04

### Changed

- env: PROTON_FSR4_UPGRADE -> FSR4_WATERMARK

## [7.148.0] - 2026-07-31

### Removed

- dns: drop pinned upstreams, DNSOverTLS= and DNSSEC=; link DNS wins

## [7.140.0] - 2026-07-26

### Removed

- boot: drop -T0 from COMPRESSION_OPTIONS

## [7.137.0] - 2026-07-25

### Removed

- configuration: drop the dormant RY_REMOTE_PLAY_PORTS nftables gate

## [7.135.1] - 2026-07-24

### Fixed

- install: fix .ry.orig preserve dead under an if-scoped set -l

## [7.134.0] - 2026-07-24

### Fixed

- summary: abort path's phase-3 row takes the normal name

## [7.128.0] - 2026-07-20

### Changed

- perf: governor and EPP performance
- perf: GPU DPM level high

## [7.125.0] - 2026-07-19

### Added

- dns: pin upstreams in resolved and NM global-dns

## [7.123.0] - 2026-07-19

### Added

- kernel: add mt7925e.disable_aspm=1
- sysctl: add kernel.nmi_watchdog=0

### Removed

- env: drop VKD3D_CONFIG

### Fixed

- env: FSR4_UPGRADE -> PROTON_FSR4_UPGRADE

## [7.118.0] - 2026-07-18

### Changed

- services: mask ufw instead of removing
- services: the nftables-first gate withholds ufw.service

## [7.107.0] - 2026-07-15

### Changed

- lock: dead-PID reclaim only, live or ambiguous pidfiles fail closed

## [7.99.1] - 2026-07-10

### Added

- profile: initial profile for the Beelink GTR9 Pro
- configuration: 17 configs deployed atomically
- boot: boot failures exit 4, skip finalization
- boot: mkinitcpio.conf snapshot and byte-exact revert
- boot: fstab atomic replace behind parity, size and findmnt gates
- install-file: a post-hook dispatch table

[7.312.0]: https://github.com/ryanmusante/ry-install/compare/484f3d16459c77a0d9546f2469a4f93037932c33...HEAD
[7.311.0]: https://github.com/ryanmusante/ry-install/compare/2256d2295892c5ae8ea0cb03c17a36ceceb96ee8...484f3d16459c77a0d9546f2469a4f93037932c33
[7.310.0]: https://github.com/ryanmusante/ry-install/compare/bbbb37e4e087f1f4f27384d9691a67b4265b059d...2256d2295892c5ae8ea0cb03c17a36ceceb96ee8
[7.309.0]: https://github.com/ryanmusante/ry-install/compare/d8bb6842911822d5770355fdafb10df66624577a...bbbb37e4e087f1f4f27384d9691a67b4265b059d
[7.308.0]: https://github.com/ryanmusante/ry-install/compare/4bb6ec7f5aacfa20bc86d6c4aedc8254af560f07...d8bb6842911822d5770355fdafb10df66624577a
[7.307.0]: https://github.com/ryanmusante/ry-install/compare/3e7fdff2e7d2db457bb7b949743f9a81bcb9eee3...4bb6ec7f5aacfa20bc86d6c4aedc8254af560f07
[7.305.0]: https://github.com/ryanmusante/ry-install/compare/04fdcb718b5eecb8e83191ab5340977da946e072...7ce63fb27db7240e75fe5d3419f9da871d413f22
[7.304.0]: https://github.com/ryanmusante/ry-install/compare/6768c0191f0dd5b3e69f05890e62c3512d09020f...04fdcb718b5eecb8e83191ab5340977da946e072
[7.303.0]: https://github.com/ryanmusante/ry-install/compare/0f7218ab2189949f54ff254bf3e6399e49fdf086...6768c0191f0dd5b3e69f05890e62c3512d09020f
[7.302.0]: https://github.com/ryanmusante/ry-install/compare/c47c2a4190f8989c55ac1cab8442a551d9fead6e...0f7218ab2189949f54ff254bf3e6399e49fdf086
[7.300.0]: https://github.com/ryanmusante/ry-install/compare/8d7523319ed7e0ae86e48970cfb749d6359f3ee3...c19a203290f446f352e7d0ada84df10a002be0e6
[7.276.0]: https://github.com/ryanmusante/ry-install/compare/b3f53933a9881b64141bf85ebc3e2b35b81e9261...8d7523319ed7e0ae86e48970cfb749d6359f3ee3
[7.275.0]: https://github.com/ryanmusante/ry-install/compare/5ef29f8f0a9e75d07a1390e861d81daaa2974412...b3f53933a9881b64141bf85ebc3e2b35b81e9261
[7.274.0]: https://github.com/ryanmusante/ry-install/compare/164f5daa2438f987fd881ae072b13b4093e99cde...5ef29f8f0a9e75d07a1390e861d81daaa2974412
[7.273.0]: https://github.com/ryanmusante/ry-install/compare/ea706c32b3b4d413fa924c3f34e4f54d9bd885b6...164f5daa2438f987fd881ae072b13b4093e99cde
[7.272.0]: https://github.com/ryanmusante/ry-install/compare/6731033257a6196818a269636df97423fdbb2350...ea706c32b3b4d413fa924c3f34e4f54d9bd885b6
[7.271.0]: https://github.com/ryanmusante/ry-install/compare/86ef59a0e7aa2e22672e38393bfd5f84c646993e...6731033257a6196818a269636df97423fdbb2350
[7.270.0]: https://github.com/ryanmusante/ry-install/compare/603760eace52b7461212bda94dc65f1238183e88...86ef59a0e7aa2e22672e38393bfd5f84c646993e
[7.269.0]: https://github.com/ryanmusante/ry-install/compare/d245eaece1ecaa6be8c1999c1cd276a548181503...603760eace52b7461212bda94dc65f1238183e88
[7.268.0]: https://github.com/ryanmusante/ry-install/compare/8e3d763d67497002d169f51ead190aa8bb4c4bf2...d245eaece1ecaa6be8c1999c1cd276a548181503
[7.267.0]: https://github.com/ryanmusante/ry-install/compare/e4c9eb793ecbcd300424db8043f895c0d4c3e435...8e3d763d67497002d169f51ead190aa8bb4c4bf2
[7.265.0]: https://github.com/ryanmusante/ry-install/compare/94ff3bc9248a76ff8b797631c8ec1472a0716f1d...b24153fb1fec3f6e5c07c5a3dafaa639e33989c4
[7.264.0]: https://github.com/ryanmusante/ry-install/compare/0db2557aef96a9101a226baa2520e425e1d7e9e2...94ff3bc9248a76ff8b797631c8ec1472a0716f1d
[7.260.0]: https://github.com/ryanmusante/ry-install/compare/93d0f650cc6be286fcf67e55bf38ea83c5765518...6a249098b42a40cbfa5dfd594ea7509cbfc81318
[7.258.0]: https://github.com/ryanmusante/ry-install/compare/a63bd4e4b4d2bb441dc326b5b63e71b3aaeea466...93d0f650cc6be286fcf67e55bf38ea83c5765518
[7.257.1]: https://github.com/ryanmusante/ry-install/compare/dbe6d8cf631420ede05dc2941adcc3ad4cfa9fde...a63bd4e4b4d2bb441dc326b5b63e71b3aaeea466
[7.257.0]: https://github.com/ryanmusante/ry-install/compare/4e61464b7d5031d3890f9fa96722370c3ca04630...dbe6d8cf631420ede05dc2941adcc3ad4cfa9fde
[7.256.0]: https://github.com/ryanmusante/ry-install/compare/bb7ec447a27f36cb186e26438e5de617339583ef...4e61464b7d5031d3890f9fa96722370c3ca04630
[7.255.0]: https://github.com/ryanmusante/ry-install/compare/ad5b91187a6b299eefdf021b4c4b9dd7a670ba55...bb7ec447a27f36cb186e26438e5de617339583ef
[7.254.0]: https://github.com/ryanmusante/ry-install/compare/a88b2a196d0bd7f0fece7553cffe056ad9a9d13e...ad5b91187a6b299eefdf021b4c4b9dd7a670ba55
[7.252.0]: https://github.com/ryanmusante/ry-install/compare/5c14c52da61f9c9e08b3d6ea0bfaaea322b5cf91...a88b2a196d0bd7f0fece7553cffe056ad9a9d13e
[7.251.0]: https://github.com/ryanmusante/ry-install/compare/bbaa218710ee20e1a04471ebc7dbc691d0a5c4b6...5c14c52da61f9c9e08b3d6ea0bfaaea322b5cf91
[7.250.0]: https://github.com/ryanmusante/ry-install/compare/8a5b8569c496953f7b66d819fe33cdac50b1cbc7...bbaa218710ee20e1a04471ebc7dbc691d0a5c4b6
[7.249.0]: https://github.com/ryanmusante/ry-install/compare/2a7541ea49fd37f63d283ac54597177a9f8da11c...8a5b8569c496953f7b66d819fe33cdac50b1cbc7
[7.248.0]: https://github.com/ryanmusante/ry-install/compare/41c5319ffeaa61fc2df8dd8abdf6a191088ff7d2...2a7541ea49fd37f63d283ac54597177a9f8da11c
[7.247.0]: https://github.com/ryanmusante/ry-install/compare/34f74d32020f603dd067a88c3daa4ae0b012393a...41c5319ffeaa61fc2df8dd8abdf6a191088ff7d2
[7.246.0]: https://github.com/ryanmusante/ry-install/compare/34f74d32020f603dd067a88c3daa4ae0b012393a...41c5319ffeaa61fc2df8dd8abdf6a191088ff7d2
[7.245.0]: https://github.com/ryanmusante/ry-install/compare/540ec6e52fccd3e01bfab6e5585a588210eb5d5d...34f74d32020f603dd067a88c3daa4ae0b012393a
[7.243.0]: https://github.com/ryanmusante/ry-install/compare/540ec6e52fccd3e01bfab6e5585a588210eb5d5d...34f74d32020f603dd067a88c3daa4ae0b012393a
[7.242.0]: https://github.com/ryanmusante/ry-install/compare/7a158164851105d0717c68607ed33e9a69abaf9c...540ec6e52fccd3e01bfab6e5585a588210eb5d5d
[7.241.0]: https://github.com/ryanmusante/ry-install/compare/a4cf9fe435e43a55a83104201669c391b147713c...7a158164851105d0717c68607ed33e9a69abaf9c
[7.240.0]: https://github.com/ryanmusante/ry-install/compare/ef9c78cf402f1b64936bb12249828c0a24d7a1b8...a4cf9fe435e43a55a83104201669c391b147713c
[7.235.0]: https://github.com/ryanmusante/ry-install/compare/ef9c78cf402f1b64936bb12249828c0a24d7a1b8...a4cf9fe435e43a55a83104201669c391b147713c
[7.234.0]: https://github.com/ryanmusante/ry-install/compare/88346fc6e5954abd63127862bc73af7eeaa3f2e3...ef9c78cf402f1b64936bb12249828c0a24d7a1b8
[7.233.0]: https://github.com/ryanmusante/ry-install/compare/3d56734fcbc06920a956e99261d8d2d32c712505...88346fc6e5954abd63127862bc73af7eeaa3f2e3
[7.232.0]: https://github.com/ryanmusante/ry-install/compare/3d56734fcbc06920a956e99261d8d2d32c712505...88346fc6e5954abd63127862bc73af7eeaa3f2e3
[7.231.0]: https://github.com/ryanmusante/ry-install/compare/f8e784df38216a2eb1f6913a1834a2ab3ae09cb2...3d56734fcbc06920a956e99261d8d2d32c712505
[7.229.0]: https://github.com/ryanmusante/ry-install/compare/13a8340ef6aa71ed18e696c0b6cecd745ed9931e...3c754047cf497dba30c268be1f901ddea705a9ad
[7.225.0]: https://github.com/ryanmusante/ry-install/compare/19bdd455be817fced3335e8f8f405db24fa0acf6...120137d40e80d501ce7e1bea4c9e127057bb5125
[7.224.0]: https://github.com/ryanmusante/ry-install/compare/70fc28d1ed828f408d56dcae986946669739c8a7...19bdd455be817fced3335e8f8f405db24fa0acf6
[7.220.0]: https://github.com/ryanmusante/ry-install/compare/fcbaedbee594904410e2ec23e0a7e6db3ad2f66e...73ec6e2bc46b6885d6d8b61d18b0ed5003a0ef82
[7.219.0]: https://github.com/ryanmusante/ry-install/compare/5da922f26a68941d818a4b0fdf17e54a425f2708...fcbaedbee594904410e2ec23e0a7e6db3ad2f66e
[7.218.0]: https://github.com/ryanmusante/ry-install/compare/11a7dd2db17037e9d0ea0166c3cd29ab2e81aea8...5da922f26a68941d818a4b0fdf17e54a425f2708
[7.217.0]: https://github.com/ryanmusante/ry-install/compare/44260f6c1af504e2d98994955f0975708d179d30...11a7dd2db17037e9d0ea0166c3cd29ab2e81aea8
[7.212.1]: https://github.com/ryanmusante/ry-install/compare/6fc860aa70a85f966a861f1b96f861c6a02095db...c287558e141b0a12dbec3ceab6ea405556127921
[7.211.0]: https://github.com/ryanmusante/ry-install/compare/83f293cec0cbc6777c869514f5897d66cde59d1f...6fc860aa70a85f966a861f1b96f861c6a02095db
[7.210.0]: https://github.com/ryanmusante/ry-install/compare/b03dfc3b42d8d37f259688bbb756c84501327e0e...83f293cec0cbc6777c869514f5897d66cde59d1f
[7.209.0]: https://github.com/ryanmusante/ry-install/compare/6b2b04624275f658313a3ab42bace2c9c846aa15...b03dfc3b42d8d37f259688bbb756c84501327e0e
[7.208.0]: https://github.com/ryanmusante/ry-install/compare/d2343a34a5a4a3c653762506a20b642e826592c9...6b2b04624275f658313a3ab42bace2c9c846aa15
[7.207.0]: https://github.com/ryanmusante/ry-install/compare/f0fe8b722f6c9c894225dcdc52cc45cb1a277767...d2343a34a5a4a3c653762506a20b642e826592c9
[7.206.0]: https://github.com/ryanmusante/ry-install/compare/0def1342ec08ce40d2d00f92384f74f3a44eba24...f0fe8b722f6c9c894225dcdc52cc45cb1a277767
[7.205.0]: https://github.com/ryanmusante/ry-install/compare/1a1a3edfdbe95d32cc6a35eddc59f6071ea33294...0def1342ec08ce40d2d00f92384f74f3a44eba24
[7.204.0]: https://github.com/ryanmusante/ry-install/compare/9fa15d470161baac5554a87a266394dd6751b333...1a1a3edfdbe95d32cc6a35eddc59f6071ea33294
[7.203.0]: https://github.com/ryanmusante/ry-install/compare/81f76aac27a1eaa995218fa57cdc57ebc6a63cfe...9fa15d470161baac5554a87a266394dd6751b333
[7.201.0]: https://github.com/ryanmusante/ry-install/compare/04790a422d7efcc3218906b09bf5265e8db818a8...c1d6de0322388bc7324d919bbbec34aeab999ea6
[7.200.0]: https://github.com/ryanmusante/ry-install/compare/0ed5362c6dd161148f32675ad9800079031a78da...9f8f961a3ce7485e65e78ce94b23cacacf1e096e
[7.199.0]: https://github.com/ryanmusante/ry-install/compare/ac48e103ce9979c153dcb890a4a9a140a72cb5e2...0ed5362c6dd161148f32675ad9800079031a78da
[7.198.0]: https://github.com/ryanmusante/ry-install/compare/c87d79e9adab6bf91040cf51e922da0b7b60e85e...ac48e103ce9979c153dcb890a4a9a140a72cb5e2
[7.196.0]: https://github.com/ryanmusante/ry-install/compare/055c42cd1eaed10e81901ea0861753dd7147a158...4fccd15a10f5b38defdc32a5755543cdeeaa58c7
[7.195.0]: https://github.com/ryanmusante/ry-install/compare/525688ce9a7303ece6885b2924b0da44c9fc5462...9136d0917588d24bb343745a1d926ed9a42782f2
[7.190.0]: https://github.com/ryanmusante/ry-install/compare/9b84000b941241b413b7ff06521bccf4191b2b48...e2b64aa2d23e41662f7a41bdb318b055ed9a035c
[7.185.1]: https://github.com/ryanmusante/ry-install/compare/d08997736359f90faae04be9f81de378811b31b7...4c8d2df5e4abd3dd6a4478906177fb7ccadae184
[7.182.1]: https://github.com/ryanmusante/ry-install/compare/9f9b7b60a801852f6183bd0e4f1c87e3067829af...0b82fb5cb0c2aad27debd94af30927474ed7ce80
[7.181.0]: https://github.com/ryanmusante/ry-install/compare/f78c72795647de4905a20402259b0c572465fb2d...60978174a0aec43747d97e33bb1827192998906e
[7.177.0]: https://github.com/ryanmusante/ry-install/compare/7a678f51c7e46f34c6130a80fdce3722dfda197e...32530928c61cae0dd0b1c6440b07f5690d663450
[7.176.0]: https://github.com/ryanmusante/ry-install/compare/7a678f51c7e46f34c6130a80fdce3722dfda197e...32530928c61cae0dd0b1c6440b07f5690d663450
[7.174.0]: https://github.com/ryanmusante/ry-install/compare/238f62b6cc454230b5ddd771ba11d35f76fb4964...60c69755731d5bd98c62540d7e4b004750c77656
[7.173.0]: https://github.com/ryanmusante/ry-install/compare/238f62b6cc454230b5ddd771ba11d35f76fb4964...60c69755731d5bd98c62540d7e4b004750c77656
[7.171.0]: https://github.com/ryanmusante/ry-install/compare/02d653c07ac91c3144a38f583373048ba746b42e...238f62b6cc454230b5ddd771ba11d35f76fb4964
[7.164.0]: https://github.com/ryanmusante/ry-install/compare/087e48e8cd9339f2677150748e83a90f2c79c6ba...1e956c37cc51fc033fc7077ae222ab3a27586eff
[7.163.0]: https://github.com/ryanmusante/ry-install/compare/c2cc4a532c8515c06178f3c5ec7563fc46fe3ec5...087e48e8cd9339f2677150748e83a90f2c79c6ba
[7.162.0]: https://github.com/ryanmusante/ry-install/compare/976924bd776485cc206c61d0a40b5ec29f8ff6de...6e5ca722f3f15d03baa3beaf037370e4c8692bfe
[7.160.0]: https://github.com/ryanmusante/ry-install/compare/37dd7cba4d0ba2445bd04570b4842f3a2823d55c...baae70db5e41e30436255c8ac0465ce33f7f99c5
[7.159.0]: https://github.com/ryanmusante/ry-install/compare/70493934aaddadf9f618333b27183ed6004ac5dd...37dd7cba4d0ba2445bd04570b4842f3a2823d55c
[7.158.0]: https://github.com/ryanmusante/ry-install/compare/5cc77c0cabe95e2d03bc9d4cbf59c16ac4e1f14f...70493934aaddadf9f618333b27183ed6004ac5dd
[7.157.0]: https://github.com/ryanmusante/ry-install/compare/5cc77c0cabe95e2d03bc9d4cbf59c16ac4e1f14f...70493934aaddadf9f618333b27183ed6004ac5dd
[7.156.0]: https://github.com/ryanmusante/ry-install/compare/de10f14c94988cb77c1929caeeae154db45d3dc6...5cc77c0cabe95e2d03bc9d4cbf59c16ac4e1f14f
[7.154.0]: https://github.com/ryanmusante/ry-install/compare/dd2be37a14c937172284fc364431f262b0c4c410...fc8c7957eb534acb4097b303f850b3259028703d
[7.148.0]: https://github.com/ryanmusante/ry-install/compare/5c43d7b7699bf5f7742a2b156b24923e5dd09873...e03eef5f3abc3d0e02d1bbda0183b9bb887048f6
[7.140.0]: https://github.com/ryanmusante/ry-install/compare/f5575fb25ab897bedda50bfdf7e8162ee147be82...7d08b80fe5b60a684a510f7e436a5717edf161e9
[7.137.0]: https://github.com/ryanmusante/ry-install/compare/45eba7f358e84e75d1b4ef3a9c2c17fb70f3dd65...cbe5e397b3c0612d2f40311e60c67dd23c7d0204
[7.135.1]: https://github.com/ryanmusante/ry-install/compare/acdc05b7bb56ecbde0e2d2caa2f2718c9e0a50d6...105c154148af8ee9dbbc9f31d4891f6cc6e81502
[7.134.0]: https://github.com/ryanmusante/ry-install/compare/53a6919e9a5936f8681ee5f86f273f1f58b4c238...acdc05b7bb56ecbde0e2d2caa2f2718c9e0a50d6
[7.128.0]: https://github.com/ryanmusante/ry-install/compare/e0003d4da2aa1e5d72c1b87bf754d22643cd540b...21fcfdc5b0ef3fcbcde33ff947c950064ee74b3f
[7.125.0]: https://github.com/ryanmusante/ry-install/compare/191496eca12f8bf9ab6e16e24db5cd2747005e02...d3e7302c6efa8cd49de2d7e10e5f819abd81edb8
[7.123.0]: https://github.com/ryanmusante/ry-install/compare/a23772cf3f2813528a996a9a8e72b820bbd77a71...191496eca12f8bf9ab6e16e24db5cd2747005e02
[7.118.0]: https://github.com/ryanmusante/ry-install/compare/f63af551f4e4e9e26e294a73a0350c520d5d5d4e...83d9e18eb8e5cdea18d7cc6c136a916af14009de
[7.107.0]: https://github.com/ryanmusante/ry-install/compare/22ff2eed4ab59eaa181588891c85234a2ed98d80...33a203aa6d6eb48a2431dd9a88ef05fe71934f44
[7.99.1]: https://github.com/ryanmusante/ry-install/tree/6658f0f484753b6d701c3f51ff809ae366c35377
