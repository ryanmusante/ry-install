# Changelog

[README](README.md) · [Installation and recovery guide](README.pdf) · [Unreleased changes](#unreleased) · [Latest release](#73130---2026-12-30) · [First recorded release](#7991---2026-07-10)

Use the [current installation instructions](README.md#quick-start) for a new
deployment. The entries below describe the behavior of each release, including
settings that changed again later.

## Release index

| Month | Releases | Entries | Changes to look for |
|---|---|---:|---|
| December 2026 | [7.313.0](#73130---2026-12-30) to [7.305.0](#73050---2026-12-01) | 8 | [Kernel repair](#kernel-images-and-boot-entries), [root layouts](#73100---2026-12-09) and [original backups](#73090---2026-12-05) |
| November 2026 | [7.304.0](#73040---2026-11-26) to [7.260.0](#72600---2026-11-04) | 17 | [Sudo credentials](#72680---2026-11-14) and [ESP location](#72600---2026-11-04) |
| October 2026 | [7.258.0](#72580---2026-10-29) to [7.220.0](#72200---2026-10-03) | 27 | [Vulkan packages](#72571---2026-10-28) and [initramfs hooks](#72340---2026-10-09) |
| September 2026 | [7.219.0](#72190---2026-09-26) to [7.196.0](#71960---2026-09-05) | 18 | [Boot warnings](#72110---2026-09-21) and [log keys](#72070---2026-09-20) |
| August 2026 | [7.195.0](#71950---2026-08-29) to [7.154.0](#71540---2026-08-04) | 19 | [Separate verifier](#71770---2026-08-20) and [ICMPv6 support](#71590---2026-08-08) |
| July 2026 | [7.148.0](#71480---2026-07-31) to [7.99.1](#7991---2026-07-10) | 11 | [DNS policy](#71480---2026-07-31), [UFW handoff](#71180---2026-07-18) and [initial profile](#7991---2026-07-10) |

Version headings link to GitHub comparisons. The first recorded release links
to its source tree. Entries use `MAJOR.MINOR.PATCH` and follow
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

History before 7.308.0 is condensed. Some versions have no separate entry.
7.99.1 covers all changes through that release. Versions published together
share the next published release’s date and comparison link. The base commit
of a comparison can differ from the previous listed release.

**Release dates.** The linked GitHub commits for [7.257.0](#72570---2026-10-27) and
[7.107.0](#71070---2026-07-15) are dated one day after their release headings.

## [Unreleased]

Documentation only. The installer remains at 7.313.0.

### Added

- Add a pre-reboot checklist covering mounts, boot entries and kernel images.
- Link common tasks and release topics from the README and monthly index.
- Show how to capture the installer’s exit code separately from the sudo check.
- Add a [running-system recovery path](README.md#boot-failure) and checks for
  the EFI partition, boot loader and active firewall.

### Changed

- Redesign the [print guide](README.pdf) with vector diagrams, bookmarks and
  page references for installation and recovery.
- Separate read-only checks from deployment and distinguish boot files that
  trigger an initramfs rebuild from those that only regenerate entries.
- Group longer release notes by task and document shared publication dates.

### Fixed

- Correct the [BIOS reference](README.md#bios) link and distinguish displayed
  STAPM selections from stored values on GTRPRPI1001C.
- Clarify dependencies, service packages, startup failures and the scope of
  root, module and disk-space checks.
- Explain the effect of missing `modules.dep.bin` files, incomplete pacman
  records and a competing package manager on kernel repair.
- Distinguish live-media commands from commands inside the installed system.
  Confirm the missing library’s provider before repair and avoid broad overwrites.
- Document when an upgrade skips Finalize, how optional indexes and cache
  cleanup work and which changes wait for reboot.
- Explain how the firewall replaces existing tables and why a package
  reinstall can preserve a locally modified configuration during [rollback](README.md#uninstall).
- Clarify shared generator changes for LE Audio, IPv6 rules and managed files.

## [7.313.0] - 2026-12-30

This release detects interrupted package replacements, checks that the installed
kernel matches the boot files and reports missing images. If the rebuild ends
with exit `4`, [repair the boot files](README.md#boot-failure) before rebooting.

[Boot checks](#kernel-images-and-boot-entries) · [Package transactions](#filesystems-and-package-transactions) · [Backups](#interruptions-backups-and-recovery) · [Services](#services-and-live-settings) · [Startup checks](#configuration-and-startup-checks) · [Terminal output](#sudo-and-terminal-output)

### Added

- Warn before the upgrade if pacman's last transaction never finished, as after
  a power loss, and name the packages it left out with the command for them.
- Name `sudo eac-setup` as a manual step when a rebuild leaves
  `linux-cachyos-eac` without its boot entry.
- Say after `--install-file /etc/kernel/cmdline` that a UKI set up with
  `default_uki=` in a mkinitcpio preset keeps its old command line until
  `mkinitcpio -P` runs.
- Add an [installation and recovery guide](README.pdf) in place of the PDF copy
  of the README.
- Give the guide a diagram of the checks and rebuild paths for single boot-file
  updates.
- Give the guide a recovery table for failed or skipped upgrades, including the
  case where no pre-upgrade snapshot exists.

### Changed

#### Profile settings and operator messages

- Accept `:`, `/`, `@`, `+` and `%` in `KERNEL_PARAMS`, as in
  `usbcore.quirks=0bda:8153:k`.
- Fit the run summary to terminals of 64 to 94 columns.
- Print the reason for a usage error below the help text, where a short
  terminal still shows it.
- Report the regulatory domain as requested, not as set, because the kernel or
  the Wi-Fi driver can ignore the request.
- Count the dependencies that go with the removed packages in the summary, and
  document that they and their configuration files go.
- Suggest the `realtime` group only to users who do not already have realtime
  priority through the `audio` group.
- Point the summary row of a failed sudo, dependency, disk or configuration
  check to the `[ERR]` line above it.
- Say that the run refuses also without a root UUID, on another CPU and with
  systemd older than 250, and shorten the refusal of a Btrfs subvolume root.
- Say `not run` and why for more steps that never started, and log time
  limits, lapses and skips under matching keys.
- Write sizes and times alike in all messages, such as `2 GiB`, `7200 s` and
  `41m 53s`.
- Give plain reasons, not internal names, in messages, and say in the warnings
  about a failed nftables or udev step after `--install-file` that the file is
  deployed.

#### Installation and recovery documentation

- Ask in the README and the guide to turn off automatic suspend before a first
  run.
- Shorten this changelog to one short entry for each notable change.
- Give the README the same structure, terms and formatting as the READMEs of
  ry-verify and gtr9-postboot-log-analysis.
- Clarify when sudo can prompt, how package conflicts are resolved and how the
  installer and verifier handle session variables.
- Place boot-entry backup and stale-lock checks before recovery commands, and
  explain how to protect the loader configuration and fstab during rollback.
- Keep commands in the running text of the guide on one line, so that they
  copy in one piece.
- Document where a new system file belongs and which lists name a new managed
  file.

### Fixed

#### Kernel images and boot entries

- Reinstall a kernel that a full disk or a power loss left with an empty
  pacman record.
- Print a kernel repair that can be repeated after a failed download, and ask
  for `pacman -U` for kernels that no repository has.
- Exit `4` if systemd-boot is not on the ESP after a rebuild, and start the
  printed repair command with `sudo bootctl install`.
- Exit `4` if a kernel's mkinitcpio preset builds no image, such as an empty
  one, and print the command that replaces it.
- Exit `4` also when `/boot` still holds the previous kernel and
  `kernel-modules-hook` kept its modules.
- Exit `4` also when an installed kernel has lost its module tree, its
  `pkgbase` or its `modules.dep.bin`, and print the command that reinstalls
  it.
- Stop refusing to install (exit `3`) because of a leftover module tree of a
  removed or upgraded kernel.
- Stop advising to reinstall a healthy kernel that is built as a UKI, and say
  that UKIs or `linux-cachyos-eac` alone are not supported.
- Accept an `efi-next-boot` boot entry, as systemd-boot 263 does. One that
  also has a `linux` line ends the run with exit `4`.
- Accept backslashes in the `linux` and `initrd` paths of a boot entry, as
  systemd-boot does.
- Judge units and boot entries by the new systemd when the run itself upgrades
  it.
- Say that no ESP was found when `/boot` links to an ESP that is not mounted.

#### Filesystems and package transactions

- Leave `commit=`, which the kernel would refuse there, out of the fstab row
  of an ext4 mount without a journal, and add none while the disk is not
  attached.
- Install the successor of a package that an interrupted or failed upgrade had
  already removed, or print the command for it.
- Print the command for what a failed package replacement left out.
- Run `pacman -Syu` in every full run, also with an empty `PKGS_ADD`.
- Show the update notice of CachyOS's pacman, which it prints only once.
- Refuse a Btrfs subvolume root also when `findmnt` fails to tell its type or
  its subvolume.
- Exit `3`, not `4`, when the packages to add fit only into the blocks that
  ext4 reserves for root.
- Refuse to run a step while `/tmp` is full, and report `WARN` when it fills
  up during one.
- Show which package makes pacman refuse an upgrade, a replacement or a
  removal.
- Stop treating an unreadable package file as an interrupted transaction.
- Name the reason when package removals are held because the packages to keep
  could not be marked, and report `WARN` when a signal interrupts a removal.

#### Interruptions, backups and recovery

- Count a command that Ctrl-\ ends as failed, and go on with the run.
- Print `DO NOT REBOOT` on the terminal also when stderr has no reader left,
  as after a Ctrl-C that also ends `tee`.
- Print no `DO NOT REBOOT` when a signal arrives just as the pacman lock check
  ends a run, and keep sudo's session markers out of that banner.
- Restore `mkinitcpio.conf` also when another Ctrl-C stops the check for its
  snapshot, and remove temporary files after a further Ctrl-C too.
- Show a `WARN` when no snapshot of `mkinitcpio.conf` could be made, and name
  a lapsed sudo cache that stops its restore.
- Back up a boot file or `/etc/fstab`, or show a `WARN`, even when a single
  `sudo` check fails.
- Remove what a killed run left in `~/ry-install` or in a configuration
  directory that is a symlink.

#### Services and live settings

- Restart systemd-resolved after repairing the mode of a drop-in that it could
  not read, and report `WARN` when it cannot read the drop-in directory.
- Load only the managed sysctl file after `--install-file`, so that other
  settings such as `vm.swappiness` keep their values.
- Report `WARN` after `--install-file` when the kernel lacks a sysctl key.
- Disable UFW again when it was enabled by hand after an earlier install.
- Suggest `systemctl unmask` for a masked `nftables.service` that leaves the
  firewall live only until the reboot, and a reinstall of `nftables` for a
  missing one.
- Say on the terminal when a package removal, mask or enable that failed is
  retried.
- Report `WARN` for the PowerDevil step also when the reload of the user
  manager fails.
- Correct the messages on a refused fstab rewrite, a unit whose state is
  unknown and a `NetworkManager.service` that the run could not enable.

#### Configuration and startup checks

- Print commands that start with `fish` when `ry-install.fish` is not
  executable.
- Name the reason when the lock file cannot be written, for example on a full
  disk.
- Exit `3` when `GPU_DPM_LEVEL` is `perf_determinism`, which this GPU's driver
  refuses.
- Exit `3` when `NM_WIFI_POWERSAVE` is `0`, which `NetworkManager.conf` does
  not accept.
- Exit `3` when the lists of boot files inside the installer disagree after an
  edit.
- Start from a directory with a non-ASCII name in locales such as
  `ja_JP.EUC-JP` on fish before 4.2.
- Ignore functions in your fish configuration that watch a variable such as
  `PATH`, `HOME` or `PWD`, and keep `PATH` as set when `fish_add_path` runs in
  another shell.
- Stop runs from hanging on a FIFO in a kernel's module directory, or on a
  terminal under a umask such as `0277`.
- Compare managed files correctly under a small stack limit, where `wc`
  crashes.

#### Sudo and terminal output

- Keep renewing the sudo credential after a renewal that fails for a moment,
  such as while pacman replaces a library that sudo needs.
- Name sudo's own refusal, not the lecture or a warning about a sudoers file
  that sudo prints first.
- Recognize a lapsed sudo cache also behind a complaint about a sudoers file.
- Show control characters in the help's usage line as `?` too.
- Keep messages readable beside the progress bar in a mosh session.
- Color the labels of argument errors, lock errors and the closing `Log file:`
  line on a terminal, like those of other messages.

#### Troubleshooting and profile documentation

- Say in `--help` and the README that `RY_RUN_TIMEOUT` does not cover queries
  such as `pacman -Q`.
- Document the CPU governor to set for `amd_pstate=passive` and `guided`.
- Correct the FSR 4 example in the README and the guide to version `4.1.1`, as
  `4.0.0` does not run on this GPU.
- Correct the documented boot recovery steps for a lost boot loader or `zlib`,
  an empty preset, a damaged kernel record and a kernel that no repository
  has.
- Correct the uninstall steps to keep `/etc/kernel/cmdline`, which the CachyOS
  installer writes, unless a marker or `WARN` names it.
- Correct the README and the guide on pending restarts, exit `5`, the space
  check, closed terminals, `split_lock_detect=off`, `amd_iommu=off` and the
  keys that `systemd-boot-manager` 26 ignores.
- Correct the guide on discarded boot entries, the search for `.ry.orig` and
  pacman downloads at the time limit.
- Correct the `COMPRESSION` line, the Ctrl-C note for detached runs and six
  page links in the guide.

## [7.312.0] - 2026-12-22

This release checks package space and pacman locks earlier. The installer waits
for an active, enabled nftables replacement before masking UFW.

### Added

- Require `sh`, `pacman-conf` and, except on Btrfs, disk space for the missing
  packages and their downloads (exit `3`).
- Log lapsed, interrupted and timed-out steps under keys of their own.

### Fixed

#### Package and kernel recovery

- Rerun or repair pacman steps that a signal or a full disk left incomplete,
  and report what a failed one changed.
- Refuse `--install-file` of a boot file while a pacman lock exists (exit
  `3`), and boot image builds while a package manager is at work (exit `4`).
- Exit `4` if a kernel lacks its `modules.dep`, preset, current image or boot
  entry after a rebuild, unless it is built as a UKI.
- Read boot entries as systemd-boot does and report `FAIL` for a malformed
  one, which it drops, such as an empty one. The installer then exits `4`.
- Stop a run from losing all boot entries in locales such as `ja_JP.EUC-JP`.
  Manual kernel upgrades there need `LC_ALL=C.UTF-8`.
- Print `DO NOT REBOOT` also when a signal ends a run between a failed pacman
  hook and the boot rebuild.
- Cover a half-installed kernel, a lost `loader.conf` and a lost
  `/boot/loader/entries` in the recovery hints.
- Print boot repair commands that also work from any directory and in locales
  such as `ja_JP.EUC-JP`.
- Advise removing the pacman lock only when no package manager, such as
  Shelly, holds it.
- Resolve more package conflicts. A `mesa-git` that other packages need now
  gives way to the repository packages.
- Read installed packages correctly when only root can read `pacman.conf`.
- Mark only members of `PKGS_ADD` as explicitly installed, and report `WARN`
  when that fails.

#### Backups and configuration

- Keep backups of original files intact, name the one to restore and remove
  temporary files when a run is cut off.
- Stop damaging `/etc/fstab` rows that are not valid UTF-8, and refuse the
  rewrite when the original cannot be verified.
- Refuse `ENV_VARS` values with invalid UTF-8, noncharacters or some
  private-use characters and, on fish 3, invalid home paths (exit `3`).
- Correct a comment in `60-ry-modules.conf`. With `BLACKLIST_AMDXDNA=true` the
  file reads `MISMATCH` until redeployed.
- Make `--install-file` deploy the path you name when several managed ones
  link to one file. Naming that file exits `2`.
- Hold user files in a home directory below `/boot` to mode `0600` too.
- Correct the uninstall steps to keep files the rebuild needs and to check
  backups on hosts first deployed before 7.309.0.

#### Startup and live services

- Check the network as root without your shell's proxy (exit `3` if root has
  no way out), and accept an HTTP error as an answer.
- Ignore your functions and aliases named like a fish builtin. A custom `exit`
  could let a refused run go on and end with exit `0`.
- Report more restarts and reloads that failed or never ran, and repeat them
  when the same `--install-file` runs again.
- End the run on a Ctrl-C typed during a sudo check, and let a `nohup` run
  outlive its terminal.
- Name a missing coreutils program (exit `3`), an unsupported fish version or
  a missing `systemctl` without fish errors.
- Accept a `NOPASSWD` sudo rule beside a password rule, without a prompt or a
  terminal.
- Stop false errors from an inaccessible start directory, another run that is
  ending or a `/boot` symlink to the ESP.
- Defer the NetworkManager restart when any path of a multipath default route
  uses Wi-Fi.
- Find your session bus without a usable `XDG_RUNTIME_DIR`, as after `su -
  user`.
- Say what a masked or disabled unit does at the next boot, and suggest a
  command that works for it.

#### Diagnostics and documentation

- Give the reason for more steps that did not run or finish, and report `WARN`
  for a file left with a wrong mode or no backup.
- Fix missing summary rows in GB18030 and GBK locales, cut-off package lists
  and progress bars left behind by a resize.
- Keep JSONL logs valid after a signal, on a full disk and in every locale,
  with Gregorian dates.
- Correct the README on exit codes, signals, timeouts, `SDBOOT_DEFAULT_ENTRY`,
  fallback entries, `cpu_temp` and the CPPC floor.
- Document how to add or drop a managed file, and that the 85 W BIOS limits
  are the profile's own choice.

### Security

- Mask `ufw.service` only once the nftables ruleset is live and
  `nftables.service` enabled. Otherwise report `WARN`, even without an active
  UFW.
- Treat a dormant `inet filter` table as no firewall. The installer reloads
  it, and the verifier reports `FAIL` or drift.
- Refuse log and backup directories in `~/ry-install` that another user owns
  or has linked there (exit `3`).

## [7.311.0] - 2026-12-16

This release improves recovery after interruption. An unchanged file can still
trigger a pending restart during `--install-file`.

### Added

- Log steps that did not run, kept backups, superseded lock claims and held
  package removals under keys of their own.

### Changed

- Correct the ICMPv6 comment in `nftables.conf`. The verifier reports
  `MISMATCH` until the file is redeployed.
- Document that `amd_pstate=passive` or `guided` needs `amd-pstate` as the
  verifier's `EXPECTED_SCALING_DRIVER`.
- Clarify what the lock covers, which updates skip `mkinitcpio -P` and when no
  saved boot entry matches.

### Fixed

#### Boot layout and input validation

- Hold `mkinitcpio.conf` back when its write before `pacman -Syu` failed, also
  if the file was missing or could not be copied first.
- Ignore exported ESP overrides such as `SYSTEMD_ESP_PATH`, which let a wrong
  directory pass as the ESP.
- Exit `3` on a device-mapper or md RAID root also when `realpath` is missing
  or fails, or its `/dev/mapper` node is no symlink.
- Exit `3` on `ENV_VARS` values that are empty or hold quotes, backslashes,
  `$` or blanks at either end, or on control characters there or in
  `SYSCTL_VALUES`.
- Exit `1` when another fish file runs the script through `eval`, or a FIFO
  feeds it under a very low `fish_read_limit`.
- Stop an inherited `SYSTEMD_COLORS=1` or a trailing space in `HOME` from
  breaking a run.

#### Package actions, backups and service restarts

- Keep the oldest backup of a file, with a `WARN`, when its copy to `.ry.orig`
  fails.
- Stop treating a failed package download as an interrupted transaction.
- Hold package removals with a `WARN` until the packages to keep can be marked
  as explicitly installed.
- Catch up on a restart that an earlier run still owes when `--install-file`
  is given an unchanged file.
- Spare other runs' temporary files at exit until they are 10 minutes old, and
  stop renewing sudo once a killed run is gone.
- Wait at most 5 s, not 90 s per step, for a systemd user manager that has no
  bus socket and does not answer.

#### Status messages and recovery instructions

- Report `PASS-WITH-WARNINGS`, not `PASS`, after a preflight warning on disk
  space, tools or kernel modules.
- Give the real cause when a step never ran, a boot entry fails its check or a
  package removal is skipped.
- Correct the advice in the log and `DO NOT REBOOT` banner of a failed run,
  and after a failed udev rule check.
- Correct the counts in the run summary and the progress bar of an aborted
  run.
- Print sudo's own reason, such as a user missing from sudoers, when no
  terminal can take a password.
- Keep sudo's session markers (OSC 3008) from reaching the terminal.
- Say in messages and the README that `/boot` may be a symlink to the ESP's
  mount point.
- Explain after which signals a run cleans up, and that a `kill` waits for the
  running command.
- Correct the recovery steps for a symlinked `/boot` and the uninstall steps
  for kept packages and pre-7.309.0 backups.

### Security

- Ignore functions and aliases named `sudo`, `seq` or `isatty` in the user's
  fish configuration.
- Exit `3` when `~/ry-install` belongs to another user or is a link that
  another user owns.

## [7.310.0] - 2026-12-09

Check the [root layout](README.md#root-layout) before upgrading. The installer
now refuses layouts that the profile cannot mount on its own.

### Added

- Exit `3` on a Btrfs subvolume root (the CachyOS installer's layout) and on a
  ZFS, device-mapper (LUKS, LVM) or md RAID root.

### Changed

- Correct comments in `99-ry-perf.rules` and `nftables.conf`. The verifier
  reports `MISMATCH` until both are redeployed.
- Warn in the README that `sdboot-manage gen`, run also by kernel upgrades,
  deletes hand-added boot entries.
- Clarify how the fallback entry boots, what a timeout kills and that the
  install disables UFW.

### Fixed

#### Package selection and file handling

- Name only missing packages in `pacman -Syu`, so that `IgnorePkg` holds and
  newer local builds stay.
- Accept a symlinked `/etc/fstab` that needs no rewrite, and keep the file's
  POSIX ACL when rewriting it.
- Exit `3` unless `NM_WIFI_BACKEND`, `NM_LOG_LEVEL` and
  `NM_DISPATCHER_LOGLEVELMAX` are one word and `LOGIND_IGNORE_KEYS` all
  letters.
- Exit `1` on a sourced or piped run whatever language fish is set to, and on
  a script read from a FIFO.
- Stop hanging on a FIFO at a managed path, in the lock directory or at
  `~/ry-install/pending-apply`.
- Exit `3`, not `5`, when the lock directory is a symlink. The message gives
  the command that removes it.
- Report `WARN` when the first rewrite of a boot file or `/etc/fstab` leaves
  no copy of the original.

#### Run diagnostics and recovery

- Correct the hints on which file holds the boot options under
  `systemd-boot-manager` 22 and later.
- Report a boot rebuild step or a network ping that never ran as not run, not
  as failed.
- Stop ending background jobs that `config.fish` started. `pkill` is no longer
  expected.
- Give the real reason when a sudo password fails, the log directory is not
  writable or `/boot` is an XBOOTLDR partition.
- Keep a newline or invalid bytes in the script's path, a setting or an
  argument from garbling messages and the log.
- Stop the progress bar from overwriting the last line, and show the
  percentage reached when a run aborts.
- Correct the uninstall steps for the `plymouth` hook and for the packages
  that the install removed.

### Security

- Add `sudo ufw enable` to the uninstall steps for hosts where UFW was the
  firewall before ry-install.

## [7.309.0] - 2026-12-05

This release adds original copies and absence markers for recovery. If you
installed an earlier version, [inspect the backups](README.md#uninstall)
before relying on them.

### Added

- Keep a write-once `.ry.orig` copy of each boot file and `/etc/fstab`, or a
  `.ry.absent` marker for a boot file that did not exist.
- Note after `--install-file /etc/kernel/cmdline` that `systemd-boot-manager`
  before 22 uses `LINUX_OPTIONS` instead.
- Add SPDX license and copyright lines to the script.

### Changed

- Flush each deployed file to disk before it replaces the old one, or fail the
  write. `sync` is now a required tool.
- Send a timed-out pacman `SIGINT` to end its package and free its lock, then
  its sudo `SIGKILL` after 600 s. Other commands get `SIGTERM` and 10 s.
- Skip the `-Syyu` retry when a failed or timed-out pacman still holds its
  lock.
- Rebuild only the boot entries, without `mkinitcpio -P`, after
  `--install-file /etc/sdboot-manage.conf`.
- Name `cpupower`, `bluez` and `[multilib]` among the requirements in the
  README.

### Fixed

- Take over the lock claim of a killed run, which blocked every later run.
- Write each backup copy whole or not at all, so that a copy cut short by a
  full disk never replaces a good one.
- Exit `3`, not `5`, when the lock cannot be created on a full disk, over
  quota or for lack of permission.
- Report `WARN` when `--install-file` restarts `nftables.service` or
  `cpupower.service` but the unit is not enabled for the next boot.

## [7.308.0] - 2026-12-03

### Changed

- Match the version of ry-verify 7.308.0. The script is unchanged.

## [7.307.0] - 2026-12-03

### Changed

- Use `~/src` as the clone directory in the README's Quick Start.

## [7.305.0] - 2026-12-01

### Changed

- Suggest `pacman -Syu procps-ng` without `--needed` when `sysctl` is missing.
- Point to cachyos.org/blog instead of the wiki for the news review after an
  upgrade.

### Removed

- Drop the manual step for the `i2c` group when `ddcutil` is installed.

## [7.304.0] - 2026-11-26

### Changed

- Drop "e.g." from the time sync `WARN` and the root UUID error.

## [7.303.0] - 2026-11-25

### Fixed

- Warn that the regulatory domain is not applied when `iw` is missing, also
  after `--install-file`.

## [7.302.0] - 2026-11-21

### Changed

- Skip the 3 s wait after a NetworkManager restart that failed or that sudo
  refused.

## [7.300.0] - 2026-11-20

### Changed

- Reword the messages about output capture, the fstab rewrite and an oversized
  `RY_RUN_TIMEOUT`.

## [7.276.0] - 2026-11-20

### Fixed

- Refuse every lock directory that is a symlink and name the symlink as the
  reason.

## [7.275.0] - 2026-11-19

### Changed

- Word all refusals the same way, with "refusing to".

## [7.274.0] - 2026-11-19

### Added

- Refuse to deploy when a boot-critical path is not a managed file.

### Changed

- Group the sections of `--help` and spell out abbreviations in messages.

## [7.273.0] - 2026-11-19

### Changed

- Drop the period at the end of messages.

## [7.272.0] - 2026-11-18

### Fixed

- Skip the package removal when sudo refuses to mark `PKGS_ADD` as explicitly
  installed.
- Skip the start of already enabled units when sudo refuses the enable step.

## [7.271.0] - 2026-11-18

### Fixed

- Report package steps, service steps and reverts as not run when sudo refuses
  them.
- Name the lapsed sudo cache when it stops a file write or the boot sanity
  check.

## [7.270.0] - 2026-11-17

### Changed

- Log steps that sudo refused under keys of their own.

### Fixed

- Report `sysctl`, `nft -c` and `udevadm verify` as not run when sudo refuses
  them after `--install-file`.

## [7.269.0] - 2026-11-16

### Fixed

- Prompt once instead of exiting `3` when the sudoers setting `verifypw` lets
  `sudo -v` skip authentication.

## [7.268.0] - 2026-11-14

### Fixed

- Exit `3` when the sudo credential is tied to the parent process
  (`timestamp_type=ppid`).

## [7.267.0] - 2026-11-14

### Fixed

- Report a backup, restore, rebuild step, restart or udev call as not run when
  sudo refuses it.
- Report the pacman cache trim as cut short when sudo refuses its second pass.

## [7.265.0] - 2026-11-11

### Added

- Log the kernel release in every run.

### Changed

- Say in `--help` that the 7200 s minimum timeout also covers database
  commands.

## [7.264.0] - 2026-11-11

### Fixed

- Start normally when the environment sets `fish_read_limit` to a few bytes.

## [7.260.0] - 2026-11-04

### Changed

- Refuse an XBOOTLDR partition and an ESP that is not at `/boot`, also for
  `--install-file` of a boot file.
- Raise the pinned `fish_read_limit` from 100 MiB to 1 GiB.

### Fixed

- Restore a boot file that cannot be read back and report `FAIL`.
- Fail the boot sanity check on a `linux` boot entry without an `initrd` line.
- Report a failed unit start, enable or mask as failed even when the sudo
  cache lapses at that moment.
- Report a NetworkManager restart or pacman cache trim as not run when sudo
  refuses it.

## [7.258.0] - 2026-10-29

### Fixed

- Exit `3` early when `$BOOT` cannot be resolved or `/boot` is not VFAT.
- Fail the boot sanity check on an empty kernel or an `initrd` that is not a
  regular file.
- Install only those members of `EXPECTED_VULKAN_PKGS` that are missing.
- Mask and stop a `MASK` unit that was removed while running, and start a
  stopped `NetworkManager.service`.
- Retry a package removal that a dependent package blocked, and treat a pacman
  run stopped by a hook as one that changed nothing.
- Give no verdict on a udev rule when sudo refuses `udevadm verify`.
- Show the exit status of a failed boot step and log failed masks and enables
  under keys of their own.
- Pin `fish_read_limit` to 100 MiB.

## [7.257.1] - 2026-10-28

### Added

- Install `EXPECTED_VULKAN_PKGS` with the system upgrade and replace a
  conflicting `-git` or `-bin` build.
- Refuse to run when a package is in both `EXPECTED_VULKAN_PKGS` and
  `PKGS_DEL`.

## [7.257.0] - 2026-10-27

### Added

- Add a manual step to review the news after an upgrade that changed packages.
- Log a failed restart, reload, cache trim or index refresh under a key of its
  own.

### Fixed

- Say in the `DO NOT REBOOT` banner to remove the `db.lck` that a dead pacman
  left behind.
- Keep the restored `mkinitcpio.conf` in place when the write ahead of the
  upgrade failed.
- Report `FAIL` for the fstab step when `/etc/fstab` cannot be scanned.
- Stop failing the boot sanity check on a kernel or `initrd` file name that
  ends in `..`.
- Show a `WARN` on the terminal when a `.ry.bak` copy fails.
- Name the lapsed sudo cache when it stops a file write before the temporary
  copy is made.

## [7.256.0] - 2026-10-24

### Added

- Add the managed file `wireplumber.conf.d/51-ry-bluez-roles.conf`, which sets
  `bluez5.roles` from `WP_BLUEZ_ROLES` without HFP or HSP roles.
- Refuse `WP_BLUEZ_ROLES` entries that are not PipeWire role names.
- Restart a running WirePlumber when `51-ry-bluez-roles.conf` changes. A
  restart that fails after `--install-file` stays pending.

## [7.255.0] - 2026-10-21

### Fixed

- Restore `mkinitcpio.conf` when the write ahead of the upgrade fails, but not
  on a signal before that write or after the upgrade.
- Check the dependencies and the ESP before `--install-file` writes a boot
  file.
- Use the passwd entry for a `HOME` with a control character, exit `3` if that
  has one too and read a `HOME` under `/etc` or `/boot` without sudo.
- List boot entries in the sanity check the way systemd-boot does.
- Set the owner of a managed system file back to `root:root`.
- Stop a masked unit that is still activating and show a `WARN` in the summary
  for a missing `EXPECTED_SERVICES` unit.
- Print a single error when sudo is not cached and there is no terminal for a
  prompt.
- Report an upgrade retry, package replacement, explicit-install mark or index
  refresh as not run when sudo refuses it.
- Leave no `.claim` file behind when the lock is released, and count each
  failure once in the log footer.

## [7.254.0] - 2026-10-20

### Fixed

- Print `DO NOT REBOOT` on a signal between a pacman run that failed midway
  and the boot rebuild, with `bootctl --graceful update` in its steps.
- Use the passwd entry for a relative `HOME`, and exit `3` if that is relative
  too or if a setting ends in a newline.
- Stop exiting `5` when another run releases the lock during the check, and
  clear the setgid bit of the lock directory.
- Exit `2` for `-h` or `-v` with a trailing newline, and escape control
  characters and raw bytes in argument errors.
- Rewrite `/etc/fstab` despite a parse error that it already had.
- Leave an unchanged `mkinitcpio.conf` alone when the upgrade fails.
- Report `FAIL` for a mask retry that a lapsed sudo cache stopped, and "not
  run" for an `nft -c` or `udevadm verify` that could not run.
- Point to the clock or a TLS proxy when the network check fails on TLS.
- Skip the cpupower restart after `--install-file` when `cpupower.service` is
  not installed.
- Leave no scroll region set on the terminal when a signal arrives while the
  progress bar starts.

## [7.252.0] - 2026-10-19

### Added

- Log a passed root UUID check.

### Changed

- Name the value of `HOME` in the error when it is empty or not a directory.

### Fixed

- Print `DO NOT REBOOT` when a signal lands during a package removal or a
  restore.
- Refresh the systemd-boot EFI binary with `bootctl --graceful update` and
  fail on its errors.
- Stop naming `sdboot-manage gen` in the `DO NOT REBOOT` banner when `/boot`
  is only assumed to be the ESP.
- Report the firewall as unverified when UFW is masked and the sudo cache has
  lapsed.
- Rewrite `/etc/fstab` despite errors that it already had.
- Report `FAIL` for a file when the sudo cache lapses before it is moved into
  place.

## [7.251.0] - 2026-10-18

### Added

- Log a passed hardware check.
- Log each restart that is dropped from the pending list.

### Fixed

- Print `DO NOT REBOOT` when a signal lands during a pacman transaction, a
  failure report or a revert.
- Keep the exit code when a signal lands in an early exit before the main
  signal handler is set up.
- Report `WARN` when a lapsed sudo cache blocks a pending `systemd-resolved`
  restart.

### Security

- Never take the root UUID for the kernel command line from a fish universal
  variable.

## [7.250.0] - 2026-10-18

### Fixed

- Print `DO NOT REBOOT` when a signal follows a failed package, boot file or
  revert step or cuts the banner short.
- Say in the `DO NOT REBOOT` banner to check the ESP and rerun when `/boot` is
  only assumed to be the ESP.
- Keep the exit code when a second signal arrives at startup or a signal lands
  in the last step of an early exit.
- Replace a managed symlink and restart `systemd-resolved` also when only root
  can enter the file's directory.
- Start the log early, and on an early exit or a signal remove only the empty
  directories that the run itself created.
- Create `~/ry-install/backups` only with the first `.ry.bak` copy.

### Security

- Exit `3` when a fish universal variable is named like an internal one or
  fish's `regex-easyesc` feature is off.
- Erase internal state inherited from the environment or `config.fish`, and
  ignore job control and `IFS` set in `config.fish`.
- Run no user function in place of the script's own cleanup on an early exit
  or a signal.

## [7.249.0] - 2026-10-17

### Fixed

- Print `DO NOT REBOOT` and its steps once, in the closing banner, after a
  boot-critical `--install-file` failure.

## [7.248.0] - 2026-10-17

### Added

- Add the Keychron Q0 HE (`0x3434/0x0b00`) to
  `SDL_GAMECONTROLLER_IGNORE_DEVICES`.
- Have libinput ignore the Xbox Wireless Controller through a rule in
  `99-ry-perf.rules`.

## [7.247.0] - 2026-10-15

### Added

- Refuse `MKINITCPIO_MODULES` and `MKINITCPIO_HOOKS` entries with invalid
  characters.

### Fixed

- Hold back the package that causes a dependency conflict and run the upgrade
  again.
- Keep an existing `~/ry-install/backups` on an early exit.
- Log a summary or banner that could not be printed.

## [7.246.0] - 2026-10-15

### Fixed

- Leave a missing package with a conflicting dependency to the replacement
  step after the upgrade.
- Report `WARN` when an upgrade or package replacement succeeds but its hooks
  log errors.
- Show the package conflict lines of a failed pacman call.

## [7.245.0] - 2026-10-14

### Changed

- Rename the log key `TIMEOUT_LONGOP_CAP` to `TIMEOUT_LONGOP_FLOOR`.

### Removed

- Drop the `SIGPIPE` handler.

### Fixed

- Check the disk space before `--install-file` writes `mkinitcpio.conf` or
  `sdboot-manage.conf` and exit `3` when it is short.
- Exit `3` when `sudo -v` succeeds but `sudo -n` still cannot be used.
- Stop a masked unit that is still running.
- Keep a `systemd-resolved` restart that an interrupted run left pending, and
  drop pending restarts from an earlier boot.
- Check again which packages to hold back before the `pacman -Syyu` retry.
- Write the log footer even when a signal arrives, and remove `~/ry-install`
  on an early exit only if the run created it.
- Log a failed write to stderr only once.

## [7.243.0] - 2026-10-14

### Added

- Check the kernel and `initrd` lines of each `linux` entry in the boot sanity
  check.

### Changed

- Stop writing to the terminal after a write to stderr fails.

### Fixed

- Print `DO NOT REBOOT` on a signal during the boot rebuild. After
  `--install-file`, the banner names exit `4` and the call to rerun.
- Print a `SECURITY` warning that names the fix when UFW is masked and
  nftables is down, and name a lapsed sudo cache that stops `nft -c`.
- Restore the original `mkinitcpio.conf` when a pacman lock stops the upgrade.
- Exit `3` when `sudo -v` caches nothing (`timestamp_timeout=0`).
- Replace several `commit=` options in an fstab row with one `commit=10`.
- Keep a NetworkManager restart pending when the run defers it over Wi-Fi.
- Never write a backup into a directory at the `.ry.bak` path, and report
  `WARN` when a file's mode cannot be repaired.

### Security

- Pin `TMPDIR` to `/tmp`.

## [7.242.0] - 2026-10-13

### Fixed

- Recognize hook errors of a package removal and the error lines of a failed
  pacman run in any locale.

## [7.241.0] - 2026-10-10

### Fixed

- Report a timeout of `nft -c` after `--install-file` as a timeout.

## [7.240.0] - 2026-10-09

### Changed

- Name the failing units when a mask or enable step reads `FAIL`.

### Fixed

- Replace an installed `-git` or `-bin` build of a `PKGS_ADD` package after
  the upgrade.
- Remove `nolazytime` in the fstab rewrite.
- Report a timeout of `nft -c` before a deploy as a timeout.
- Show the "exists in filesystem" lines of a failed pacman run.

## [7.235.0] - 2026-10-09

### Changed

- Skip the `PKGS_DEL` removal after an earlier package or boot-file failure.

### Fixed

- Install a conflicting `PKGS_ADD` package by itself after `-Syu`, in place of
  the installed one.
- Report `WARN` when a hook or scriptlet fails while `PKGS_DEL` packages are
  removed.
- Show the error lines of a failed command on the terminal.

## [7.234.0] - 2026-10-09

### Fixed

- Refuse a `HOOKS` entry without a build script, and `iommu=off` while
  `BLACKLIST_AMDXDNA` is `false`.
- Restore a file only from the `.ry.bak` that the same run wrote.
- Give the inspection step of the `DO NOT REBOOT` banner with `sudo` and the
  real boot path.
- Refuse a sourced or piped run under any locale.
- Exit `130` instead of `0` on `SIGINT` during startup, and leave no log with
  only a footer after an early signal.
- Exit `1` when `-h` or `-v` cannot write to a full stdout or, under fish 3, a
  closed one.
- Report a `PKGS_DEL` package as held, not as absent, when its `pactree` check
  fails.
- Report `WARN` for a masked unit that does not stop and for an ext4 fstab row
  whose options are only digits.
- Log the verdict even when stderr is gone, and print `Installed` only when
  `--install-file` changed the file.

### Security

- Never write the `.ry.bak` copy through a symlink.

## [7.233.0] - 2026-10-08

### Added

- Record in `~/ry-install/pending-apply` the restarts that a run owes when it
  stops before Finalize.

### Fixed

- Leave the restored `mkinitcpio.conf` in place during configuration after a
  failed `-Syu`.
- Refuse `--install-file` for `mkinitcpio.conf` or `sdboot-manage.conf` when
  `HOOKS` or `MODULES` fail the check.
- Rebuild on every `--install-file` run for a boot file, even if the file is
  unchanged.
- Reclaim a lock from an earlier boot or with a reused PID, and refuse to run
  if its pidfile is unreadable.
- Mark `PKGS_ADD` packages as explicitly installed even if `-Syu` fails, and
  remove `PKGS_DEL` with `-Rn` instead of `-Rns` if that mark fails.
- Check `/boot` and the ESP by the topmost mount that is not `autofs`.
- Report `WARN` for a unit that is enabled but does not start.
- Rewrite a managed file that has bytes after a NUL.
- Let abbreviations such as `--hel` and `--versio` work as root, like `--help`
  and `--version`.

## [7.232.0] - 2026-10-08

### Changed

- Set `text_outline=0` in the MangoHud configuration.

## [7.231.0] - 2026-10-06

### Fixed

- Warn when a lapsed sudo cache prevents a backup.

## [7.229.0] - 2026-10-05

### Changed

- Set `no_small_font` and `alpha=0.8` in the MangoHud configuration and
  comment out `text_outline`.

### Removed

- Remove the WirePlumber soft-mixer rule and its checks.

## [7.225.0] - 2026-10-03

### Changed

- List the accepted directives in match order when the `modprobe.d` check
  fails.

## [7.224.0] - 2026-10-03

### Added

- Stop the run before anything is deployed while a pacman lock exists.

## [7.220.0] - 2026-10-03

### Added

- Add the package `pipewire-jack`.
- Add the environment variable `SDL_GAMECONTROLLER_IGNORE_DEVICES` for the
  Keychron K2 HE and the Link receiver.
- Add a WirePlumber soft-mixer rule.

### Changed

- Leave the Wi-Fi P2P device unmanaged in NetworkManager.

## [7.219.0] - 2026-09-26

### Fixed

- Check `MODULES` against every installed kernel.

## [7.218.0] - 2026-09-26

### Fixed

- Exit `2` when `--install-file` is given more than once.

## [7.217.0] - 2026-09-25

### Changed

- Change the CPU governor from `performance` to `powersave` and keep EPP at
  `performance`.
- Change the environment variable `RADV_PERFTEST` from `nggc` to
  `nggc,nircache`.

### Removed

- Remove the kernel parameter `ttm.pages_limit=20971520`.

## [7.212.1] - 2026-09-21

### Added

- Add the environment variables `RADV_PERFTEST=nggc` and `MANGOHUD_DLSYM=1`.

## [7.211.0] - 2026-09-21

### Changed

- Log the `DO NOT REBOOT` banner and a caught signal before printing them.

### Fixed

- Stop reporting a lapsed sudo cache as a missing backup file.

## [7.210.0] - 2026-09-21

### Fixed

- Refuse `-Vh` and `-hV` like `-V`, as only `-h` and `-v` can be combined.

## [7.209.0] - 2026-09-20

### Changed

- Change the CPU governor back to `performance`.

## [7.208.0] - 2026-09-20

### Changed

- Say in the summary that a boot rebuild was skipped because of an earlier
  failure.

## [7.207.0] - 2026-09-20

### Changed

- End the log keys of failed, skipped and lapsed steps in `_FAIL`, `_SKIP` and
  `_LAPSE`.

### Fixed

- Skip units that systemd reports as `not-found` when masking or enabling.

## [7.206.0] - 2026-09-19

### Changed

- Show the security note as `INFO`, not `WARN`, when `ufw.service` is already
  masked.

### Fixed

- Add `sdboot-manage update` to the rebuild commands in messages.
- List every skipped step in the summary of an aborted run.

## [7.205.0] - 2026-09-17

### Changed

- State in the header of `cpupower-service.conf` that it is read via
  `EnvironmentFile=`.

## [7.204.0] - 2026-09-17

### Added

- Add the kernel parameter `nowatchdog`.

### Changed

- Change the CPU governor from `performance` to `powersave` and keep EPP at
  `performance`.

## [7.203.0] - 2026-09-17

### Added

- Add a header to every managed file except `/etc/kernel/cmdline`.

### Removed

- Remove the comment in `nftables.conf` that invites adding inbound ports.

### Fixed

- Report `WARN` when the `ufw.service` mask is withheld.

## [7.201.0] - 2026-09-13

### Fixed

- Replace a symlinked managed file with a regular file.

## [7.200.0] - 2026-09-08

### Changed

- Disable the connectivity check of NetworkManager.

### Removed

- Stop installing the packages `dmemcg-booster` and
  `plasma-foreground-booster`.

## [7.199.0] - 2026-09-06

### Added

- Add the kernel parameter `ttm.pages_limit=20971520`.

## [7.198.0] - 2026-09-06

### Added

- Add the packages `dmemcg-booster` and `plasma-foreground-booster`.

## [7.196.0] - 2026-09-05

### Security

- Mask `ufw.service` only when the profile also enables `nftables.service`.

## [7.195.0] - 2026-08-29

### Added

- Add the sysctl setting `vm.watermark_scale_factor=125`.

### Changed

- Set the kernel parameter `fsck.mode=force`.
- Change the environment variable `GSK_RENDERER` from `ngl` to `gl`.
- Enable `cpu_stats` in the MangoHud configuration.

### Removed

- Remove the environment variable `PROTON_FSR4_INDICATOR=1`.

## [7.190.0] - 2026-08-25

### Changed

- Move `ry-verify.fish` to a repository of its own.

## [7.185.1] - 2026-08-22

### Fixed

- Exit `3` when `NM_WIFI_POWERSAVE` is not `0`, `1`, `2` or `3`.

## [7.182.1] - 2026-08-22

### Fixed

- Fix the line count check before `/etc/fstab` is replaced, which never ran.

## [7.181.0] - 2026-08-21

### Fixed

- Replace the environment variable `FSR4_WATERMARK` with
  `PROTON_FSR4_INDICATOR=1`.

## [7.177.0] - 2026-08-20

### Changed

- Move `--verify` and `--check` from `ry-install.fish` to the new script
  `ry-verify.fish`.

## [7.176.0] - 2026-08-20

### Removed

- Stop creating `.ry.orig` copies.

## [7.174.0] - 2026-08-19

### Changed

- Keep `.ry.bak` copies in `~/ry-install/backups`, not beside each file.

## [7.173.0] - 2026-08-19

### Added

- Add the package `cachyos-benchmarker`.

## [7.171.0] - 2026-08-18

### Removed

- Remove the sysctl setting `vm.swappiness=150`.

### Fixed

- Repair the mode of a managed file even if its content is unchanged.

## [7.164.0] - 2026-08-16

### Removed

- Remove the kernel parameter `amd_iommu`.

## [7.163.0] - 2026-08-15

### Added

- Let NetworkManager retry connections without limit
  (`autoconnect-retries-default=0`).
- Add the environment variable `GSK_RENDERER=ngl`.

## [7.162.0] - 2026-08-14

### Changed

- Set the kernel parameter `iommu=pt`.

### Removed

- Stop blacklisting the `amdxdna` module, the driver of the NPU.

## [7.160.0] - 2026-08-08

### Removed

- Remove the kernel parameter `clearcpuid=umip`.

## [7.159.0] - 2026-08-08

### Added

- Accept the basic ICMPv6 types in the nftables ruleset.

## [7.158.0] - 2026-08-06

### Changed

- Change the kernel parameter `fsck.mode` from `force` to `auto`.
- Change the initramfs `COMPRESSION_OPTIONS` from `-1` to `-3`.

## [7.157.0] - 2026-08-06

### Removed

- Remove the sysctl settings `net.core.netdev_budget` and
  `net.core.netdev_budget_usecs`.

## [7.156.0] - 2026-08-06

### Removed

- Remove the environment variable `PROTON_ENABLE_WAYLAND=1`.

## [7.154.0] - 2026-08-04

### Changed

- Replace the environment variable `PROTON_FSR4_UPGRADE` with
  `FSR4_WATERMARK`.

## [7.148.0] - 2026-07-31

### Removed

- Remove the pinned DNS servers, `DNSOverTLS=` and `DNSSEC=`, so each link
  uses its own DNS servers.

## [7.140.0] - 2026-07-26

### Removed

- Remove `-T0` from the initramfs `COMPRESSION_OPTIONS`.

## [7.137.0] - 2026-07-25

### Removed

- Remove the unused `RY_REMOTE_PLAY_PORTS` setting, which could open nftables
  ports.

## [7.135.1] - 2026-07-24

### Fixed

- Fix the `.ry.orig` copy of a replaced file, which was never made.

## [7.134.0] - 2026-07-24

### Fixed

- Show the configuration step under its usual name in the summary of an
  aborted run.

## [7.128.0] - 2026-07-20

### Changed

- Set the CPU governor and EPP to `performance` and the GPU DPM level to
  `high`.

## [7.125.0] - 2026-07-19

### Added

- Pin the DNS servers in `systemd-resolved` and in the `global-dns` section of
  NetworkManager.

## [7.123.0] - 2026-07-19

### Added

- Add the kernel parameter `mt7925e.disable_aspm=1`.
- Add the sysctl setting `kernel.nmi_watchdog=0`.

### Removed

- Remove the environment variable `VKD3D_CONFIG`.

### Fixed

- Replace the environment variable `FSR4_UPGRADE` with `PROTON_FSR4_UPGRADE`.

## [7.118.0] - 2026-07-18

### Changed

- Mask `ufw.service` instead of removing the `ufw` package.
- Withhold the `ufw.service` mask until the nftables ruleset is live.

## [7.107.0] - 2026-07-15

### Changed

- Reclaim the lock only when its process is gone, and stop the run if the
  owner is alive or unclear.

## [7.99.1] - 2026-07-10

### Added

- Add the first profile for the Beelink GTR9 Pro.
- Deploy 17 configuration files atomically.
- Exit `4` after a boot failure and skip the finalizing steps.
- Take a snapshot of `mkinitcpio.conf` and restore it byte for byte if `-Syu`
  fails.
- Replace `/etc/fstab` atomically and only after line count, size and
  `findmnt` checks.
- Run the follow-up step of a file after `--install-file` deploys it.

[Unreleased]: https://github.com/ryanmusante/ry-install/compare/73920cb82df3e505e54d572396bda17351a078f2...HEAD
[7.313.0]: https://github.com/ryanmusante/ry-install/compare/50e93471f2a2e4441f1c730e949d6f58f097c2e4...73920cb82df3e505e54d572396bda17351a078f2
[7.312.0]: https://github.com/ryanmusante/ry-install/compare/484f3d16459c77a0d9546f2469a4f93037932c33...50e93471f2a2e4441f1c730e949d6f58f097c2e4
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
