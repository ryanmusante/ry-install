# ry-install

**Version 7.311.0** · [Changelog](CHANGELOG.md)

ry-install deploys a tuned CachyOS profile on the Beelink GTR9 Pro (Ryzen AI Max+ 395 / gfx1151 / Strix Halo). In one unattended, idempotent run, `ry-install.fish` renders 18 [Managed Files](#managed-files), installs and removes `pacman` packages, masks and enables systemd units, and rewrites the fstab. Verification ships separately as [ry-verify](https://github.com/ryanmusante/ry-verify).

## Quick Start

> [!WARNING]
> Run as your normal user — never run the script itself with `sudo`. Meet [Requirements](#requirements) first. The unattended run **removes packages** ([Packages](#packages)). Reboot, then verify with [ry-verify](https://github.com/ryanmusante/ry-verify).

```fish
git clone https://github.com/ryanmusante/ry-install.git ~/src/ry-install
cd ~/src/ry-install
chmod +x ry-install.fish
sudo -v
./ry-install.fish
```

A run that reaches Preflight closes with the Totals line and a verdict: `PASS` or `PASS-WITH-WARNINGS` on exit `0`, otherwise `PREFLIGHT`, `FAIL`, or `FAIL-BOOT-CRITICAL`; the startup gates (root UUID, root layout, hardware, embedded values) and the lock stop earlier with `[ERR]` lines only, and a signal ends a run with exit `128+N` and no verdict — see [Exit Codes](#exit-codes).

## Requirements

| Requirement | Detail |
|---|---|
| OS | CachyOS (Arch-based) with `[multilib]` enabled (the default; `lib32-mesa` and `lib32-vulkan-radeon` need it), systemd 250 or newer, systemd-boot with BLS entries, the ESP mounted at `/boot`, or `/boot` a symlink to the ESP's mount point (no XBOOTLDR) |
| Root filesystem | not on a btrfs subvolume (the CachyOS installer's btrfs layout), ZFS, device-mapper (dm-crypt, LVM), or md RAID — `/etc/kernel/cmdline` carries no `rootflags=subvol=` (a btrfs subvolume root mounts where `sdboot-manage`'s own root probe adds it to the entries, as `systemd-boot-manager` 25 does, while a UKI built from the file mounts the default subvolume, the top level unless `btrfs subvolume set-default` changed it) or `rd.luks.*`, and `HOOKS` no `zfs`, `sd-encrypt`, `lvm2`, or `mdadm_udev`; on such a root the run exits `3`, as does an `--install-file` of `/etc/kernel/cmdline`, or of `mkinitcpio.conf` on ZFS, device-mapper, or md RAID |
| Shell | fish 3.6 or newer, with its default `regex-easyesc` feature on |
| Hardware | CPU matching `Ryzen AI Max` — on any other CPU the run exits `3` unless overridden via [Environment Overrides](#environment-overrides) |
| BIOS | flat 85 W ceiling, `TjMax = 90 °C` — see [BIOS](#bios) |
| Privileges | normal user with sudo rights; `sudo -v` cached before the run and re-armed every 30 s — when no credential is cached, the run prompts if stdin and stderr are both a TTY, and exits `3` if either is not, if the prompt fails, if no credential ends up cached (`timestamp_timeout=0`), or if the credential is tied to the parent process (`timestamp_type=ppid`); an `--install-file` of a user file needs no sudo |
| Tools | GNU coreutils, `findmnt`, `awk`, `grep`, `find`, `cmp`, `curl`, `getent`, `pacman`, `mkinitcpio`, `sdboot-manage`, `bootctl`, `systemctl` |
| Packages | `cpupower` and `bluez`, which CachyOS's installer selects by default and ry-install does not add, for `cpupower.service` and `bluetooth.service`; without one, its unit is skipped with a `WARN` |

## Usage

> [!CAUTION]
> `--install-file` of a boot config runs the boot cascade, even when the file is unchanged; its dependency and ESP gates run before the write (exit `3`), and a cascade failure exits `4` — **do not reboot** until it succeeds.

The bare invocation is the unattended install, all 6 phases; `--install-file <path>` re-deploys one managed file. `--verify` and `--check` belong to [ry-verify](https://github.com/ryanmusante/ry-verify) and, like positional arguments, exit `2` here. `--help` (`-h`) and `--version` (`-v`) are the only stdout output — every result goes to stderr.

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
| `1` | a failed install step; a sourced or piped run, refused before any option is read; or `-h`/`-v` output lost to a full or broken stdout, or under fish 3 a closed one (fish 4 reopens a closed stdout on `/dev/null`) |
| `2` | bad arguments, a non-absolute, unmanaged, or repeated `--install-file`, or root misuse |
| `3` | a missing dependency; uncached sudo that no TTY prompt resolved, or a sudo credential tied to the parent process; a failed gate (root UUID, root layout, hardware, embedded values, systemd, disk, ESP, pacman lock, network); a fish universal variable named like internal state; fish older than 3.6 or an unparsable fish version; fish's `regex-easyesc` feature turned off; failed config validation; an unusable HOME, `~/ry-install` tree (a symlinked lock directory, or a lock directory, pidfile, or lock claim that cannot be created, among them), or `/tmp` |
| `4` | boot-critical — boot cascade or post-rebuild sanity failed, or an earlier package or boot-file failure blocked the rebuild; **do not reboot**, resolve first |
| `5` | lock — another live instance holds or is reclaiming the lock; a stale pidfile, or the claim of a reclaimer that died, is reclaimed; an ambiguous one fails closed; the lock lives in `~/ry-install`, so a run under another HOME or user is not excluded |
| `128+N` | ended by signal `N`: HUP, INT, ABRT, or TERM (`129`, `130`, `134`, `143`) once the running command ends — a terminal Ctrl-C reaches that command too, while a `kill` of the ry-install process alone waits for it — after cleanup, with no Totals line or verdict; in a full run, a signal between the `mkinitcpio.conf` seed and a passing `-Syu` restores the original from its pre-seed snapshot, or, when it cannot, names that `/run/ry-install` snapshot to restore by hand; **DO NOT REBOOT** prints when the signal lands during a pacman transaction or the boot rebuild, cut short or not, or follows a package, boot-file, `mkinitcpio.conf` revert, boot-rebuild, or sanity failure whose own banner has not printed yet, or a pacman pass or removal that failed mid-transaction before the boot rebuild redid its hooks; any other fatal signal, such as KILL (`137`) or USR1 (`138`), ends the run without cleanup or that warning |

## Environment Overrides

Skipping the hardware check is the risky override — a wrong-CPU deploy writes an incorrect kernel cmdline and initramfs `MODULES`.

- `RY_RUN_TIMEOUT=<sec>` — per-command wall-clock cap; default `3600`, `0` disables; package, boot, and database commands get at least `7200`. At the cap a command gets `SIGTERM`, then `SIGKILL` 10 s later; `pacman` gets `SIGINT`, which lets it finish the package or hooks in progress and release `/var/lib/pacman/db.lck`, then `SIGKILL` 600 s later. Under `sudo`, which relays `SIGTERM` and `SIGINT`, the `SIGKILL` reaches `sudo` alone: that ends the command too in a terminal session, while without one the command keeps running. A `pacman -Syu` that fails while `db.lck` is held skips the `-Syyu` retry and fails the package step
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

1. **Preflight** — sudo cache, dependency, systemd, disk, ESP, pacman-lock, and network gates; a warn-only time-sync check; config validation. The first failed gate ends the run with exit `3`.
2. **Packages** — seed `mkinitcpio.conf`, `pacman -Syu`, install any `PKGS_ADD` or `EXPECTED_VULKAN_PKGS` member not yet installed (`PKGS_ADD` re-marked explicit even when `-Syu` fails, unless `/var/lib/pacman/db.lck` is still held), refresh `updatedb`/`pkgfile`. A member of either list that an installed package conflicts with, directly or through a dependency, installs after `-Syu`, replacing the conflicting package; the run summary names each package removed this way. A `-Syu` that fails, or is skipped because the pacman database is locked or the `mkinitcpio.conf` seed failed to deploy, restores the original `mkinitcpio.conf` from a snapshot taken before the seed, and Configuration leaves it in place; with no snapshot (the file was absent or could not be copied), a failed seed is still held, but a seed that landed before a failed or skipped `-Syu` stays. A signal between the seed and a passing `-Syu` restores the original from that snapshot too (see [Exit Codes](#exit-codes)).
3. **Configuration** — deploy 18 embedded configs atomically. If `nft -c` fails because `-Syu` removed the running kernel's module tree, the run leaves `/etc/nftables.conf` undeployed and turns the `Configuration: file deployment` summary row `FAIL`; reboot, then re-run.
4. **Services** — 6 steps, in order:
   1. fstab options
   2. resolved restart
   3. package removal — `PKGS_ADD` re-marked explicit first; held after an earlier package or boot-file failure, or when that re-mark fails
   4. mask — `ufw.service` only once the nftables default-deny is live, after `ufw --force disable` flushes an active ufw's rules, and a `SECURITY` `WARN` when it is already masked and nftables is down; a unit that masks but fails to stop is a `WARN`, and the next full run stops it
   5. enable — a unit not installed, or one that enables but fails to start, is a `WARN`; an already-enabled `NetworkManager.service` (the CachyOS installer enables it) is left as is and started when it is not running
   6. regulatory domain
5. **Boot** — `mkinitcpio -P`, `sdboot-manage gen`, `bootctl --graceful update`, boot sanity: non-empty kernel and initramfs images, and every `linux` entry's kernel and `initrd` present as non-empty files inside `$BOOT`.
6. **Finalize** — user `daemon-reload` + PowerDevil re-apply, WirePlumber restart, `paccache -rk2`/`-ruk0`, NetworkManager restart. `~/ry-install/pending-apply` records what a run still owes: the restarts of a run that stops before Finalize, a NetworkManager restart deferred while Wi-Fi carries the default route (or a device whose name starts with `tun`, `tap`, `wg`, `ppp`, `gre`, `sit`, `ip6tnl`, `ipip`, `br`, `macvlan`, `macvtap`, `vlan`, `bond`, `geneve`, `vxlan`, or `nlmon` carries it while any Wi-Fi interface is up), and an `--install-file` systemd-resolved, NetworkManager, or WirePlumber restart or PowerDevil re-apply that fails or finds no user bus. The next full run, or an `--install-file` of the owed file (even when unchanged), applies them unless a reboot already has, and defers the NetworkManager restart again while either still holds.

## Safety and Reliability

**Atomic writes** — temp file, validated where a validator exists (`nft -c`), flushed to disk (`sync`), then `mv -T` and a flush of its directory, as are the backup copies and the fstab and `mkinitcpio.conf` rewrites; for the 4 boot files, a post-write mismatch, or an installed copy that cannot be read back with sudo cached, restores the backup this run took.

**Symlinked destinations** — a managed path that is a symlink is replaced with a regular file at the managed mode.

**Backups** — a `.ry.bak` copy lands in `~/ry-install/backups/` under a slash-encoded name (`/etc/fstab` → `_etc_fstab.ry.bak`) each time a run rewrites one of the 4 boot files or the fstab, replacing the previous copy; a `.ry.bak` copy that fails prints a `WARN`, and the rewrite proceeds. The first rewrite also keeps a `.ry.orig` copy, which no later run replaces: the file as it stood before ry-install first rewrote it, taken from the oldest non-empty copy there is — a `.ry.orig` beside the file from releases before 7.176.0, a `.ry.bak` beside it from releases before 7.174.0, an earlier `.ry.bak` in `~/ry-install/backups/` — else from the file. Releases from 7.176.0 to 7.308.x kept only the rolling `.ry.bak`, so where they rewrote a file more than once and no copy from an earlier release lies beside it, that copy, and the `.ry.orig` taken from it, already hold ry-install's own earlier content. A boot file that did not exist before ry-install gets an empty `.ry.absent` marker there instead, and never a `.ry.orig`. When neither copy, or that marker, can be written there and no older copy exists, a `WARN` says so: a later rewrite's `.ry.orig` then holds ry-install's own content. When the `.ry.orig` copy from an earlier `.ry.bak` fails, that `.ry.bak` is kept rather than replaced, with a `WARN`, and the next rewrite retries the `.ry.orig`.

**fstab rewrite** — ext4 rows get `noatime,lazytime,commit=10` in column 4, replacing `defaults`, `relatime`, `atime`, `strictatime`, `nolazytime`, and every existing `commit=`; every other row is byte-preserved, though a last row without a newline gains one. An ext4 row with fewer than 4 fields, or whose column 4 is all digits (options column missing), is left untouched and turns the `Services: fstab options` summary row `WARN`. A symlinked `/etc/fstab` is never rewritten: one that needs the options turns that row `FAIL`. A power loss can discard up to 10 s of metadata changes, and `lazytime` can leave timestamp-only updates up to 24 h behind on disk.

## Embedded Values

> [!CAUTION]
> `ry-install.fish` and `ry-verify.fish` carry their shared tunables verbatim and ship in lockstep; clone both repos at the same version. A version mismatch leaves `ry-verify.fish` checking values `ry-install.fish` no longer deploys.

All tunables are `set -g` globals; after editing both scripts, re-run or `--install-file` the affected file. `KERNEL_PARAMS` lands in two files, `/etc/kernel/cmdline` and `LINUX_OPTIONS` in `/etc/sdboot-manage.conf`; systemd-boot-manager 21 builds the boot entries' options from the second alone, 22 from the first alone, and 23 and later from the first followed by the second (see [Kernel Parameter Notes](#kernel-parameter-notes)), so `--install-file` both, or re-run.

Both scripts pin each shared array's length in `_ir_validate_counts` as a drift tripwire; `KERNEL_PARAMS:15` is one. The accepted-value sets `_RY_DPM_LEVELS`, `_RY_EPP_LEVELS`, and `_RY_BLUEZ_ROLES` carry no pin, and an array only one script carries, such as `_RY_PKG_MANAGED_SERVICES` here, is pinned in that script alone. Adding or dropping an element also means updating that `NAME:<n>` in each script that pins it; otherwise that script refuses to run with `NAME count drift` and exits `3`. Update any count this README quotes too, such as the 15 kernel tokens in [Managed Files](#managed-files).

### Bootloader Keys

- `LOADER_DEFAULT` = `@saved` → `default` in `loader.conf`
- `LOADER_TIMEOUT` = `0` → `timeout` in `loader.conf`
- `LOADER_CONSOLE_MODE` = `keep` → `console-mode` in `loader.conf`
- `LOADER_EDITOR` = `no` → `editor` in `loader.conf`
- `SDBOOT_DEFAULT_ENTRY` = `manual` → `DEFAULT_ENTRY=` in `sdboot-manage.conf`
- `SDBOOT_OVERWRITE` = `yes` → `OVERWRITE_EXISTING=` in `sdboot-manage.conf`
- `SDBOOT_REMOVE_EXISTING` = `yes` → `REMOVE_EXISTING=` in `sdboot-manage.conf`; each `sdboot-manage gen`, and the `autogen` its pacman hook runs on every kernel install or upgrade, first deletes every `*.conf` in `/boot/loader/entries`, another OS's or a hand-added entry such as memtest86+ too (`PRESERVE_FOREIGN` keeps none in `systemd-boot-manager` 24 and 25)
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

`HOOKS` order is an invariant: `base` first, `fsck` last, no duplicates, and `systemd` before `autodetect`, `keyboard`, and `sd-vconsole`; `autodetect` before `microcode` and `modconf`; `keyboard` before `sd-vconsole`; `modconf` before `kms`; `block` before `filesystems`. The order is checked, with hook and module presence, before `mkinitcpio.conf` is deployed and by an `--install-file` of `mkinitcpio.conf`, which also runs the preflight disk-space gate. An `--install-file` of `/etc/kernel/cmdline`, `sdboot-manage.conf`, or `loader.conf` runs `sdboot-manage gen` and `bootctl update`, without `mkinitcpio -P` or either check.

- `MKINITCPIO_MODULES` = `amdgpu` → `MODULES=()`
- `MKINITCPIO_HOOKS` = `base`, `systemd`, `autodetect`, `microcode`, `modconf`, `kms`, `keyboard`, `sd-vconsole`, `block`, `filesystems`, `fsck` → `HOOKS=()`
- `MKINITCPIO_COMPRESSION` = `zstd` → `COMPRESSION=`
- `MKINITCPIO_COMPRESSION_OPTIONS` = `-3` → `COMPRESSION_OPTIONS=()`

### Service Keys

`DNSOverTLS=` and `DNSSEC=` are unset by design — the router does DoT upstream and validates DNSSEC. `NM_WIFI_POWERSAVE` is `2` because the MT7925 spikes latency otherwise. `CPUPOWER_GOVERNOR` is `powersave` so the CPPC floor drops to minimum at idle; an `EPP_PREFERENCE` of `performance` steers the firmware toward performance and stays writable. `BLACKLIST_AMDXDNA` is `false` because the IOMMU is on; [Kernel Parameter Notes](#kernel-parameter-notes) has the reverse switch. `WP_BLUEZ_ROLES` is the role list WirePlumber documents as its default, minus `hfp_hf` and `hfp_ag`, so a Bluetooth speaker with a microphone, such as the Marshall Middleton II, stays on A2DP when an app opens a microphone. As an explicit list, `WP_BLUEZ_ROLES` also leaves off the `bap_bcast_*` (Auracast) and `asha_sink` (hearing aid) roles PipeWire enables when the key is unset.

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

Each `ENV_VARS` entry is written as is and ry-verify compares its value as written, so a value must be non-empty, with no quote, backslash, `$`, or leading or trailing blank, which `environment.d` can drop or rewrite; such a value, or an ASCII control character anywhere in an entry, makes both scripts exit `3`.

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

**Install** (`PKGS_ADD`, 18) — `nvme-cli`, `cachyos-gaming-meta`, `cachyos-gaming-applications`, `cachyos-benchmarker`, `lib32-mesa`, `mkinitcpio-firmware`, `fd`, `sd`, `dust`, `procs`, `bottom`, `htop`, `lm_sensors`, `rtkit`, `realtime-privileges`, `pipewire-jack`, `nftables`, `pacman-contrib`. A missing member becomes a `-Syu` target; an installed one is left to the system upgrade, so an `IgnorePkg` hold on it stands and a newer local build is not downgraded. On a `jack2` host, `pipewire-jack` replaces `jack2` after `-Syu`; an installed `-git` or `-bin` build that provides and conflicts with a member is replaced the same way, as is any installed package that conflicts with a dependency of a missing member. To keep such a package, drop from `PKGS_ADD` in both scripts the member whose swap removes it — see [Embedded Values](#embedded-values).

**Remove** (`PKGS_DEL`, 9) — `plymouth`, `cachyos-plymouth-bootanimation`, `cachyos-plymouth-theme`, `breeze-plymouth`, `plymouth-kcm`, `micro`, `cachyos-micro-settings`, `cachy-update`, `kdeconnect`.

**Vulkan** (`EXPECTED_VULKAN_PKGS`, 2) — `vulkan-radeon`, `lib32-vulkan-radeon`. `chwd` installs both RADV drivers. A missing one becomes a `-Syu` target, so `--noconfirm` never has to pick a `vulkan-driver` or `lib32-vulkan-driver` provider; an installed one is left to the system upgrade, so an `IgnorePkg` hold on it stands. A conflicting `-git` or `-bin` build is replaced as under Install; to keep one, drop from `EXPECTED_VULKAN_PKGS` in both scripts the member whose swap removes it — see [Embedded Values](#embedded-values).

## Units

**Masked** (`MASK`, 11) — `ananicy-cpp.service`, `power-profiles-daemon.service`, `NetworkManager-wait-online.service`, `avahi-daemon.service`, `avahi-daemon.socket`, `ufw.service`, `sleep.target`, `suspend.target`, `hibernate.target`, `hybrid-sleep.target`, `suspend-then-hibernate.target`.

**Enabled** (`EXPECTED_SERVICES`, 5) — `fstrim.timer`, `NetworkManager.service`, `cpupower.service`, `nftables.service`, `bluetooth.service`.

## Tuning Notes

### Gaming Stack

- `/dev/ntsync` — Proton reads it directly; `PROTON_NO_NTSYNC=1` opts out.
- `PROTON_FSR4_UPGRADE=1` — the proton-cachyos lever that upgrades FSR 3.1 titles to FSR 4; set it per title in the Steam launch options, never session-wide; a version can be pinned as `PROTON_FSR4_UPGRADE=4.0.0` (`4.0.0` or `4.1.1`; more only through OptiScaler). `PROTON_FSR4_INDICATOR=1` draws only the watermark and is not shipped.
- `cpu_stats` ships enabled; `cpu_temp` stays commented out — to turn it on, add it on its own line in the MangoHud generator of both scripts and in ry-verify's `_verify_static_user` directive list, then `--install-file` the file. `cpu_custom_temp_sensor` is inert: MangoHud reads `apu_cpu_temp` from `gpu_metrics` first. Zen 5 `cpu_power` is open upstream ([MangoHud #1794](https://github.com/flightlessmango/MangoHud/issues/1794)).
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
- `LINUX_FALLBACK_OPTIONS="quiet"` — the fallback entry carries none of the managed kernel parameters but `quiet`, so it boots with IOMMU DMA translation instead of passthrough, IPv6 enabled, and firmware-default ASPM. `sdboot-manage` writes that entry only when a fallback initramfs image exists, which the stock mkinitcpio preset template no longer builds. From `systemd-boot-manager` 22, `sdboot-manage` writes no fallback entry and ignores this key, and builds each entry's `options` line from `/etc/kernel/cmdline`. From 23, `sdboot-manage` also appends `LINUX_OPTIONS`, so the line carries every managed token twice — harmless, since both copies hold the same value and ry-verify checks only presence.
- `timeout 0` with `default @saved` — with no saved entry to match (no `LoaderEntryLastBooted` EFI variable, as on the first boot under `@saved` or after an NVRAM reset, or one naming an entry since removed), systemd-boot picks by its own sort order, and under `systemd-boot-manager` 21 can boot the fallback unseen; hold a key at power-on and select the tuned entry once.

## BIOS

Multi-thread gains flatten past ~85 W. Under `Advanced → AMD CBS → SMU Common Options`, set `SPL Control` and `PPT Control` to Manual and `SPL = fPPT = sPPT = 85000` (mW, 85 W; stock boosts to 140 W), set `STAPM Boost Override = 1` with `STAPM Boost = 0`, and leave `TjMax` at its default `0x5A` (90 °C); per-setting walkthrough: [gtr9pro-bios-reference](https://github.com/ryanmusante/gtr9pro-bios-reference).

## Troubleshooting

**Boot failure** — boot a live USB, mount the root filesystem at `/mnt` and the ESP at `/mnt/boot` (when `/boot` is a symlink, at its target under `/mnt`, such as `/mnt/efi`), `arch-chroot /mnt`, then run `mkinitcpio -P`, `sdboot-manage gen`, and `bootctl --graceful update`.

**PipeWire permission denied** — `sudo usermod -aG realtime $USER`, then log in again; the `realtime` group comes from `realtime-privileges`.

**Bluetooth speaker will not auto-reconnect** — `bluetoothctl trust <MAC>`, then power the speaker on after login.

**Network printer not discovered** — the profile masks Avahi and turns mDNS off, so add the printer by address: `sudo lpadmin -p <name> -E -v ipp://<printer-ip>/ipp/print -m everywhere`, where `<printer-ip>` is the address the router's DHCP server assigned; a DHCP reservation keeps that address fixed.

**libvirt and QEMU NAT** — `forward { policy drop; }` breaks guest WAN access. VMs are out of scope; if you run them, do **not** duplicate NAT (libvirt's `guest_nat` already masquerades `192.168.122.0/24`).

## Uninstall

There is no automated uninstaller. Use [Managed Files](#managed-files) as the rollback reference.

1. **Unmask units** — `sudo systemctl unmask` all 11, listed in [Units](#units). Unmask the Avahi pair to restore mDNS. If ufw was the firewall before ry-install (the CachyOS installer enables it), also run `sudo ufw enable`: ry-install's `ufw --force disable` set `ENABLED=no` in `/etc/ufw/ufw.conf`, so without it the unmasked `ufw.service` loads no rules, and once step 2 disables nftables no firewall comes up at boot.
2. **Remove configs** — `sudo systemctl disable --now nftables` first, or its unit fails once the ruleset is gone. Then `sudo rm` the 11 system files and `rm` the 3 user files, and run `systemctl --user restart wireplumber.service`; step 3 reverts the 4 boot files. Three of the 11 come from packages: `sudo pacman -S bluez cpupower nftables` puts back their stock `/etc/bluetooth/main.conf`, `/etc/default/cpupower-service.conf`, and `/etc/nftables.conf`; leave out a package that is not installed, and `nftables` if step 4 removes it.
3. **Revert boot files and fstab** — restore `/boot/loader/loader.conf`, `/etc/kernel/cmdline`, `/etc/sdboot-manage.conf`, `/etc/mkinitcpio.conf`, and `/etc/fstab` from their matching `~/ry-install/backups/*.ry.orig` copies, else `*.ry.bak`, where present, and `sudo rm` each one whose name there has a `.ry.absent` marker instead (it did not exist before ry-install), then delete the backups; older deployments keep the copies beside each file. On a deployment from before 7.309.0, a boot file ry-install created has no marker, and its `.ry.orig` holds ry-install's own content: remove such a file (typically `/etc/kernel/cmdline`) rather than restore it. A file's `.ry.orig` and `.ry.bak` hold ry-install's own earlier content too where releases from 7.176.0 to 7.308.x, which kept only the rolling `.ry.bak`, rewrote it more than once and no copy from an earlier release lies beside it, so check a copy before restoring it: profile values in it, such as `KERNEL_PARAMS` tokens in `LINUX_OPTIONS`, give it away. For such a file, `sudo rm` `/etc/sdboot-manage.conf` or `/etc/mkinitcpio.conf` and reinstall its package (`sudo pacman -S systemd-boot-manager` or `mkinitcpio`) to put back the package default; edit `/etc/fstab`, `/etc/kernel/cmdline`, or `loader.conf` back by hand instead, and never remove `loader.conf`, without which step 5's `sdboot-manage gen` stops, or `/etc/fstab`.
4. **Reverse packages** — optional, except that a restored `HOOKS` that lists `plymouth`, as the CachyOS installer writes it, needs `sudo pacman -S --needed plymouth` or the hook dropped from that line: else step 5's `mkinitcpio -P` exits `1`, its `&&` skips `sdboot-manage gen`, and the boot entries keep the profile's kernel options. `sudo pacman -Syu --needed` the Remove-list members the install removed, which the install logs' `PKG_REMOVE_BATCH_OK`, `PKG_REMOVE_BATCH_GONE`, `PKG_REMOVE_OK`, and `PKG_REMOVE_CASCADE_OK` lines name (the run summary gives only a count), `sudo pacman -Rsu --print` the Install list to preview, then `sudo pacman -Rnsu` it, leaving out of both a member installed before ry-install (the run's `installed` lines in `/var/log/pacman.log` name those it added); the install marked every installed member explicit, so `sudo pacman -D --asdeps` one that was a dependency before, such as `nftables` (`iptables` requires it); `-u` skips any member another package still requires, such as `pipewire-jack` for `ffmpeg` and `lm_sensors` for `mesa`. Then `sudo pacman -S` what a conflict swap removed, such as `jack2`, named after `removed` in a `PKG_CONFLICT_SWAP_OK` line. Keep the Vulkan drivers; all three lists are in [Packages](#packages).
5. **Rebuild from the reverted files, then reboot** — `sudo mkinitcpio -P && sudo sdboot-manage gen && sudo bootctl --graceful update`, then `sudo systemctl reboot`.

## Contributing

Questions and bug reports: [GitHub issues](https://github.com/ryanmusante/ry-install/issues). Single-host scope — open an issue before a PR.

## License

MIT — see [LICENSE](LICENSE).
