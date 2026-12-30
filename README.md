# ry-install

**Version 7.313.0** · [Changelog](CHANGELOG.md) · [Installation and recovery guide (PDF)](README.pdf) · [MIT license](LICENSE)

Install a CachyOS gaming profile on the **Beelink GTR9 Pro** with the Ryzen AI Max+ 395 (Strix Halo, gfx1151). [ry-install.fish](ry-install.fish) manages 18 configuration files, upgrades the system, adds and removes packages, changes systemd units and updates `/etc/fstab`. Run [ry-verify](https://github.com/ryanmusante/ry-verify) after rebooting to check the result.

> [!WARNING]
> **A full install runs unattended.** It removes packages and regenerates boot entries. Back up `/boot/loader/entries/*.conf` separately, including custom entries and entries for other operating systems. The installer's [built-in backups](#safety-and-reliability) exclude this directory. **Do not reboot after a boot-critical failure.**

| Task | Where to start |
|---|---|
| Decide whether the profile fits | [Requirements](#requirements) · [Packages](#packages) · [Units](#units) · [BIOS](#bios) |
| Install or update one file | [Quick start](#quick-start) · [Usage](#usage) · [Managed files](#managed-files) · [Install flow](#install-flow) |
| Customize the profile | [Environment overrides](#environment-overrides) · [Embedded values](#embedded-values) · [Tuning notes](#tuning-notes) |
| Investigate or recover | [Exit codes](#exit-codes) · [Interrupted runs](#interrupted-runs) · [Boot failure](#boot-failure) · [Uninstall](#uninstall) |

The [print guide](README.pdf) covers boot file updates, snapshot recovery and rollback. Its last page is a checklist to use before rebooting.

## Quick Start

> [!IMPORTANT]
> **Work from a local console.** This profile disables IPv6 and masks the sleep targets. Loading its [nftables rules](#system) replaces existing firewall tables and can block new SSH connections, forwarded traffic and guest networking. Review those changes first, especially on a remote host.

### Inspect the system

Use fish as your regular user. Run these read-only checks and compare their output with the [requirements](#requirements). The installer has no dry-run mode.

```fish
fish --version
findmnt --target / --output SOURCE,FSTYPE,FSROOT,UUID
findmnt --target /boot --output SOURCE,TARGET,FSTYPE
df -h / /boot
bootctl status
bootctl list
```

Confirm that `/boot` resolves to the intended ESP. A `findmnt --target` result of `/` means the root filesystem is serving that path. Stop if the ESP is missing, the root layout is unsupported or you cannot confirm the boot loader. Check the [firmware settings](#bios) separately.

### Inspect the installer

If you already have the archive, open its extracted directory and skip the clone command. Otherwise, use Git to obtain a fresh copy.

```fish
git clone https://github.com/ryanmusante/ry-install.git ~/src/ry-install && cd ~/src/ry-install
```

Check the version in the directory containing `ry-install.fish`. A fresh clone may be newer than this guide. Use the same release of ry-verify.

```fish
fish ry-install.fish --version
fish ry-install.fish --help
```

For the copy documented here, `--version` prints the following.

```text
v7.313.0
```

### Run the full install

1. Check the [root layout](#root-layout) and free space. Read the [package removals](#packages) and [boot entry policy](#boot-loader-keys). Review [Arch news](https://archlinux.org/news/) and [CachyOS announcements](https://cachyos.org/blog/) for manual upgrade steps.
2. Save the ESP, system and user configuration, package list and current service states separately. Include custom firewall rules and boot entries. Verify that you can read the backup. The installer’s [recovery copies](#safety-and-reliability) cover only five paths.
3. Close other package managers and disable automatic suspend. Keep this terminal open.
4. Cache your sudo credentials. Always start the script as your regular user. The installer runs privileged commands internally.

```fish
# DANGER: This installs the profile, removes packages and regenerates boot entries.
if sudo -v
    fish ry-install.fish
    set -l install_status $status
    printf 'ry-install exit %s\n' $install_status
end
```

### Read the result

Check the `Totals`, `Verdict` and `Next` lines at the end of a full install. The example captures the installer’s exit code immediately. If `sudo -v` fails, the installer never starts and no installer status is printed.

| Verdict | Next action |
|---|---|
| `PASS` or `PASS-WITH-WARNINGS` | Read any warnings and manual steps. Reboot, then run the matching [ry-verify](https://github.com/ryanmusante/ry-verify) release. |
| `PREFLIGHT` | [Identify the failed prerequisite](#diagnose-exit-3) and retry. |
| `FAIL` | Check the failed step and follow `Next`. The [missing kernel modules case](#install-flow) can require a reboot **after a successful boot rebuild**. |
| `FAIL-BOOT-CRITICAL` | **Do not reboot.** Follow [recovery on a running system](#boot-failure) before considering rescue media. |
| No verdict | Look for `[ERR]` messages, the [exit code](#exit-codes) and the [run log](#logs-and-step-results). Startup checks, lock errors and signals can end a run before a summary appears. |

## Requirements

| Requirement | Detail |
|---|---|
| OS | CachyOS (Arch-based) with `[multilib]` enabled and systemd 250 or newer. |
| Boot | Use systemd-boot with Boot Loader Specification (BLS) entries. Mount the EFI system partition (ESP) at `/boot` or link `/boot` to its mount point. XBOOTLDR is unsupported. |
| Kernels | At least one kernel other than `linux-cachyos-eac` needs its own image and boot entry. Unified kernel images (UKIs) alone are unsupported. |
| Root | Use a layout supported by the shipped kernel command line and initramfs. See [Root layout](#root-layout). |
| Disk space | Full installs and `/etc/mkinitcpio.conf` updates exit `3` below 2 GiB free on `/` or 200 MiB on a separate `/boot`. It warns below 5 GiB and 500 MiB, respectively. Allow extra space for packages. |
| Shell | fish 3.6 or newer with `regex-easyesc` enabled (the default). |
| Hardware | Both modes look for `Ryzen AI Max` in the CPU model. An unreadable or mismatched model causes exit `3` unless the [hardware override](#environment-overrides) is set. |
| BIOS | The recorded profile uses three 85 W limits and `TjMax = 90 °C`. Firmware settings are outside installer checks. See [BIOS](#bios). |
| Privileges | Run as a regular user with sudo rights. The installer attempts to renew its cached credential every 30 seconds. |
| Tools | GNU coreutils, GNU `find`, `sh`, `findmnt`, `awk`, `grep`, `cmp`, `curl`, `getent`, `sudo`, `pacman`, `pacman-conf`, `mkinitcpio`, `sdboot-manage`, `bootctl` and `systemctl`. |
| Service packages | ry-install expects `networkmanager`, `cpupower` and `bluez` to be present. It skips a missing unit with a `WARN` and does not add these packages. |

The full install and the four [boot file](#boot) updates run the dependency and systemd version checks. Other file updates have narrower requirements. Missing `modinfo`, `pgrep`, `tput`, `ping`, `realpath`, `ip` or `kill` triggers a dependency warning.

### Root layout

These checks protect the boot files that identify and mount the root filesystem. The table lists which operations exit `3` for each condition.

| Condition | Full install | Single-file update |
|---|---|---|
| Missing or invalid root UUID | Stops | Stops for `/etc/kernel/cmdline`. Other targets get a warning. |
| Btrfs subvolume root, including the standard CachyOS Btrfs subvolume layout | Stops | Stops for `/etc/kernel/cmdline`. |
| ZFS, device-mapper (dm-crypt or LVM), or md RAID root | Stops | Stops for `/etc/kernel/cmdline` or `/etc/mkinitcpio.conf`. |

A successful update of an unrelated file says nothing about boot compatibility. The profile omits `rootflags=subvol=` and the hooks needed to assemble the other layouts.

### Space and credentials

**Package space.** Allow roughly 2 GiB for cached downloads and 7.5 GiB for installed files on a first run with the project’s default CachyOS KDE setup. The actual sizes vary with package versions and the existing installation. If the missing packages and their dependencies do not fit, the run exits `3`. The package estimate applies only to full installs. It is skipped on Btrfs and excludes the updates that `pacman -Syu` installs in the same run. If those do not fit, the run exits `4`.

**Sudo prompts.** If sudo requires a password and none is cached, the installer prompts only when stdin and stderr are both terminals. A missing or failed prompt exits `3`. So does a credential that does not stay cached (`timestamp_timeout=0`) or is tied to the parent process (`timestamp_type=ppid`). Redeploying a [user file](#user) needs no sudo.

**Sleep.** Check Plasma’s idle timeout and turn off automatic suspend before a first run. The installer masks the sleep targets only after the package upgrade. A long sleep can expire the sudo credential. A lapse during a boot-critical step can lead to exit `4`. The actual timeout depends on sudo policy.

## Usage

Run the script from its directory. The examples below use `fish ry-install.fish` so that they also work with a ZIP extraction that lacks the executable bit. If the file is executable, `./ry-install.fish` works too.

| Invocation | Behavior |
|---|---|
| `fish ry-install.fish` | Run all [six phases](#install-flow) unattended. |
| `fish ry-install.fish --install-file <path>` | Redeploy one [managed file](#managed-files). Pass its absolute path. |
| `--help` (`-h`) or `--version` (`-v`) | Print help or the version to stdout before the root check. |

Install results go to stderr. Run the installer as a file. Sourcing it or piping its contents into fish exits `1`. For an install, a positional argument, repeated `--install-file`, relative path or verifier option (`--verify` or `--check`) causes exit `2`.

Use the exact [managed path](#managed-files) when several paths point to one file. If you name a shared target outside the managed list instead, the installer cannot select a unique destination and exits `2`. It also rejects paths that match no destination.

### Single-file updates

The installer regenerates the selected file from its embedded settings. For a user file, fish expands an unquoted `~` to the absolute home directory. Inspect your local changes before replacing the file.

```fish
# DANGER: This replaces the local HUD configuration with the embedded profile.
fish ry-install.fish --install-file ~/.config/MangoHud/MangoHud.conf
```

| Target | After a successful write or comparison |
|---|---|
| `/etc/mkinitcpio.conf` | Run `mkinitcpio -P`, regenerate entries, update systemd-boot and verify the boot files. |
| `/etc/kernel/cmdline`, `/etc/sdboot-manage.conf` or `/boot/loader/loader.conf` | Regenerate entries, update systemd-boot and verify the boot files. These paths skip `mkinitcpio -P`. See [Embedded values](#embedded-values) for UKIs. |
| Other managed files | Run the file's follow-up action when its content changes or a previous action is still pending. Review any warnings even on exit `0`. |

> [!CAUTION]
> All four boot files trigger their rebuild path even if unchanged. A failed dependency, ESP or pacman lock check stops the update before writing (exit `3`). A write or readback error stops it before rebuilding (exit `1`). **Resolve any boot-critical failure (exit `4`) before rebooting.**
>
> Close other package managers for full and single-file installs. Their hooks can build the same images. When another package manager is active, ry-install refuses to start `mkinitcpio -P`. An overlapping transaction invalidates the build. Both cases cause exit `4`.

### Logs and step results

After the installer accepts the arguments, it normally creates a private JSONL log (mode `0600`). The `MODE` prefix is normally `install` or `install-file`. If renaming and the fallback copy both fail, the log keeps the `preflight-` prefix. Help and version requests skip logging. If a log write fails, the terminal warns that the file may be absent or incomplete.

```text
~/ry-install/logs/YYYY-MM-DD/MODE-YYYYMMDD-HHMMSS±ZZZZ-PID.jsonl
```

The final `Log file` message gives this run’s path. Check that the JSONL header’s `version`, `mode` and `argv` describe the expected run, especially after a retry. Missing or incomplete logs cannot establish success. Save the terminal result as well.

The full-install summary has one row per step. Each row has its own result separate from the overall [verdict](#read-the-result).

| Result | Meaning |
|---|---|
| `PASS` | The step completed. |
| `WARN` | A nonfatal issue occurred. The run can still exit `0`. |
| `FAIL` | The step did not complete. |
| `DEFER` | The change takes effect at the next boot. |
| `SKIP` | The step had nothing to do, lacked a precondition, was held or was aborted. |
| `--` | The step does not apply. The `Totals` line counts it as `N/A`. |

## Exit Codes

| Code | Meaning |
|---|---|
| `0` | Success, including runs with only `WARN` rows. |
| `1` | A failed install step, or a single file that could not be written or read back. A sourced or piped run, refused before it reads any option. Help or version output lost to a full or broken stdout. |
| `2` | Invalid arguments or an install attempt as root. Check for a repeated `--install-file` or a path that is relative or not managed. |
| `3` | A prerequisite or configuration check failed. See [Diagnose Exit 3](#diagnose-exit-3). |
| `4` | **Do not reboot** until you resolve the cause. The boot rebuild or its checks failed, or another package manager interfered. In a full install, an earlier package or boot-file failure can also block the rebuild. |
| `5` | The installer could not acquire `~/ry-install/.lock`. Check for a running instance or a failed lock recovery. Follow the `[ERR]` instructions only after confirming that no instance is active. This per-user lock is separate from pacman’s `db.lck`. |
| `128+N` | Signal `N` ended the run. HUP (`129`), INT (`130`), ABRT (`134`) and TERM (`143`) allow cleanup. Other fatal signals, including KILL (`137`) and USR1 (`138`), skip cleanup and warnings. |

A failed single-file write or readback stops the update before the rebuild. For a boot file, resolve the error and verify a successful rebuild before rebooting or upgrading the kernel.

### Diagnose Exit 3

- **Startup.** Check the fish version, `regex-easyesc`, conflicting universal variables, GNU coreutils, `find`, `sh`, `HOME`, `~/ry-install`, `/tmp`, root UUID, root layout, hardware and embedded values.
- **Preflight.** Check the sudo credential, dependencies, systemd, disk space, ESP, pacman lock, network and configuration.

### Interrupted Runs

Cleanup waits until the current command ends. A terminal Ctrl-C reaches that command too, while a `kill` of the ry-install process alone does not. Do not press Ctrl-C while pacman installs packages. Pacman then stops after the current one, and a library that `sudo` and `pacman` need can be missing. The run prints `DO NOT REBOOT` and recovery steps if the signal lands during a pacman transaction or the boot rebuild. It also does so after a package or boot failure that is still open. Ctrl-\ ends only the current command, which then counts as failed, and the run goes on.

Closing the terminal ends the run too, and its last messages reach only the JSONL log. If sudo requires a password, the cached credential ends with the terminal, so the run cannot restore the original `mkinitcpio.conf` after a cut-off upgrade. Check the log and the saved copies before attempting a repair. Resolve any boot-critical failure before rebooting.

A run started with `SIGHUP` ignored, for example through `nohup`, survives terminal closure. If sudo requires a password, closing the terminal ends the cached credential. Later sudo steps do not run and report `sudo cache lapsed`. If a signal ends a run without a terminal, an image build can go on. Check that no build remains active before retrying. See the interrupted-run guidance in the [print guide](README.pdf).

## Environment Overrides

Bypassing the CPU check can deploy unsuitable kernel parameters and initramfs modules. Leave the check enabled unless you have reviewed the profile for that hardware.

| Variable | Effect |
|---|---|
| `RY_RUN_TIMEOUT=<sec>` | Limit per command run through the installer’s `_run` function. The default is `3600`, and `0` disables it. When enabled, the limit is at least `7200` seconds for `pacman`, `mkinitcpio`, `sdboot-manage`, `bootctl`, `paccache`, `updatedb` and `pkgfile`. Queries such as `pacman -Q` are not covered. |
| `RY_INSTALL_SKIP_HARDWARE_CHECK=1` | Warn and continue when the CPU model does not match `EXPECTED_CPU_MATCH` or cannot be read, instead of exiting `3`. |
| `NO_COLOR` | Disable colored output and the pinned progress bar when set to a nonempty value ([no-color.org](https://no-color.org)). `TERM=dumb` disables both too. |

At the limit, pacman gets 600 seconds to finish after `SIGINT`. Other commands get 10 seconds after `SIGTERM`. Invalid timeouts fall back to `3600` seconds. Values above `2147483647` are capped at that number of seconds.

## Managed Files

Files are listed in deployment order. System files get mode `0644` and user files `0600`. `loader.conf` is on the VFAT ESP, whose mount sets its mode.

### Boot

- `/boot/loader/loader.conf` — Boot loader settings `default @saved`, `timeout 0`, `console-mode keep` and `editor no`.
- `/etc/kernel/cmdline` — Kernel command line with `rw root=UUID=<detected>` and the 15 kernel tokens.
- `/etc/sdboot-manage.conf` — The same tokens in `LINUX_OPTIONS`, `LINUX_FALLBACK_OPTIONS="quiet"` and entry management keys.
- `/etc/mkinitcpio.conf` — Initramfs with `amdgpu` in `MODULES` (early KMS), ordered `HOOKS` and `COMPRESSION` `zstd` (`-3`).

### System

- `/etc/systemd/resolved.conf.d/99-cachyos-resolved.conf` — LLMNR and mDNS off.
- `/etc/systemd/logind.conf.d/99-cachyos-logind.conf` — Eight power, suspend, hibernate and reboot keys ignored, long presses included.
- `/etc/systemd/system/NetworkManager-dispatcher.service.d/logging.conf` — Dispatcher logging at `LogLevelMax=notice`.
- `/etc/NetworkManager/conf.d/99-cachyos-nm.conf` — Wi-Fi backend `wpa_supplicant`, power saving off, Wi-Fi P2P device unmanaged, unlimited autoconnect retries, connectivity checking off and log level `WARN`.
- `/etc/iw-regdomain` — Regulatory domain `US`.
- `/etc/bluetooth/main.conf` — Automatic power-on, `FastConnectable` and 3 reconnect attempts.
- `/etc/nftables.conf` — Starts with [`flush ruleset`](https://man.archlinux.org/man/nft.8.en#RULESET). Input and forwarding default to drop. Output defaults to accept. Input allows established and related traffic, loopback, IPv4 ping and selected ICMP/ICMPv6 types. Loading this file also removes tables created by other tools.
- `/etc/default/cpupower-service.conf` — CPU governor `powersave`.
- `/etc/sysctl.d/95-ry-overrides.conf` — NMI watchdog off, `fq` qdisc, TCP `bbr` and further TCP and VM tunables.
- `/etc/udev/rules.d/99-ry-perf.rules` — NVMe scheduler `none`, P-State EPP `performance`, GPU DPM level `high` and `LIBINPUT_IGNORE_DEVICE` for the Xbox Wireless Controller.
- `/etc/modprobe.d/60-ry-modules.conf` — Optional `amdxdna` blacklist, comments only while `BLACKLIST_AMDXDNA` is `false`.

### User

- `~/.config/environment.d/10-environment.conf` — Session environment for DXVK, GTK, MangoHud, Mesa, PowerDevil, Proton, SDL, VKD3D and Wine.
- `~/.config/MangoHud/MangoHud.conf` — Readout-only HUD, horizontal, top left. Toggle it with `Shift_R+F12`.
- `~/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf` — Bluetooth audio over A2DP, with LE Audio idle and no hands-free profile (HFP/HSP). See [Bluetooth Audio](#bluetooth-audio).

## Install Flow

A full install runs six phases. Each file is replaced individually. A later error can leave earlier package, configuration and service changes in place. The [print guide](README.pdf) includes the recovery table for an interrupted upgrade.

1. **Preflight.** Run the Preflight checks listed under [Diagnose Exit 3](#diagnose-exit-3). The first failed check exits `3`. The network check runs as root, like pacman, so a proxy set only in your shell does not count. A missing time sync only shows a `WARN`.
2. **Packages.** Deploy `mkinitcpio.conf` ahead of the upgrade, run `pacman -Syu`, install missing members of `PKGS_ADD` and `EXPECTED_VULKAN_PKGS`, then refresh the `updatedb` and `pkgfile` indexes when installed. The installer repeats one-time CachyOS pacman notices as `WARN` messages.
   - **Conflicts.** The installer replaces a [conflicting package](#packages) after `-Syu`. The summary names every package removed this way.
   - **Partial installations.** Pacman can record a package as installed even if some files could not be written, for example on a full disk. The installer tries to reinstall that exact version. If it cannot, the `Packages: pacman -Syu` row shows `FAIL` and the installer prints manual repair instructions. A missing `amdgpu` module normally stops preflight with exit `3`. If the module tree belongs to a partially recorded repository kernel, a full install can warn and attempt recovery when both record files (`desc` and `files`) still exist. A missing file, a local-only kernel or an unavailable `modinfo` changes what can be checked. See [kernel repair](#boot-failure).
   - **Interrupted replacements.** Pacman removes a replaced package before it installs the new one. If it stops in between, the installer adds the new package in its next upgrade pass. If the package is still missing at the end, the `Packages: pacman -Syu` row shows `FAIL` and the installer prints the command that installs it. After a power loss or a kill, the next run only names what pacman's log shows as missing, in a `WARN` with the command that installs it.
   - **Snapshot recovery.** If `-Syu` fails, cannot start or is cut short by a signal, the installer restores `mkinitcpio.conf` as the run found it. If that fails too, it names the snapshot in `/run/ry-install` or the `.ry.bak` copy. Restore that by hand before you reboot. If no snapshot could be made, a `WARN` says so and the new file stays. Check for a usable `.ry.bak` copy. If a power loss ended an earlier first run before `-Syu`, the run already found the profile's file. Look for `_etc_mkinitcpio.conf.ry.orig` in `~/ry-install/backups/` and verify its contents.
3. **Configuration.** Deploy each eligible file atomically. A restored `mkinitcpio.conf` is held back. A failed restoration aborts configuration and services. If `-Syu` removed the running kernel's modules and `nft -c` fails, the installer withholds `/etc/nftables.conf` and marks `Configuration: file deployment` as `FAIL`. If this is the only failure, confirm that the boot rebuild succeeded and that firewall coverage is in place. Then reboot and rerun the installer.
4. **Services.** Apply the following changes in order.
   1. **fstab.** Set the [ext4 mount options](#safety-and-reliability).
   2. **Resolver.** Restart systemd-resolved.
   3. **Package removal.** Remove the installed members of `PKGS_DEL` with `pacman -Rns`. Dependencies that only they require go too, unless you installed them explicitly, and no `.pacsave` copy of a configuration file remains. A member that another installed package requires stays and shows a `WARN`. An earlier package or boot-file failure holds this step.
   4. **Mask.** Mask the units in `MASK`. The installer leaves UFW alone until the nftables default-deny is live and `nftables.service` is enabled. It then flushes active UFW rules with `ufw --force disable` and masks `ufw.service`. If nftables is down or not enabled while UFW is off, the run prints a `SECURITY` `WARN`.
   5. **Enable.** Enable and start the units in `EXPECTED_SERVICES`. A unit that is missing or does not start shows a `WARN`.
   6. **Regulatory domain.** Request `COUNTRY` with `iw reg set`.
5. **Boot.** Resolve any earlier package or boot-file failure that blocks this phase. Otherwise the installer runs `mkinitcpio -P`, `sdboot-manage gen` and `bootctl --graceful update`. It checks the boot loader, entries, images and kernel files. A boot-critical failure skips Finalize and returns `4`.
6. **Finalize.** Reload the active user manager. When changes or pending actions require it, try to restart running PowerDevil and WirePlumber services. After upgrades or removals, trim the package cache with `paccache -rk2` and `paccache -ruk0`, falling back to `pacman -Sc` if `paccache` is absent. Restart NetworkManager when needed and safe. Defer that restart when Wi-Fi carries or may carry the default route.

### Pending restarts

`~/ry-install/pending-apply` tracks work left by a failed or deferred single-file action, an interrupted full install before Finalize or a deferred NetworkManager restart.

| Situation | When the change takes effect |
|---|---|
| A single-file action is pending | Redeploying the same file retries the action, even when its bytes match. A reboot clears the need for that retry. |
| A later full install finds pending actions | It retries the applicable actions. NetworkManager-dispatcher, Bluetooth, cpupower, sysctl and udev changes wait for the next boot. |
| A restart failed during a completed full install | The next boot applies the change. Rerunning the installer skips that failed restart. |

## Safety and Reliability

**State directory.** The installer enforces mode `0700` on `~/ry-install`, its log directories and an existing backup directory. Do not use a shared directory for this state. The ownership and permission checks can stop a run with exit `3`.

**Atomic writes.** The installer writes a temporary file, validates it where a validator exists (`nft -c`), flushes it with `sync` and renames it with `mv -T`. If one of the four boot files fails readback, the installer attempts to restore the backup from that write. Check the result before rebooting. A symlink at a managed path becomes a regular file.

**Backups.** Only the four boot files and `/etc/fstab` get backups. Each rewrite attempts to save a copy in `~/ry-install/backups/`, for example `_etc_fstab.ry.bak` for `/etc/fstab`. A failed copy shows a `WARN`, and the rewrite proceeds. Verify the copies before relying on them for [rollback](#uninstall).

- `.ry.bak` — The file before the latest rewrite. A successful backup replaces this copy. A failed backup can leave an older version in place.
- `.ry.orig` — The original, or its oldest copy found at the first rewrite. No later run replaces it.
- `.ry.absent` — An empty marker for a boot file that did not exist before ry-install.

**fstab rewrite.** The installer gives ext4 rows `noatime,lazytime,commit=10` in place of `defaults`, `relatime`, `atime`, `strictatime`, `nolazytime` and any other `commit=`. An ext4 mount without a journal gets no `commit=`, because the kernel would refuse it. None is added either while the filesystem cannot be read, for example on a detached disk. Rerun with the disk attached so the installer can add `commit=10` to a journaled filesystem or remove an invalid setting from an unjournaled one. Other rows are preserved apart from a possible final newline. A malformed ext4 row is left alone and turns the `Services: fstab options` row to `WARN`. A symlinked `/etc/fstab` is never rewritten. If it needs the options, the row shows `FAIL`. A power loss can discard up to 10 seconds of metadata changes.

## Embedded Values

> [!CAUTION]
> `ry-install.fish` and `ry-verify.fish` carry their shared tunables verbatim and ship in lockstep. Clone both repos at the same version. A version mismatch can make `ry-verify.fish` compare against different values.

All tunables are `set -g` globals. Edit both scripts, then rerun ry-install or use `--install-file` on the affected file. `KERNEL_PARAMS` feeds both `/etc/kernel/cmdline` and `LINUX_OPTIONS` in `/etc/sdboot-manage.conf`. Redeploy both files. If you set `default_uki=` in a kernel's mkinitcpio preset, redeploy `/etc/mkinitcpio.conf` after them, because a UKI keeps the command line it was built with.

**Array lengths.** Both scripts pin each shared array's length in `_ir_validate_counts`, for example `KERNEL_PARAMS:15`. When you add or drop an element, update the `NAME:<n>` pin in each script that has one. Otherwise that script refuses to run with `NAME count drift` and exits `3`. The accepted-value sets `_RY_DPM_LEVELS`, `_RY_EPP_LEVELS` and `_RY_BLUEZ_ROLES` carry no pin. Also update the counts this README quotes.

**Managed files.** Each managed file is an element of `SYSTEM_DESTINATIONS` or `USER_DESTINATIONS`. When you add or drop one, update that array's pin and `_RY_MANAGED_FILE_COUNT` in both scripts. A wrong total exits `3` with `_RY_MANAGED_FILE_COUNT drift`. In `ry-install.fish`, keep `_RY_POST_HOOKS` and its pin aligned, one entry per file in the same order.

- **New file.** Keep a new system file below `/etc` or `/boot`, because both scripts read any other path without root. Add its `_content_*` generator to both scripts. In `ry-install.fish`, add a `_post_<tag>` handler unless a tag fits. If the new handler applies the file at once, add its tag to the list in `_pending_apply_save`, and let the handler call `_pending_apply_drop "$target"` once the file is applied. Without the tag, a failed apply is not repeated. Without the call, a successful one is. Also add a `_rvc_dispatch` case unless one matches the path or the file has a `[Section]` header. For a boot file, use the tag `boot` if the boot images must be rebuilt, else `loader`, not a tag of its own, and add its path to `_RY_BOOT_CRITICAL_DSTS` in both scripts. `_RY_BACKUP_TARGETS` copies that array, so raise both pins.
- **Dropped file.** Remove the deployed copy by hand, because no run deletes it. Delete the file's path and live-value checks from `ry-verify.fish`. Left in, they make `--verify` fail. Consult the managed file constraints in the [print guide](README.pdf) before dropping a file.

### Boot Loader Keys

The `LOADER_` keys write `loader.conf` and the `SDBOOT_` keys `sdboot-manage.conf`.

- `LOADER_DEFAULT` = `@saved` — Sets `default`.
- `LOADER_TIMEOUT` = `0` — Sets `timeout`.
- `LOADER_CONSOLE_MODE` = `keep` — Sets `console-mode`.
- `LOADER_EDITOR` = `no` — Sets `editor`.
- `SDBOOT_DEFAULT_ENTRY` = `manual` — Sets `DEFAULT_ENTRY=`, which `systemd-boot-manager` 21 and later ignore. `LOADER_DEFAULT` chooses the default entry.
- `SDBOOT_OVERWRITE` = `yes` — Sets `OVERWRITE_EXISTING=`.
- `SDBOOT_REMOVE_EXISTING` = `yes` — Sets `REMOVE_EXISTING=`.
- `SDBOOT_REMOVE_OBSOLETE` = `yes` — Sets `REMOVE_OBSOLETE=`.

**Entry deletion.** With `REMOVE_EXISTING=yes`, `sdboot-manage gen` first deletes every `*.conf` in `/boot/loader/entries`. So does the pacman hook on a kernel install or upgrade. Entries of other operating systems and hand-added ones, such as memtest86+, go too. `PRESERVE_FOREIGN` keeps none in `systemd-boot-manager` 21 and later. The entry of `linux-cachyos-eac` goes as well, and `sdboot-manage` writes none for it. Run `sudo eac-setup` after the reboot to make it again. In a multibyte locale that is not UTF-8, such as `ja_JP.EUC-JP`, the hook writes no entry back. Upgrade there with `sudo LC_ALL=C.UTF-8 pacman -Syu`.

### Kernel Parameters

- `amd_pstate=active` — Use CPPC autonomous mode with the `amd-pstate-epp` driver. For `passive` or `guided`, set `CPUPOWER_GOVERNOR` to `schedutil` in both scripts, as the generic `powersave` governor requests the lowest frequency within policy limits. Also set ry-verify's `EXPECTED_SCALING_DRIVER` to `amd-pstate`.
- `btusb.enable_autosuspend=n` — Keep the Bluetooth controller powered to avoid reconnect stalls.
- `fsck.mode=force` — Request a full check on each boot for filesystems handled by [systemd-fsck](https://man.archlinux.org/man/systemd-fsck.8.en).
- `fsck.repair=yes` — Answer yes to filesystem repair prompts automatically. A check can still fail.
- `iommu=pt` — Request DMA passthrough by default. See [Kernel Parameter Notes](#kernel-parameter-notes).
- `ipv6.disable=1` — Disable the IPv6 stack.
- `mt7925e.disable_aspm=1` — Disable ASPM in the MT7925 endpoint driver to mitigate coredumps.
- `nowatchdog` — Disable the soft and hard lockup detectors, the CachyOS `sdboot-manage.conf` default.
- `nvme_core.default_ps_max_latency_us=0` — Disable NVMe APST to avoid power-state exit latency.
- `pcie_aspm.policy=performance` — Bias every PCIe link away from ASPM.
- `processor.max_cstate=1` — Cap ACPI C-states at C1 to limit idle-exit latency.
- `quiet` — Suppress boot console noise.
- `split_lock_detect=off` — Stop trapping and logging the split locks that some games take.
- `usbcore.autosuspend=-1` — Disable USB autosuspend by default. Individual [device settings](https://www.kernel.org/doc/html/latest/driver-api/usb/power-management.html) can override that default.
- `zswap.enabled=0` — Disable zswap from early boot. The profile swaps to zram.

### Initramfs

The four `MKINITCPIO_` variables map to the following settings in `/etc/mkinitcpio.conf`. `MKINITCPIO_MODULES` enables early graphics initialization. `MKINITCPIO_HOOKS` sets the build order. `MKINITCPIO_COMPRESSION` and `MKINITCPIO_COMPRESSION_OPTIONS` select Zstandard at level 3.

```conf
MODULES=(amdgpu)
BINARIES=()
FILES=()
HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block filesystems fsck)
COMPRESSION="zstd"
COMPRESSION_OPTIONS=(-3)
```

**Hook order.** Keep `base` first and `fsck` last, with no duplicates. Place `systemd` before `autodetect`, `keyboard` and `sd-vconsole`. Place `autodetect` before `microcode` and `modconf`, `keyboard` before `sd-vconsole`, `modconf` before `kms` and `block` before `filesystems`. The installer checks hook order and availability before it deploys `mkinitcpio.conf`. It checks modules with `modinfo` when available. If `modinfo` is missing, the installer warns and skips that check.

### Service Keys

- `RESOLVED_MDNS` = `no` — Sets `MulticastDNS=`.
- `RESOLVED_LLMNR` = `no` — Sets `LLMNR=`.
- `NM_DISPATCHER_LOGLEVELMAX` = `notice` — Sets `LogLevelMax=`.
- `COUNTRY` = `US` — Sets `COUNTRY=`.
- `LOGIND_IGNORE_KEYS` — Sets `Handle*Key*=ignore` for eight power, suspend, hibernate and reboot keys.
- `NM_WIFI_BACKEND` = `wpa_supplicant` — Sets `wifi.backend=`.
- `NM_WIFI_POWERSAVE` = `2` — Disable Wi-Fi power saving to address latency spikes on the MT7925.
- `NM_LOG_LEVEL` = `WARN` — Sets `level=`.
- `CPUPOWER_GOVERNOR` = `powersave` — Sets `GOVERNOR=`.
- `BT_AUTO_ENABLE` = `true` — Sets `AutoEnable=`.
- `BT_FAST_CONNECTABLE` = `true` — Sets `FastConnectable=`.
- `BT_RECONNECT_ATTEMPTS` = `3` — Sets `ReconnectAttempts=`.
- `WP_BLUEZ_ROLES` = `a2dp_sink a2dp_source bap_sink bap_source` — Sets `bluez5.roles` in `monitor.bluez.properties`.
- `GPU_DPM_LEVEL` = `high` — Sets udev `ATTR{device/power_dpm_force_performance_level}`.
- `EPP_PREFERENCE` = `performance` — Sets udev `ATTR{cpufreq/energy_performance_preference}`.
- `BLACKLIST_AMDXDNA` = `false` — The generated file contains only comments. `true` emits `blacklist amdxdna`. See [Kernel Parameter Notes](#kernel-parameter-notes).

`DNSOverTLS=` and `DNSSEC=` stay unset. This profile assumes that the router handles upstream DNS over TLS and DNSSEC validation. Confirm both settings on your network. The [print guide](README.pdf) explains the CPU governor and Bluetooth role choices.

### Session Environment

ry-install writes each `ENV_VARS` entry literally. ry-verify compares the installed value with that exact text. Both scripts exit `3` for values that `environment.d` could discard or rewrite. These include empty values, quotes, backslashes, `$`, leading or trailing blanks, control characters and invalid UTF-8.

New values reach programs started after the next graphical login. A running Steam keeps its old environment.

- `DXVK_LOG_LEVEL=none` — Disable DXVK logging.
- `GSK_RENDERER=gl` — Use the GTK4 GL renderer to work around Vulkan renderer failures observed on this profile.
- `MANGOHUD=1` — Show the HUD in Vulkan titles.
- `MANGOHUD_DLSYM=1` — Use the OpenGL dlsym hook, already MangoHud's default. MangoHud 0.8.4 never reads it.
- `MESA_SHADER_CACHE_MAX_SIZE=16G` — Cap the Mesa shader cache. The single-file cache of Proton titles has no cap.
- `POWERDEVIL_NO_DDCUTIL=1` — Disable PowerDevil DDC/CI to silence `org_kde_powerdevil` i2c errors.
- `PROTON_LOCAL_SHADER_CACHE=1` — Opt into proton-cachyos's per-game cache in the Steam library's `shadercache/<appid>`. It switches Mesa to the single-file cache.
- `RADV_PERFTEST=nggc,nircache` — Enable RADV NGG culling, opt-in on GFX11+, and the per-stage NIR cache. A per-title `RADV_PERFTEST=` replaces both.
- `SDL_GAMECONTROLLER_IGNORE_DEVICES=0x3434/0x0e20,0x3434/0xd030,0x3434/0x0b00` — Hide the Keychron K2 HE, Link receiver and Q0 HE joystick interfaces from SDL games. Turn Steam Input off per title.
- `VKD3D_DEBUG=none` — Disable vkd3d logging.
- `VKD3D_SHADER_DEBUG=none` — Disable vkd3d shader logging.
- `WINEDEBUG=-all` — Disable Wine debug channels.

To log one title with `PROTON_LOG=1`, use the per-title logging options in the [print guide](README.pdf).

### Sysctl Overrides

The drop-in ships at priority `95`, after the vendor file `70-cachyos-settings.conf`, which alone sets `vm.page-cluster` (`0`).

- `kernel.nmi_watchdog` = `0` — Disable the NMI watchdog.
- `net.core.default_qdisc` = `fq` — Pair fair queuing with BBR.
- `net.ipv4.tcp_congestion_control` = `bbr` — Use BBR congestion control.
- `net.ipv4.tcp_notsent_lowat` = `16384` — Set the unsent TCP buffer threshold to 16 KiB.
- `net.ipv4.tcp_slow_start_after_idle` = `0` — Keep the congestion window across idle.
- `vm.compaction_proactiveness` = `0` — Disable proactive compaction.
- `vm.max_map_count` = `2147483642` — Give games map headroom (the SteamOS value).
- `vm.watermark_boost_factor` = `0` — Disable watermark boosting.
- `vm.watermark_scale_factor` = `125` — Widen the reclaim band for zram swap.

## Packages

The lists below are the configured targets. The actual transaction depends on the installed packages and their dependencies.

| Action | Targets |
|---|---|
| Remove (`PKGS_DEL`, 9) | `plymouth`, `cachyos-plymouth-bootanimation`, `cachyos-plymouth-theme`, `breeze-plymouth`, `plymouth-kcm`, `micro`, `cachyos-micro-settings`, `cachy-update`, `kdeconnect` |
| Install (`PKGS_ADD`, 18) | `nvme-cli`, `cachyos-gaming-meta`, `cachyos-gaming-applications`, `cachyos-benchmarker`, `lib32-mesa`, `mkinitcpio-firmware`, `fd`, `sd`, `dust`, `procs`, `bottom`, `htop`, `lm_sensors`, `rtkit`, `realtime-privileges`, `pipewire-jack`, `nftables`, `pacman-contrib` |
| Require (`EXPECTED_VULKAN_PKGS`, 2) | `vulkan-radeon`, `lib32-vulkan-radeon` |

**Removal scope.** `pacman -Rns` can remove unneeded dependencies and skips creating `.pacsave` copies of package configuration files. A required package can stay installed. See the Services phase of [Install flow](#install-flow).

**Installed members.** A member that is already installed follows the system upgrade. An `IgnorePkg` hold on it stands, and a newer local build is not downgraded.

**Replacements.** After `-Syu`, the installer replaces any package that conflicts with a missing member or one of its dependencies. Examples are `jack2`, which `pipewire-jack` replaces, and a `-git` or `-bin` build of a member. If other packages need what the old one provided, such as `mesa` from `mesa-git`, the installer adds the repository package of that name. If a replacement fails midway, the installer prints the command that installs what is still missing. To keep your build, drop the member that replaces it from its list in both scripts. See [Embedded Values](#embedded-values).

## Units

| Action | Units |
|---|---|
| Mask services and sockets | `ananicy-cpp.service`, `power-profiles-daemon.service`, `NetworkManager-wait-online.service`, `avahi-daemon.service`, `avahi-daemon.socket`, `ufw.service` |
| Mask sleep targets | `sleep.target`, `suspend.target`, `hibernate.target`, `hybrid-sleep.target`, `suspend-then-hibernate.target` |
| Enable and start | `fstrim.timer`, `NetworkManager.service`, `cpupower.service`, `nftables.service`, `bluetooth.service` |

`MASK` lists 11 units. `EXPECTED_SERVICES` lists five. The installer withholds the UFW mask until nftables is protecting the host and enabled at boot. See [Install flow](#install-flow) for the order of operations.

## Tuning Notes

### Gaming Stack

- `/dev/ntsync` — Proton reads it directly. Set `PROTON_NO_NTSYNC=1` to opt out.
- `PROTON_FSR4_UPGRADE=1` — Upgrade an FSR 3.1 title to FSR 4 under proton-cachyos. Set it in that title's Steam launch options, never session-wide. A value such as `PROTON_FSR4_UPGRADE=4.1.1` pins a version. This GPU needs `4.1.1` or later.
- `cpu_temp` — Commented out in the HUD, while `cpu_stats` is on. Up to MangoHud 0.8.4 it shows 0 °C on this APU. To turn it on, add it on its own line to the MangoHud generator of both scripts and to ry-verify's `_verify_static_user` directive list. Then redeploy the file with `--install-file`.
- `game-performance` — The profile masks `power-profiles-daemon` and requests the `powersave` governor with EPP `performance`. Check for `powerprofilesctl` or `tlpctl` before using the wrapper. Without a supported tool, it can exit before launching the game.

### Bluetooth Audio

**Calls.** The profile leaves out HFP and HSP, so a Bluetooth speaker stays on A2DP when an app opens a microphone. The speaker's own microphone is unavailable. To take calls through it, add `hfp_hf hfp_ag` to `WP_BLUEZ_ROLES` in both scripts. Raise the `WP_BLUEZ_ROLES:4` pin to `6` in each `_ir_validate_counts`, then redeploy the drop-in with `--install-file`. Run this command to keep A2DP active until you manually select a headset profile for a call.

```fish
wpctl settings --save bluetooth.autoswitch-to-headset-profile false
```

**LE Audio.** It needs these two settings in `/etc/bluetooth/main.conf`. The profile sets neither, so the `bap_*` roles stay idle and audio plays over A2DP. To turn LE Audio on, add them to the `main.conf` generator of both scripts, because the installer overwrites a hand edit. Then redeploy the file with `--install-file`.

```ini
[General]
Experimental = true
KernelExperimental = 6fbaf188-05e0-496a-9885-d6ddfdb4e03e
```

### Kernel Parameter Notes

To add or drop a token, edit `KERNEL_PARAMS` and its `KERNEL_PARAMS:15` pin in both scripts. A token may hold ASCII letters, digits and `._,=:/@+%-`. Both scripts exit `3` for any other character. Then update the [Kernel Parameters](#kernel-parameters) list, the token count in [Managed Files](#managed-files) and each `KERNEL_PARAMS:15` quoted here and in ry-verify's README.

- `iommu=pt` — Requests DMA passthrough by default while leaving the IOMMU available. The [kernel parameter reference](https://docs.kernel.org/admin-guide/kernel-parameters.html) distinguishes this from `amd_iommu=off`, which prevents AMD IOMMU initialization. Keep the IOMMU enabled for this XDNA profile. The installer rejects `amd_iommu=off` or `iommu=off` when `BLACKLIST_AMDXDNA=false`. Neither option guarantees a performance gain.
- `ipv6.disable=1` — For dual stack, drop the token, add any service-specific IPv6 rules to the `/etc/nftables.conf` generator of both scripts and rerun. The ruleset already accepts base ICMPv6, so NDP works. Without the token, ry-install and a full ry-verify audit show a `WARN` that starts with `Dual-stack`.
- `pcie_aspm.policy=performance` — Addresses Bluetooth reconnect and NVMe latency. Plain `pcie_aspm=off` only inherits the BIOS state.
- `mt7925e.disable_aspm=1` — Pairs with the PCIe policy at the endpoint driver. Without it, coredumps are still reported on the Wi-Fi adapter. Drop either token to restore its default.
- `LINUX_OPTIONS` — Read after `/etc/kernel/cmdline` by `systemd-boot-manager` 23 and later, so boot entries carry every managed token twice. Check the final options line for a later conflicting value.
- `timeout 0` with `default @saved` — Without a saved entry, as on the first boot or after an NVRAM reset, systemd-boot picks by its own sort order. Hold a key at power-on and select the tuned entry once.

## BIOS

The installer leaves firmware unchanged and does not verify the active power limits. The table records the profile’s original settings under `Advanced > AMD CBS > SMU Common Options`. Check your board and BIOS revision before interpreting a value. Keep SPL and PPT controls on Auto unless Beelink has validated overrides for your machine.

| Setting | Recorded profile | Interpretation |
|---|---|---|
| `SPL Control` and `PPT Control` | Manual | The profile selected explicit limits. |
| `SPL`, `fPPT` and `sPPT` | `85000` mW each | Each equals 85 W over a different interval. The limits do not add together. |
| `STAPM Boost Override` and `STAPM Boost` | Displayed `1` and `0` | In GTRPRPI1001C, both labels encode zero. Neither proves which policy is active. |
| `TjMax` | `0x5A` | 90 °C in decimal. This is a configured threshold, not a sensor reading. |

See the [GTR9 Pro BIOS reference](https://github.com/ryanmusante/gtr9-pro-bios-reference#before-changing-a-value) for units and the [1001C selector notes](https://github.com/ryanmusante/gtr9-pro-bios-reference#companion-repositories) for the difference between labels and stored values.

## Troubleshooting

### Boot Failure

**If the installed system is still running, stay in that session.** Exit `4`, `FAIL-BOOT-CRITICAL` or the `DO NOT REBOOT` banner means the boot files may be incomplete. Read the first failed row and its JSONL messages. Preserve any named `/run/ry-install` snapshot before powering down. Wait for active package or image builds to finish.

```fish
findmnt --target /boot --output SOURCE,TARGET,FSTYPE
sudo bootctl list
sudo ls -lah /boot/
sudo tail -n 80 /var/log/pacman.log
```

Correct the reported cause before retrying. If the ESP is missing, restore the correct mount first. If the installer refused a rebuild after a failed transaction or restore, repair that failure first. Once the system is consistent, rerun the original operation. Require `PASS` or `PASS-WITH-WARNINGS` on a full install or exit `0` on the same single-file update. Verify the intended entry and image paths before rebooting.

#### 1. Confirm the recovery environment

**Use this rescue path only if normal startup has failed or the installed system cannot perform the repair.** On compatible live media, mount the installed root at `/mnt` and separate filesystems below it. Mount the ESP at `/mnt/boot`. If the installed `/boot` is a symlink, mount the ESP at its target under `/mnt`, such as `/mnt/efi`. Inspect these from the **live system**.

```fish
lsblk -f
findmnt --mountpoint /mnt --submounts --output SOURCE,TARGET,FSTYPE,UUID
sudo tail -n 80 /mnt/var/log/pacman.log
```

> [!CAUTION]
> Confirm the installed root and ESP before writing. Save the boot entries, presets and package database. A lock file alone cannot establish that an earlier transaction stopped. Never remove a lock held by a package manager. If ownership is uncertain, stop.

If a lock blocks recovery, wait for all package managers and image builds to finish. Once you confirm the lock is stale, remove only `/mnt/var/lib/pacman/db.lck` from the verified installed root. Leave the live system’s own lock untouched.

#### 2. Restore package management if necessary

If the installed package manager works, skip this repair. A `libz.so.1` error can result from an interrupted switch from `zlib` to [zlib-ng-compat](https://archlinux.org/packages/extra/x86_64/zlib-ng-compat/files/). Confirm the intended provider in the package log.

Use the example **only on live media**, after verifying `/mnt`, the ESP, the provider and the availability of the required system mounts and networking. Follow [Arch’s recovery guidance](https://wiki.archlinux.org/title/Troubleshooting#Fixing_a_broken_system) for setup. [pacman](https://man.archlinux.org/man/pacman.8.en) uses `--sysroot` to target the mounted system. Review the transaction and hook output. Avoid [partial upgrades](https://wiki.archlinux.org/title/System_maintenance#Partial_upgrades_are_unsupported).

```fish
# DANGER: Upgrades the system mounted at /mnt and installs the confirmed provider.
sudo pacman --sysroot /mnt -Syu zlib-ng-compat
```

**Switch to the installed system for steps 3–5.** From the live environment run [`sudo arch-chroot /mnt /usr/bin/fish`](https://man.archlinux.org/man/arch-chroot.8.en). Continue only if the command succeeded. The following commands run as root inside that chroot.

#### 3. Restore loader paths and kernels

Check [systemd-boot](https://man.archlinux.org/man/bootctl.1.en) and the entries directory on the mounted ESP.

```fish
bootctl is-installed
ls -lah /boot/loader/
```

Check the ESP contents as well. Since systemd 258, `bootctl` implicitly enables `--graceful` in a chroot. It can ignore a missing ESP. The `is-installed` check does not establish which loader the firmware will start. If the loader is missing, verify the ESP again. Review other operating systems’ loaders and back up the fallback EFI file before considering `bootctl install`. Installation can replace that file and change the firmware boot order. A successful `bootctl --graceful update` alone cannot establish that the boot loader exists.

`sdboot-manage gen` also needs `/boot/loader/entries` and `loader.conf`. If only the directory is missing, recreate it with `mkdir -p /boot/loader/entries`.

If `loader.conf` is missing, restore your backup or create an empty file with `touch /boot/loader/loader.conf`. Inspect the kernel names and presets before reinstalling. A missing kernel tree will have no `pkgbase` file. Cross-check against the pacman log.

```fish
cat /usr/lib/modules/*/pkgbase
ls -l /etc/mkinitcpio.d/
```

An empty preset can make `mkinitcpio -P` silently skip its kernel. Save it outside `/etc/mkinitcpio.d` and move it out of the way before reinstalling. A reinstall leaves an existing preset in place. Name only the affected kernels that come from repositories. For a local kernel, use `pacman -U` with its trusted package file separately.

```fish
# DANGER: This example upgrades the system and reinstalls linux-cachyos.
pacman -Syu linux-cachyos
```

#### 4. Investigate a failed reinstall

If the reinstall failed or found nothing to do, inspect `/var/lib/pacman/local/linux-cachyos-<version>`. Use the exact installed package name, such as `linux-cachyos-lts`, and its version. Interrupted unpacking can leave `desc` or `files` missing or empty. A clean `pacman -Dk` result alone cannot rule this out.

Save the damaged record before changing the database. Restore the correct record from a verified backup or consult [Arch’s database recovery procedure](https://wiki.archlinux.org/title/Pacman/Restore_local_database). The `touch` step in the installer’s suggested repair creates empty files and cannot reconstruct the missing metadata. Recover the record before retrying the upgrade.

> [!WARNING]
> The installer’s proposed `--overwrite` pattern can bypass conflict checks for the entire modules tree. Check each conflicting file with `pacman -Qo` first. Stop if another package owns it or its origin is unclear. Avoid overwriting the entire modules tree.

#### 5. Rebuild and check each entry

After repairing any package, preset and loader issues, rebuild the images and entries inside the chroot. Save custom boot entries separately before running this command.

```fish
# DANGER: Regenerates boot images and entries on the installed system.
env -C / mkinitcpio -P && env LC_ALL=C.UTF-8 sdboot-manage gen && bootctl --graceful update
```

Inspect the resulting files and compare each `linux` and `initrd` line with its target on the ESP. Restore required custom entries from your separate backup. Check the root UUID against the installed root recorded in step 1. Reboot only after the loader is present, the intended kernel and every referenced image are nonempty, and the rebuild succeeded. Once booted, run the matching [ry-verify](https://github.com/ryanmusante/ry-verify) audit.

```fish
ls -lh /boot/
bootctl is-installed
bootctl list
grep -HiE '^[[:space:]]*(linux|initrd|options)[[:space:]]' /boot/loader/entries/*.conf
```

### Desktop and Network Issues

**PipeWire reports a realtime scheduling error.** Check `id -nG` and `/etc/security/limits.d/20-audio.conf`. The installer skips its suggestion for `realtime` members and for `audio` members with that limits file. If the installer recommends the group and you need it, run `sudo usermod -aG realtime $USER`, then log out and back in. The `realtime` group comes from `realtime-privileges`.

**Bluetooth speaker does not reconnect.** Use `bluetoothctl devices` to confirm the paired speaker address. Pass only that verified address to `bluetoothctl trust`. Turn the speaker on after login.

**Network printer not discovered.** The profile masks Avahi and turns mDNS off. Add the IPP queue using the printer’s address. A DHCP reservation on the router keeps that address fixed. For an IPP Everywhere printer, set `printer_ip` to its verified address and `queue` to a local queue name before running `sudo lpadmin -p "$queue" -E -v "ipp://$printer_ip/ipp/print" -m everywhere`.

**QEMU guests without WAN access.** The default `drop` policy in the forwarding chain can block guest traffic. This profile assumes no virtual machines. Check the existing libvirt rules before changing NAT. A `guest_nat` chain may already masquerade `192.168.122.0/24`.

## Uninstall

There is no automated uninstaller. Use [Managed Files](#managed-files) as the rollback reference. Work from a local console. Save the current boot entries **before any package changes**, as kernel hooks can regenerate them. Record the current service state and rules before choosing which firewall to keep.

```fish
systemctl is-enabled nftables.service ufw.service
systemctl cat nftables.service
sudo nft list ruleset
```

1. **Restore firewall coverage.** Compare the [masked units](#units) with your original state. Unmask only the ones you intend to restore. If UFW was active, check `/etc/ufw/ufw.conf`. The installer can set `ENABLED=no`. Unmasking the service alone does not re-enable filtering. Review your previous policy, enable the replacement and confirm both live and boot-time coverage.
2. **Restore service and user settings.** If keeping nftables, restore and validate your previous rules. If retiring it, inspect the unit’s `ExecStop` first. Stopping it can flush rules belonging to other tools, including the replacement firewall. Plan the transition offline, then verify the active rules before reconnecting. Compare all 11 [system files](#system) and three [user files](#user) with your backups. Restore previous settings and move aside only confirmed additions. Restart WirePlumber if you changed its configuration.
   - **Packaged files.** Check the owners of `/etc/bluetooth/main.conf`, `/etc/default/cpupower-service.conf` and `/etc/nftables.conf` with `pacman -Qo`. A reinstall can [preserve modified files or write a `.pacnew`](https://man.archlinux.org/man/pacman.8.en#HANDLING_CONFIG_FILES). Compare against a verified backup or the matching package contents. Review every difference before restoring defaults.
3. **Restore boot files and fstab.** Never remove `/etc/fstab` or `/boot/loader/loader.conf`. Step 5 needs `loader.conf` and `/etc/mkinitcpio.conf`. Compare the 4 [boot files](#boot) and fstab with the copies in `~/ry-install/backups/`. Older deployments can have copies beside each file. Keep them until you verify recovery.
   - **Absent marker.** A `.ry.absent` marker takes priority over a `.ry.bak`, which then holds the profile's own file. Edit a marked `loader.conf` in place. Check the other marked paths against your backups. Move aside only files confirmed to have been created by the profile. For `mkinitcpio.conf`, prepare a working replacement that supports your root layout before moving the profile copy. Kernel hooks may need it during package changes.
   - **No marker.** Inspect `*.ry.orig` first, then `*.ry.bak` if necessary. Restore only a copy whose contents and provenance you verified.
   - **Older deployments.** On hosts first deployed before 7.309.0, either copy may contain the profile itself. Look for `KERNEL_PARAMS` tokens in `/etc/kernel/cmdline` and `LINUX_OPTIONS`. A file that ry-install created may lack a marker there or after a `WARN` about it. Treat it as marked even if a `.ry.orig` exists. The CachyOS installer normally writes `/etc/kernel/cmdline` itself, so remove that file only if a marker or `WARN` names it. See the [print guide](README.pdf) for per-file recovery when no usable copy remains.
4. **Reverse package changes.** Most [package changes](#packages) are optional to reverse. If the restored `HOOKS` array lists `plymouth`, as the CachyOS installer writes it, run `sudo pacman -S --needed plymouth` or remove that hook. Otherwise `mkinitcpio -P` fails, the `&&` chain skips `sdboot-manage gen` and the boot entries retain the profile's kernel options.
   - **Removed packages.** Check which removed packages you want back. Use `sudo pacman -Syu --needed` with only the selected names from the [install log](#logs-and-step-results) records `PKG_REMOVE_BATCH_OK`, `PKG_REMOVE_BATCH_GONE`, `PKG_REMOVE_OK` and `PKG_REMOVE_CASCADE_OK`.
   - **Added packages.** Remove only `PKGS_ADD` members that the run's `installed` lines in `/var/log/pacman.log` name, not packages you already had. Preview the proposed removal with `pacman -Rsu --print` followed by the package names. Review every target, then use `sudo pacman -Rsu` with the same list if appropriate. Omitting `-n` allows eligible configuration files to be saved as `.pacsave`. The `-u` flag skips packages still required, such as `lm_sensors` for `mesa`. Keep both Vulkan drivers.
   - **Install reasons.** Check which `PKGS_ADD` members the installer successfully marked explicit. Run `sudo pacman -D --asdeps` only for packages you confirmed were originally dependencies.
   - **Replaced packages.** Use `sudo pacman -S` to restore packages such as `jack2`. Find names after `removed` in the `PKG_CONFLICT_SWAP_*` log records.
5. **Rebuild and verify.** Run the command below from the installed system after you have restored the intended configuration. Verify every image and boot entry before rebooting.

```fish
# DANGER: Save any custom boot entries before regenerating the boot files.
sudo env -C / mkinitcpio -P && \
    sudo LC_ALL=C.UTF-8 sdboot-manage gen && \
    sudo bootctl --graceful update
```

Check `bootctl list` against your [boot entry backup](#boot-loader-keys). Restore needed entries that the generator omitted and confirm their referenced files before rebooting.

## Contributing

Use [GitHub issues](https://github.com/ryanmusante/ry-install/issues) for questions and bug reports. This profile targets a single host. Open an issue before a pull request. Include the version, mode, exit code and relevant error lines. Redact personal paths and system identifiers before sharing log excerpts.

## License

MIT. See [LICENSE](LICENSE).
