# ry-install

**Version 7.313.0** · [Changelog](CHANGELOG.md) · [Installation and recovery guide (PDF)](README.pdf)

ry-install deploys a tuned CachyOS profile on the Beelink GTR9 Pro (Ryzen AI Max+ 395, gfx1151, Strix Halo). An unattended, idempotent run of `ry-install.fish` upgrades the system, deploys 18 [managed files](#managed-files), masks and enables systemd units, installs and removes packages with pacman and updates `/etc/fstab`. Use [ry-verify](https://github.com/ryanmusante/ry-verify) to audit the system after rebooting.

**Inside the PDF.** Use the diagram in section 3 to trace a single boot-file update. Section 7 covers snapshot recovery, and sections 14 and 15 cover boot repair and manual rollback. Section 18 holds checklists for the run and the reboot. The guide is a PDF/X-4 file for print, so page numbers and bookmarks take the place of links.

## Quick Start

> [!WARNING]
> Check the [requirements](#requirements) and [package removals](#packages) first. This unattended install **upgrades the whole system and removes packages**. It replaces the [managed files](#managed-files), and only the boot files and `/etc/fstab` get a [backup](#safety-and-reliability). It also deletes [boot entries](#boot-loader-keys) of other operating systems and any you added by hand. Copy what you want to keep before running it.
>
> **The firewall then blocks new inbound connections, SSH included.** If you reach this machine over the network, [allow SSH](#desktop-and-network-issues) before the run. The profile also turns off IPv6, suspend and hibernation.
>
> Run the script as your regular user. Never launch the script itself with `sudo`. Keep other package managers closed while it runs.
>
> Resolve any boot-critical failure before rebooting.

```fish
git clone https://github.com/ryanmusante/ry-install.git ~/src/ry-install
cd ~/src/ry-install
chmod +x ry-install.fish
sudo -v
# DANGER: This unattended run changes packages, boot files and system settings.
./ry-install.fish
```

**Read the verdict.** A run that reaches Preflight ends with a `Totals` line, a verdict and a `Next` line. `PASS` and `PASS-WITH-WARNINGS` exit `0`. Review any warnings, reboot, then run ry-verify. After `PREFLIGHT`, `FAIL` or `FAIL-BOOT-CRITICAL`, resolve the cause and rerun the installer before you reboot, unless the `Next` line says to reboot first.

**Early stops.** A failed [startup check](#diagnose-exit-3) or a lock error stops the run before Preflight. Such a run prints `[ERR]` lines only. A signal ends a run with exit `128+N` and no verdict. See [Exit Codes](#exit-codes).

## Requirements

| Requirement | Detail |
|---|---|
| OS | CachyOS (Arch-based) with `[multilib]` enabled (the default), systemd 250 or newer and systemd-boot with Boot Loader Specification (BLS) entries. |
| Boot partition | Mount the EFI system partition (ESP) at `/boot` or link `/boot` to its mount point. An extended boot loader partition (XBOOTLDR) is not supported. At least one kernel other than `linux-cachyos-eac` needs its own image and boot entry. Unified kernel images (UKIs) alone are not supported. |
| Root filesystem | Not a Btrfs subvolume (the CachyOS installer's Btrfs layout), ZFS, device-mapper (dm-crypt, LVM) or md RAID. On such a root, the run exits `3`. See section 2 of the [guide](README.pdf). |
| Disk space | 2 GiB free on `/` and 200 MiB on a separate `/boot`, or the run exits `3`. Below 5 GiB or 500 MiB, it shows a `WARN`. |
| Shell | fish 3.6 or newer, with its default `regex-easyesc` feature on. |
| Hardware | CPU matching `Ryzen AI Max`. On any other CPU, the run exits `3` unless you set the [hardware override](#environment-overrides). |
| BIOS | Flat 85 W ceiling and `TjMax = 90 °C`. See [BIOS](#bios). |
| Privileges | Run as a regular user with sudo rights and cache credentials with `sudo -v`. The installer renews the cache every 30 seconds. |
| Tools | GNU coreutils, `sh`, `findmnt`, `awk`, `grep`, `find`, `cmp`, `curl`, `getent`, `pacman`, `mkinitcpio`, `sdboot-manage`, `bootctl` and `systemctl`. |
| Packages | `networkmanager`, `cpupower` and `bluez`. The CachyOS installer selects them by default, and ry-install does not add them. If one is missing, ry-install skips its unit with a `WARN`. |

**Package space.** On an up-to-date system with the default CachyOS KDE packages, a first run downloads about 2 GiB that stay in the pacman cache and installs about 7.5 GiB more. If the missing packages and their dependencies do not fit, the run exits `3`. The check does not run on Btrfs and does not count the updates that `pacman -Syu` installs in the same run. If those updates do not fit, the run exits `4`.

**Sudo prompts.** If sudo requires a password and no credential is cached, the installer prompts only when stdin and stderr are both terminals. The run exits `3` if it cannot prompt or the prompt fails. It also exits `3` if the credential does not stay cached (`timestamp_timeout=0`) or is tied to the parent process (`timestamp_type=ppid`). Redeploying a [user file](#user) needs no sudo.

**News.** A run upgrades the whole system. Read the [Arch news](https://archlinux.org/news/) and the [CachyOS blog](https://cachyos.org/blog/) for manual steps first.

**Sleep.** Turn off automatic suspend before a first run. Plasma suspends an idle desktop after 15 minutes by default, and the installer masks the sleep targets only after the package upgrade. If sudo requires a password, more than 5 minutes of sleep expire the cached credential, and the run exits `4`.

## Usage

> [!CAUTION]
> A single boot-file update runs the rebuild sequence even if the file is unchanged. See section 3 of the [guide](README.pdf) for the steps for each file. A failed dependency, ESP or pacman lock check stops the update before writing (exit `3`). A write or readback error stops it before the rebuild (exit `1`). **Resolve any boot-critical failure (exit `4`) before rebooting.**
>
> Keep other package managers closed during both full and single-file installs. Their hooks can build the same images. If one is active when `mkinitcpio -P` is due, the installer does not start the build. If a transaction overlaps that build, the installer rejects the images. Both cases exit `4`.

| Invocation | Behavior |
|---|---|
| `./ry-install.fish` | Run all six [phases](#install-flow) of the unattended install. Results go to stderr. |
| `./ry-install.fish --install-file <path>` | Redeploy a single [managed file](#managed-files). Give its absolute path. |
| `--help` (`-h`), `--version` (`-v`) | Print help or version. Only these write to stdout. |

The run exits `2` if you add a positional argument or use ry-verify's `--verify` or `--check`.

Each run that passes argument parsing, other than `--help` and `--version`, writes one JSONL log (`0600`) to `~/ry-install/logs/YYYY-MM-DD/MODE-YYYYMMDD-HHMMSS±ZZZZ-PID.jsonl`, where `MODE` is `install` or `install-file`. The log holds home paths and the root UUID. Review it before you post it.

In a full install, each step gets one row in the run summary, with one of these results:

| Result | Meaning |
|---|---|
| `PASS` | The step completed. |
| `WARN` | A nonfatal issue occurred. The run can still exit `0`. |
| `FAIL` | The step did not complete. |
| `DEFER` | The change takes effect at the next boot. |
| `SKIP` | The step had nothing to do, lacked a prerequisite, was held or was aborted. |
| `--` | The step does not apply. The `Totals` line counts it as `N/A`. |

## Exit Codes

| Code | Meaning |
|---|---|
| `0` | Success, including runs with only `WARN` rows. |
| `1` | A failed install step, or a single file that could not be written or read back. A sourced or piped run, refused before it reads any option. Help or version output lost to a full or broken stdout. |
| `2` | Invalid arguments or a run as root. Check for a repeated `--install-file` or a path that is relative or not managed. |
| `3` | A prerequisite or configuration check failed. See [Diagnose Exit 3](#diagnose-exit-3). |
| `4` | **Do not reboot** until you resolve the cause. The boot rebuild or its checks failed, or another package manager interfered. In a full install, an earlier package or boot-file failure can also block the rebuild. |
| `5` | Another live instance holds or is reclaiming the lock, or the lock names no PID, as after a crash. If no instance is running, remove the lock with the command in the `[ERR]` line. The lock is in `~/ry-install`, so it does not exclude a run under another user or `HOME`. |
| `128+N` | Signal `N` ended the run. `SIGHUP` (`129`), `SIGINT` (`130`), `SIGABRT` (`134`) and `SIGTERM` (`143`) allow cleanup. Other fatal signals, including `SIGKILL` (`137`) and `SIGUSR1` (`138`), skip cleanup and warnings. |

If a single boot file could not be written or read back, the installer rebuilt nothing. Retry the update or correct the file by hand before you reboot or upgrade the kernel.

### Diagnose Exit 3

- **Startup.** Check the fish version, `regex-easyesc`, conflicting universal variables, GNU coreutils, `find`, `sh`, `HOME`, `~/ry-install`, `/tmp`, root UUID, root layout, hardware and embedded values.
- **Preflight.** Check the sudo cache, dependencies, systemd, disk space, ESP, pacman lock, network and configuration.

### Interrupted Runs

**Signals.** Do not press Ctrl-C while pacman installs packages. It stops pacman after the current package, and a library that `sudo` and `pacman` need can be missing. Cleanup waits until the current command ends. A terminal Ctrl-C reaches that command too, while a `kill` of the ry-install process alone does not. Ctrl-\ ends only the current command, which then counts as failed, and the run goes on.

**Recovery steps.** If a signal arrives during a pacman transaction or the boot rebuild, or while a package or boot failure is still unresolved, the run prints `DO NOT REBOOT` and the recovery steps.

**Closed terminal.** Closing the terminal ends the run too, and its last messages reach only the JSONL log. If sudo requires a password, the cached credential ends with the terminal, so the run cannot restore the original `mkinitcpio.conf` after a cut-off upgrade. Rerun the installer before you reboot.

**Detached runs.** A run started with `SIGHUP` ignored, such as `nohup ./ry-install.fish > nohup.out 2>&1 &`, survives terminal closure. If sudo requires a password, closing the terminal ends the cached credential. Later sudo steps do not run and report `sudo cache lapsed`. If a signal ends a run without a terminal, an image build can go on. See section 4 of the [guide](README.pdf) before you rerun.

## Environment Overrides

Skipping the hardware check is risky. On the wrong CPU, the installer writes an incorrect kernel command line and initramfs `MODULES`.

| Variable | Effect |
|---|---|
| `RY_RUN_TIMEOUT=<sec>` | Limit each command to this many seconds of wall-clock time. The default is `3600`, and `0` disables the limit. Package, boot and database commands get at least `7200`. Queries such as `pacman -Q` are not covered. |
| `RY_INSTALL_SKIP_HARDWARE_CHECK=1` | Warn and continue when the CPU model does not match `EXPECTED_CPU_MATCH` or cannot be read, instead of exiting `3`. |
| `NO_COLOR` | Disable colored output and the pinned progress bar when set to a nonempty value ([no-color.org](https://no-color.org)). `TERM=dumb` disables both too. |

At the `RY_RUN_TIMEOUT` limit, pacman gets 600 seconds to end cleanly and other commands get 10 seconds. See section 5 of the [guide](README.pdf).

## Managed Files

The files are listed in deployment order. Boot and system files get mode `0644` and user files `0600`. `loader.conf` is the exception, because it is on the VFAT ESP, whose mount sets its mode.

### Boot

- `/boot/loader/loader.conf` — Boot loader settings `default @saved`, `timeout 0`, `console-mode keep` and `editor no`.
- `/etc/kernel/cmdline` — Kernel command line with `rw root=UUID=<detected>` and the 15 tokens listed under [Kernel Parameters](#kernel-parameters).
- `/etc/sdboot-manage.conf` — Boot entry settings: the same tokens in `LINUX_OPTIONS`, `LINUX_FALLBACK_OPTIONS="quiet"` and entry management keys.
- `/etc/mkinitcpio.conf` — Initramfs with `amdgpu` in `MODULES` (early KMS), ordered `HOOKS` and `zstd` compression (`-3`).

### System

- `/etc/systemd/resolved.conf.d/99-cachyos-resolved.conf` — mDNS and LLMNR off.
- `/etc/systemd/logind.conf.d/99-cachyos-logind.conf` — Eight power, suspend, hibernate and reboot keys ignored, long presses included.
- `/etc/systemd/system/NetworkManager-dispatcher.service.d/logging.conf` — Dispatcher logging at `LogLevelMax=notice`.
- `/etc/NetworkManager/conf.d/99-cachyos-nm.conf` — Wi-Fi backend `wpa_supplicant`, power saving off, Wi-Fi P2P device unmanaged, unlimited autoconnect retries, connectivity checking off and log level `WARN`.
- `/etc/iw-regdomain` — Regulatory domain `US`.
- `/etc/bluetooth/main.conf` — Automatic power-on, `FastConnectable` and three reconnect attempts.
- `/etc/nftables.conf` — Inbound traffic denied by default, SSH included. IPv4 ping and basic ICMPv6 accepted.
- `/etc/default/cpupower-service.conf` — CPU governor `powersave`.
- `/etc/sysctl.d/95-ry-overrides.conf` — NMI watchdog off, `fq` qdisc, TCP `bbr` and further TCP and VM tunables.
- `/etc/udev/rules.d/99-ry-perf.rules` — NVMe scheduler `none`, P-State EPP `performance`, GPU DPM level `high` and `LIBINPUT_IGNORE_DEVICE` for the Xbox Wireless Controller.
- `/etc/modprobe.d/60-ry-modules.conf` — Optional `amdxdna` blacklist, comments only while `BLACKLIST_AMDXDNA` is `false`.

### User

- `~/.config/environment.d/10-environment.conf` — Session environment for DXVK, GTK, MangoHud, Mesa, PowerDevil, Proton, SDL, VKD3D and Wine.
- `~/.config/MangoHud/MangoHud.conf` — Readout-only HUD, horizontal, top left. Toggle it with `Shift_R+F12`.
- `~/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf` — Bluetooth audio over A2DP, with LE Audio idle and no hands-free profile (HFP/HSP). See [Bluetooth Audio](#bluetooth-audio).

## Install Flow

See section 7 of the [guide](README.pdf) for every check and special case.

1. **Preflight.** Run the Preflight checks listed under [Diagnose Exit 3](#diagnose-exit-3). The first failed check exits `3`. The network check runs as root, like pacman, so a proxy set only in your shell does not count. A missing time sync only shows a `WARN`.
2. **Packages.** Deploy `mkinitcpio.conf` ahead of the upgrade, run `pacman -Syu` with the missing members of `PKGS_ADD` and `EXPECTED_VULKAN_PKGS` as targets, then run `updatedb` and `pkgfile --update` if they are installed. An update notice of CachyOS's pacman appears as a `WARN`.
   - **Conflicts.** The installer replaces a [conflicting package](#packages) after `-Syu`. The run summary names every package removed this way.
   - **Partial installations.** Pacman can record a package as installed even if some files could not be written, for example on a full disk. The installer reinstalls that exact version. If it cannot, the `Packages: pacman -Syu` row shows `FAIL` and the installer prints manual repair instructions.
   - **Interrupted replacements.** Pacman removes a replaced package before it installs the new one. If it stops in between, the installer adds the new package in its next upgrade pass. If the package is still missing at the end, the `Packages: pacman -Syu` row shows `FAIL` and the installer prints the command that installs it. After a power loss or a kill, the next run only shows a `WARN` that names the missing packages and the command that installs them.
   - **Snapshot recovery.** If `-Syu` fails, cannot start or is cut short by a signal, the installer restores `mkinitcpio.conf` as the run found it. If that fails too, it names the copy that you must restore by hand before you reboot.
3. **Configuration.** Deploy each of the 18 managed files atomically. If `-Syu` removed the running kernel's modules and `nft -c` fails, the installer withholds `/etc/nftables.conf` and marks `Configuration: file deployment` as `FAIL`. Confirm that the boot rebuild completed, reboot, then rerun the installer.
4. **Services.** Run six steps in order:
   1. **fstab.** Set the [ext4 mount options](#safety-and-reliability).
   2. **Resolver.** Restart systemd-resolved if its drop-in changed or a restart is still pending.
   3. **Package removal.** Remove the installed members of `PKGS_DEL` with `pacman -Rns`. Dependencies that only they require go too, unless you installed them explicitly, and no `.pacsave` copy of a configuration file remains. A member that another installed package requires stays and shows a `WARN`. After an earlier package or boot-file failure, the installer skips this step.
   4. **Mask.** Enable and start `nftables.service` first, then mask the units in `MASK`. The installer leaves UFW alone until the nftables default-deny is live and that unit is enabled. Then it flushes active UFW rules with `ufw --force disable` and masks `ufw.service`. If nftables is down or not enabled while UFW is off, the run prints a `WARN` that starts with `SECURITY:`.
   5. **Enable.** Enable and start the units in `EXPECTED_SERVICES`. A unit that is missing or does not start shows a `WARN`.
   6. **Regulatory domain.** Request `COUNTRY` with `iw reg set`.
5. **Boot.** Run `mkinitcpio -P`, `sdboot-manage gen` and `bootctl --graceful update`. Then check the boot loader, the images, the boot entries and the files of each installed kernel.
6. **Finalize.** Reload the user manager, restart PowerDevil and WirePlumber, trim the pacman cache with `paccache -rk2` and `paccache -ruk0`, then restart NetworkManager. The installer makes each restart only if the managed file behind it changed or the restart is still pending. The NetworkManager restart waits for the next boot while Wi-Fi carries, or may carry, the default route.

**Pending restarts.** `~/ry-install/pending-apply` lists restarts and reloads that are still due in the current boot. An `--install-file` run adds those that it could not make. A full install adds those that it did not reach, if it stopped before Finalize, and a deferred NetworkManager restart. To make them without a reboot, rerun `--install-file` for the affected file or the full install. The full install leaves NetworkManager-dispatcher, Bluetooth, cpupower, sysctl and udev changes for the reboot that follows. After Finalize, a failed restart is no longer listed, and its change takes effect at the next boot.

## Safety and Reliability

**Atomic writes.** The installer writes a temporary file, flushes it with `sync` and renames it with `mv -T`. Before the rename, it checks `/etc/nftables.conf` with `nft -c` and `/etc/fstab` with `findmnt --verify`. If one of the four boot files does not read back as written, the installer restores the backup it just took. A symlink at a managed path becomes a regular file.

**Backups.** Only the four boot files and `/etc/fstab` get backups. Each rewrite saves a copy in `~/ry-install/backups/`, for example `_etc_fstab.ry.bak` for `/etc/fstab`. A failed copy shows a `WARN`, and the rewrite proceeds. See section 8 of the [guide](README.pdf).

- `.ry.bak` — The file before the latest rewrite. Each rewrite replaces this copy.
- `.ry.orig` — The original, or its oldest copy found at the first rewrite. No later run replaces it.
- `.ry.absent` — An empty marker for a boot file that did not exist before ry-install.

**fstab rewrite.** The installer gives ext4 rows `noatime,lazytime,commit=10` in place of `defaults`, `relatime`, `atime`, `strictatime`, `nolazytime` and any other `commit=`. All other rows stay as they are. A power loss can discard up to 10 seconds of metadata changes.

- **No `commit=`.** An ext4 mount without a journal gets none, because the kernel would refuse it. None is added either while the filesystem cannot be read, for example on a detached disk. Rerun once with the disk attached: this adds a missing `commit=10` and removes one that an earlier release wrote although the kernel refuses it.
- **Malformed row.** The installer leaves a malformed ext4 row alone and sets the `Services: fstab options` row to `WARN`.
- **Symlink.** The installer never rewrites a symlinked `/etc/fstab`. If that file needs the options, the `Services: fstab options` row shows `FAIL`.

## Embedded Values

> [!CAUTION]
> `ry-install.fish` and `ry-verify.fish` carry their shared tunables verbatim and ship in lockstep. Clone both repositories at the same version. If the versions differ, `ry-verify.fish` can check values that `ry-install.fish` does not deploy.

**Tunables.** All tunables are `set -g` globals. Edit both scripts, then rerun ry-install or use `--install-file` on the affected file. `KERNEL_PARAMS` feeds both `/etc/kernel/cmdline` and `LINUX_OPTIONS` in `/etc/sdboot-manage.conf`. Redeploy both files. If you set `default_uki=` in a kernel's mkinitcpio preset, redeploy `/etc/mkinitcpio.conf` after them, because a UKI keeps the kernel command line it was built with.

**Array lengths.** Both scripts pin each shared array's length in `_ir_validate_counts`, for example `KERNEL_PARAMS:15`. When you add or drop an element, update the `NAME:<n>` pin in each script that has one. Otherwise that script refuses to run with `NAME count drift` and exits `3`. The accepted-value sets `_RY_DPM_LEVELS`, `_RY_EPP_LEVELS` and `_RY_BLUEZ_ROLES` carry no pin. Also update the counts this README quotes.

**Managed files.** Each managed file is an element of `SYSTEM_DESTINATIONS` or `USER_DESTINATIONS`. When you add or drop one, update that array's pin and `_RY_MANAGED_FILE_COUNT` in both scripts. A wrong total exits `3` with `_RY_MANAGED_FILE_COUNT drift`. In `ry-install.fish`, keep `_RY_POST_HOOKS` and its pin aligned, one entry per file in the same order.

- **New file.** Keep a new system file below `/etc` or `/boot`, because both scripts read any other path without root. Add its `_content_*` generator to both scripts. In `ry-install.fish`, it also needs:
  - **Handler.** Add a `_post_<tag>` handler unless a tag fits. If the new handler applies the file at once, add its tag to the list in `_pending_apply_save`, and let the handler call `_pending_apply_drop "$target"` once the file is applied. Without the tag, a failed apply is not repeated. Without the call, a successful one is.
  - **Format check.** Add a `_rvc_dispatch` case unless one matches the path or the file has a `[Section]` header.
- **New boot file.** Use the tag `boot` if the boot images must be rebuilt, else `loader`, not a tag of its own. Add the path to `_RY_BOOT_CRITICAL_DSTS` in both scripts. `_RY_BACKUP_TARGETS` copies that array, so raise the pins of both arrays in both scripts.
- **Dropped file.** Remove the deployed copy by hand, because no run deletes it. After you remove `/etc/nftables.conf`, run `sudo pacman -S nftables` to restore the stock ruleset. Without that file, the next boot has no firewall, because the installer disabled and masked UFW. Delete the file's path and live-value checks from `ry-verify.fish`. Left in, they make `--verify` fail. Section 9 of the [guide](README.pdf) names the files you cannot drop.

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

**Entry deletion.** With `REMOVE_EXISTING=yes`, `sdboot-manage gen` first deletes every `*.conf` in `/boot/loader/entries`. So does the pacman hook on a kernel install or upgrade. Entries of other operating systems and hand-added ones, such as memtest86+, go too. `PRESERVE_FOREIGN` keeps none in `systemd-boot-manager` 21 and later. The entry of `linux-cachyos-eac` goes as well, and `sdboot-manage` writes none for it. Run `sudo eac-setup` after the reboot to make it again. In a multibyte locale that is not UTF-8, such as `ja_JP.EUC-JP`, the hook writes no entry back, so upgrade with `sudo LC_ALL=C.UTF-8 pacman -Syu`.

**First boot.** With `timeout 0` and `default @saved` but no saved entry, as on the first boot or after an NVRAM reset, systemd-boot picks by its own sort order. Hold a key at power-on and select the tuned entry once.

### Kernel Parameters

To change this list, see [Kernel Parameter Notes](#kernel-parameter-notes).

- `amd_pstate=active` — Use CPPC autonomous mode with the `amd-pstate-epp` driver. For `passive` or `guided`, set `CPUPOWER_GOVERNOR` to `schedutil` in both scripts, because `powersave` holds the minimum frequency in these modes. Also set ry-verify's `EXPECTED_SCALING_DRIVER` to `amd-pstate`.
- `btusb.enable_autosuspend=n` — Keep the Bluetooth controller powered to avoid reconnect stalls.
- `fsck.mode=force` — Force a full fsck on every boot, not only when the filesystem asks.
- `fsck.repair=yes` — Repair whatever fsck finds.
- `iommu=pt` — Use a passthrough default domain to lower DMA overhead.
- `ipv6.disable=1` — Disable the IPv6 stack.
- `mt7925e.disable_aspm=1` — Disable ASPM in the MT7925 endpoint driver to mitigate coredumps.
- `nowatchdog` — Disable the soft and hard lockup detectors, as the stock `sdboot-manage.conf` of CachyOS does.
- `nvme_core.default_ps_max_latency_us=0` — Disable NVMe APST to avoid power-state exit latency.
- `pcie_aspm.policy=performance` — Bias every PCIe link away from ASPM.
- `processor.max_cstate=1` — Cap ACPI C-states at C1 to limit idle-exit latency.
- `quiet` — Suppress boot console noise.
- `split_lock_detect=off` — Stop trapping and logging the split locks that some games take.
- `usbcore.autosuspend=-1` — Disable USB autosuspend globally.
- `zswap.enabled=0` — Disable zswap from early boot. The profile swaps to zram.

### Initramfs

- `MKINITCPIO_MODULES` = `amdgpu` — Sets `MODULES=()`.
- `MKINITCPIO_HOOKS` = `base systemd autodetect microcode modconf kms keyboard sd-vconsole block filesystems fsck` — Sets `HOOKS=()`.
- `MKINITCPIO_COMPRESSION` = `zstd` — Sets `COMPRESSION=`.
- `MKINITCPIO_COMPRESSION_OPTIONS` = `-3` — Sets `COMPRESSION_OPTIONS=()`.

**Hook order.** Keep `base` first and `fsck` last, with no duplicates. Place `systemd` before `autodetect`, `keyboard` and `sd-vconsole`. Place `autodetect` before `microcode` and `modconf`, `keyboard` before `sd-vconsole`, `modconf` before `kms` and `block` before `filesystems`. The installer checks the order, the hooks and the modules before it deploys `mkinitcpio.conf`.

### Service Keys

- `RESOLVED_MDNS` = `no` — Sets `MulticastDNS=`.
- `RESOLVED_LLMNR` = `no` — Sets `LLMNR=`.
- `NM_DISPATCHER_LOGLEVELMAX` = `notice` — Sets `LogLevelMax=`.
- `COUNTRY` = `US` — Sets `COUNTRY=`.
- `LOGIND_IGNORE_KEYS` — Sets `Handle*Key*=ignore` for eight power, suspend, hibernate and reboot keys.
- `NM_WIFI_BACKEND` = `wpa_supplicant` — Sets `wifi.backend=`.
- `NM_WIFI_POWERSAVE` = `2` — Sets `wifi.powersave=`. The value `2` disables power saving, which prevents latency spikes of the MT7925.
- `NM_LOG_LEVEL` = `WARN` — Sets `level=`.
- `CPUPOWER_GOVERNOR` = `powersave` — Sets `GOVERNOR=`.
- `BT_AUTO_ENABLE` = `true` — Sets `AutoEnable=`.
- `BT_FAST_CONNECTABLE` = `true` — Sets `FastConnectable=`.
- `BT_RECONNECT_ATTEMPTS` = `3` — Sets `ReconnectAttempts=`.
- `WP_BLUEZ_ROLES` = `a2dp_sink a2dp_source bap_sink bap_source` — Sets `bluez5.roles` in `monitor.bluez.properties`.
- `GPU_DPM_LEVEL` = `high` — Sets udev `ATTR{device/power_dpm_force_performance_level}`.
- `EPP_PREFERENCE` = `performance` — Sets udev `ATTR{cpufreq/energy_performance_preference}`.
- `BLACKLIST_AMDXDNA` = `false` — Sets nothing, because the IOMMU is on. `true` emits `blacklist amdxdna`. See [Kernel Parameter Notes](#kernel-parameter-notes).

`DNSOverTLS=` and `DNSSEC=` stay unset by design. The router handles DNS over TLS upstream and validates DNSSEC. Section 9 of the [guide](README.pdf) gives the reasons for the governor and the role list.

### Session Environment

ry-install writes each `ENV_VARS` entry literally. ry-verify compares the installed value with that exact text. Both scripts exit `3` for values that `environment.d` could discard or rewrite. These include empty values, quotes, backslashes, `$`, leading or trailing blanks, control characters and invalid UTF-8. See section 9 of the [guide](README.pdf).

New values reach programs started after the next graphical login. A running Steam keeps its old environment.

- `DXVK_LOG_LEVEL=none` — Disable DXVK logging.
- `GSK_RENDERER=gl` — Use the GTK4 GL renderer. The Vulkan renderer aborts on gfx1151.
- `MANGOHUD=1` — Show the HUD in Vulkan titles.
- `MANGOHUD_DLSYM=1` — Use the OpenGL dlsym hook, already MangoHud's default. MangoHud 0.8.4 never reads this variable.
- `MESA_SHADER_CACHE_MAX_SIZE=16G` — Cap the Mesa shader cache. The single-file cache of Proton titles has no cap.
- `POWERDEVIL_NO_DDCUTIL=1` — Disable PowerDevil DDC/CI to silence `org_kde_powerdevil` i2c errors.
- `PROTON_LOCAL_SHADER_CACHE=1` — Opt into proton-cachyos's per-game cache in the Steam library's `shadercache/<appid>`. It switches Mesa to the single-file cache.
- `RADV_PERFTEST=nggc,nircache` — Enable RADV NGG culling, opt-in on GFX11+, and the per-stage NIR cache. A per-title `RADV_PERFTEST=` replaces both.
- `SDL_GAMECONTROLLER_IGNORE_DEVICES=0x3434/0x0e20,0x3434/0xd030,0x3434/0x0b00` — Hide the Keychron K2 HE, Link receiver and Q0 HE joystick interfaces from SDL games. Turn Steam Input off per title.
- `VKD3D_DEBUG=none` — Disable vkd3d logging.
- `VKD3D_SHADER_DEBUG=none` — Disable vkd3d shader logging.
- `WINEDEBUG=-all` — Disable Wine debug channels.

To log one title with `PROTON_LOG=1`, add the launch options in section 9 of the [guide](README.pdf).

### Sysctl Overrides

The drop-in ships at priority `95`, after the vendor file `70-cachyos-settings.conf`, which alone sets `vm.page-cluster` (`0`).

- `kernel.nmi_watchdog` = `0` — Disable the NMI watchdog.
- `net.core.default_qdisc` = `fq` — Pair fair queuing with BBR.
- `net.ipv4.tcp_congestion_control` = `bbr` — Use BBR congestion control.
- `net.ipv4.tcp_notsent_lowat` = `16384` — Set the unsent TCP buffer threshold to 16 KiB.
- `net.ipv4.tcp_slow_start_after_idle` = `0` — Keep the congestion window across idle periods.
- `vm.compaction_proactiveness` = `0` — Disable proactive compaction.
- `vm.max_map_count` = `2147483642` — Allow games more memory mappings (the SteamOS value).
- `vm.watermark_boost_factor` = `0` — Disable watermark boosting.
- `vm.watermark_scale_factor` = `125` — Widen the reclaim band for zram swap.

## Packages

**Install.** `PKGS_ADD`, 18 packages: `nvme-cli`, `cachyos-gaming-meta`, `cachyos-gaming-applications`, `cachyos-benchmarker`, `lib32-mesa`, `mkinitcpio-firmware`, `fd`, `sd`, `dust`, `procs`, `bottom`, `htop`, `lm_sensors`, `rtkit`, `realtime-privileges`, `pipewire-jack`, `nftables` and `pacman-contrib`.

**Remove.** `PKGS_DEL`, 9 packages: `plymouth`, `cachyos-plymouth-bootanimation`, `cachyos-plymouth-theme`, `breeze-plymouth`, `plymouth-kcm`, `micro`, `cachyos-micro-settings`, `cachy-update` and `kdeconnect`. Their unneeded dependencies and configuration files go too. See step 4 of [Install Flow](#install-flow).

**Vulkan.** `EXPECTED_VULKAN_PKGS`, 2 packages: `vulkan-radeon` and `lib32-vulkan-radeon`.

**Installed members.** A member that is already installed follows the system upgrade. The installer respects an `IgnorePkg` hold and does not downgrade a newer local build.

**Replacements.** After `-Syu`, the installer replaces any package that conflicts with a missing member or one of its dependencies. Examples are `jack2`, which `pipewire-jack` replaces, and a `-git` or `-bin` build of a member. If other packages need what the old one provided, such as `mesa` from `mesa-git`, the installer adds the repository package of that name. If a replacement fails midway, the installer prints the command that installs what is still missing. To keep your build, drop the member that replaces it from its list in both scripts. See [Embedded Values](#embedded-values).

## Units

**Masked.** `MASK`, 11 units: `ananicy-cpp.service`, `power-profiles-daemon.service`, `NetworkManager-wait-online.service`, `avahi-daemon.service`, `avahi-daemon.socket`, `ufw.service`, `sleep.target`, `suspend.target`, `hibernate.target`, `hybrid-sleep.target` and `suspend-then-hibernate.target`.

**Enabled.** `EXPECTED_SERVICES`, 5 units: `fstrim.timer`, `NetworkManager.service`, `cpupower.service`, `nftables.service` and `bluetooth.service`.

## Tuning Notes

### Gaming Stack

- `/dev/ntsync` — Proton reads it directly. Set `PROTON_NO_NTSYNC=1` to opt out.
- `PROTON_FSR4_UPGRADE=1` — Upgrade an FSR 3.1 title to FSR 4 under proton-cachyos. Set it in that title's Steam launch options, never session-wide. A value such as `PROTON_FSR4_UPGRADE=4.1.1` pins a version. This GPU needs `4.1.1` or later.
- `cpu_temp` — Commented out in the HUD, while `cpu_stats` is on. Up to MangoHud 0.8.4, it shows 0 °C on this APU. To turn it on, add it on its own line to the MangoHud generator of both scripts and to ry-verify's `_verify_static_user` directive list. Then redeploy the file with `--install-file`.
- `game-performance` — The CachyOS wrapper runs the game unchanged, because `power-profiles-daemon` is masked. The profile pins the `powersave` governor with EPP `performance` instead.

### Bluetooth Audio

**Calls.** The profile leaves out the hands-free roles (HFP/HSP), so a Bluetooth speaker stays on A2DP when an app opens a microphone. The speaker's own microphone is unavailable. To take calls through it, add `hfp_hf hfp_ag` to `WP_BLUEZ_ROLES` in both scripts. Raise the `WP_BLUEZ_ROLES:4` pin to `6` in each `_ir_validate_counts`, then redeploy the drop-in with `--install-file`. This command keeps A2DP until you pick the headset profile for a call:

```fish
wpctl settings --save bluetooth.autoswitch-to-headset-profile false
```

**LE Audio.** It needs the two settings below in `/etc/bluetooth/main.conf`. The profile sets neither, so the `bap_*` roles stay idle and audio plays over A2DP. To turn LE Audio on, add them to the `main.conf` generator of both scripts, because the installer overwrites a hand edit. Then redeploy the file with `--install-file`.

```ini
[General]
Experimental = true
KernelExperimental = 6fbaf188-05e0-496a-9885-d6ddfdb4e03e
```

### Kernel Parameter Notes

Each element of `KERNEL_PARAMS` is one token. To add or drop one, edit the array and its `KERNEL_PARAMS:15` pin in both scripts. A token may hold ASCII letters, digits and `._,=:/@+%-`. Both scripts exit `3` for any other character. Then update the [Kernel Parameters](#kernel-parameters) list, the token count in [Managed Files](#managed-files) and each `KERNEL_PARAMS:15` quoted here and in ry-verify's README.

- `iommu=pt` — Keeps the IOMMU on for the XDNA NPU, VFIO and SR-IOV, without DMA mapping overhead. If you use none of them, you can add `amd_iommu=off`, set `BLACKLIST_AMDXDNA` to `true` in both scripts and rerun, but that saves little more and ends the DMA protection against external devices.
- `ipv6.disable=1` — For dual stack, drop the token, add any service-specific IPv6 rules to the `/etc/nftables.conf` generator of both scripts and rerun. The ruleset already accepts basic ICMPv6, so NDP works. Without the token, ry-install and a full ry-verify audit show a `WARN` that starts with `Dual-stack`.
- `mt7925e.disable_aspm=1` — Pairs with `pcie_aspm.policy` at the endpoint driver. Without it, coredumps of the Wi-Fi adapter are still reported. Drop either token to restore its default.
- `pcie_aspm.policy=performance` — Addresses Bluetooth reconnect and NVMe latency. Plain `pcie_aspm=off` only inherits the BIOS state.
- `LINUX_OPTIONS` — Read after `/etc/kernel/cmdline` by `systemd-boot-manager` 23 and later, so boot entries carry every managed token twice. That is harmless.

## BIOS

Multi-thread gains flatten past about 85 W, while the stock boost reaches 140 W. Under `Advanced > AMD CBS > SMU Common Options`, set `SPL Control` and `PPT Control` to Manual. Then set `SPL = fPPT = sPPT = 85000` (mW, 85 W), `STAPM Boost Override = 1` and `STAPM Boost = 0`. Leave `TjMax` at its default `0x5A` (90 °C).

The 85 W limits are this profile's own choice. [gtr9pro-bios-reference](https://github.com/ryanmusante/gtr9pro-bios-reference) lists each setting's options and codes and advises Auto for all of them but `TjMax`.

## Troubleshooting

### Boot Failure

Boot a live USB. Mount the installed root at `/mnt` and the ESP at `/mnt/boot`. If `/boot` is a symlink, mount the ESP at its target under `/mnt`, such as `/mnt/efi`. Confirm both mounts.

If `sudo` and `pacman` reported only `error while loading shared libraries: libz.so.1`, an interrupted upgrade removed `zlib` before it installed `zlib-ng-compat`. Run `sudo pacman --root /mnt -Sy zlib-ng-compat` in the live system.

Then run `arch-chroot /mnt` and start fish inside the installed system.

> [!CAUTION]
> Check for active package managers and image builds first. Never remove an active lock. Only a confirmed stale lock warrants the following command.

```fish
# DANGER: Skip this command unless you have confirmed the lock is stale.
rm -f /var/lib/pacman/db.lck
```

**Loader paths.** `sdboot-manage gen` stops if the entries directory or `loader.conf` is missing. The first two commands below recreate them. If `/boot/EFI` was lost too, run `bootctl install` instead of these two. It installs the boot loader and creates both paths. The next full install restores the loader settings.

**Kernels.** An interrupted upgrade can leave kernel images or presets missing. The last command reinstalls the kernels, which reruns the package hooks that restore them. Remove an empty preset in `/etc/mkinitcpio.d` first. `mkinitcpio -P` skips its kernel without an error, and a reinstall does not replace the file.

```fish
mkdir -p /boot/loader/entries
touch /boot/loader/loader.conf
pacman -Syu (cat /usr/lib/modules/*/pkgbase)
```

If a kernel came from no repository, pacman refuses the whole command. Leave out its name and reinstall that kernel with `pacman -U` and its package file.

If the reinstall fails otherwise or finds nothing to do, look at the kernel's record in `/var/lib/pacman/local/linux-cachyos-<version>`. An interruption during unpacking can leave its files `desc` and `files` missing. A full disk or a power loss can leave them empty, which `pacman -Dk` does not report. **Only for that diagnosis**, use this repair instead. Replace `<version>` with the exact damaged version and, for another kernel such as `linux-cachyos-lts`, the name in both commands:

```fish
# Pacman needs both files, even if they are empty. Existing ones stay as they are.
touch '/var/lib/pacman/local/linux-cachyos-<version>'/{desc,files}
# DANGER: This permits replacement of files under /usr/lib/modules.
pacman -Syu --overwrite '/usr/lib/modules/*' linux-cachyos
```

Only after a successful reinstall, rebuild the images and entries. Before rebooting, check that the kernel and initramfs images exist and that the boot entries name them.

```fish
mkinitcpio -P && sdboot-manage gen && bootctl --graceful update
```

### Desktop and Network Issues

**PipeWire permission denied.** Run `sudo usermod -aG realtime $USER`, then log in again. The `realtime` group comes from `realtime-privileges`.

**Bluetooth speaker does not reconnect.** Run `bluetoothctl trust <MAC>`, then power the speaker on after login.

**Network printer not discovered.** The profile masks Avahi and turns mDNS off. Add the printer by address with `sudo lpadmin -p <name> -E -v ipp://<printer-ip>/ipp/print -m everywhere`. A DHCP reservation on the router keeps that address fixed.

**SSH connections time out.** The ruleset in `/etc/nftables.conf` drops new inbound connections. To allow SSH, add `tcp dport 22 accept` to the `input` chain in the `nftables.conf` generator of both scripts before a full install. On an installed system, redeploy the file with `--install-file` afterward.

**QEMU guests or Docker containers without network access.** The ruleset drops all forwarded traffic and the DHCP and DNS requests that guests send to the host. Virtual machines and containers are outside this profile. If you run them on the default network of libvirt or Docker, add the rules below to the `input` and `forward` chains in the `nftables.conf` generator of both scripts. Docker needs only the `forward` rules, with `docker0` in place of `virbr0`. Then redeploy the file with `--install-file` and reboot, because loading the ruleset removes the rules of libvirt and Docker. Do **not** add NAT rules, because both bring their own.

```text
# chain input
iifname "virbr0" udp dport { 53, 67 } accept
iifname "virbr0" tcp dport 53 accept
# chain forward
iifname "virbr0" accept
oifname "virbr0" ct state established,related accept
```

## Uninstall

There is no automated uninstaller. Use [Managed Files](#managed-files) as the rollback reference.

1. **Restore units and firewall coverage.** Use `sudo systemctl unmask` with the 11 masked units under [Units](#units). If UFW protected the host before installation (the CachyOS default), run `sudo ufw enable`. Unmasking `ufw.service` alone loads no rules, because the installer set `ENABLED=no` in `/etc/ufw/ufw.conf`. Confirm replacement firewall coverage before disabling nftables.
2. **Remove managed configuration.** Back up local changes. Run `sudo systemctl disable --now nftables` before removing its ruleset to prevent a failed unit. Remove only the 11 [system files](#system) with `sudo rm` and the three [user files](#user) with `rm`. Run `systemctl --user restart wireplumber.service`. Leave the four boot files for step 3.
   - **Stock files.** Restore `/etc/bluetooth/main.conf`, `/etc/default/cpupower-service.conf` and `/etc/nftables.conf` with `sudo pacman -S bluez cpupower nftables`. Omit packages that are absent, and `nftables` if step 4 will remove it.
3. **Restore boot files and fstab.** Never remove `/etc/fstab` or `/boot/loader/loader.conf`. Step 5 needs `loader.conf` and `/etc/mkinitcpio.conf`. Compare the four [boot files](#boot) and fstab with the copies in `~/ry-install/backups/`. Older deployments can have copies beside each file. Keep all copies until you verify recovery.
   - **Absent marker.** A `.ry.absent` marker takes priority over a `.ry.bak`, which then holds the profile's own file. Edit a marked `loader.conf` in place. Remove any other marked boot file with `sudo rm`. If that was `mkinitcpio.conf`, reinstall the default with `sudo pacman -S mkinitcpio`.
   - **No marker.** Restore the matching `*.ry.orig`, or `*.ry.bak` if the original is unavailable.
   - **Older deployments.** On hosts first deployed before 7.309.0, either copy may contain the profile itself. Look for `KERNEL_PARAMS` tokens in the copy of `/etc/kernel/cmdline` and in the `LINUX_OPTIONS` line of the copy of `/etc/sdboot-manage.conf`. On such a host, or after a `WARN` about the marker, a file that ry-install created may lack one. Treat it as marked even if a `.ry.orig` exists. The CachyOS installer normally writes `/etc/kernel/cmdline` itself, so remove that file only if a marker or `WARN` names it.
   - **No usable copy.** Section 15 of the [guide](README.pdf) says how to revert each file.
4. **Reverse package changes.** Most [package changes](#packages) are optional to reverse. If the restored `HOOKS` array lists `plymouth`, as the CachyOS installer writes it, run `sudo pacman -S --needed plymouth` or remove that hook. Otherwise `mkinitcpio -P` fails, the `&&` chain skips `sdboot-manage gen` and the boot entries retain the profile's kernel parameters.
   - **Removed packages.** Use `sudo pacman -Syu --needed` with the names in the [install log](#usage) records `PKG_REMOVE_BATCH_OK`, `PKG_REMOVE_BATCH_GONE`, `PKG_REMOVE_OK` and `PKG_REMOVE_CASCADE_OK`.
   - **Added packages.** Remove only `PKGS_ADD` members that the run's `installed` lines in `/var/log/pacman.log` name, not packages you already had. Preview the list with `sudo pacman -Rsu --print` and review every target, then use `sudo pacman -Rnsu` with the same list. The `-u` flag skips packages still required, such as `lm_sensors` for `mesa`. Keep both Vulkan drivers.
   - **Install reasons.** The installer marked every installed `PKGS_ADD` member as explicitly installed. Run `sudo pacman -D --asdeps` for each former dependency, such as `nftables`, which `iptables` requires.
   - **Replaced packages.** Use `sudo pacman -S` to restore packages such as `jack2`. Find names after `removed` in the `PKG_CONFLICT_SWAP_*` log records.
5. **Rebuild and verify.** Run the command below, then verify the rebuilt images and boot entries. Run `sudo systemctl reboot` only after every step succeeds.

```fish
sudo env -C / mkinitcpio -P && sudo LC_ALL=C.UTF-8 sdboot-manage gen && sudo bootctl --graceful update
```

## Contributing

Use [GitHub issues](https://github.com/ryanmusante/ry-install/issues) for questions and bug reports. This profile targets a single host. Open an issue before submitting a pull request.

## License

MIT. See [LICENSE](LICENSE).
