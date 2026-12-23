# ry-install

**Version 7.312.0** · [Changelog](CHANGELOG.md) · [Installation and recovery guide (PDF)](README.pdf)

ry-install deploys a tuned CachyOS profile on the Beelink GTR9 Pro (Ryzen AI Max+ 395, gfx1151, Strix Halo). An unattended, idempotent run of `ry-install.fish` manages 18 [configuration files](#managed-files), installs and removes packages with `pacman`, masks and enables systemd units, and updates `/etc/fstab`. Use [ry-verify](https://github.com/ryanmusante/ry-verify) to audit the system after rebooting.

**Inside the PDF.** Use the diagram in section 3 to trace a single boot-file update. Section 7 covers snapshot recovery, and sections 14 and 15 cover boot repair and manual rollback.

## Quick Start

> [!WARNING]
> Check the [requirements](#requirements) and [package removals](#packages) first. This unattended install **removes packages**. Back up custom and other operating systems’ [boot entries](#bootloader-keys) before running it.
> Run the script as your regular user. Use `sudo -v` to cache credentials. Never launch the script itself with `sudo`.
> Resolve any boot-critical failure before rebooting. After a successful reboot, verify with [ry-verify](https://github.com/ryanmusante/ry-verify).

```fish
git clone https://github.com/ryanmusante/ry-install.git ~/src/ry-install
cd ~/src/ry-install
chmod +x ry-install.fish
sudo -v
# DANGER: This unattended run changes packages, boot files and system settings.
./ry-install.fish
```

A run that reaches Preflight closes with the Totals line and a verdict: `PASS` or `PASS-WITH-WARNINGS` on exit `0`, otherwise `PREFLIGHT`, `FAIL`, or `FAIL-BOOT-CRITICAL`; the startup gates (root UUID, root layout, hardware, embedded values) and the lock stop earlier with `[ERR]` lines only, and a signal ends a run with exit `128+N` and no verdict — see [Exit Codes](#exit-codes).

## Requirements

| Requirement | Detail |
|---|---|
| OS | CachyOS (Arch-based) with `[multilib]` enabled (the default; `lib32-mesa` and `lib32-vulkan-radeon` need it), systemd 250 or newer, systemd-boot with BLS entries, the ESP mounted at `/boot`, or `/boot` a symlink to the ESP's mount point (no XBOOTLDR) |
| Root filesystem | not on a btrfs subvolume (the CachyOS installer's btrfs layout), ZFS, device-mapper (dm-crypt, LVM), or md RAID — `/etc/kernel/cmdline` carries no `rootflags=subvol=` (a btrfs subvolume root mounts where `sdboot-manage`'s own root probe adds it to the entries, as `systemd-boot-manager` 25 does, while a UKI built from the file mounts the default subvolume, the top level unless `btrfs subvolume set-default` changed it) or `rd.luks.*`, and `HOOKS` no `zfs`, `sd-encrypt`, `lvm2`, or `mdadm_udev`; on such a root the run exits `3`, as does an `--install-file` of `/etc/kernel/cmdline`, or of `mkinitcpio.conf` on ZFS, device-mapper, or md RAID |
| Disk space | 2 GiB free on `/` (a `WARN` below 5 GiB), 200 MiB on a separate `/boot` (a `WARN` below 500 MiB), and room for the packages the run adds, by the sizes in `pacman`'s databases: for their files on the filesystem of `/usr`, for their downloads on the one of the `pacman` cache (not checked on btrfs, whose compression can make them fit). On a default CachyOS KDE install a first run downloads about 2 GiB, which stay in the `pacman` cache, and installs about 7.5 GiB more. Short of any of these the run exits `3` |
| Shell | fish 3.6 or newer, with its default `regex-easyesc` feature on |
| Hardware | CPU matching `Ryzen AI Max` — on any other CPU the run exits `3` unless overridden via [Environment Overrides](#environment-overrides) |
| BIOS | flat 85 W ceiling, `TjMax = 90 °C` — see [BIOS](#bios) |
| Privileges | Use a regular account with sudo rights. Run `sudo -v` first. The script renews the cache every 30 seconds. If sudo requires a password and none is cached, both stdin and stderr must be terminals for a prompt. An unavailable or failed prompt, an empty cache afterward (`timestamp_timeout=0`) or a parent-bound credential (`timestamp_type=ppid`) causes exit `3`. A user-file update via `--install-file` needs no sudo. |
| Tools | GNU coreutils, `sh`, `findmnt`, `awk`, `grep`, `find`, `cmp`, `curl`, `getent`, `pacman`, `mkinitcpio`, `sdboot-manage`, `bootctl`, `systemctl` |
| Packages | `cpupower` and `bluez`, which CachyOS's installer selects by default and ry-install does not add, for `cpupower.service` and `bluetooth.service`; without one, its unit is skipped with a `WARN` |

## Usage

> [!CAUTION]
> A single boot-file update runs the rebuild sequence even if the file is unchanged. A failed dependency, ESP or pacman lock check stops the update before writing (exit `3`). A write or readback error stops it before the rebuild (exit `1`). **Resolve any boot-critical failure (exit `4`) before rebooting.**
>
> Keep other package managers closed during both full and single-file installs. Their hooks can build the same images. If a package manager is already active, the installer refuses to start `mkinitcpio -P`. If a transaction overlaps that build, the installer rejects the images. Both cases return `4`.

Run `./ry-install.fish` for all six phases of the unattended install. Use `--install-file <path>` to redeploy a single managed file. The options `--verify` and `--check` belong to [ry-verify](https://github.com/ryanmusante/ry-verify). Both options and any positional argument return `2` here. Only `--help` (`-h`) and `--version` (`-v`) write to stdout. Results go to stderr.

Each run that passes argument parsing, other than `--help` and `--version`, writes one JSONL log (`0600`) to `~/ry-install/logs/YYYY-MM-DD/MODE-YYYYMMDD-HHMMSS±ZZZZ-PID.jsonl`, where `MODE` is `install` or `install-file`.

Each step gets one row in the run summary, with one of these results:

| Result | Meaning |
|---|---|
| `PASS` | completed its work |
| `WARN` | hit something non-fatal and kept exit `0` |
| `FAIL` | did not complete |
| `DEFER` | applies at next boot |
| `SKIP` | did not run: nothing to do, a precondition absent, held, or aborted |
| `--` | not applicable, tallied as `N/A` in Totals |

## Exit Codes

| Code | Meaning |
|---|---|
| `0` | OK — success and `WARN`-only runs |
| `1` | a failed install step; an `--install-file` whose file, a boot file included, could not be written or read back: nothing was rebuilt, so run it again, or put the file right by hand, before a reboot or a kernel upgrade; a sourced or piped run, refused before any option is read; or `-h`/`-v` output lost to a full or broken stdout, or under fish 3 a closed one (fish 4 reopens a closed stdout on `/dev/null`) |
| `2` | bad arguments, a non-absolute, unmanaged, or repeated `--install-file`, or one that names no managed path but a file several of them link to, or root misuse |
| `3` | a missing dependency; uncached sudo that no TTY prompt resolved, or a sudo credential tied to the parent process; a failed gate (root UUID, root layout, hardware, embedded values, systemd, disk, ESP, pacman lock, network); a fish universal variable named like internal state; fish older than 3.6 or an unparsable fish version; fish's `regex-easyesc` feature turned off; failed config validation; an unusable HOME, `~/ry-install` tree (a symlinked lock directory, or a lock directory, pidfile, or lock claim that cannot be created, among them), or `/tmp` |
| `4` | boot-critical — boot cascade or post-rebuild sanity failed, a package manager at work kept the image build from starting, or, in a full run, an earlier package or boot-file failure blocked the rebuild; **do not reboot**, resolve first |
| `5` | lock — another live instance holds or is reclaiming the lock; a stale pidfile, or the claim of a reclaimer that died, is reclaimed; an ambiguous one fails closed; the lock lives in `~/ry-install`, so a run under another HOME or user is not excluded |
| `128+N` | ended by signal `N`: HUP, INT, ABRT, or TERM (`129`, `130`, `134`, `143`) once the running command ends — a terminal Ctrl-C reaches that command too, while a `kill` of the ry-install process alone waits for it; for `nohup`, and for a run without a terminal, see below the table — after cleanup, with no Totals line or verdict; in a full run, a signal between the `mkinitcpio.conf` seed and a passing `-Syu` restores the original from its pre-seed snapshot, or, when it cannot, names that `/run/ry-install` snapshot, or once it is gone the run's `.ry.bak` copy, to restore by hand; **DO NOT REBOOT** prints when the signal lands during a pacman transaction or the boot rebuild, cut short or not, or follows a package, boot-file, `mkinitcpio.conf` revert, boot-rebuild, or sanity failure whose own banner has not printed yet, or a pacman pass or removal that failed mid-transaction, or whose hook or scriptlet failed, before the boot rebuild passed; any other fatal signal, such as KILL (`137`) or USR1 (`138`), ends the run without cleanup or that warning |

A run started with `SIGHUP` ignored, such as `nohup ./ry-install.fish > nohup.out 2>&1 &`, survives terminal closure. Each step command, including `pacman`, runs in its own process group, so Ctrl-C waits for it. If sudo requires a password, closing the terminal ends the cached credential. The current command finishes. Later sudo steps do not run and report `sudo cache lapsed`.

Without a terminal, a signal to the run's whole process group, such as `timeout` or a cancelled CI job sends, ends the run while a `mkinitcpio` or `sdboot-manage` it started as root goes on. Two builds at once can leave a corrupt image, so rebuild or re-run only once `pgrep -f 'bash /usr/bin/(mkinitcpio|sdboot-manage)'` finds nothing.

## Environment Overrides

Skipping the hardware check is the risky override — a wrong-CPU deploy writes an incorrect kernel cmdline and initramfs `MODULES`.

- `RY_RUN_TIMEOUT=<sec>` — per-command wall-clock cap; default `3600`, `0` disables; package, boot, and database commands get at least `7200`. At the cap a command gets `SIGTERM`, then `SIGKILL` 10 s later; `pacman` gets `SIGINT`, which lets it finish the package or hooks in progress and release `/var/lib/pacman/db.lck`, then `SIGKILL` 600 s later. `sudo` relays `SIGTERM` and `SIGINT`, in a terminal session to the command's whole process group: there the `SIGINT` also kills the hook or install scriptlet `pacman` is running, and no retry or re-run repeats a killed scriptlet. The `SIGKILL` reaches `sudo` alone: that ends the command too in a terminal session, while without one the command keeps running. A `systemctl` restart, start, stop, or reload cut off at the cap goes on in systemd, and its `WARN` says so. A `pacman -Syu` that fails while `db.lck` is held skips the `-Syyu` retry and fails the package step
- `RY_INSTALL_SKIP_HARDWARE_CHECK=1` — warn and continue when the CPU model does not match `EXPECTED_CPU_MATCH` or cannot be read, instead of exiting `3`
- `NO_COLOR` — disable colored output and the pinned progress bar when set to a non-empty value ([no-color.org](https://no-color.org)); `TERM=dumb` disables both too

## Managed Files

Files are listed in deploy order. System files land `0644` and user files `0600`; `loader.conf`, on the vfat ESP, takes the mode its mount sets.

### Boot

- `/boot/loader/loader.conf` — systemd-boot: `default @saved`, `timeout 0`, `console-mode keep`, `editor no`
- `/etc/kernel/cmdline` — `rw root=UUID=<detected>` plus the 15 kernel tokens
- `/etc/sdboot-manage.conf` — `LINUX_OPTIONS` mirror, `LINUX_FALLBACK_OPTIONS="quiet"`, entry management keys
- `/etc/mkinitcpio.conf` — `MODULES` (`amdgpu`, early KMS), `HOOKS`, `COMPRESSION` `zstd` (`-3`)

### System

- `/etc/systemd/resolved.conf.d/99-cachyos-resolved.conf` — mDNS and LLMNR off
- `/etc/systemd/logind.conf.d/99-cachyos-logind.conf` — 8 power, suspend, hibernate, and reboot keys ignored, long-press included
- `/etc/systemd/system/NetworkManager-dispatcher.service.d/logging.conf` — `LogLevelMax=notice`
- `/etc/NetworkManager/conf.d/99-cachyos-nm.conf` — `wpa_supplicant` backend, Wi-Fi powersave off, Wi-Fi P2P device unmanaged, unlimited autoconnect retries, connectivity checking off, log `WARN`
- `/etc/iw-regdomain` — regulatory domain (`US`)
- `/etc/bluetooth/main.conf` — auto-power-on, `FastConnectable`, 3 reconnect attempts
- `/etc/nftables.conf` — default-deny-inbound, IPv4 ping allowed, ICMPv6 base accept
- `/etc/default/cpupower-service.conf` — governor (`powersave`)
- `/etc/sysctl.d/95-ry-overrides.conf` — NMI watchdog off, `fq` qdisc, TCP `bbr`, TCP and VM tunables
- `/etc/udev/rules.d/99-ry-perf.rules` — NVMe scheduler `none`, P-State EPP `performance`, GPU DPM level `high`, `LIBINPUT_IGNORE_DEVICE` for the Xbox Wireless Controller
- `/etc/modprobe.d/60-ry-modules.conf` — `amdxdna` blacklist; comment-only while `BLACKLIST_AMDXDNA` is `false`

### User

- `~/.config/environment.d/10-environment.conf` — session environment: DXVK, GTK, MangoHud, Mesa, PowerDevil, Proton, SDL, VKD3D, Wine
- `~/.config/MangoHud/MangoHud.conf` — readout-only HUD: horizontal, top-left, toggle `Shift_R+F12`
- `~/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf` — Bluetooth audio roles: A2DP and LE Audio (idle; see [Bluetooth Audio](#bluetooth-audio)), no hands-free (HFP/HSP)

## Install Flow

1. **Preflight** — sudo cache, dependency, systemd, disk, ESP, pacman-lock, and network gates, the last probed as root, as `pacman` runs, so a proxy set only in your shell does not count; a warn-only time-sync check; config validation. The first failed gate ends the run with exit `3`.
2. **Packages.** Seed `mkinitcpio.conf`, run `pacman -Syu`, install missing members of `PKGS_ADD` and `EXPECTED_VULKAN_PKGS`, then refresh `updatedb` and `pkgfile`. Re-mark `PKGS_ADD` explicit even if the upgrade fails, unless `/var/lib/pacman/db.lck` remains held.
   - **Conflicts.** When an installed package conflicts with a member of either list, directly or through a dependency, the installer handles the replacement after `-Syu`. The summary names every package removed by a conflict swap.
   - **Partial installations.** Pacman can record a package as installed even if some files could not be written, for example on a full disk. The installer retries that exact version from the repository or cache, including incomplete installations from earlier runs. If that version is unavailable or repair fails, the `Packages: pacman -Syu` row shows `FAIL` and the installer names the package and prints manual repair instructions.
   - **Snapshot recovery.** If `-Syu` fails or a database lock or failed seed prevents the upgrade, the installer restores the pre-seed snapshot and leaves it in place during configuration. A handled signal between seeding and a successful upgrade also triggers restoration. See [Exit Codes](#exit-codes).
   - **No snapshot.** If the original file was absent or could not be copied, there is nothing to restore. A failed seed stays on hold. A seed already deployed remains in place after a failed or skipped upgrade.
3. **Configuration.** Deploy each of the 18 embedded files atomically. If `-Syu` removed the running kernel’s modules and `nft -c` fails, the installer withholds `/etc/nftables.conf` and marks `Configuration: file deployment` as `FAIL`. Resolve any boot-critical failure and confirm the rebuild completed before rebooting. Then rerun the installer.
4. **Services** — 6 steps, in order:
   1. fstab options
   2. resolved restart
   3. package removal — `PKGS_ADD` re-marked explicit first; held after an earlier package or boot-file failure, or when that re-mark fails, which with nothing to remove turns the summary row `WARN`
   4. mask — `ufw.service` only once the nftables default-deny is live and `nftables.service` enabled, so that it also loads at the next boot, after `ufw --force disable` flushes an active ufw's rules, and a `SECURITY` `WARN` when nftables is down or not enabled and ufw is already masked, inactive, or not installed; a unit that masks but fails to stop is a `WARN`, and the next full run stops it
   5. enable — a unit not installed, or one that enables but fails to start, is a `WARN`; an already-enabled `NetworkManager.service` (the CachyOS installer enables it) is left as is and started when it is not running
   6. regulatory domain
5. **Boot** — `mkinitcpio -P`, `sdboot-manage gen`, `bootctl --graceful update`, boot sanity: non-empty kernel and initramfs images; no entry that `systemd-boot` drops, such as an empty one, and every `linux` entry's kernel and `initrd` present as non-empty files inside `$BOOT`; and for each installed kernel the `modules.dep`, `mkinitcpio` preset, and current image that its `pacman` hooks make, and a `linux` entry that names it. `linux-cachyos-eac` needs no entry, as `sdboot-manage` writes none for it, and a kernel whose preset builds a UKI is not judged.
6. **Finalize** — user `daemon-reload` + PowerDevil re-apply, WirePlumber restart, `paccache -rk2`/`-ruk0`, NetworkManager restart. `~/ry-install/pending-apply` records the live-applies, the restarts and reloads that put a deployed file into effect without a reboot, that a run still owes: those of a run that stops before Finalize, a NetworkManager restart deferred while Wi-Fi carries the default route (or a device whose name starts with `tun`, `tap`, `wg`, `ppp`, `gre`, `sit`, `ip6tnl`, `ipip`, `br`, `macvlan`, `macvtap`, `vlan`, `bond`, `geneve`, `vxlan`, or `nlmon` carries it while any Wi-Fi interface is up), and one after `--install-file` that fails, that a signal or its `RY_RUN_TIMEOUT` cap cuts off, or that finds its unit masked, no user bus, or nftables, `sysctl`, `udevadm`, `iw`, cpupower, or bluez missing. The next full run, or an `--install-file` of the owed file (even when unchanged), applies them unless a reboot already has, and defers the NetworkManager restart again while either still holds; a full run leaves the NetworkManager-dispatcher, Bluetooth, cpupower, sysctl, and udev files to the reboot that follows it.

## Safety and Reliability

**Atomic writes** — temp file, validated where a validator exists (`nft -c`), flushed to disk (`sync`), then `mv -T` and a flush of its directory, as are the backup copies and the fstab and `mkinitcpio.conf` rewrites; for the 4 boot files, a post-write mismatch, or an installed copy that cannot be read back with sudo cached, restores the backup this run took.

**Symlinked destinations** — a managed path that is a symlink is replaced with a regular file at the managed mode.

**Backups** — a `.ry.bak` copy lands in `~/ry-install/backups/` under a slash-encoded name (`/etc/fstab` → `_etc_fstab.ry.bak`) each time a run rewrites one of the 4 boot files or the fstab, replacing the previous copy; a `.ry.bak` copy that fails prints a `WARN`, and the rewrite proceeds. The first rewrite also keeps a `.ry.orig` copy, which no later run replaces, taken from the oldest non-empty copy there is — a `.ry.bak` beside the file from releases before 7.174.0, an earlier `.ry.bak` in `~/ry-install/backups/` — else from the file. It is the file as it stood before ry-install unless ry-install had already written that file when the copy was taken: releases before 7.309.0 kept no `.ry.orig` of these files, and each of their rewrites replaced the `.ry.bak`, so on a host first deployed before 7.309.0 any copy can hold ry-install's own earlier content. A boot file that did not exist before ry-install gets an empty `.ry.absent` marker there, never a `.ry.orig`; a later rewrite puts a `.ry.bak` of ry-install's own file beside the marker. When neither copy, or that marker, can be written there and no older copy exists, a `WARN` says so: a later rewrite's `.ry.orig` then holds ry-install's own content. When the `.ry.orig` copy from an earlier `.ry.bak` fails, that `.ry.bak` is kept rather than replaced, with a `WARN`, and the next rewrite retries the `.ry.orig`.

**fstab rewrite** — ext4 rows get `noatime,lazytime,commit=10` in column 4, replacing `defaults`, `relatime`, `atime`, `strictatime`, `nolazytime`, and every existing `commit=`; every other row is byte-preserved, though a last row without a newline gains one. An ext4 row with fewer than 4 fields, or whose column 4 is all digits (options column missing), is left untouched and turns the `Services: fstab options` summary row `WARN`. A symlinked `/etc/fstab` is never rewritten: one that needs the options turns that row `FAIL`. A power loss can discard up to 10 s of metadata changes, and `lazytime` can leave timestamp-only updates up to 24 h behind on disk.

## Embedded Values

> [!CAUTION]
> `ry-install.fish` and `ry-verify.fish` carry their shared tunables verbatim and ship in lockstep; clone both repos at the same version. A version mismatch leaves `ry-verify.fish` checking values `ry-install.fish` no longer deploys.

All tunables are `set -g` globals; after editing both scripts, re-run or `--install-file` the affected file. `KERNEL_PARAMS` lands in two files, `/etc/kernel/cmdline` and `LINUX_OPTIONS` in `/etc/sdboot-manage.conf`; systemd-boot-manager 21 builds the boot entries' options from the second alone, 22 from the first alone, and 23 and later from the first followed by the second (see [Kernel Parameter Notes](#kernel-parameter-notes)), so `--install-file` both, or re-run.

Both scripts pin each shared array's length in `_ir_validate_counts` as a drift tripwire; `KERNEL_PARAMS:15` is one. The accepted-value sets `_RY_DPM_LEVELS`, `_RY_EPP_LEVELS`, and `_RY_BLUEZ_ROLES` carry no pin, and an array only one script carries, such as `_RY_PKG_MANAGED_SERVICES` here, is pinned in that script alone. Adding or dropping an element also means updating that `NAME:<n>` in each script that pins it; otherwise that script refuses to run with `NAME count drift` and exits `3`. Update any count this README quotes too, such as the 15 kernel tokens in [Managed Files](#managed-files).

A managed file is an element of `SYSTEM_DESTINATIONS` or `USER_DESTINATIONS`, and adding or dropping one takes more than that array's pin: `_RY_MANAGED_FILE_COUNT` in both scripts, which is checked first (`_RY_MANAGED_FILE_COUNT drift`, exit `3`), and, in `ry-install.fish`, `_RY_POST_HOOKS` and its pin, as that array holds one entry per file in the same order. A new file also needs its `_content_*` generator in both scripts and, in `ry-install.fish`, a `_post_<tag>` handler for its hook entry unless an existing tag fits, and a `_rvc_dispatch` case unless one matches its path or its content has a `[Section]` header. Dropping a file also means deleting its checks from `ry-verify.fish`, which look for its path, and for any live value it sets, whatever the arrays hold; left in, they make `--verify` fail once the file is gone. The 4 boot files, `99-cachyos-resolved.conf`, `99-cachyos-nm.conf`, `10-environment.conf`, and `51-ry-bluez-roles.conf` cannot be dropped: `ry-install.fish` exits `3` when its arrays lack one.

### Bootloader Keys

- `LOADER_DEFAULT` = `@saved` → `default` in `loader.conf`
- `LOADER_TIMEOUT` = `0` → `timeout` in `loader.conf`
- `LOADER_CONSOLE_MODE` = `keep` → `console-mode` in `loader.conf`
- `LOADER_EDITOR` = `no` → `editor` in `loader.conf`
- `SDBOOT_DEFAULT_ENTRY` = `manual` → `DEFAULT_ENTRY=` in `sdboot-manage.conf`, a key `sdboot-manage` ignores (`systemd-boot-manager` 21 to 25); `LOADER_DEFAULT` chooses the default entry
- `SDBOOT_OVERWRITE` = `yes` → `OVERWRITE_EXISTING=` in `sdboot-manage.conf`
- `SDBOOT_REMOVE_EXISTING` = `yes` → `REMOVE_EXISTING=` in `sdboot-manage.conf`; each `sdboot-manage gen`, and the `autogen` its pacman hook runs on every kernel install or upgrade, first deletes every `*.conf` in `/boot/loader/entries`, another OS's or a hand-added entry such as memtest86+ too (`PRESERVE_FOREIGN` keeps none in `systemd-boot-manager` 24 and 25); in a multibyte locale that is not UTF-8, such as `ja_JP.EUC-JP`, both then find no kernel and write no entry, so upgrade there with `sudo LC_ALL=C.UTF-8 pacman -Syu`, as the run does
- `SDBOOT_REMOVE_OBSOLETE` = `yes` → `REMOVE_OBSOLETE=` in `sdboot-manage.conf`

### Kernel Parameters

- `amd_pstate=active` — CPPC autonomous mode; the `amd-pstate-epp` scaling driver (`passive` and `guided` load `amd-pstate`: set ry-verify's `EXPECTED_SCALING_DRIVER` to match)
- `btusb.enable_autosuspend=n` — keep the Bluetooth controller powered; no reconnect stalls
- `fsck.mode=force` — full fsck on every boot, not only when the filesystem asks
- `fsck.repair=yes` — auto-repair whatever fsck finds
- `iommu=pt` — passthrough default domain; low DMA overhead
- `ipv6.disable=1` — disable the IPv6 stack
- `mt7925e.disable_aspm=1` — MT7925 endpoint ASPM off; driver-level coredump mitigation
- `nowatchdog` — soft- and hard-lockup detectors off; the CachyOS `sdboot-manage.conf` default
- `nvme_core.default_ps_max_latency_us=0` — NVMe APST off; no power-state exit latency
- `pcie_aspm.policy=performance` — bias every PCIe link away from ASPM
- `processor.max_cstate=1` — cap ACPI C-states at C1; idle-exit latency floor
- `quiet` — suppress boot console noise
- `split_lock_detect=off` — no split-lock throttling penalty in games
- `usbcore.autosuspend=-1` — USB autosuspend off globally
- `zswap.enabled=0` — zswap off from early boot; zram is the swap path

### Initramfs

`HOOKS` order is an invariant: `base` first, `fsck` last, no duplicates, and `systemd` before `autodetect`, `keyboard`, and `sd-vconsole`; `autodetect` before `microcode` and `modconf`; `keyboard` before `sd-vconsole`; `modconf` before `kms`; `block` before `filesystems`. The order is checked, with hook and module presence, before `mkinitcpio.conf` is deployed and by an `--install-file` of `mkinitcpio.conf`, which also runs the preflight disk-space gate. An `--install-file` of `/etc/kernel/cmdline`, `sdboot-manage.conf`, or `loader.conf` runs `sdboot-manage gen` and `bootctl --graceful update`, without `mkinitcpio -P` or either check.

- `MKINITCPIO_MODULES` = `amdgpu` → `MODULES=()`
- `MKINITCPIO_HOOKS` = `base`, `systemd`, `autodetect`, `microcode`, `modconf`, `kms`, `keyboard`, `sd-vconsole`, `block`, `filesystems`, `fsck` → `HOOKS=()`
- `MKINITCPIO_COMPRESSION` = `zstd` → `COMPRESSION=`
- `MKINITCPIO_COMPRESSION_OPTIONS` = `-3` → `COMPRESSION_OPTIONS=()`

### Service Keys

`DNSOverTLS=` and `DNSSEC=` are unset by design — the router does DoT upstream and validates DNSSEC. `NM_WIFI_POWERSAVE` is `2` because the MT7925 spikes latency otherwise. `CPUPOWER_GOVERNOR` is `powersave` so the CPPC floor is the lowest nonlinear performance level instead of the nominal one `performance` sets, unless the BIOS programs a CPPC minimum; an `EPP_PREFERENCE` of `performance` steers the firmware toward performance and stays writable. `BLACKLIST_AMDXDNA` is `false` because the IOMMU is on; [Kernel Parameter Notes](#kernel-parameter-notes) has the reverse switch. `WP_BLUEZ_ROLES` is the role list WirePlumber documents as its default, minus `hfp_hf` and `hfp_ag`, so a Bluetooth speaker with a microphone, such as the Marshall Middleton II, stays on A2DP when an app opens a microphone. As an explicit list, `WP_BLUEZ_ROLES` also leaves off the `bap_bcast_*` (Auracast) and `asha_sink` (hearing aid) roles PipeWire enables when the key is unset.

- `RESOLVED_MDNS` = `no` → `MulticastDNS=`
- `RESOLVED_LLMNR` = `no` → `LLMNR=`
- `NM_DISPATCHER_LOGLEVELMAX` = `notice` → `LogLevelMax=`
- `COUNTRY` = `US` → `COUNTRY=`
- `LOGIND_IGNORE_KEYS` = 8 power, suspend, hibernate, and reboot keys → `Handle*Key*=ignore`
- `NM_WIFI_BACKEND` = `wpa_supplicant` → `wifi.backend=`
- `NM_WIFI_POWERSAVE` = `2` (disabled) → `wifi.powersave=`
- `NM_LOG_LEVEL` = `WARN` → `level=`
- `CPUPOWER_GOVERNOR` = `powersave` → `GOVERNOR=`
- `BT_AUTO_ENABLE` = `true` → `AutoEnable=`
- `BT_FAST_CONNECTABLE` = `true` → `FastConnectable=`
- `BT_RECONNECT_ATTEMPTS` = `3` → `ReconnectAttempts=`
- `WP_BLUEZ_ROLES` = `a2dp_sink a2dp_source bap_sink bap_source` → `bluez5.roles` in `monitor.bluez.properties`
- `GPU_DPM_LEVEL` = `high` → udev `ATTR{device/power_dpm_force_performance_level}`
- `EPP_PREFERENCE` = `performance` → udev `ATTR{cpufreq/energy_performance_preference}`
- `BLACKLIST_AMDXDNA` = `false` → nothing; `true` emits `blacklist amdxdna`

### Session Environment

ry-install writes each `ENV_VARS` entry literally. ry-verify compares the installed value with that exact text. Both scripts exit `3` for values that `environment.d` could discard or rewrite, including empty values, quotes, backslashes, `$`, leading or trailing blanks, invalid UTF-8 and Unicode noncharacters such as U+FFFE.

ASCII controls anywhere in an entry also cause exit `3`. The same applies to private-use characters from U+F600 through U+F6FF (U+F500 through U+F6FF under fish 4), which fish can interpret as non-UTF-8 bytes.

New values reach programs started after the next graphical login; a running Steam keeps its old environment. Under proton-cachyos, a `PROTON_LOG=1` run also needs the `WINEDEBUG` value below, `DXVK_LOG_LEVEL=info`, `VKD3D_DEBUG=warn`, and `VKD3D_SHADER_DEBUG=fixme` in that title's launch options, because Proton fills in its logging values only where a variable is unset:

```
WINEDEBUG=+timestamp,+pid,+tid,+seh,+unwind,+threadname,+debugstr,+loaddll,+mscoree
```

- `DXVK_LOG_LEVEL=none` — DXVK logging off
- `GSK_RENDERER=gl` — GTK4 GL renderer; the Vulkan renderer aborts on gfx1151
- `MANGOHUD=1` — HUD on for Vulkan titles
- `MANGOHUD_DLSYM=1` — OpenGL dlsym hook, already MangoHud's default; 0.8.4 never reads it
- `MESA_SHADER_CACHE_MAX_SIZE=16G` — Mesa shader cache cap; Proton titles on the per-game cache use Mesa's single-file cache, which has no cap
- `POWERDEVIL_NO_DDCUTIL=1` — PowerDevil DDC/CI off; silences `org_kde_powerdevil` i2c errors
- `PROTON_LOCAL_SHADER_CACHE=1` — proton-cachyos per-game shader cache in the Steam library's `shadercache/<appid>`; opt-in, and it switches Mesa to the single-file cache
- `RADV_PERFTEST=nggc,nircache` — RADV NGG culling (opt-in on GFX11+) and the per-stage NIR cache; a per-title `RADV_PERFTEST=` replaces both
- `SDL_GAMECONTROLLER_IGNORE_DEVICES=0x3434/0x0e20,0x3434/0xd030,0x3434/0x0b00` — SDL games skip the Keychron K2 HE, Link receiver, and Q0 HE joystick interfaces; needs Steam Input off per title; under proton-cachyos, `wayland` in a Wayland session keeps the list only with `PROTON_NO_STEAMINPUT=0`, and `sdlinput` always drops the list
- `VKD3D_DEBUG=none` — vkd3d logging off
- `VKD3D_SHADER_DEBUG=none` — vkd3d shader logging off
- `WINEDEBUG=-all` — Wine debug channels off

### Sysctl Overrides

The drop-in ships at priority `95`, after the vendor `70-cachyos-settings.conf`. `vm.page-cluster` is left to the vendor file, which sets `0`.

- `kernel.nmi_watchdog` = `0` — NMI watchdog off
- `net.core.default_qdisc` = `fq` — pairs with BBR
- `net.ipv4.tcp_congestion_control` = `bbr` — BBR congestion control
- `net.ipv4.tcp_notsent_lowat` = `16384` — cap the unsent buffer at 16 KiB
- `net.ipv4.tcp_slow_start_after_idle` = `0` — keep the congestion window across idle
- `vm.compaction_proactiveness` = `0` — proactive compaction off
- `vm.max_map_count` = `2147483642` — map headroom for games (SteamOS value)
- `vm.watermark_boost_factor` = `0` — watermark boosting off
- `vm.watermark_scale_factor` = `125` — wider reclaim band for zram swap

## Packages

**Install** (`PKGS_ADD`, 18) — `nvme-cli`, `cachyos-gaming-meta`, `cachyos-gaming-applications`, `cachyos-benchmarker`, `lib32-mesa`, `mkinitcpio-firmware`, `fd`, `sd`, `dust`, `procs`, `bottom`, `htop`, `lm_sensors`, `rtkit`, `realtime-privileges`, `pipewire-jack`, `nftables`, `pacman-contrib`. A missing member becomes a `-Syu` target; an installed one is left to the system upgrade, so an `IgnorePkg` hold on it stands and a newer local build is not downgraded. On a `jack2` host, `pipewire-jack` replaces `jack2` after `-Syu`; an installed `-git` or `-bin` build that provides and conflicts with a member is replaced the same way, as is any installed package that conflicts with a dependency of a missing member. When other packages need what the replaced one provided, such as `mesa` from `mesa-git`, the repository package of that name is installed with the member. To keep such a package, drop from `PKGS_ADD` in both scripts the member whose swap removes it — see [Embedded Values](#embedded-values).

**Remove** (`PKGS_DEL`, 9) — `plymouth`, `cachyos-plymouth-bootanimation`, `cachyos-plymouth-theme`, `breeze-plymouth`, `plymouth-kcm`, `micro`, `cachyos-micro-settings`, `cachy-update`, `kdeconnect`.

**Vulkan** (`EXPECTED_VULKAN_PKGS`, 2) — `vulkan-radeon`, `lib32-vulkan-radeon`. `chwd` installs both RADV drivers. A missing one becomes a `-Syu` target, so `--noconfirm` never has to pick a `vulkan-driver` or `lib32-vulkan-driver` provider; an installed one is left to the system upgrade, so an `IgnorePkg` hold on it stands. A conflicting `-git` or `-bin` build is replaced as under Install; to keep one, drop from `EXPECTED_VULKAN_PKGS` in both scripts the member whose swap removes it — see [Embedded Values](#embedded-values).

## Units

**Masked** (`MASK`, 11) — `ananicy-cpp.service`, `power-profiles-daemon.service`, `NetworkManager-wait-online.service`, `avahi-daemon.service`, `avahi-daemon.socket`, `ufw.service`, `sleep.target`, `suspend.target`, `hibernate.target`, `hybrid-sleep.target`, `suspend-then-hibernate.target`.

**Enabled** (`EXPECTED_SERVICES`, 5) — `fstrim.timer`, `NetworkManager.service`, `cpupower.service`, `nftables.service`, `bluetooth.service`.

## Tuning Notes

### Gaming Stack

- `/dev/ntsync` — Proton reads it directly; `PROTON_NO_NTSYNC=1` opts out.
- `PROTON_FSR4_UPGRADE=1` — the proton-cachyos lever that upgrades FSR 3.1 titles to FSR 4; set it per title in the Steam launch options, never session-wide; a version can be pinned as `PROTON_FSR4_UPGRADE=4.0.0` (`4.0.0` or `4.1.1`; more only through OptiScaler). `PROTON_FSR4_INDICATOR=1` draws only the watermark and is not shipped.
- `cpu_stats` ships enabled; `cpu_temp` stays commented out — to turn it on, add it on its own line in the MangoHud generator of both scripts and in ry-verify's `_verify_static_user` directive list, then `--install-file` the file. Up to MangoHud 0.8.4 it shows 0 °C on this APU: MangoHud takes `apu_cpu_temp` from `gpu_metrics`, which reads 0 here, whatever `cpu_custom_temp_sensor` names; from 0.8.5 on a 0 there gives way to that sensor, or `k10temp`. Zen 5 `cpu_power` is open upstream ([MangoHud #1794](https://github.com/flightlessmango/MangoHud/issues/1794)).
- `game-performance` — the CachyOS wrapper drives `powerprofilesctl`, or `tlpctl` under TLP; with `power-profiles-daemon` masked here it runs the game unchanged, and with neither command installed it exits `1` without starting the game; the profile pins the `powersave` governor with EPP `performance` instead.

### Bluetooth Audio

- `WP_BLUEZ_ROLES` leaves out HFP and HSP, so a Bluetooth speaker's microphone is unavailable. To take calls through the speaker, add `hfp_hf hfp_ag` in both scripts, raise the `WP_BLUEZ_ROLES:4` tripwire to `6` in each `_ir_validate_counts`, then `--install-file` the drop-in; the `wpctl` command after this list keeps A2DP until you pick the headset profile for a call.
- LE Audio needs `Experimental = true` and `KernelExperimental = 6fbaf188-05e0-496a-9885-d6ddfdb4e03e` (ISO socket) under `[General]` in `/etc/bluetooth/main.conf`; the profile's `main.conf` sets neither, so the `bap_*` roles stay idle and audio plays over A2DP.

```fish
wpctl settings --save bluetooth.autoswitch-to-headset-profile false
```

### Kernel Parameter Notes

Adding or dropping a token means editing `KERNEL_PARAMS` in both scripts and its `KERNEL_PARAMS:15` tripwire in each `_ir_validate_counts`, plus the [Kernel Parameters](#kernel-parameters) list, the token count in [Managed Files](#managed-files), and each `KERNEL_PARAMS:15` quoted here and in ry-verify's README — see [Embedded Values](#embedded-values); otherwise both scripts exit `3` with `KERNEL_PARAMS count drift`.

- `iommu=pt` — IOMMU on for the XDNA NPU, VFIO, and SR-IOV; to shed the DMA-mapping overhead on a box using none of them, add `amd_iommu=off` and set `BLACKLIST_AMDXDNA` to `true` in both scripts, then re-run.
- `ipv6.disable=1` — the ruleset carries the ICMPv6 base accept, so a boot without the token gets working NDP; for dual-stack, drop the token, add any service-specific IPv6 rules, and re-run; while the token is absent, every ry-install run and every ry-verify run other than `--check` prints a Dual-stack reminder `WARN`, which ry-verify counts in its Combined line.
- `pcie_aspm.policy=performance` — addresses Bluetooth reconnect and NVMe latency; plain `pcie_aspm=off` only inherits the BIOS state.
- `mt7925e.disable_aspm=1` — pairs with `pcie_aspm.policy=performance` at the endpoint driver; coredumps are still reported on the Wi-Fi adapter without it. Drop either token to restore the default.
- `LINUX_FALLBACK_OPTIONS="quiet"` — a fallback entry would carry none of the managed kernel parameters but `quiet`, so it would boot with IOMMU DMA translation instead of passthrough, IPv6 enabled, and firmware-default ASPM. No `systemd-boot-manager` from 17 on writes one here, even with a fallback initramfs image in `/boot`: 17 to 21 look for that image in `/` instead of in the ESP, and 22 and later write no fallback entry and ignore this key. From 22, `sdboot-manage` builds each entry's `options` line from `/etc/kernel/cmdline`. From 23, `sdboot-manage` also appends `LINUX_OPTIONS`, so the line carries every managed token twice — harmless, since both copies hold the same value, and ry-verify faults a token only when it is missing or another value of its key comes after it.
- `timeout 0` with `default @saved` — with no saved entry to match (no `LoaderEntryLastBooted` EFI variable, as on the first boot under `@saved` or after an NVRAM reset, or one naming an entry since removed), systemd-boot picks by its own sort order; hold a key at power-on and select the tuned entry once.

## BIOS

Multi-thread gains flatten past ~85 W. Under `Advanced → AMD CBS → SMU Common Options`, set `SPL Control` and `PPT Control` to Manual and `SPL = fPPT = sPPT = 85000` (mW, 85 W; stock boosts to 140 W), set `STAPM Boost Override = 1` with `STAPM Boost = 0`, and leave `TjMax` at its default `0x5A` (90 °C). The 85 W limits are this profile's own choice: [gtr9pro-bios-reference](https://github.com/ryanmusante/gtr9pro-bios-reference), which lists each setting's options and codes, advises Auto for all of these but `TjMax`.

## Troubleshooting

**Boot failure.** Boot a live USB. Mount the installed root at `/mnt` and the ESP at `/mnt/boot`. If `/boot` is a symlink, mount the ESP at its target under `/mnt`, such as `/mnt/efi`. Confirm both mounts, then use `arch-chroot /mnt` and start fish inside the installed system.

> [!CAUTION]
> Check for active package managers and image builds first. Never remove an active lock. Only a confirmed stale lock warrants the following command.

```fish
# DANGER: Skip this command unless you have confirmed the lock is stale.
rm -f /var/lib/pacman/db.lck
```

Recreate the loader paths if needed. Without both the entries directory and `loader.conf`, `sdboot-manage gen` stops. The next full install restores the loader settings. An interrupted upgrade can leave kernel images or presets missing. Reinstalling the kernels reruns the package hooks that restore them.

```fish
mkdir -p /boot/loader/entries
touch /boot/loader/loader.conf
pacman -Syu (cat /usr/lib/modules/*/pkgbase)
```

If the reinstall fails or finds nothing to do, check `pacman -Dk`. An interruption during unpacking can leave the description file for `linux-cachyos-<version>` missing. **Only for that diagnosis**, back up the affected database directory and replace `<version>` with the exact damaged version before using this alternative repair.

```fish
# DANGER: Remove only the confirmed damaged record after backing it up.
rm -r '/var/lib/pacman/local/linux-cachyos-<version>'
# DANGER: This permits replacement of files under /usr/lib/modules.
pacman -Syu --overwrite '/usr/lib/modules/*' linux-cachyos
```

Only after a successful reinstall, rebuild the images and entries. Check the results and the referenced files before rebooting.

```fish
mkinitcpio -P && sdboot-manage gen && bootctl --graceful update
```

**PipeWire permission denied** — `sudo usermod -aG realtime $USER`, then log in again; the `realtime` group comes from `realtime-privileges`.

**Bluetooth speaker will not auto-reconnect** — `bluetoothctl trust <MAC>`, then power the speaker on after login.

**Network printer not discovered** — the profile masks Avahi and turns mDNS off, so add the printer by address: `sudo lpadmin -p <name> -E -v ipp://<printer-ip>/ipp/print -m everywhere`, where `<printer-ip>` is the address the router's DHCP server assigned; a DHCP reservation keeps that address fixed.

**libvirt and QEMU NAT** — `forward { policy drop; }` breaks guest WAN access. VMs are out of scope; if you run them, do **not** duplicate NAT (libvirt's `guest_nat` already masquerades `192.168.122.0/24`).

## Uninstall

There is no automated uninstaller. Use [Managed Files](#managed-files) as the rollback reference.

1. **Restore firewall coverage.** Use `sudo systemctl unmask` with the 11 units under [Units](#units). Include both Avahi units to restore mDNS. If UFW protected the host before installation, run `sudo ufw enable`. CachyOS normally enables it, but the installer ran `ufw --force disable` and set `ENABLED=no` in `/etc/ufw/ufw.conf`. Unmasking `ufw.service` alone leaves it with no rules to load. Confirm replacement firewall coverage before disabling nftables.
2. **Remove managed configuration.** Back up local changes. Run `sudo systemctl disable --now nftables` before removing its ruleset to prevent a failed unit. Remove only the 11 [system files](#system) with `sudo rm` and the three [user files](#user) with `rm`. Run `systemctl --user restart wireplumber.service`. Leave the four boot files for step 3.
   - Restore the stock `/etc/bluetooth/main.conf`, `/etc/default/cpupower-service.conf` and `/etc/nftables.conf` with `sudo pacman -S bluez cpupower nftables`. Omit any package that is absent. Omit `nftables` if step 4 will remove it.
3. **Restore boot files and fstab.** Never remove `/etc/fstab` or `/boot/loader/loader.conf`. Step 5 needs the loader configuration and `/etc/mkinitcpio.conf`. Inspect the [four boot files](#boot) and fstab against `~/ry-install/backups/`. Older deployments can have backups beside each file. Keep the backups until you verify recovery, then remove obsolete copies.
   - **Absent marker.** A `.ry.absent` marker takes priority over a `.ry.bak`. The installer created the file and a later backup contains the profile. Edit a marked `loader.conf` in place. For another marked boot file, use `sudo rm` only on that confirmed path. After removing a marked `mkinitcpio.conf`, reinstall the default with `sudo pacman -S mkinitcpio`.
   - **No marker.** Restore the matching `*.ry.orig`, or `*.ry.bak` if the original is unavailable. Before 7.309.0, or after a warning about marker creation, an installer-created file such as `/etc/kernel/cmdline` may lack a marker. Treat it as marked even if an original copy exists.
   - **Older deployments.** On hosts first deployed before 7.309.0, either backup may contain the profile itself. Look for `KERNEL_PARAMS` tokens in `LINUX_OPTIONS`. If needed, remove only the affected profile copy of `/etc/sdboot-manage.conf` or `/etc/mkinitcpio.conf` and restore the default with `sudo pacman -S systemd-boot-manager` or `sudo pacman -S mkinitcpio`, respectively. Revert `/etc/fstab`, `/etc/kernel/cmdline` or `loader.conf` by hand where appropriate.
4. **Reverse package changes.** Most package changes are optional to reverse. Check the restored `HOOKS` array before rebuilding. The CachyOS installer includes `plymouth` by default. If it is listed, run `sudo pacman -S --needed plymouth` or remove that hook from the line. Otherwise `mkinitcpio -P` fails, the `&&` chain skips `sdboot-manage gen` and the boot entries retain the profile’s kernel options.
   - Restore only the `PKGS_DEL` members the installer removed. Use `sudo pacman -Syu --needed` followed by the affected names. The run summary gives only a count. Find names in the install log records `PKG_REMOVE_BATCH_OK`, `PKG_REMOVE_BATCH_GONE`, `PKG_REMOVE_OK` and `PKG_REMOVE_CASCADE_OK`.
   - Use the run’s `installed` lines in `/var/log/pacman.log` to identify additions from `PKGS_ADD`. Exclude preexisting packages from both commands. Preview the filtered list with `sudo pacman -Rsu --print`. Review every target before using `sudo pacman -Rnsu` with the same list. The `-u` flag skips packages still required, such as `pipewire-jack` for `ffmpeg` or `lm_sensors` for `mesa`.
   - The installer marked every installed `PKGS_ADD` member explicit. To restore the previous status of a dependency, run `sudo pacman -D --asdeps` followed by its name. One example is `nftables`, which `iptables` requires.
   - Use `sudo pacman -S` to restore displaced packages such as `jack2`. Find names after `removed` in `PKG_CONFLICT_SWAP_OK` or, for swaps that failed after removal, `PKG_CONFLICT_SWAP_FAIL`, `PKG_CONFLICT_SWAP_LAPSE` or `PKG_CONFLICT_SWAP_NORUN`. Keep both Vulkan drivers. See [Packages](#packages) for all three lists.
5. **Rebuild and verify.** Run the command below. `env -C /` starts `mkinitcpio` in `/` to avoid directories that root cannot enter, such as your own `sshfs` mount. `LC_ALL=C.UTF-8` lets `sdboot-manage gen` find kernels even under a multibyte locale such as `ja_JP.EUC-JP`. Verify the rebuilt images and boot entries. Run `sudo systemctl reboot` only after every step succeeds.

```fish
sudo env -C / mkinitcpio -P && sudo LC_ALL=C.UTF-8 sdboot-manage gen && sudo bootctl --graceful update
```

## Contributing

Questions and bug reports: [GitHub issues](https://github.com/ryanmusante/ry-install/issues). Single-host scope — open an issue before a PR.

## License

MIT — see [LICENSE](LICENSE).
