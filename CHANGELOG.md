Changes for ry-install
======================

Newest first. Versioning is MAJOR.MINOR.PATCH. There is no entry for 7.253
or for 7.259.

7.311.0 (2026-12-16)
--------------------

  - configuration: the nftables.conf ICMPv6 comment names inbound ping and
    calls the accepted types a desktop host's subset of RFC 4890 4.4.1, so
    an installed copy reads MISMATCH in ry-verify until it is re-deployed;
    it named no ping and called them the RFC 4890 host minimum
  - packages: a -Syu pass whose package download failed (download library
    error, invalid url for server, error invoking external downloader) reads
    as nothing committed; it read as failed mid-transaction, so a -Syyu
    retry that passed left the -Syu row WARN and DO NOT REBOOT owed on a
    signal until Boot's sanity check
  - packages: a failed mkinitcpio.conf seed with no pre-seed snapshot (the
    file absent, or its copy refused or failed) holds the file in
    Configuration, as a failed seed with a snapshot does, and DEPLOY_HELD
    names that case; Configuration deployed the seed with -Syu never run
  - packages: a PKGS_ADD explicit re-mark that sudo refused reads not run
    (sudo cache lapsed), as a refused -Syu, swap, or PKGS_DEL removal does;
    it read Could not mark PKGS_ADD packages explicit
  - guard: a top-level eval of the script from another fish file exits 1 at
    the guard, as a sourced run does; status filename named the caller's
    file, with an empty stack trace, so the run went on with the caller's
    argv, and its exit ended the caller
  - guard: under an inherited or universal fish_read_limit shorter than the
    script's path, a script read from a FIFO exits 1 and a file run prints
    no fish error; the guard's command substitutions failed, so the FIFO run
    went on and the file run printed Too much data emitted by command
    substitution at line 5
  - guard: every sudo call runs sudo(8), never a sudo function or alias from
    config.fish or ~/.config/fish/functions, and seq and isatty no longer
    resolve to a user's function either; such a sudo wrapper received every
    privileged call, so one that printed or added options such as -E steered
    the whole run
  - cli: the install and --install-file steps, and the exit-time
    mkinitcpio.conf revert and tmpfile sweep, run with stdout on /dev/null,
    so sudo's pam_systemd writes no OSC 3008 session markers to the
    terminal; it wrote a start and an end marker for each sudo call
  - cli: RY_RUN_TIMEOUT clamps only values above 2147483647, and its WARN
    says exceeds 2147483647; a value past 9 significant digits warned
    exceeds 9 digits, and 1000000000 to 2147483646 were raised to 2147483647
  - cli: --help and the README say NO_COLOR also turns off the pinned
    progress bar, and the README says TERM=dumb does too; they named only
    color
  - preflight: the ESP gate finds the ESP and $BOOT with bootctl run without
    an exported SYSTEMD_ESP_PATH, SYSTEMD_XBOOTLDR_PATH,
    SYSTEMD_RELAX_ESP_CHECKS, or SYSTEMD_RELAX_XBOOTLDR_CHECKS, as sudo and
    sdboot-manage's pacman hooks run it; the caller's variables chose them,
    so a stale SYSTEMD_ESP_PATH=/boot, or a relaxed check on an ext4 /boot,
    passed the gate, and loader.conf deployed where systemd-boot never reads
    it
  - preflight: a root on /dev/mapper/<name>, /dev/dm-*, or /dev/md* exits 3
    when realpath is absent or cannot resolve it, judged by the source
    findmnt names, as does one on a /dev/mapper/<name> node that is not a
    symlink; the device-mapper and md RAID gate passed them, and the run
    deployed HOOKS that could not assemble the root
  - preflight: an ENV_VARS entry whose value is empty or holds a quote, a
    backslash, a $, or a leading or trailing blank exits 3; such an entry
    deployed as written, environment.d could drop or rewrite its value, and
    ry-verify, which compared the value as written, could FAIL or WARN a
    correct install
  - preflight: an ASCII control character in a SYSCTL_VALUES or ENV_VARS
    entry exits 3 with a refusal that prints the entry through string
    escape, with ? for a control byte string escape leaves raw, as the
    ENV_VARS value refusal and the generator-failure message's list of
    malformed entries now do; config validation refused such an entry only
    as a failed content generator, naming no entry, and that list printed
    raw
  - preflight: a ~/ry-install another user owns, or one that is a link
    another user owns, exits 3 with State tree is not yours; a foreign
    directory exited 3 only because its mkdir or chmod failed, and another
    user's link to the user's own directory was followed and chmodded
  - preflight: a HOME that ends in a space keeps it, as only trailing
    slashes are trimmed; the space was trimmed too, so the state tree and
    the user configs moved to a sibling directory, or the run exited 3
  - preflight: SYSTEMD_COLORS is pinned to 0, so an inherited or universal
    SYSTEMD_COLORS=1 no longer colors systemctl --version in a pipe; its
    escape codes left the systemd version unparsed, and the run exited 3
    refusing to install
  - preflight: a low-disk, missing-expected-tool, or unknown-module warning
    turns its preflight row WARN (see [WARN] above), so the verdict reads
    PASS-WITH-WARNINGS; the row read PASS, and the verdict PASS beside the
    printed [WARN]
  - preflight: uncached sudo with stdin or stderr not a TTY prints and logs
    sudo's own reason after the pre-cache hint, such as a user not in
    sudoers; only the hint showed, which pre-caching cannot fix for that
    user
  - preflight: the device-mapper and md RAID refusal names the resolved node
    in parentheses only where it differs from the source; a root on
    /dev/md127 read Root is on /dev/md127 (/dev/md127)
  - preflight: the btrfs-subvolume refusal says such a root mounts where
    sdboot-manage's own root probe adds rootflags=subvol= to the entries, as
    systemd-boot-manager 25 does, while a UKI built from /etc/kernel/cmdline
    mounts the default subvolume, the top level unless btrfs subvolume
    set-default changed it; it said the next boot would mount the default
    subvolume, untrue under systemd-boot-manager 25
  - preflight: the ESP gate's refusal says the ESP must be mounted at /boot,
    or /boot link to it, as a /boot symlink to the ESP's mount point passes
    the gate; it named the mount alone
  - preflight: the Dual-stack WARN says the shipped ruleset accepts only the
    ICMPv6 base set over IPv6 and that it repeats while KERNEL_PARAMS lacks
    ipv6.disable=1; it said the ruleset accepted only that set, so once a
    service rule was added as it advised, every run repeated a claim no
    longer true
  - preflight: the _RY_DPM_LEVELS comment says amdgpu's write parser also
    takes profile_exit, which only leaves a profile_* level and is left out;
    it called the list the accepted set
  - lock: a lock claim left by a dead or reused PID is superseded with a
    LOCK_CLAIM_SUPERSEDE line naming the claimant's record, and
    LOCK_RECLAIM_ABORT names the record of the claimant it met; the claim
    check logged pidfile lines, such as LOCK_HELD or a second
    LOCK_STALE_CLAIM, that named the claimant as the lock holder
  - backup: a .ry.orig seed from the earlier .ry.bak that fails keeps that
    .ry.bak, with a WARN and a BACKUP_KEPT line, for the next rewrite to
    retry from; the rewrite replaced it with the current file unannounced,
    so the original was lost and the retry seeded .ry.orig with ry-install's
    own content
  - backup: a post-write restore that fails, or that sudo refuses, prints
    its ERR without a second count, so the mismatch FAIL counts the file
    once in the footer, as a lapsed backup probe or a missing backup does;
    it counted the file twice
  - backup: _awf_make_backup sets no sudo prefix of its own; it set _sp and
    never read it, as every escalated call there goes through _as or
    _awf_copy_whole
  - services: a PKGS_DEL removal whose PKGS_ADD re-mark failed is held under
    a WARN row, and a re-run whose re-mark passes removes the members with
    -Rns; it ran -Rn under a PASS row, which left the dependencies -Rns
    takes, such as ModemManager, orphaned for good
  - services: the enable row beside a unit not installed counts every
    enabled unit; it counted only those this run enabled, so each re-run on
    a host without bluez or cpupower read 0 enabled
  - services: with ufw.service withheld and nothing else left to mask, the
    mask row reads rest masked/absent; it read rest already masked, though a
    unit not installed was skipped too
  - services: with no /etc/systemd/resolved.conf.d, the resolved restart row
    reads drop-in absent; under a lapsed sudo cache it read drop-in
    unreadable (sudo cache lapsed), or sudo lapsed when a restart was owed
  - services: the PKGS_DEL skip warning says required by other installed
    packages and names a pactree probe failure only when one failed; it
    named a probe failure as a possible cause of every reverse-dependency
    skip
  - services: the enable step's comment says enable --now re-runs the
    oneshot nftables.service, whose flush ruleset reloads the live ruleset
    and is how a full run applies a changed nftables.conf; it said enable
    --now only re-asserts an already-enabled unit
  - boot: once a JSONL log write has failed, the DO NOT REBOOT banner says
    the log may be missing the failure, and its step 2 after a gate refusal
    and a signal no longer points at the log; both said the log records the
    failure, though nothing after a failed write is logged
  - boot: a boot entry sanity cannot read fails as unreadable, or kernel or
    initrd missing or invalid; its ERR named only a missing or invalid
    kernel or initrd
  - boot: when no boot entry has a linux line naming a kernel (efi, uki, or
    chainload entries only, or empty files), sanity says so; it said no
    entry references a valid kernel image, which pointed at a bad kernel
    path rather than the missing linux line
  - boot: the sanity pass's comment says it voids every earlier
    boot-critical mark, the hooks a cut-short pacman pass or removal owed
    included; it named only the entries count's
  - finalize: with no user bus socket, the user-bus check gives its
    systemctl --user is-system-running 5 s, as ry-verify's does; a user
    manager that never answered stalled the WirePlumber restart, the user
    reload, and the environment.d and WirePlumber post-hooks 90 s each
  - install-file: when ~/ry-install/pending-apply still owes a file's
    systemd-resolved, NetworkManager, or WirePlumber restart or PowerDevil
    re-apply, an --install-file of it with unchanged bytes re-runs that
    apply, as a full run does, and logs POST_HOOK_OWED_RERUN; it logged
    POST_HOOK_SKIP_UNCHANGED, so a retry once the cause was gone left the
    drop-in unapplied
  - install-file: a sudo lapse at the ESP gate logs
    INSTALL_FILE_ESP_LAYOUT_LAPSE, as preflight reads it not checked (sudo
    cache lapsed); it logged INSTALL_FILE_ESP_LAYOUT_REFUSED after
    ESP_LAYOUT_LAPSE, a refusal that never happened
  - install-file: a sysctl --system that did not run or finish (no capture
    directory, a timeout, or a kill) reads did not run or finish and logs
    POST_SYSCTL_APPLY_NORUN, as the nft, udev, and boot cascade hooks log a
    step that never ran under _NORUN; it read failed and logged
    POST_SYSCTL_APPLY_FAIL
  - install-file: a udevadm verify that gave no verdict, or that sudo
    refused, names the reload and the block and cpu re-trigger in its retry
    hint, as a failed reload does; it named the verify alone, so following
    it left the EPP and NVMe scheduler rules off existing devices until boot
  - cleanup: the exit sweep deletes a .ry-install.* temp in a system
    directory only once it is unchanged for 10 minutes, so it spares the
    in-flight temps of a run under another HOME or user, which takes its own
    ~/ry-install lock; it deleted any run's, and that run's mv -T then
    failed
  - cleanup: the sudo keepalive checks that the run still lives before each
    refresh; after a SIGKILL, or with no pgrep or kill to reap it, it
    re-armed the root ticket once after the run was gone
  - logging: a skipped signal-time mkinitcpio.conf revert names one cause in
    MKINITCPIO_REVERT_SIGNAL_SKIP: backup unavailable, sudo missing, or sudo
    cache lapsed; with sudo present and cached it read backup unavailable or
    sudo missing
  - logging: new BACKUP_KEPT, INSTALL_FILE_ESP_LAYOUT_LAPSE,
    LOCK_CLAIM_SUPERSEDE, PKG_REMOVE_HELD_EXPLICIT, POST_HOOK_OWED_RERUN,
    and POST_SYSCTL_APPLY_NORUN keys; PKG_REMOVE_HELD_EXPLICIT replaces
    PKG_REMOVE_NO_CASCADE, and a ROOT_LAYOUT_REFUSED line gives dev= as the
    source findmnt names when realpath is absent or cannot resolve it
  - progress: the Aborted line's bar is filled to its percentage, as the
    last step that ran drew it; it was empty beside 83% after a
    boot-critical failure
  - progress: closing the bar parks the cursor on its row as the scroll
    region resets; a signal between the reset and the final line printed its
    warning and any DO NOT REBOOT banner over the top of the screen
  - summary: a FAIL run's JSONL manual step 2 reads re-run ry-install, then
    reboot, as the Next line says re-run, and stays reboot when the running
    kernel's nftables modules are gone, as their own manual step says; it
    read REBOOT on every run that was not boot-critical
  - consistency: the Wi-Fi route probe's description says a default route on
    a device with a virtual-link name prefix counts too while any wireless
    interface is up, and the NetworkManager deferral warnings read Wi-Fi is,
    or may be under, the active route; the description named a wireless
    interface alone, and the warnings read Wi-Fi is the active route
  - consistency: the root-layout gate's description says the shipped cmdline
    and HOOKS cannot mount such a root on their own, as its btrfs-subvolume
    refusal does; it said they cannot mount one
  - consistency: the ESP gate's description names /boot linked to the ESP,
    as its refusal does; it named only the ESP mounted at /boot
  - consistency: the JSONL writer's description and footer comment name
    ry-verify --check as the mode that tees; they read as a ry-install check
    mode
  - consistency: the pre-dispatch exit helpers' descriptions say a bail
    before the JSONL header removes the empty log and dirs, and one after it
    appends a bail footer; they promised the removal on every path
  - readme: Requirements names a /boot symlink to the ESP's mount point as
    accepted, and the Root filesystem row gives the btrfs-subvolume
    refusal's reason as the preflight message does; it named only the ESP
    mounted at /boot, and the row implied the next boot could not mount a
    btrfs subvolume root
  - readme: Exit Codes names the embedded-values gate under exit 3, and exit
    5 says the lock lives in ~/ry-install, so a run under another HOME or
    user is not excluded; neither row said so
  - readme: the Exit Codes 128+N row says only HUP, INT, ABRT, and TERM
    clean up, once the running command ends, so a kill of ry-install alone
    waits for it, that in a full run a signal between the mkinitcpio.conf
    seed and a passing -Syu restores the original from its snapshot, or
    names that snapshot to restore by hand, and that DO NOT REBOOT prints
    for a signal during a pacman transaction or the boot rebuild, cut short
    or not, after a failure whose banner has not printed yet, or after a
    pacman pass or removal that failed mid-transaction; it named only a
    transaction or rebuild cut short
  - readme: Install Flow step 2 says PKGS_ADD is not re-marked while db.lck
    is held, that the mkinitcpio.conf restore comes from a snapshot taken
    before the seed, that without one a failed seed is still held but one
    that landed stays, and that a signal before -Syu passes restores it too;
    it said every failed -Syu re-marked PKGS_ADD and restored the original
  - readme: Install Flow says the package removal is also held when the
    PKGS_ADD re-mark fails; it named only an earlier package or boot-file
    failure
  - readme: Install Flow's Finalize step says an --install-file of an owed
    file applies it even when unchanged, and that a default route on a
    device whose name starts with one of the 16 prefixes it lists, such as
    tun, wg, or br, defers the NetworkManager restart while any Wi-Fi
    interface is up; it named only the next full run, and only Wi-Fi
    carrying the route
  - readme: Backups says a .ry.bak from releases 7.176.0 to 7.308.x, which
    kept only the rolling copy, holds ry-install's own content where they
    rewrote the file more than once and no older copy lies beside it, as
    does the .ry.orig seeded from it, and Uninstall step 3 says to check a
    copy before restoring it and how to revert such a file instead; Backups
    called that .ry.orig the file as it stood before ry-install first
    rewrote it, and step 3 restored it
  - readme: Backups says a failed .ry.orig copy from an earlier .ry.bak
    keeps that .ry.bak, with a WARN, for the next rewrite to retry; it said
    each rewrite replaced the previous .ry.bak
  - readme: the KERNEL_PARAMS option-source note and the BLACKLIST_AMDXDNA
    note link Kernel Parameter Notes, which holds what they cite; they
    linked the Tuning Notes heading two subsections above it
  - readme: the SDBOOT_REMOVE_EXISTING note says PRESERVE_FOREIGN keeps no
    entry in systemd-boot-manager 25 either; it named 24 alone
  - readme: the amd_pstate=active entry says passive and guided load
    amd-pstate, so ry-verify's EXPECTED_SCALING_DRIVER must then match; it
    named neither
  - readme: the Initramfs note says an --install-file of
    /etc/kernel/cmdline, like one of sdboot-manage.conf or loader.conf, runs
    sdboot-manage gen and bootctl update without mkinitcpio -P or the HOOKS
    and MODULES checks; it named only the other two
  - readme: Session Environment says an ENV_VARS value must be non-empty,
    with no quote, backslash, $, or leading or trailing blank, which
    environment.d can drop or rewrite, and no entry may hold an ASCII
    control character, or both scripts exit 3; it named no such rule
  - readme: the token-change note also names the Kernel Parameters list and
    each KERNEL_PARAMS:15 quoted in the README and in ry-verify's; it named
    only the Managed Files count, so ry-verify's README went stale after a
    token change
  - readme: the ipv6.disable=1 note says that while the token is absent both
    scripts print a Dual-stack reminder WARN on every run but ry-verify
    --check, and that ry-verify counts it in its Combined line; it named no
    such WARN
  - readme: the timeout 0 note says no saved entry matches when there is no
    LoaderEntryLastBooted EFI variable, as on the first boot under @saved or
    after an NVRAM reset, or one naming a removed entry; it named a fresh
    ESP, though the variable lives in NVRAM
  - readme: Boot failure says to mount the ESP at the link's target under
    /mnt, such as /mnt/efi, when /boot is a symlink; mount resolved
    /mnt/boot through the absolute link to the live system's /efi, so the
    chroot's rebuild wrote to the root filesystem, not the ESP
  - readme: Uninstall step 4 re-marks a kept Install-list member that was a
    dependency, such as nftables, with pacman -D --asdeps; the install's
    --asexplicit mark stayed, so it never showed as an orphan
  - changelog: 7.310.0 lists its areas in the order the other entries use
    and files the post-hook comment fix under install-file; it listed them
    out of that order and filed that fix under lint
  - changelog: the 7.310.0 btrfs refusal bullet says that root mounts where
    sdboot-manage's root probe adds rootflags=subvol=, as
    systemd-boot-manager 25 does, while a UKI built from /etc/kernel/cmdline
    mounts the default subvolume, and its readme bullet names the root
    layouts refused; both said no boot could mount a btrfs subvolume root
  - changelog: the 7.310.0 guard bullet says a script path that is no
    regular file is refused, as from bash's <(...) or a psub -F FIFO, while
    fish's plain psub runs; it said any process substitution was refused
  - changelog: the 7.310.0 progress bullet says pinning the bar scrolls one
    line, and only from the bottom row; it said a full screen
  - changelog: the history files kernel.nmi_watchdog=0 under sysctl and
    7.158.0's fsck.mode=force -> auto under kernel; they sat under kernel
    and boot

7.310.0 (2026-12-09)
--------------------

  - configuration: the 99-ry-perf.rules NVMe comment says the rule pins what
    cachyos-settings 60-ioschedulers.rules sets, not a CachyOS kyber
    default, and the nftables.conf ICMPv6 comment says the base accept is
    live on a boot without ipv6.disable=1, not on a fallback entry; an
    installed copy of either reads MISMATCH in ry-verify until it is
    re-deployed
  - configuration: a FIFO at a managed path, or a symlink to one, is
    replaced without a read; the probe for unchanged bytes waited for a
    writer, so the run never finished
  - packages: -Syu names only the PKGS_ADD members not yet installed, as
    with EXPECTED_VULKAN_PKGS since 7.258.0, so an IgnorePkg hold on an
    installed one stands and a newer local build is kept; it named every
    member, so --noconfirm overrode the hold, pacman downgraded the build,
    and a member no repo carries failed -Syu and its -Syyu retry
  - guard: a sourced or piped run is refused whatever language fish 4.3+'s
    status language set picks, and a script path that is no regular file,
    such as bash's fish <(cat ry-install.fish) or a psub -F FIFO, is refused
    as piped, while fish's plain psub hands fish a regular file, which runs;
    status language set outranks LC_ALL=C, so a sourced run went on in the
    calling shell and left its cleanup armed to end that shell at its next
    SIGINT, and bash's <(...) and psub -F ran in any language
  - guard: a sourced or piped run exits 1 at the guard, where it returned:
    in an interactive eval a top-level return only set $status, so the
    refusal printed and the script ran on, and fish 3.0 to 3.3 could not
    parse the file (exit 127)
  - cli: --help and the README say a sourced or piped run exits 1, refused
    before any option is read
  - cli: a script path with a newline before its end stays whole in the
    Usage line, the JSONL header argv, and the override and re-run hints,
    and the argparse and root-guard messages give its whole file name, a
    control character or an invalid byte in it as ?; split at the newline,
    -h printed two Usage lines and errors named the part before the newline
  - cli: --help says -h and -v are honored before the root guard; it said
    before all checks, though a sourced or piped run exits 1 first
  - cli: the argument errors, the root-guard refusal, and the invalid
    RY_RUN_TIMEOUT warning show fish 3's code point past U+10FFFF as ?, as a
    C1 control; under fish 3.6 and 3.7 a UTF-8-shaped sequence past U+10FFFF
    reached stderr raw
  - preflight: a root on a btrfs subvolume, the CachyOS installer's layout,
    exits 3 before /etc/kernel/cmdline deploys: the cmdline carries no
    rootflags=subvol=, so that root mounts where sdboot-manage's own root
    probe adds it to the entries, as systemd-boot-manager 25 does, while a
    UKI built from the file mounts the default subvolume, the top level
    unless btrfs subvolume set-default changed it; one on ZFS, device-mapper
    (LUKS, LVM), or md RAID exits 3 before /etc/kernel/cmdline or
    mkinitcpio.conf deploys: the cmdline carries no rd.luks.* and HOOKS no
    zfs, sd-encrypt, lvm2, or mdadm_udev, so the next boot could not
    assemble or mount the root
  - preflight: NM_WIFI_BACKEND, NM_LOG_LEVEL, and NM_DISPATCHER_LOGLEVELMAX
    must be one bare word, and LOGIND_IGNORE_KEYS entries letters only, or
    the run exits 3; a newline in one passed and deployed extra lines in the
    NetworkManager, dispatcher, or logind drop-in
  - preflight: a refused embedded value prints through string escape, on
    stderr and in the JSONL line, so a newline reads \n; it read as a space
  - preflight: a password prompt that fails after a verifypw let sudo -v
    pass unasked logs and prints sudo's own reason, such as 3 incorrect
    password attempts; it named timestamp_timeout=0 or verifypw
  - preflight: the hardware-gate refusal of an --install-file names what its
    target would set: the kernel cmdline for /etc/kernel/cmdline and
    /etc/sdboot-manage.conf, the initramfs MODULES for mkinitcpio.conf, and
    only that file for any other; it claimed both for every target
  - preflight: the ESP gate's XBOOTLDR refusal names the vfat ESP the
    findmnt fallback found at /efi, /boot/efi, or /boot/EFI; it read no ESP
    found, while ESP_LAYOUT_REFUSED named that ESP
  - preflight: a dated log directory at mode 700 that the user cannot write,
    owned by another user or on a read-only mount, exits 3 with Cannot write
    to log directory; it passed the mode check, and the run stopped later at
    Failed to create log file
  - preflight: the network gate pings the raw IPs with -4, so on an
    ipv6.disable=1 kernel a refused ICMP socket skips the raw-IP check; ping
    named only the IPv6 socket's failure, and the gate called 1.1.1.1 and
    8.8.8.8 unreachable
  - lock: a symlink at the lock directory exits 3, as an unusable
    ~/ry-install tree does, not 5 as another instance, and its refusal names
    the rm -f that clears it: no run makes one, so every retry failed the
    same way
  - lock: a FIFO at the stale lock's pidfile gets the fail-closed "Lock
    pidfile holds no PID" refusal (exit 5), and one at
    ~/ry-install/pending-apply is logged PENDING_APPLY_STALE and removed;
    cat waited on either for a writer, so every run hung
  - backup: a first rewrite that keeps no copy of the original warns: the
    .ry.orig seed from the file and the .ry.bak both failed, or the
    .ry.absent marker failed; both were logged only, so a later rewrite's
    .ry.orig held ry-install's own content unannounced
  - fstab: a symlinked /etc/fstab is refused only when it needs the rewrite,
    as mv -T would replace the link; one already conformant or with no ext4
    row failed the run (exit 1)
  - fstab: the rewrite keeps /etc/fstab's POSIX ACL with its mode bits (cp
    --attributes-only --preserve=mode); chmod --reference dropped the ACL,
    and an ACL mask's bits widened the group class
  - boot: the bootctl --graceful update comment says sdboot-manage update
    exits 0 whatever bootctl returns only through systemd-boot-manager 21;
    from 22 it exits 1 when the loader is already current
  - finalize: the PowerDevil row names no user bus or a failed daemon-reload
    only when the environment.d re-apply is due, and the no-bus text says it
    applies at next login; a run that left environment.d unchanged read as
    blocked
  - install-file: /etc/kernel/cmdline names LINUX_OPTIONS on
    systemd-boot-manager 23 and later too, which append it to the entries'
    options; only 22 builds them from the file alone
  - install-file: /etc/sdboot-manage.conf names /etc/kernel/cmdline on
    systemd-boot-manager 22 and later, which build the entries' options from
    it first; a KERNEL_PARAMS change deployed with it alone kept the stale
    cmdline tokens
  - install-file: under fish 3, a path holding a UTF-8-shaped sequence past
    U+10FFFF is refused as non-UTF-8, as under fish 4; it passed, and a
    component of such sequences over 255 bytes skipped the NAME_MAX check
  - install-file: a boot cascade step that could not start reads not run (no
    capture directory), as in the full install, and logs
    POST_BOOT_REBUILD_NORUN; it read failed, and the cascade's _FAIL,
    _LAPSE, and _NORUN lines carry the rc
  - install-file: /etc/kernel/cmdline reads an unknown systemd-boot-manager
    version, such as a -git build's r42.g1234 or a failed pacman query, as
    23 and later, as /etc/sdboot-manage.conf does; it fell back to 21 and
    said the entries' options come from LINUX_OPTIONS alone
  - install-file: the post-hook comment names mkinitcpio.conf as the one
    file whose change needs mkinitcpio -P; modconf also copies
    60-ry-modules.conf
  - cleanup: the child reaper leaves the jobs fish's startup files started,
    such as a config.fish background job; it sent them SIGTERM, and SIGKILL
    to one that outlived the grace; the dependency check drops pkill from
    its expected tools, as the reaper no longer runs it
  - logging: a logged command line also redacts a backup copy's
    `.<pid>.part` temp name; a value with a UTF-8-shaped sequence past
    U+10FFFF becomes U+FFFD under fish 3 too, so the JSONL line stays UTF-8
  - logging: new ROOT_LAYOUT_REFUSED and POST_BOOT_REBUILD_NORUN keys
  - progress: the Aborted line shows the percentage of the last step that
    ran, as the bar did then: 83% after a boot-critical failure; it read
    100% beside an empty bar
  - progress: pinning the bar keeps the cursor on its row, scrolling one
    line first when it sits on the bottom row; sudo's first password prompt
    or the next message overwrote the last printed line
  - consistency: the initramfs taint gate's two refusals and the
    SUDO_CACHE_NONINTERACTIVE line read refusing to, as 7.273.0 - 7.275.0
    has every refusal read
  - consistency: the user-bus probe's description says a bus socket, or a
    user manager that answers, passes it, as ry-verify's does
  - readme: Requirements names the root layouts ry-install refuses; Exit
    Codes lists the 128+N signal exits, a lock claim and a symlinked lock
    directory under exit 3, and the sourced or piped exit 1
  - readme: the KERNEL_PARAMS note names the option sources of
    systemd-boot-manager 21, 22, and 23 and later; SDBOOT_REMOVE_EXISTING
    says each sdboot-manage gen, and the autogen its pacman hook runs on
    every kernel install or upgrade, first deletes every *.conf in
    /boot/loader/entries, a hand-added one such as memtest86+ too
  - readme: the timeout 0 note says only systemd-boot-manager 21 can boot
    the fallback entry unseen; the RY_RUN_TIMEOUT note says the SIGKILL
    after the grace reaches sudo alone; Uninstall step 1 says to run sudo
    ufw enable when ufw was the firewall before ry-install, and Install Flow
    names the mask step's ufw --force disable
  - readme: Uninstall step 4 reinstalls plymouth, or drops its hook, before
    the rebuild when the restored HOOKS lists it, as the CachyOS installer
    writes it; mkinitcpio -P failed on the missing hook and sdboot-manage
    gen never ran, though the step was marked optional
  - readme: Uninstall step 4 reinstalls only the Remove-list members the
    install removed, named in its log's PKG_REMOVE_BATCH_OK,
    PKG_REMOVE_BATCH_GONE, PKG_REMOVE_OK, and PKG_REMOVE_CASCADE_OK lines,
    and then what a conflict swap removed, such as jack2, and leaves out of
    -Rnsu an Install-list member installed before ry-install; step 2
    reinstalls bluez, cpupower, and nftables to restore the stock configs it
    deletes
  - readme: the wpctl command and the WINEDEBUG launch-option value stand in
    fenced blocks outside the lists, so README.pdf keeps each whole on one
    line; it split wpctl settings --save from its key, and the copied first
    line saves every setting
  - readme: the fstab rewrite says a last row without a newline gains one
  - readme: the fallback entry boots with IOMMU DMA translation instead of
    passthrough; it said with the IOMMU on, which iommu=pt also leaves on


7.309.0 (2026-12-05)
--------------------

  - configuration: an atomic write flushes its temp file before the rename
    and the directory after it, as the backups and the fstab and
    mkinitcpio.conf rewrites do; a failed temp-file flush fails the write,
    a failed directory flush is logged; sync(1) joins the dependency check
  - packages: a timed-out pacman gets SIGINT, which ends the package or
    hook in progress and releases /var/lib/pacman/db.lck, and sudo gets
    SIGKILL 600 s later; other commands get SIGTERM and 10 s
  - packages: a -Syu that fails or times out with db.lck held skips the
    -Syyu retry and says so; the retry's warning and errors name a timeout
  - cli: --help says -h and -v exit 1 when stdout is full or broken, or
    closed under fish 3, as fish 4 reopens a closed one on /dev/null; its
    Files lines name the .ry.orig copy and the .ry.absent marker
  - lock: a .claim left by a reclaimer killed mid-reclaim is superseded,
    under a name taken from the dead claimant, up to 8 deep; it wedged the
    lock for every later run, across reboots
  - lock: a full disk, inode, quota or permission failure creating the
    lock or a reclaim's claim exits 3, as an unusable ~/ry-install tree
    does, not 5 as another instance
  - backup: the first rewrite of a file keeps a write-once .ry.orig in
    ~/ry-install/backups beside the rolling .ry.bak, from the oldest
    non-empty copy there is (a .ry.orig or .ry.bak beside the file, from
    before 7.176.0 or 7.174.0, then an earlier .ry.bak) or the file; the
    README uninstall restores it
  - backup: a boot file absent before its first write gets an empty
    .ry.absent marker and no .ry.orig; the README uninstall removes it
  - backup: a .ry.bak or .ry.orig copy is written whole or not at all; a
    copy cut short by a full disk replaced the one before it
  - services: an already-enabled NetworkManager.service reads "already
    enabled (left as is)", not "(package preset)": the CachyOS installer
    enables it, no systemd preset does
  - install-file: /etc/sdboot-manage.conf runs sdboot-manage gen and
    bootctl update, as loader.conf does: no mkinitcpio -P, HOOKS and
    MODULES checks or disk-space gate
  - install-file: /etc/kernel/cmdline notes that systemd-boot-manager
    before 22 builds the entries' options from LINUX_OPTIONS in
    /etc/sdboot-manage.conf
  - install-file: an nftables or cpupower restart of a unit not enabled
    WARNs that it lasts until reboot; a masked nftables' retry hint
    unmasks it
  - logging: a logged command line redacts the temp file names in it; it
    redacted none
  - logging: new BACKUP_ORIG_CREATED, BACKUP_ORIG_FAIL,
    BACKUP_ABSENT_MARKED, BACKUP_ABSENT_FAIL, FSYNC_DIR_FAIL,
    LOCK_CLAIM_CREATE_FAIL, LOCK_RECLAIM_RETRY, POST_CPUPOWER_NOT_ENABLED
    and POST_NFT_NOT_ENABLED keys; TIMEOUT_TERM names the signal
  - readme: Requirements name cpupower, bluez and [multilib]; the exit
    codes, timeout, atomic writes, backups, enable step, uninstall,
    install-file and KERNEL_PARAMS notes follow these changes
  - changelog: dates its two newest entries, names the versions with no
    entry, and adds the 7.307.0 README clone path
  - license: SPDX and copyright lines head the script


7.308.0 (2026-12-03)
--------------------

  - changelog: versions with ry-verify 7.308.0; this script is unchanged


7.260.0 - 7.307.0
-----------------

  - sysctl: 7.305.0 a missing sysctl(8) hints pacman -Syu procps-ng,
    without --needed
  - configuration: 7.260.0 an unreadable boot file FAILs and is restored;
    7.267.0 - 7.271.0 a refused write names the lapsed cache
  - packages: 7.267.0 - 7.271.0 a refused package step reads not run
  - guard: 7.260.0 fish_read_limit is pinned to 1 GiB; 7.264.0 a few-byte
    inherited value no longer breaks startup
  - preflight: 7.260.0 the ESP gate refuses XBOOTLDR and an ESP not at /boot;
    7.268.0 a ppid-scoped sudo ticket exits 3
  - preflight: 7.269.0 a verifypw that lets sudo -v skip authentication
    prompts once; 7.274.0 an unmanaged boot-critical path is refused
  - lock: 7.276.0 any symlinked lock directory is refused as a symlink
  - backup: 7.267.0 a backup copy or restore that sudo refused reads not run
  - services: 7.260.0 a start, enable or mask failing as sudo expires reads
    failed; 7.267.0 - 7.271.0 a refused step reads not run
  - services: 7.272.0 after a refused -D re-mark or enable batch, no PKGS_DEL
    removal or preset start is tried
  - services: 7.303.0 without iw(8) the regulatory domain WARNs as not applied
  - boot: 7.260.0 sanity fails a linux entry with no initrd line
  - boot: 7.267.0 a refused rebuild step reads not run; 7.271.0 so does a
    refused revert, and a sanity FAIL names the lapse
  - finalize: 7.260.0 a refused NM restart or cache trim reads not run;
    7.267.0 a refused -ruk0 after -rk2 reads cut short
  - finalize: 7.302.0 a failed or refused NM restart skips the 3 s settle wait
  - install-file: 7.260.0 boot gates refuse XBOOTLDR and an ESP not at /boot
  - install-file: 7.267.0 a refused cascade step, restart or udev call,
    7.270.0 or sysctl, nft -c or verify, reads not run
  - install-file: 7.303.0 without iw(8) the /etc/iw-regdomain post-hook WARNs
  - logging: 7.265.0 every run logs KERNEL_RELEASE;
    7.267.0 - 7.270.0 refused steps log _LAPSE
  - logging: 7.303.0 restart skips log not changed, not identical bytes
  - summary: 7.305.0 an installed ddcutil no longer adds an i2c-group manual
    step; the -Syu news review points at cachyos.org/blog, not the wiki
  - consistency: 7.264.0 messages read user bus, re-deploy and pidfile;
    7.265.0 --help names the 7200 s floor
  - consistency: 7.273.0 - 7.275.0 messages drop sentence periods and
    abbreviations; refusals read refusing to; --help groups its sections
  - consistency: 7.300.0 _run capture and fstab size errors read capture
    directory and temp file; the timeout clamp WARN prints its value bare
  - consistency: 7.304.0 the time-sync WARN and root-UUID generator error
    drop e.g.
  - readme: 7.307.0 Quick Start clones into ~/src/ry-install


7.256.0 - 7.258.0
-----------------

  - configuration: 7.256.0 WP_BLUEZ_ROLES sets bluez5.roles, no `hfp_*/hsp_*`
    role, in wireplumber.conf.d/51-ry-bluez-roles.conf
  - configuration: 7.257.0 a sudo lapse before the temp copy FAILs the file
  - packages: 7.257.0 after a failed seed Configuration holds the restored
    mkinitcpio.conf; 7.258.0 a pass a hook stopped reads nothing committed
  - packages: 7.257.1 -Syu also installs EXPECTED_VULKAN_PKGS, swapping out a
    conflicting -git or -bin build; 7.258.0 only missing ones
  - guard: 7.258.0 fish_read_limit is pinned to 100 MiB
  - signals: 7.257.0 DO NOT REBOOT says to remove a dead pacman's db.lck
  - preflight: 7.256.0 WP_BLUEZ_ROLES entries must be PipeWire role names;
    7.257.1 an EXPECTED_VULKAN_PKGS member in PKGS_DEL is refused
  - preflight: 7.258.0 an unresolvable $BOOT or non-vfat /boot exits 3 early
  - backup: 7.257.0 a failed .ry.bak copy WARNs on the terminal
  - services: 7.257.0 a failed fstab scan FAILs the fstab step; 7.258.0 a MASK
    unit removed while running is masked and stopped
  - services: 7.258.0 a stopped NetworkManager.service is started; a PKGS_DEL
    member failing before its dependent is retried
  - boot: 7.257.0 an entry name ending in .. passes sanity; 7.258.0 an empty
    kernel or a non-regular initrd fails it
  - finalize: 7.256.0 a changed bluez5.roles drop-in try-restarts WirePlumber
  - install-file: 7.256.0 the bluez5.roles drop-in try-restarts WirePlumber,
    owed when that fails; 7.258.0 a refused udevadm verify is no verdict
  - logging: 7.257.0 a failed restart, daemon-reload, cache trim or indexer
    run logs a `_FAIL` key; 7.258.0 new `MASK_*FAIL` and `ENABLE_*FAIL` keys
  - summary: 7.257.0 a -Syu that changed packages adds a manual step to review
    the news; 7.258.0 a failed boot step gives its rc


7.254.0 - 7.255.0
-----------------

  - configuration: 7.254.0 an nft -c that could not run refuses as not run;
    7.255.0 a system file not owned by root:root is chowned back
  - packages: 7.254.0 a no-op seed drops its rollback; 7.255.0 a failed seed
    reverts its bytes; a refused retry, swap, mark or refresh reads not run
  - signals: 7.254.0 a pass or removal failing mid-transaction keeps DO NOT
    REBOOT owed until the rebuild
  - signals: 7.255.0 a signal before the seed lands no longer rewrites it; one
    after -Syu no longer reverts the seed
  - cli: 7.254.0 argument errors escape control characters, C1 and raw
    bytes; -h or -v ending in a newline exits 2
  - preflight: 7.254.0 a relative HOME, 7.255.0 or one with a control
    character, takes the passwd entry; such a passwd entry exits 3
  - preflight: 7.254.0 an embedded value ending in a newline is refused;
    a TLS failure names the clock or a TLS proxy
  - preflight: 7.255.0 uncached sudo with no TTY prints one ERR
  - lock: 7.254.0 the lock dir drops setgid; 7.254.0 - 7.255.0 releasing
    strands no .claim, and a holder releasing mid-check no longer exits 5
  - services: 7.254.0 the fstab rewrite no longer refuses over a parse error
    the original carries; a lapsed mask retry FAILs
  - services: 7.254.0 - 7.255.0 the enable row WARNs for a unit not installed;
    mask --now stops a masked unit still activating
  - boot: 7.254.0 the rebuild step prints bootctl --graceful update;
    7.255.0 sanity lists entries as systemd-boot does
  - install-file: 7.254.0 a cpupower deploy without cpupower.service skips the
    restart; an nft -c or udevadm verify that could not run is no verdict
  - install-file: 7.255.0 a HOME under /etc or /boot no longer reads user
    files via sudo; a boot file runs the dependency and ESP gates first
  - logging: 7.254.0 the end-of-run summary is JSONL-only; 7.255.0 one failure
    counts once in the footer
  - progress: 7.254.0 a signal while the bar pins leaves no scroll region set


7.246.0 - 7.252.0
-----------------

  - env: 7.248.0 SDL_GAMECONTROLLER_IGNORE_DEVICES gains 0x3434/0x0b00 (Q0 HE)
  - configuration: 7.248.0 libinput ignores the Xbox Wireless Controller;
    7.250.0 a managed symlink in a root-only directory is replaced
  - configuration: 7.252.0 a sudo lapse before the atomic move FAILs the file
  - packages: 7.246.0 a missing member whose dependency conflicts is held for
    the swap; an rc-0 -Syu or swap whose hooks log errors reads WARN
  - packages: 7.247.0 a -Syu pass a dependency conflict stops holds the member
    pulling it and runs again
  - guard: 7.247.0 an early exit keeps a ~/ry-install/backups it did not make
  - guard: 7.250.0 inherited internal state (env, config.fish) is erased; a
    universal named like it, or regex-easyesc off, exits 3
  - guard: 7.250.0 an early exit or a signal before the JSONL header removes
    only the empty dirs this run created and runs no user _do_cleanup
  - guard: 7.250.0 config.fish job control or IFS no longer steers a run;
    7.251.0 a universal _ROOT_UUID cannot reach the kernel cmdline
  - signals: 7.250.0 a signal mid-banner or after a package, boot-critical
    file or revert failure prints DO NOT REBOOT
  - signals: 7.250.0 a second startup signal no longer exits 0 or 1; one in an
    early exit's last step, 7.251.0 or before the main handler, keeps its code
  - signals: 7.251.0 - 7.252.0 a signal during a pacman transaction, PKGS_DEL
    removal, failure report, revert or restore prints DO NOT REBOOT
  - preflight: 7.247.0 MODULES and HOOKS tokens are charset-checked;
    7.252.0 an empty or non-directory HOME names the value
  - backup: 7.250.0 the first .ry.bak copy creates ~/ry-install/backups
  - services: 7.250.0 a root-only resolved drop-in no longer skips the restart
  - services: 7.251.0 a lapse-blocked owed resolved restart reads WARN;
    7.252.0 the fstab rewrite tolerates errors the original carries
  - services: 7.252.0 masked ufw reads firewall unverified under a lapse
  - boot: 7.250.0 - 7.252.0 an ESP-fallback host's DO NOT REBOOT banner says
    to check the ESP and re-run, never sdboot-manage gen
  - boot: 7.252.0 bootctl --graceful update refreshes EFI and fails on error
  - install-file: 7.249.0 a boot-critical failure prints DO NOT REBOOT and its
    recovery steps once, in the closing banner
  - logging: 7.246.0 a failed pacman call echoes its package-conflict lines;
    7.247.0 a failed summary or banner write logs STDERR_WRITE_FAIL
  - logging: 7.250.0 the preflight log starts early; 7.251.0 - 7.252.0 new
    HARDWARE_MATCH, ROOT_UUID_OK and PENDING_APPLY_* keys


7.235.0 - 7.245.0
-----------------

  - configuration: 7.240.0 an nft -c timeout reads as a timeout,
    7.245.0 exit 124 or 137 as timed out or killed
  - configuration: 7.243.0 an nft -c a lapsed sudo cannot run names the lapse;
    a mode drift chmod cannot repair warns
  - packages: 7.235.0 a PKGS_ADD member in conflict sits out -Syu and installs
    alone with --ask=4
  - packages: 7.240.0 a member a -git/-bin build provides swaps in after -Syu
  - packages: 7.243.0 a locked pacman db reverts the seeded mkinitcpio.conf;
    7.245.0 -Syyu re-reads holds
  - guard: 7.243.0 TMPDIR is pinned to /tmp; 7.245.0 an early exit removes
    ~/ry-install only if this run made it
  - signals: 7.243.0 a signal during the boot rebuild prints DO NOT REBOOT;
    7.245.0 no PIPE handler
  - preflight: 7.243.0 a sudo -v caching nothing (timestamp_timeout=0),
    7.245.0 or leaving sudo -n unusable, exits 3
  - lock: 7.245.0 lock hints quote the path and pass --preserve-root
  - backup: 7.243.0 a directory at the .ry.bak path is never written into
  - services: 7.235.0 PKGS_DEL removal is held after an earlier package or
    boot-file failure; a hook or scriptlet error reads WARN
  - services: 7.240.0 a mask or enable FAIL names the failing units; the fstab
    rewrite drops nolazytime
  - services: 7.242.0 a PKGS_DEL hook error reads WARN in any locale
  - services: 7.243.0 several commit= become one commit=10; ufw masked with
    nftables down prints a loud SECURITY warning naming the fix
  - services: 7.245.0 a masked unit still running is masked with --now; a
    resolved restart owed by an interrupted run stays owed
  - boot: 7.243.0 sanity checks each linux entry's kernel and initrd lines
  - finalize: 7.243.0 an NM restart deferred over Wi-Fi stays owed;
    7.245.0 a pending-apply marker from an earlier boot is dropped
  - install-file: 7.241.0 an nft -c timeout reads as a timeout; 7.243.0 nft -c
    and udevadm verify failures say how the file applies
  - install-file: 7.243.0 the DO NOT REBOOT banner cites exit 4 and says to
    re-run the same --install-file
  - install-file: 7.245.0 mkinitcpio.conf and sdboot-manage.conf run the
    disk-space gate first (exit 3)
  - logging: 7.235.0 a failed command echoes its error lines; 7.240.0 a failed
    pacman's 'exists in filesystem' lines too, 7.242.0 in any locale
  - logging: 7.243.0 a failed stderr write stops terminal output
  - logging: 7.245.0 STDERR_WRITE_FAIL logs once, and a signal no longer stops
    the footer; TIMEOUT_LONGOP_CAP is TIMEOUT_LONGOP_FLOOR


7.217.0 - 7.234.0
-----------------

  - kernel: 7.217.0 drop ttm.pages_limit=20971520
  - perf: 7.217.0 governor performance -> powersave, EPP performance kept
  - network: 7.220.0 NetworkManager leaves the Wi-Fi P2P device unmanaged
  - env: 7.217.0 RADV_PERFTEST=nggc -> nggc,nircache; 7.220.0 add
    SDL_GAMECONTROLLER_IGNORE_DEVICES (Keychron K2 HE, Link receiver)
  - configuration: 7.220.0 add a WirePlumber soft-mixer rule; 7.229.0 drop it
  - configuration: 7.229.0 MangoHud comments out text_outline, adds
    no_small_font and alpha=0.8; 7.232.0 sets text_outline=0
  - configuration: 7.233.0 bytes after a NUL are rewritten
  - packages: 7.220.0 add pipewire-jack; 7.233.0 after a failed -Syu, a
    reverted mkinitcpio.conf stays in place through Configuration
  - packages: 7.233.0 PKGS_ADD is re-marked explicit whatever the -Syu
    result; -Rns runs only after a successful mark, else -Rn
  - packages: 7.234.0 a failed pactree probe reads as held
  - guard: 7.234.0 a sourced or piped run is refused under any locale
  - signals: 7.234.0 a startup SIGINT exits 130, not 0; QUIT is unregistered
  - cli: 7.218.0 a repeated --install-file exits 2;
    7.233.0 --h through --versio work before the root guard
  - cli: 7.234.0 -h and -v exit 1 on a full stdout (closed too, under fish 3)
  - preflight: 7.219.0 MODULES are checked against each installed kernel;
    7.224.0 a locked pacman database stops the run before any deploy
  - preflight: 7.225.0 the modprobe.d check names directives in match order;
    7.233.0 /boot and ESP checks read the topmost non-autofs mount
  - preflight: 7.234.0 iommu=off counts as no IOMMU; HOOKS need a build script
  - lock: 7.233.0 a pidfile from an earlier boot or a reused PID is reclaimed,
    an unreadable one fails closed
  - backup: 7.231.0 a sudo lapse at the existence probe is warned and logged;
    7.234.0 the restore uses only this run's .ry.bak, never via a symlink
  - services: 7.233.0 a unit that enables but fails to start reads WARN
  - services: 7.234.0 a unit that masks but fails to stop is a WARN; a
    digits-only ext4 row turns the fstab row WARN
  - boot: 7.234.0 the DO NOT REBOOT inspect step uses sudo and resolved $BOOT
  - finalize: 7.233.0 a run that stops before Finalize records the restarts it
    owes in ~/ry-install/pending-apply
  - install-file: 7.233.0 a boot-file re-run runs the cascade, changed or not;
    mkinitcpio.conf and sdboot-manage.conf check HOOKS and MODULES first
  - cleanup: 7.233.0 root-only /run/ry-install tmpfiles are removed via sudo
  - logging: 7.234.0 a signal before the header leaves no footer-only JSONL
  - summary: 7.234.0 the verdict is logged when stderr is gone; --install-file
    prints Installed only when bytes changed


7.190.0 - 7.216.0
-----------------

  - kernel: 7.195.0 fsck.mode=force; 7.199.0 add ttm.pages_limit=20971520;
    7.204.0 add nowatchdog
  - perf: 7.204.0 governor performance -> powersave; 7.211.0 performance again
  - network: 7.200.0 disable NetworkManager connectivity checking
  - env: 7.195.0 GSK_RENDERER ngl -> gl, drop PROTON_FSR4_INDICATOR=1;
    7.212.1 add RADV_PERFTEST=nggc and MANGOHUD_DLSYM=1
  - sysctl: 7.195.0 add vm.watermark_scale_factor=125
  - configuration: 7.195.0 MangoHud cpu_stats on, cpu_temp off; 7.203.0 a
    header on all but /etc/kernel/cmdline, nftables drops its ports invite
  - configuration: 7.205.0 the cpupower header names EnvironmentFile=
  - packages: 7.198.0 add dmemcg-booster and plasma-foreground-booster;
    7.200.0 drop both
  - cli: 7.211.0 glued short flags take only h and v; -Vh and -hV fail like -V
  - services: 7.197.0 ufw mask needs nftables.service; 7.203.0 a withheld mask
    is a WARN, 7.206.0 its SECURITY note INFO; 7.207.0 skip not-found units
  - boot: 7.206.0 rebuild hints name sdboot-manage update; 7.211.0 a sudo
    lapse no longer reads 'backup file missing'
  - install-file: 7.201.0 a symlinked destination becomes a regular file
  - cleanup: 7.207.0 a signal-time revert removes the empty /run/ry-install
  - logging: 7.207.0 log suffixes _FAIL/_SKIP/_LAPSE; 7.211.0 banner and
    signal lines log before stderr
  - summary: 7.206.0 aborts record every SKIP row; 7.208.0 a tainted SKIP
    names its state
  - split: 7.190.0 move ry-verify.fish to its repository


7.139.0 - 7.189.0
-----------------

  - kernel: 7.158.0 fsck.mode=force -> auto; 7.160.0 drop clearcpuid=umip;
    7.162.0 land on iommu=pt, drop the amdxdna blacklist;
    7.164.0 drop amd_iommu
  - network: 7.163.0 autoconnect-retries-default=0
  - dns: 7.148.0 drop pinned upstreams, DNSOverTLS= and DNSSEC=; link DNS wins
  - env: 7.154.0 PROTON_FSR4_UPGRADE -> FSR4_WATERMARK;
    7.156.0 drop PROTON_ENABLE_WAYLAND=1; 7.163.0 add GSK_RENDERER=ngl
  - env: 7.181.0 FSR4_WATERMARK -> PROTON_FSR4_INDICATOR=1
  - sysctl: 7.157.0 drop both net.core.netdev_budget keys;
    7.171.0 drop vm.swappiness=150
  - configuration: 7.159.0 ICMPv6 base accept in nftables
  - packages: 7.173.0 add cachyos-benchmarker
  - preflight: 7.185.1 an NM_WIFI_POWERSAVE outside 0-3 exits 3
  - backup: 7.174.0 .ry.bak moves to ~/ry-install/backups;
    7.176.0 drop .ry.orig
  - fstab: 7.182.1 fix a parity probe that never ran
  - boot: 7.140.0 drop -T0; 7.158.0 COMPRESSION_OPTIONS -1 -> -3
  - install: 7.171.0 chmod on mode drift, bytes unchanged
  - install-file: 7.177.3 fix -h and -v swallowed after --install-file
  - split: 7.177.0 move verify and check to ry-verify.fish


7.100.0 - 7.138.0
-----------------

  - kernel: 7.123.0 - 7.129.0 add mt7925e.disable_aspm=1
  - perf: 7.130.0 - 7.131.1 governor and EPP performance, GPU DPM level high
  - dns: 7.123.0 - 7.129.0 pin upstreams in resolved and NM global-dns
  - env: 7.123.0 - 7.129.0 FSR4_UPGRADE -> PROTON_FSR4_UPGRADE;
    drop VKD3D_CONFIG
  - sysctl: 7.123.0 - 7.129.0 add kernel.nmi_watchdog=0
  - configuration: 7.100.0 - 7.107.3 17 configs deployed atomically;
    7.137.0 - 7.138.0 drop the dormant RY_REMOTE_PLAY_PORTS nftables gate
  - lock: 7.108.0 - 7.117.0 dead-PID reclaim only, live or ambiguous
    pidfiles fail closed
  - services: 7.118.0 - 7.122.0 mask ufw instead of removing; the
    nftables-first gate withholds ufw.service
  - boot: 7.100.0 - 7.107.3 boot failures exit 4, skip finalization
  - boot: 7.108.0 - 7.117.0 mkinitcpio.conf snapshot and byte-exact revert;
    fstab atomic replace behind parity, size and findmnt gates
  - install: 7.135.0 - 7.136.1 fix .ry.orig preserve dead under an
    if-scoped set -l
  - install-file: 7.108.0 - 7.117.0 a post-hook dispatch table
  - summary: 7.132.0 - 7.134.0 abort path's phase-3 row took the normal name


7.99.1 and earlier
------------------

  - profile: initial profile for the Beelink GTR9 Pro
