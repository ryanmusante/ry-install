#!/usr/bin/env fish
# ry-install v7.311.0 (2026-12-16) — CachyOS config manager for the Beelink GTR9 Pro (gfx1151)
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ryan Musante
if begin; set -lx LC_ALL C; set -l fish_read_limit 1073741824; status filename | string match -qr -- '^(-|Standard input|/dev/(stdin|fd/0)|/proc/self/fd/0)$'; or not test -f (status filename | string collect --allow-empty); or status stack-trace | string length -q; or not begin; read -l _g1; and read -l _g2; and string match -q -- '# ry-install v*' "$_g2"; end < (status filename | string collect --allow-empty); end; echo "[ERR] ry-install: must be run as a file, not sourced or piped (use ./ry-install.fish)" >&2; exit 1; end # status language set (fish 4.3+) outranks LC_ALL: a sourced run's stack trace is never empty, a piped script names no regular file, and a top-level eval names its caller's file, whose line 2 is not this header; line 11's read limit: an inherited one shorter than the path would fail each substitution and let a FIFO through

# ── HEADER: VERSION + EXIT CODES + PROFILE CONSTANTS ──
set -g VERSION "7.311.0"; set -g EXIT_OK 0; set -g EXIT_FAIL 1; set -g EXIT_USAGE 2; set -g EXIT_PREFLIGHT 3; set -g EXIT_BOOT_CRIT 4; set -g EXIT_LOCK 5
set -g EXIT_GEN_NOFN 11; set -g EXIT_GEN_NOUUID 12; set -g EXIT_GEN_SYSCTL 13; set -g EXIT_GEN_ENVD 14 # internal gen-fail sentinels (fn return only)
set -g EXIT_AS_MISUSE 250; set -g EXIT_RUN_TMPFAIL 251; set -g EXIT_RUN_MISUSE 255 # internal sentinels (fn return only)
status job-control none; set -g IFS \n\ \t; set -g fish_read_limit 1073741824 # config.fish job control, IFS or read limit would steer this run
set -l _ry_irx '^_(?:(?:RY|PROG|KCONFIG)_[A-Z0-9_]*|flag_[A-Za-z0-9_]+|CLEANUP_DONE|FOOTER_WRITTEN|INTENDED_EXIT_CODE|TRACKED_TMPFILES|SYS_TMP_DIRS|USR_TMP_DIRS|ROOT_UUID|MY_UID|ORIG_ARGV)$' # internal names, argparse _flag_* included
for _iv in (set -g -n | string match -r -- $_ry_irx); set --erase -g $_iv; end; set --erase _iv # inherited internal state never steers a run
set -g QUIET true; set -g MODE bootstrap; set -gu LOG_FILE ""; set -gu LOG_DIR ""; set -gu _RY_BACKUP_DIR ""; set -gu _RY_HOME_NEW false; set -gu _RY_LOGROOT_NEW false; set -gu _RY_LOGDIR_NEW false # pinned pre-argparse (signal footers); inherited paths never ours
set -gu LOCK_DIR ""; set -gu LOCK_FILE "" # inherited lock paths never ours: cleanup tests -n
set -g _RY_RUN_TIMEOUT_DEFAULT 3600; set -g _RY_LONGOP_FLOOR 7200; set -g _RY_TS_FMT '+%Y-%m-%dT%H:%M:%S.%3N%z'
set -g PACTREE_TIMEOUT_S 60
set -g PROFILE_NAME gtr9_pro; set -g PROFILE_DESC "Beelink GTR9 Pro — Ryzen AI Max+ 395 / Radeon 8060S"; set -g _RY_MANAGED_FILE_COUNT 18
set -g _RY_PHASE_NAMES Preflight Packages Configuration Services Boot Finalize
set -g -- _RY_ARGPARSE_SPEC h/help v/version install-file=+ # one spec source (root guard + argparse); =+ keeps every repeat

# ── STARTUP SIGNAL STUB (UNTIL _cleanup IS DEFINED) ──
set -gu _RY_MVPROBE_DIR "" # mv -T probe dir; pinned empty: inherited values are never swept
function _cleanup_startup --on-signal INT --on-signal TERM --on-signal HUP --on-signal ABRT --description "Startup signal stub until _cleanup is defined: re-raise 128+N" # no handler: fish ends on a SIGINT between commands with exit 0
    set -q -g _CLEANUP_DONE; and test "$_CLEANUP_DONE" = true; and return 0 # a bail in progress keeps its exit code
    set -l _n (string replace -r '^SIG' '' -- "$argv[1]"); set -l _x 130 # stays defined: an unobserved signal cuts it short
    for _sm in HUP:129 INT:130 TERM:143 ABRT:134; string match -q "$_n:*" -- $_sm; and set _x (string split ':' -- $_sm)[2]; end
    test -n "$_RY_MVPROBE_DIR"; and for _try in 1 2 3 4 5; set -l _ps $_RY_MVPROBE_DIR/.ry-mvprobe.$fish_pid.*; set -q _ps[1]; or break; command rm -f -- $_ps 2>/dev/null; end # a signal can beat the probe's rm; a killed rm is redone
    test -n "$LOG_DIR"; and _ry_rm_log # the claimed, still-empty log
    test -n "$LOG_DIR"; and _ry_rm_new_dirs # startup logs nothing: only its empty dirs go
    echo "[WARN] Caught SIG$_n during startup — exiting" >&2; string match -qr '^[A-Z]+$' -- "$_n"; and exec /bin/sh -c "kill -$_n \$\$ 2>/dev/null; exit $_x"
    functions -e _cleanup_startup; exit $_x # fallback: fish exits with the interrupted job's status, not 128+N
end

# ── HELP TEXT ──
function _ry_show_help --description "Display usage information and available options"
    printf '%s\n' \
        "" \
        "ry-install v$VERSION — CachyOS config manager" \
        "Profile: $PROFILE_DESC" \
        "Paired with ry-verify.fish; $_RY_MANAGED_FILE_COUNT embedded configs, no bundled dependencies" \
        "" \
        "Usage: "(status filename | string collect)" [OPTIONS]" \
        "" \
        "Options:" \
        "  (none)                 Run the unattended install" \
        "  --install-file <path>  Re-deploy one managed file" \
        "  --                     End of options; positional arguments are rejected" \
        "  -h, --help             Show this help; honored before the root guard" \
        "  -v, --version          Show the version; honored before the root guard" \
        "" \
        "Exit codes:" \
        "  0 OK · 1 install failure · 2 usage · 3 preflight · 4 boot-critical · 5 lock" \
        "  Signals exit 128+N; -h and -v exit 1 when stdout is full or broken," \
        "  or closed under fish 3 (fish 4 reopens a closed stdout on /dev/null);" \
        "  a sourced or piped run exits 1 before any option is read" \
        "" \
        "Environment (details in README.md):" \
        "  RY_RUN_TIMEOUT=<sec>" \
        "      Per-command wall-clock cap; default $_RY_RUN_TIMEOUT_DEFAULT s, 0 disables;" \
        "      package, boot, and database commands get at least $_RY_LONGOP_FLOOR s" \
        "  RY_INSTALL_SKIP_HARDWARE_CHECK=1" \
        "      Warn and continue when the CPU model does not match EXPECTED_CPU_MATCH" \
        "      or cannot be read, instead of exiting 3" \
        "  NO_COLOR" \
        "      Disable color and the progress bar when set to a non-empty value" \
        "      (no-color.org)" \
        "" \
        "Files:" \
        "  Log      ~/ry-install/logs/YYYY-MM-DD/MODE-YYYYMMDD-HHMMSS±ZZZZ-PID.jsonl" \
        "  Backups  ~/ry-install/backups/<slash-encoded path>.ry.bak (latest)," \
        "           .ry.orig (first), .ry.absent (no file before ry-install)" \
        ""
end

# ── EARLY ARG INTERCEPT: -h/-v BEFORE ROOT GUARD ──
set -l _skip_if_val false
for _early_arg in $argv
    if test "$_skip_if_val" = true; set _skip_if_val false; continue; end # --install-file value: defer to argparse
    switch "$_early_arg"
        case --
            break
        case '-i*' '--i*' # --install-file or a unique prefix; its value is the next arg
            set -l _if_abbr (string replace -r -- '^--?' '' "$_early_arg")
            test (string sub -l (string length -- "$_if_abbr") -- install-file) = "$_if_abbr"; and set _skip_if_val true
        case -h --h --he --hel --help # every unique prefix argparse accepts (fish 3.6-4.x)
            _ry_show_help; or exit $EXIT_FAIL # full stdout (fish 3: also closed): a lost write is not exit 0
            exit $EXIT_OK
        case -v --v --ve --ver --vers --versi --versio --version
            echo "v$VERSION"; or exit $EXIT_FAIL
            exit $EXIT_OK
        case '-*'
            if string match -qr -- '^-[hv]+\z' "$_early_arg" # glued h/v only; first h/v wins (getopt order)
                for _early_ch in (string split '' -- (string sub -s 2 -- "$_early_arg"))
                    test "$_early_ch" = h; and begin; _ry_show_help; or exit $EXIT_FAIL; exit $EXIT_OK; end
                    test "$_early_ch" = v; and begin; echo "v$VERSION"; or exit $EXIT_FAIL; exit $EXIT_OK; end
                end
            end
    end
end
set -q _early_arg; and set --erase _early_arg
set --erase _skip_if_val

# ── PATH HARDENING (BEFORE FIRST EXTERNAL COMMAND: id -u) ──
set -l _ry_path_new
for _ry_p in /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin $PATH
    string match -q -- '/*' $_ry_p; or continue # drop empty/relative PATH entries
    not contains -- $_ry_p $_ry_path_new; and set -a _ry_path_new $_ry_p
end
set -gx PATH $_ry_path_new
set --erase _ry_path_new _ry_p
function sudo --description "Pin sudo(8): a user's sudo function or alias (config.fish, autoload) never wraps a privileged call"; command sudo $argv; end # before any sudo call; a defined function is never autoloaded
command -q id; or begin; echo "[ERR] GNU coreutils id(1) required (resolves UID before privilege checks)" >&2; exit $EXIT_PREFLIGHT; end # first external command
set -g _MY_UID (command id -u)

# ── BAIL PRIMITIVES: _ry_exit + _set_exit + HANDLER ERASE + LOG/DIR REMOVAL + ROOT USAGE ──
function _ry_erase_handlers --description "Erase signal/exit handler functions"; functions -e _cleanup_startup _cleanup _cleanup_on_exit _progress_on_winch 2>/dev/null; end
function _ry_rm_new_dirs --description "Remove the empty log dirs and ~/ry-install this run created"
    set -l _d # deepest first: rmdir takes its operands in order
    test "$_RY_LOGDIR_NEW" = true; and set -a _d "$LOG_DIR"; test "$_RY_LOGROOT_NEW" = true; and set -a _d "$_RY_HOME_DIR/logs"
    test "$_RY_HOME_NEW" = true; and set -a _d "$_RY_HOME_DIR"; set -q _d[1]; or return 0
    for _try in 1 2 3 4 5; command rmdir -- $_d 2>/dev/null; test $status -lt 128; and break; end # a non-empty dir stays; a signal-killed try is redone
end
function _ry_rm_log --description "Remove this run's empty JSONL logs under any name, redone when a signal killed the rm"
    test -n "$LOG_DIR"; and test -n "$TIMESTAMP"; or return 0
    for _try in 1 2 3 4 5
        set -l _e; for _f in $LOG_DIR/*-$TIMESTAMP.jsonl; test -s "$_f"; or set -a _e "$_f"; end # PID-scoped: a rename leaves two names
        set -q _e[1]; or break; command rm -f -- $_e 2>/dev/null # a storm can kill an rm
    end
end
function _ry_exit --argument-names code --description "Set bail sentinel and exit"
    test -z "$code"; and set code 0
    string match -qr '^\d+$' -- "$code"; or set code $EXIT_FAIL # non-numeric breaks footer printf %d
    if set -q -g _RY_INSTALL_BAILING; and test "$_RY_INSTALL_BAILING" = true; exit $code; end
    set -g _CLEANUP_DONE true; set -g _RY_INSTALL_BAILING true
    if not set -q -g _RY_HEADER_WRITTEN; and not set -q -g _RY_LOG_WRITTEN # this run's globals: a universal must not pick the branch
        _ry_rm_log # nothing was written to it
        _ry_rm_new_dirs # only the empty dirs this run created
    else
        _dc_settle # its records precede the footer
        _write_footer "$code" bail
    end
    set -q -g _RY_DO_CLEANUP_OURS; and _do_cleanup # ours only: a probe would autoload a user's
    exit $code # handlers kept: a signal here keeps the exit code
end
function _set_exit --argument-names _code --description "Set both _RY_EXIT_CODE and _INTENDED_EXIT_CODE atomically"; set -g _RY_EXIT_CODE $_code; set -g _INTENDED_EXIT_CODE $_code; end
function _ry_root_usage --description "Root-guard usage error: print msg + help to stderr, exit EXIT_USAGE"; echo "[ERR] $argv" >&2; _ry_show_help >&2; _ry_exit $EXIT_USAGE; end

# ── ROOT GUARD + COLOR/TTY + FISH VERSION/FEATURE CHECK + UNIVERSAL-STATE GUARD ──
if not string match -qr '^\d+$' -- "$_MY_UID"; echo "[ERR] id -u returned non-numeric value: '$_MY_UID' — cannot determine user identity" >&2; _ry_exit $EXIT_PREFLIGHT; end
if test "$_MY_UID" -eq 0
    set -l _rg_msgout (begin; argparse --name=(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (command basename -- (status filename | string collect) | string collect)) $_RY_ARGPARSE_SPEC -- (string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' $argv) 2>&1 >/dev/null; echo "@@RC@@$status"; end) # parity argparse in a cmdsub block; parent argv intact
    set -l _rg_prc 0; set -l _rg_msg ""
    for _rg_l in $_rg_msgout
        if string match -q '@@RC@@*' -- "$_rg_l"; set _rg_prc (string replace '@@RC@@' '' -- "$_rg_l"); else if test -z "$_rg_msg"; set _rg_msg (string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' "$_rg_l" | string trim --); end
    end
    set -l _rg_state (begin; argparse --name=ry-install $_RY_ARGPARSE_SPEC -- $argv 2>/dev/null; for _rg_p in $argv; echo "@@LEFT@@"(string escape -- $_rg_p); end; set -ql _flag_install_file; and echo "@@IF@@"(string length -- "$_flag_install_file"); end) # one @@LEFT@@ per leftover; display-only
    set -l _rg_left; set -l _rg_if_present false; set -l _rg_if_len 0
    for _rg_l in $_rg_state
        if string match -q '@@LEFT@@*' -- "$_rg_l"; set -a _rg_left "$_rg_l"; else if string match -q '@@IF@@*' -- "$_rg_l"; set _rg_if_present true; set _rg_if_len (string replace '@@IF@@' '' -- "$_rg_l"); end # LEFT before IF; prefix stripped later
    end
    if test "$_rg_prc" -ne 0; test -n "$_rg_msg"; or set _rg_msg "Invalid arguments: "(string join ' ' -- (string escape -- $argv | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?')); _ry_root_usage "$_rg_msg"; end
    if test "$_rg_if_present" = true; and test "$_rg_if_len" = 0; _ry_root_usage "--install-file requires a non-empty absolute path"; end
    if test (count $_rg_left) -gt 0; set -l _rg_disp (string replace -r -- '^@@LEFT@@' '' $_rg_left | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?'); _ry_root_usage "Unexpected positional argument(s): "(string join ' ' -- $_rg_disp); end
    echo "[ERR] "(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (command basename -- (status filename | string collect) | string collect))" must not run as root — run as your normal user; sudo is invoked internally" >&2
    _ry_exit $EXIT_USAGE
end
set -g _RY_NO_COLOR false
test "$TERM" = dumb; and set -g _RY_NO_COLOR true
set -q NO_COLOR; and test -n "$NO_COLOR"; and set -g _RY_NO_COLOR true # no-color.org: non-empty value disables color
set -l _fish_ver $FISH_VERSION; set -l _fish_parts (string split '.' -- "$_fish_ver"); set -l _fish_minor (string replace -r '[^0-9].*' '' -- "$_fish_parts[2]"); test -z "$_fish_minor"; and set _fish_minor 0
if not string match -qr '^\d+$' -- "$_fish_parts[1]"; or not string match -qr '^\d+$' -- "$_fish_minor"; echo "[ERR] fish version unparsable: '$_fish_ver'" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -l _fish_ok 0
test "$_fish_parts[1]" -gt 3; and set _fish_ok 1
test "$_fish_parts[1]" -eq 3; and test "$_fish_minor" -ge 6; and set _fish_ok 1
if test "$_fish_ok" -eq 0; echo "[ERR] fish 3.6+ required (found: $_fish_ver)" >&2; _ry_exit $EXIT_PREFLIGHT; end
set --erase _fish_ver _fish_parts _fish_minor _fish_ok
if not status test-feature regex-easyesc; echo "[ERR] fish feature regex-easyesc is off — JSONL escaping needs it (drop no-regex-easyesc from fish_features)" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -l _ry_iu (set -U -n | string match -r -- $_ry_irx); set --erase _ry_irx # set -q sees a universal: refuse it
if set -q _ry_iu[1]; echo "[ERR] fish universal variable(s) named like internal state: $_ry_iu — clear with: set --erase -U $_ry_iu" >&2; _ry_exit $EXIT_PREFLIGHT; end
set --erase _ry_iu

# ── TMP ROOT (PINNED /tmp) + COREUTILS PROBES ──
set -gx TMPDIR /tmp # pin tmp to /tmp; shadows an inherited or universal TMPDIR
set -gx SYSTEMD_COLORS 0 # an exported SYSTEMD_COLORS=1 colors a pipe too: systemctl --version would not parse
if not test -w /tmp; echo "[ERR] Cannot write to /tmp" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q true; or not command -q test; echo "[ERR] GNU coreutils true(1) and test(1) required (every sudo -n probe runs them)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q timeout; echo "[ERR] GNU coreutils timeout(1) required (used by _run for hang-protection)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command timeout --foreground --kill-after=1 1 true 2>/dev/null; echo "[ERR] timeout(1) lacks --foreground/--kill-after (need GNU coreutils ≥ 8.x; busybox/uutils not supported)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q find; echo "[ERR] GNU findutils find(1) required (tmpfile sweeps and boot-entry enumeration)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command find /dev/null -maxdepth 0 -printf '' 2>/dev/null; echo "[ERR] find(1) lacks -maxdepth/-printf (need GNU findutils; busybox/uutils not supported)" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -g _RY_MVPROBE_DIR /tmp; set -l _ry_mv_a (command mktemp -p /tmp ".ry-mvprobe.$fish_pid.XXXXXX" 2>/dev/null); set -l _ry_mv_b (command mktemp -p /tmp ".ry-mvprobe.$fish_pid.XXXXXX" 2>/dev/null) # PID-scoped: the stub sweeps them
if test -z "$_ry_mv_a"; or test -z "$_ry_mv_b"; command rm -f -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; echo "[ERR] mktemp(1) failed — cannot allocate probe files for the mv -T capability check (temporary directory probed writable above; check inode/space limits)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command mv -T -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; command rm -f -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; echo "[ERR] mv(1) lacks -T no-target-directory (need GNU coreutils ≥ 8.x; busybox not supported)" >&2; _ry_exit $EXIT_PREFLIGHT; end
command rm -f -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; set --erase _ry_mv_a _ry_mv_b; set -g _RY_MVPROBE_DIR "" # probe done: nothing to sweep
if not command -q stat; echo "[ERR] GNU coreutils stat(1) required (used for mode/owner verification)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q date; echo "[ERR] GNU coreutils date(1) required (used for timestamps in DATE_LABEL, TIMESTAMP, JSONL ts fields)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not string match -qr '^[+-]\d{4}$' -- (command date '+%z' 2>/dev/null); echo "[ERR] date(1) lacks %z timezone offset support (need GNU coreutils ≥ 8.x; rejects empty or literal-%z output)" >&2; _ry_exit $EXIT_PREFLIGHT; end

# ── TIMESTAMPS + HOME + LOG_DIR ──
set -l _ry_now (command date '+%Y-%m-%d|%Y%m%d-%H%M%S%z'); set -l _ry_dt (string split -m1 '|' -- "$_ry_now"); set -g DATE_LABEL $_ry_dt[1]; set -g TIMESTAMP (string join -- '-' $_ry_dt[2] $fish_pid); set --erase _ry_now _ry_dt
if test -z "$HOME"; or not string match -q -- '/*' "$HOME"; or not test -d "$HOME"; or string match -qr -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]' "$HOME" # a control character would reach every printed path
    set -gx HOME (command getent passwd $_MY_UID 2>/dev/null | command head -n 1 | command awk -F: '{print $6}')
    if test -z "$HOME"; or not string match -q -- '/*' "$HOME"; or not test -d "$HOME"; or string match -qr -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]' "$HOME"; echo "[ERR] Cannot determine HOME directory" >&2; _ry_exit $EXIT_PREFLIGHT; end
end
set -l _ry_home (string trim -r -c / -- "$HOME") # trailing slashes only: a trailing space is part of the path
if test -z "$_ry_home"; or not test -d "$_ry_home"; echo "[ERR] HOME '$HOME' resolves to empty/non-directory after normalization: '$_ry_home'" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -gx HOME "$_ry_home"; set --erase _ry_home
set -g _RY_HOME_DIR "$HOME/ry-install"; set -g LOG_DIR "$_RY_HOME_DIR/logs/$DATE_LABEL"; set -g _RY_BACKUP_DIR "$_RY_HOME_DIR/backups"
if test -d "$_RY_HOME_DIR" # ours only: mkdir and chmod below follow a link, so another user's link or directory would steer them
    set -l _rh_own (command stat -c '%u' -- "$_RY_HOME_DIR" 2>/dev/null) (command stat -L -c '%u' -- "$_RY_HOME_DIR" 2>/dev/null) # the link and its target
    if test "$_rh_own[1]" != "$_MY_UID"; or test "$_rh_own[2]" != "$_MY_UID"; echo "[ERR] State tree is not yours (owner uid "(string join / -- $_rh_own)"): $_RY_HOME_DIR" >&2; _ry_exit $EXIT_PREFLIGHT; end
end
test -d "$_RY_HOME_DIR"; or set -g _RY_HOME_NEW true # created by this run: ours to rmdir on bail
test -d "$_RY_HOME_DIR/logs"; or set -g _RY_LOGROOT_NEW true; test -d "$LOG_DIR"; or set -g _RY_LOGDIR_NEW true # likewise each log level
set -l _prev_mkdir_umask 022; set -q umask; and set _prev_mkdir_umask $umask # umask var directly; autoloaded umask(1) leaks to stderr
set -g umask 0077
command mkdir -p -- "$LOG_DIR" 2>/dev/null; or begin
    set -g umask $_prev_mkdir_umask
    echo "[ERR] Cannot create log directory: $LOG_DIR" >&2
    _ry_exit $EXIT_PREFLIGHT
end
set -g umask $_prev_mkdir_umask
set -g LOG_FILE "$LOG_DIR/preflight-$TIMESTAMP.jsonl"; command install -m 0600 -- /dev/null "$LOG_FILE" 2>/dev/null # claimed now: a peer's bail cannot rmdir new dirs
for _ld_path in "$_RY_HOME_DIR" "$_RY_HOME_DIR/logs" "$LOG_DIR" (test -d "$_RY_BACKUP_DIR"; and echo "$_RY_BACKUP_DIR") # backups/: made by the first copy
    set -l _pre (command stat -L -c '%a' -- "$_ld_path" 2>/dev/null) # -L: chmod follows a symlinked dir, so read the mode it set
    command chmod -- 00700 "$_ld_path" 2>/dev/null # 5 digits: GNU chmod keeps a dir's setgid on '700'
    set -l _post (command stat -L -c '%a' -- "$_ld_path" 2>/dev/null)
    if test -n "$_pre"; and test "$_pre" != "$_post"; set -ga _RY_PERM_FIX_NOTICES "STATE_DIR_PERM_FIX: $_ld_path $_pre→$_post"; end
    if test "$_post" != 700; echo "[ERR] State tree directory mode is $_post (expected 700): $_ld_path" >&2; _ry_exit $EXIT_PREFLIGHT; end
end
set --erase _ld_path _prev_mkdir_umask
if not test -w "$LOG_DIR"; echo "[ERR] Cannot write to log directory: $LOG_DIR" >&2; _ry_exit $EXIT_PREFLIGHT; end # another owner or a read-only mount: mode 700 alone passes the loop above
set -g INSTALL_HAD_ERRORS false

# ── GLOBAL STATE: BOOT TAINT, TRACKED RESOURCES, AWK FILTERS ──
set -g _RY_BOOT_TAINTED false
set -gu _RY_MKI_HAD_ORIG false; set -gu _RY_MKI_BACKUP_FILE ""; set -gu _RY_MKI_REVERTED false; set -gu _RY_MKI_REVERT_FAILED false # pinned: inherited values never drive a revert
set -g _RY_BOOT_CRITICAL_DSTS "/boot/loader/loader.conf" "/etc/kernel/cmdline" "/etc/sdboot-manage.conf" "/etc/mkinitcpio.conf"
set -g _RY_BACKUP_TARGETS $_RY_BOOT_CRITICAL_DSTS; set -g _RY_BACKUP_SUFFIX .ry.bak
set -g _RY_TMPDIR_GLOBS "ry-tee-err.$fish_pid.*" "ry-run.$fish_pid.*" "ry-fstab-tee-err.$fish_pid.*" "ry-fstab-awk-err.$fish_pid.*" # PID-scoped: never touch a peer run's files
set -g _TRACKED_TMPFILES; set -g _SYS_TMP_DIRS; set -g _USR_TMP_DIRS; set -g _RY_PHASE_RESULTS
set -g _RY_DEPLOY_CHANGED_COUNT 0; set -g _RY_DEPLOY_IDEMPOTENT_COUNT 0; set -g _RY_DEPLOY_CHANGED_DSTS; set -g _RY_PROFILE_USES_WIFI_BACKEND false
set -g SYSTEM_UPGRADED false # cross-phase global; set in _ip_pacman_invoke
function _boot_refuse_mark --description "Mark the boot gate's refusal certain: a signal from here still owes DO NOT REBOOT"; set -g _RY_BOOT_REFUSED true; set -g _RY_BOOT_CRIT_PENDING true; end
function _taint --description "Flag install error + boot-critical taint"; set -g INSTALL_HAD_ERRORS true; set -g _RY_BOOT_TAINTED true; _boot_refuse_mark; end
set -g _RY_AWK_EXT4_FILTER '!/^[ \t]*#/ && NF >= 4 && $3 == "ext4" { print $0 }'
set -g _RY_AWK_EXT4_MALFORMED_FILTER '!/^[ \t]*#/ && NF < 4 && $0 ~ /(^|[ \t,])ext4([ \t,]|$)/ { print $0 }'
set -g NM_RESTART_DELAY 3; set -g _PROG_BAR_WIDTH 40

# ── SYSTEMD STATE PROBES ──
function _resolve_systemd_ver --description "Cache systemd major version into _RY_SYSTEMD_VER"
    set -q -g _RY_SYSTEMD_VER_TRIED; and return 0
    set -l _v (command systemctl --version 2>/dev/null | command head -n 1 | string match -rg -- '^systemd (\d+)')
    if test -n "$_v"
        set -g _RY_SYSTEMD_VER $_v
    else
        _log "SYSTEMD_VER_PARSE_FAIL: empty result from systemctl --version"
    end
    set -g _RY_SYSTEMD_VER_TRIED true; return 0
end

# ── JSONL LINE WRITER + FOOTER + TMPFILE CLEANUP ──
function _jsonl_write --description "Append one JSONL line to LOG_FILE (ry-verify --check tees: fish's own write errors stay off stderr)"
    if test "$MODE" = check
        printf '%s\n' "$argv[1]" | command tee -a -- "$LOG_FILE" >/dev/null 2>/dev/null; test "$pipestatus[2]" -eq 0
    else
        printf '%s\n' "$argv[1]" >>"$LOG_FILE" 2>/dev/null
    end
end
function _write_footer --argument-names exit_code extra_key --description "Append JSONL footer to LOG_FILE"
    set -q _FOOTER_WRITTEN; and return 0
    test -n "$LOG_FILE"; and test -f "$LOG_FILE"; or return 0
    if not set -q _RY_HEADER_WRITTEN; and not test -s "$LOG_FILE" # signal between the 0600 create and the header: drop the empty file
        set -g _FOOTER_WRITTEN true; set -g _RY_LOG_SUPPRESS_CREATE true; _ry_rm_log; return 0
    end
    set -l _mode_esc (_json_str "$MODE"); set -l _ts (command date $_RY_TS_FMT); set -l _extra ""
    test -n "$extra_key"; and set _extra ",\""(_json_str "$extra_key")"\":true"; set -l _gen_fail 0; set -q VERIFY_GEN_FAIL; and set _gen_fail $VERIFY_GEN_FAIL
    set -g _FOOTER_WRITTEN true # after every fork but ry-verify --check's tee: one footer at most
    _jsonl_write (printf '{"ts":"%s","event":"footer","mode":"%s","exit_code":%d,"pass":%d,"fail":%d,"warn":%d,"gen_fail":%d%s}' "$_ts" "$_mode_esc" "$exit_code" "$VERIFY_OK" "$VERIFY_FAIL" "$VERIFY_WARN" "$_gen_fail" "$_extra")
    test "$status" -ne 0; and not set -q _RY_LOG_WRITE_FAIL; and set -g _RY_LOG_WRITE_FAIL true
end
function _cleanup_tmpfiles --description "Sweep .ry-install.* tmpfiles (any run's) from managed destination dirs; lock holder only; in system dirs only once unchanged 10+ min"
    _lock_owned; or return 0 # shared dest dirs: only the lock holder sweeps; the lock is per ~/ry-install, so a system-dir tmpfile changed in the last 10 min may be a live run's under another HOME or user (-cmin: cp -p backdates mtime, not ctime)
    not set -q _FOOTER_WRITTEN; and _log "CLEANUP_TMPFILES: sweep starting"; set -l _has_sudo false; command -q sudo; and sudo -n true 2>/dev/null; and set _has_sudo true
    for dir in $_SYS_TMP_DIRS
        if test "$_has_sudo" = true
            sudo -n find "$dir" -maxdepth 1 -name '.ry-install.*' -type f -cmin +10 -delete 2>/dev/null
        else
            command find "$dir" -maxdepth 1 -name '.ry-install.*' -type f -cmin +10 -delete 2>/dev/null
        end
    end
    for dir in $_USR_TMP_DIRS; command find "$dir" -maxdepth 1 -name '.ry-install.*' -type f -delete 2>/dev/null; end
end
set -g _CLEANUP_DONE false; set -g _RY_SETTLE_DONE false

# ── INSTANCE LOCK: ATOMIC MKDIR + STALE-PID RECLAIM ──
function _lock_ident --argument-names pid --description "Lock identity of PID: boot_id:starttime (/proc/PID/stat field 22)"
    set -l _b (command cat -- /proc/sys/kernel/random/boot_id 2>/dev/null | string trim --); test -n "$_b"; or return 1
    set -l _st (command cat -- "/proc/$pid/stat" 2>/dev/null | string match -rg -- '^.*\) (?:\S+ ){19}(\d+)') # last ') ' ends comm; field 22 = 20th after it
    test -n "$_st"; or return 1 # a 'boot:' record would make a live holder look reused
    printf '%s:%s\n' "$_b" "$_st"
end
function _lock_owned --description "True while this run holds the lock and LOCK_FILE still carries its record"
    set -q _RY_HOLDS_LOCK; and set -q _RY_LOCK_REC; and test -n "$LOCK_FILE"; or return 1
    set -l _lp (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --); test "$_lp" = "$_RY_LOCK_REC"
end
function _lock_unclaim --description "Drop this run's reclaim claim (only while the claim still names this run)"
    set -q _RY_LOCK_CLAIM; or return 0
    set -l _cl (command readlink -- "$_RY_LOCK_CLAIM" 2>/dev/null); test "$_cl" = "$_RY_LOCK_REC"; and for _try in 1 2 3 4 5; command rm -f -- "$_RY_LOCK_CLAIM" 2>/dev/null; test $status -lt 128; and break; end # a signal-killed rm is redone
    set --erase _RY_LOCK_CLAIM # erased last: a signal mid-unclaim redoes it
end
function _acquire_lock_fresh --description "Try fresh atomic-mkdir lock"
    set -l _prev_umask 022; set -q umask; and set _prev_umask $umask; set -g umask 0077; set -g _RY_LOCK_DIR_OWNED true; command mkdir -- "$LOCK_DIR" 2>/dev/null
    set -l _mk_rc $status
    if test "$_mk_rc" -ne 0; and not test -e "$LOCK_DIR"; and not test -L "$LOCK_DIR"; command mkdir -- "$LOCK_DIR" 2>/dev/null; set _mk_rc $status; end # the holder released after our EEXIST: retry once
    test "$_mk_rc" -eq 0; and set -g _RY_LOCK_MKDIR_OK true # a signal lands right after mkdir: release then rmdirs (empty-only)
    set -g umask $_prev_umask
    if test "$_mk_rc" -ne 0
        set --erase _RY_LOCK_DIR_OWNED; test -d "$LOCK_DIR"; or test -L "$LOCK_DIR"; and return 2 # a symlink, even dangling, meets the symlink refusal
        _log "LOCK_MKDIR_FAIL: $LOCK_DIR rc=$_mk_rc"; echo "[ERR] Cannot create lock directory: $LOCK_DIR (mkdir rc=$_mk_rc)" >&2; return 3
    end
    command chmod -- 00700 "$LOCK_DIR" 2>/dev/null # 5 digits: GNU chmod keeps a dir's setgid on '700'
    set -l _pid_tmp (command mktemp -p "$LOCK_DIR" .pid.XXXXXX 2>/dev/null)
    if test -z "$_pid_tmp"; or not printf '%s\n' "$_RY_LOCK_REC" >"$_pid_tmp" 2>/dev/null
        test -n "$_pid_tmp"; and command rm -f -- "$_pid_tmp" 2>/dev/null; command rmdir -- "$LOCK_DIR" 2>/dev/null; set --erase _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK
        _log "LOCK_PIDFILE_WRITE_FAIL: $LOCK_FILE"; echo "[ERR] Failed to write lock pidfile: $LOCK_FILE" >&2; return 3
    end
    if not command ln -T -- "$_pid_tmp" "$LOCK_FILE" 2>/dev/null # link(2) never replaces: only one of two writers installs a pidfile
        command rm -f -- "$_pid_tmp" 2>/dev/null; command rmdir -- "$LOCK_DIR" 2>/dev/null; set --erase _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK
        _log "LOCK_PIDFILE_INSTALL_FAIL: $LOCK_FILE"; echo "[ERR] Failed to install lock pidfile: $LOCK_FILE" >&2; return 3
    end
    command rm -f -- "$_pid_tmp" 2>/dev/null; command chmod -- 600 "$LOCK_FILE" 2>/dev/null
    set -l _own_pid (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # read-back belt
    if test "$_own_pid" != "$_RY_LOCK_REC"
        set --erase _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK; _log "LOCK_OWNERSHIP_LOST: expected='$_RY_LOCK_REC' found='$_own_pid' — backing off"
        echo "[ERR] Lock ownership lost after pidfile install (found: '$_own_pid') — another instance interfered: $LOCK_DIR" >&2; return 1
    end
    set -g _RY_HOLDS_LOCK true; _log "LOCK_ACQUIRED: pid=$fish_pid dir=$LOCK_DIR"; return 0
end
function _al_reclaimable --argument-names rec attempt what --description "_acquire_lock sub: True when a pidfile or claim record names a dead or reused PID (live or no PID: refuse); what=claim logs nothing"
    set -l _stale_pid (string match -rg '^([1-9]\d*)(?: \S+)?$' -- "$rec"); set -l _id (string match -rg '^\d+ (\S+)$' -- "$rec") # no _id: bare-PID pidfile (<= 7.232.0)
    if test -z "$_stale_pid" # fail-closed: unreadable pidfile may be a live peer mid-install
        test "$what" = claim; or _log "LOCK_PIDFILE_UNREADABLE: '$rec' not a PID after settle — refusing to reclaim (fail-closed)"
        echo "[ERR] Lock pidfile holds no PID — refusing to reclaim: $LOCK_DIR (if no instance is running: rm -rf --preserve-root -- "(string escape -- "$LOCK_DIR")")" >&2; return 1
    end
    set -l _reuse # live PID that is not the recorded holder
    if test "$_stale_pid" = "$fish_pid"
        set _reuse "names this run"
    else if test -d /proc/"$_stale_pid"; and test -n "$_id"
        set -l _cur (_lock_ident $_stale_pid); test -n "$_cur"; and test "$_cur" != "$_id"; and set _reuse "identity '$_cur' ≠ '$_id'"
    else if test -d /proc/"$_stale_pid"; and not command cat -- /proc/"$_stale_pid"/cmdline 2>/dev/null | string split0 | string match -q -- '*ry-install*'
        set _reuse "bare-PID pidfile, not a ry-install process"
    end
    if test -n "$_reuse"
        test "$what" = claim; or _log "LOCK_STALE_CLAIM: pid=$_stale_pid dir=$LOCK_DIR attempt=$attempt ($_reuse: reboot or PID reuse, reclaiming)"
    else if command -q kill; and command kill -0 "$_stale_pid" 2>/dev/null # kill absent → /proc branch (fail-closed)
        test "$what" = claim; or _log "LOCK_HELD: pid=$_stale_pid dir=$LOCK_DIR (live instance)"; echo "[ERR] Another instance is running (pid=$_stale_pid) — lock: $LOCK_DIR" >&2; return 1
    else if test -d /proc/"$_stale_pid" # kill -0 EPERM: /proc presence wins
        test "$what" = claim; or _log "LOCK_PEER_UNSIGNALABLE: pid=$_stale_pid alive in /proc — not reclaiming"
        echo "[ERR] Another instance appears alive (pid=$_stale_pid, unsignalable) — lock: $LOCK_DIR" >&2; return 1
    else
        test "$what" = claim; or _log "LOCK_STALE_CLAIM: pid=$_stale_pid dir=$LOCK_DIR attempt=$attempt (PID not running, reclaiming)"
    end
    return 0
end
function _acquire_lock --description "Acquire instance lock"
    set -g LOCK_DIR "$_RY_HOME_DIR/.lock"; set -g LOCK_FILE "$LOCK_DIR/pid"
    set -g _RY_LOCK_REC (string join ' ' -- $fish_pid (_lock_ident $fish_pid)) # pid + boot_id:starttime: a reused PID never reads as the holder
    set -l _lk_um 022; set -q umask; and set _lk_um $umask; set -g umask 0077; command mkdir -p -- (command dirname -- "$LOCK_DIR") 2>/dev/null; set -g umask $_lk_um # state dir is 0700 by contract
    _acquire_lock_fresh; set -l _fresh_rc $status; test "$_fresh_rc" -eq 0; and return 0
    test "$_fresh_rc" -ne 2; and return $_fresh_rc
    for _reclaim_attempt in 1 2 3 # bounded stale-reclaim
        set -l _rec (test -f "$LOCK_FILE"; and command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # a regular file only: cat waits on a FIFO for a writer, so a FIFO holds no PID
        if not string match -qr '^[1-9]\d*( \S+)?$' -- "$_rec" # no PID record: settle then re-check
            command sleep 0.2 </dev/null 2>/dev/null; set _rec (test -f "$LOCK_FILE"; and command cat -- "$LOCK_FILE" 2>/dev/null | string trim --)
        end
        if test -z "$_rec"; and not test -e "$LOCK_DIR"; and not test -L "$LOCK_DIR"; _acquire_lock_fresh; set -l _g_rc $status; test "$_g_rc" -eq 0; and return 0; test "$_g_rc" -eq 2; and continue; return $_g_rc; end # holder released mid-pass: retry the mkdir
        if test -L "$LOCK_DIR"; _log "LOCK_RECLAIM_REFUSED: $LOCK_DIR is a symlink"; echo "[ERR] Lock directory is a symlink — refusing to reclaim: $LOCK_DIR (no run makes one: rm -f -- "(string escape -- "$LOCK_DIR")")" >&2; return 3; end # before the pidfile is judged; no run makes a symlink here, so no peer holds it: exit 3; the hint has no -r, so a lock dir made since survives it
        _al_reclaimable "$_rec" $_reclaim_attempt; or return 1
        set -l _recheck (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # re-read right before the claim
        if test -z "$_recheck"; and not test -e "$LOCK_DIR"; and not test -L "$LOCK_DIR"; _acquire_lock_fresh; set -l _g_rc $status; test "$_g_rc" -eq 0; and return 0; test "$_g_rc" -eq 2; and continue; return $_g_rc; end # holder released mid-pass: retry the mkdir
        if test "$_recheck" != "$_rec"; _log "LOCK_RECLAIM_ABORT: pidfile changed mid-pass ('$_rec' → '$_recheck') — another instance active"; echo "[ERR] Lock pidfile changed mid-reclaim — another instance active: $LOCK_DIR" >&2; return 1; end
        set -l _grave "$LOCK_DIR.reap.$fish_pid"; command rm -rf --preserve-root -- "$_grave" 2>/dev/null # private name the claimed dir is renamed to
        set -l _cn "$LOCK_DIR/.claim"; set -g _RY_LOCK_CLAIM "$_cn" # before ln: a signal right after it still drops the claim
        set -l _hops 0; set -l _lnerr; set -l _claim abort; set -l _cl # here, not in the if: the abort below names the claimant
        while true
            set _lnerr (command env LC_ALL=C ln -sT -- "$_RY_LOCK_REC" "$_cn" 2>&1); and begin; set _claim ok; break; end # symlink(2) is exclusive: one reclaimer per claim name
            if string match -q -- '*File exists*' $_lnerr # a claimant killed mid-reclaim: supersede it under a name only one peer can take
                set _cl (command readlink -- "$_cn" 2>/dev/null)
                if test -n "$_cl"; and test $_hops -lt 8; and _al_reclaimable "$_cl" $_reclaim_attempt claim 2>/dev/null
                    set _hops (math $_hops + 1); set _cn "$LOCK_DIR/.claim.over."(string replace -ra -- '[^0-9a-z:-]' _ "$_cl"); set -g _RY_LOCK_CLAIM "$_cn"; _log "LOCK_CLAIM_SUPERSEDE: stale claimant '$_cl' → $_cn"; continue # named after the dead claimant: peers converge on it, and it never grows
                end
            else if string match -q -- '*No such file or directory*' $_lnerr
                set _claim gone # a peer finished the reclaim and moved the dir away
            else
                set _claim fail # disk full, inodes, quota, read-only or permissions: no peer holds the claim
            end
            break
        end
        switch $_claim
            case gone
                set --erase _RY_LOCK_CLAIM; _log "LOCK_RECLAIM_RETRY: $LOCK_DIR gone mid-claim (a peer reclaimed it)"; continue
            case fail
                set --erase _RY_LOCK_CLAIM; set -l _why (string replace -r -- '^.*: ' '' $_lnerr[-1])
                _log "LOCK_CLAIM_CREATE_FAIL: $_cn ($_why)"; echo "[ERR] Cannot create the lock claim: $_cn ($_why)" >&2; return 3
            case abort
                set --erase _RY_LOCK_CLAIM
                _log "LOCK_RECLAIM_ABORT: $_cn held by '$_cl' — another instance is reclaiming"; echo "[ERR] Another instance is reclaiming the lock: $LOCK_DIR (if none is running: rm -rf --preserve-root -- "(string escape -- "$LOCK_DIR")")" >&2; return 1
        end
        set -l _crec (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # the claim may have landed in a peer's fresh dir
        if test "$_crec" != "$_rec"; _lock_unclaim; _log "LOCK_RECLAIM_ABORT: pidfile changed mid-pass ('$_rec' → '$_crec') — another instance active"; echo "[ERR] Lock pidfile changed mid-reclaim — another instance active: $LOCK_DIR" >&2; return 1; end
        if not command mv -T -- "$LOCK_DIR" "$_grave" 2>/dev/null; _lock_unclaim; _log "LOCK_RECLAIM_ABORT: cannot move claimed $LOCK_DIR aside"; echo "[ERR] Cannot move the stale lock aside: $LOCK_DIR" >&2; return 1; end
        set --erase _RY_LOCK_CLAIM; command rm -rf --preserve-root -- "$_grave" 2>/dev/null # one rename takes .claim and pid away together
        _acquire_lock_fresh; set -l _re_rc $status; test "$_re_rc" -eq 0; and return 0
        test "$_re_rc" -eq 2; or return $_re_rc
    end
    _log "LOCK_RECLAIM_EXHAUSTED: dir=$LOCK_DIR attempts=3"; echo "[ERR] Cannot acquire lock after 3 reclaim attempts: $LOCK_DIR" >&2; return 1
end

# ── CLEANUP ORCHESTRATION: CHILDREN → REVERT → TMPFILES → FS SWEEP → LOCK → GLOBALS ──
function _dc_mki_revert --description "_dc_settle sub: Signal-time mkinitcpio.conf revert"
    set -q _RY_MKI_HAD_ORIG; and test "$_RY_MKI_HAD_ORIG" = true; or return 0
    set -q _RY_MKI_BACKUP_FILE; and test -n "$_RY_MKI_BACKUP_FILE"; or return 0
    set -l _rv_rc 1; set -l _rv_tried false
    if command -q sudo; and sudo -n test -f "$_RY_MKI_BACKUP_FILE" 2>/dev/null
        set _rv_tried true; not set -q _FOOTER_WRITTEN; and _log "MKINITCPIO_REVERT_SIGNAL: cleanup-time revert triggered (backup=$_RY_MKI_BACKUP_FILE)"
        _mkinitcpio_revert "$_RY_MKI_BACKUP_FILE" 2>/dev/null; set _rv_rc $status
    else
        set -l _why "backup unavailable"; command -q sudo; or set _why "sudo missing"; command -q sudo; and not sudo -n true 2>/dev/null; and set _why "sudo cache lapsed"
        not set -q _FOOTER_WRITTEN; and _log "MKINITCPIO_REVERT_SIGNAL_SKIP: $_why (backup=$_RY_MKI_BACKUP_FILE)"
    end
    if test "$_rv_tried" = true; and test "$_rv_rc" -eq 0
        command -q sudo; and _rm_tmp "$_RY_MKI_BACKUP_FILE" true
        command -q sudo; and sudo -n rmdir /run/ry-install 2>/dev/null # reclaim empty snapshot dir
    else # keep /run snapshot for manual restore
        _untrack_tmpfile "$_RY_MKI_BACKUP_FILE"; not set -q _FOOTER_WRITTEN; and _log "MKINITCPIO_SNAPSHOT_PRESERVED: $_RY_MKI_BACKUP_FILE (signal-time revert failed or skipped)"
        set -l _snap "  mkinitcpio.conf not reverted — snapshot (until reboot): $_RY_MKI_BACKUP_FILE; restore it before any mkinitcpio -P: sudo cp -- $_RY_MKI_BACKUP_FILE /etc/mkinitcpio.conf"
        if set -q _FOOTER_WRITTEN; _msg_print --force WARN "$_snap"; else if test "$_rv_tried" = true; _warn_loud_cont "$_snap"; else; _warn_loud "$_snap"; end # a skip counts its WARN; a failed revert counted its ERR
    end
    set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false # reset, not erased: no universal surfaces
end
function _dc_sweep_tmpfiles --description "_dc_settle sub: Remove tracked tmpfiles/dirs"
    _cleanup_tmpfiles; set -l _stuck_tmpfiles
    for _tf in $_TRACKED_TMPFILES
        if test -d "$_tf"
            command rm -rf --preserve-root -- "$_tf" 2>/dev/null; or set -a _stuck_tmpfiles "$_tf"
        else if test -f "$_tf"
            command rm -f -- "$_tf" 2>/dev/null; or set -a _stuck_tmpfiles "$_tf"
        else if not test -e "$_tf"; and not test -x (command dirname -- "$_tf") # unseen: a root-only parent hides it from the user
            set -a _stuck_tmpfiles "$_tf"
        end
    end
    set -l _has_sudo false; test (count $_stuck_tmpfiles) -gt 0; and command -q sudo; and sudo -n true 2>/dev/null; and set _has_sudo true
    set -l _stuck_why "outside escalation paths"; test "$_has_sudo" = true; or begin; set _stuck_why "no sudo"; command -q sudo; and set _stuck_why "sudo cache lapsed"; end
    set -l _esc_roots /run/ry-install # escalation roots = dest parents + /run/ry-install
    for _d in $SYSTEM_DESTINATIONS; set -a _esc_roots (command dirname -- "$_d"); end
    set -l _run_esc false
    for _tf in $_stuck_tmpfiles
        if test "$_has_sudo" = true; and contains -- (command dirname -- "$_tf") $_esc_roots
            string match -q '/run/ry-install/*' -- "$_tf"; and set _run_esc true
            if sudo -n test -d "$_tf" 2>/dev/null
                sudo -n rm -rf --preserve-root -- "$_tf" 2>/dev/null; or begin
                    not set -q _FOOTER_WRITTEN; and _log "TMPFILE_STUCK: $_tf (sudo rm -rf failed)"
                end
            else if sudo -n test -f "$_tf" 2>/dev/null
                sudo -n rm -f -- "$_tf" 2>/dev/null; or begin
                    not set -q _FOOTER_WRITTEN; and _log "TMPFILE_STUCK: $_tf (sudo rm -f failed)"
                end
            end
        else
            not set -q _FOOTER_WRITTEN; and _log "TMPFILE_STUCK: $_tf ($_stuck_why)"
        end
    end
    test "$_run_esc" = true; and sudo -n rmdir /run/ry-install 2>/dev/null # reclaim empty snapshot dir
    if set -q _RY_MKI_SNAP_TRY; and command -q sudo # untracked snapshot (signal before _track_tmpfile) is empty
        sudo -n find /run/ry-install -maxdepth 1 -name "ry-install.mki-snap.$fish_pid.*" -type f -empty -delete 2>/dev/null; sudo -n rmdir /run/ry-install 2>/dev/null
    end
    set -g _TRACKED_TMPFILES # reset, not erased: no universal surfaces
end
function _dc_sweep_filesystem --description "_do_cleanup sub: Sweep tmp root for this run's leftover ry-* tmpfiles"
    set -q -g _RY_TMPDIR_OURS; or return 0 # set beside _tmp_dir: no autoload probe
    set -l _tmpdir (_tmp_dir); set -l _tmp_globs $_RY_TMPDIR_GLOBS; test (count $_tmp_globs) -gt 0; or return 0
    set -l _find_name_args
    for _g in $_tmp_globs; test -n "$_find_name_args"; and set -a _find_name_args -o; set -a _find_name_args -name "$_g"; end
    command find "$_tmpdir" -xdev -maxdepth 1 \( $_find_name_args \) -type f -uid "$_MY_UID" -delete 2>/dev/null
    for _rd in "$_tmpdir"/ry-run.$fish_pid.* # recursive: a file landing after a file-only sweep left the dir
        test -d "$_rd"; and test -O "$_rd"; and command rm -rf --preserve-root -- "$_rd" 2>/dev/null
    end
end
function _dc_erase_globals --description "_do_cleanup sub: Erase cached globals"
    set --erase _RY_ESP_PATH _RY_BOOT_PATH; set --erase _RY_ESP_TRIED _RY_BOOT_TRIED; set --erase _RY_SYSTEMD_VER _RY_SYSTEMD_VER_TRIED
    set --erase _RY_BOOT_COUNT _RY_BOOT_ENUM_OK; set --erase _RY_CANON_SYSTEM_DSTS _RY_CANON_USER_DSTS _SYS_TMP_DIRS _USR_TMP_DIRS
    set --erase _RY_PROFILE_USES_WIFI_BACKEND _RY_ESP_FALLBACK _RY_ESP_VIA _RY_BOOT_VIA _RY_ESP_LAYOUT _RY_BOOT_LAPSE_NAMED
    set --erase _RY_MKI_REVERT_FAILED _RY_MKI_REVERTED _RY_ADD_EXPLICIT_OK _RY_ADD_EXPLICIT_WARNED _RY_PACTREE_MISSING_WARNED _RY_REALPATH_ABSENT_WARNED _RY_MKI_SNAP_TRY
    set --erase _RY_RUN_TIMEOUT_WARNED _RY_RUN_TIMEOUT_CLAMPED _PROG_CLOCK _PROG_NOW_LAST _RY_HOLDS_LOCK _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK _RY_LOCK_REC _RY_LOCK_CLAIM
    set --erase _RY_PKG_REMOVE_SKIPS _RY_BOOT_TAINTED _RY_PKGS_REMOVED_COUNT _RY_PKG_REMOVE_DBLOCK _RY_PKG_REMOVE_LAPSE _RY_PKG_REMOVE_HELD _RY_ENABLE_START_FAILS _RY_PKG_REMOVE_HOOK_ERR
    set --erase _RY_ENABLE_FAILS _RY_ENABLE_MISSING _RY_MASK_STOP_FAILS _RY_MASK_FAILS _RY_NFT_FIRST_ENABLED
    set --erase _RY_PHASE_RESULTS _RY_DEPLOY_CHANGED_COUNT _RY_DEPLOY_IDEMPOTENT_COUNT _RY_DEPLOY_CHANGED_DSTS _RY_BOOT_CRIT_HIT _RY_DEPLOY_TAG _RY_BOOT_REFUSED _RY_BOOT_INFLIGHT _RY_BOOT_CRIT_PENDING _RY_PKG_INFLIGHT _RY_PKG_PAST_PREPARE _RY_NM_RESTART_DEFERRED
    set --erase _RY_PKG_FAIL_EV _RY_PKG_SWAP_EV _RY_PKG_HOOK_ERR _RY_PKG_SWAP_HOOK_ERR _RY_RUN_ERR_CAP _RY_RUN_OUT_CAP _RY_SUDO_ERR _RY_PKG_ALL _RY_PKG_HELD _RY_PKG_DEP_HELD
    set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES _RY_SYSCTL_BAD_ENTRIES _RY_ENVD_BAD_ENTRIES _RY_FSTAB_EVIDENCE _RY_FSTAB_RESULT
    set --erase _RY_RESOLVED_MANAGED_DST _RY_REGDOM_RESULT _RY_REGDOM_EVIDENCE _RY_SDBOOT_REFUSE_FS _RY_NET_FAIL_EVIDENCE
end
function _dc_release_lock --description "_do_cleanup sub: Release the instance lock (ownership-gated)"
    test -n "$LOCK_DIR"; and _lock_unclaim # a signal mid-reclaim must not strand this run's .claim
    test -n "$LOCK_DIR"; and test -e "$LOCK_DIR.reap.$fish_pid"; and command rm -rf --preserve-root -- "$LOCK_DIR.reap.$fish_pid" 2>/dev/null # the grave a signal between the move-aside and its rm would leave
    if begin; set -q _RY_HOLDS_LOCK; or set -q _RY_LOCK_DIR_OWNED; end; and test -n "$LOCK_DIR"; and not test -L "$LOCK_DIR"
        set -l _own false # rm only if the pidfile is ours, or empty in a dir we created
        if set -q _RY_HOLDS_LOCK
            _lock_owned; and set _own true # a peer's record: not ours to remove
        else if set -q _RY_LOCK_MKDIR_OK # empty pidfile ours only if we created LOCK_DIR
            set -l _lp (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --); test -z "$_lp"; or test "$_lp" = "$_RY_LOCK_REC"; and set _own true
        else # signal near mkdir: ours, or a winner's still-empty dir (rare)
            for _try in 1 2 3 4 5; command rmdir -- "$LOCK_DIR" 2>/dev/null; test $status -lt 128; and break; end # a signal-killed try is redone
        end
        test "$_own" = true; and for _try in 1 2 3 4 5; command rm -rf --preserve-root -- "$LOCK_DIR" 2>/dev/null; test $status -lt 128; and break; end # a signal-killed rm is redone
    end
end
command -q pgrep; and set -g _RY_STARTUP_KIDS (command pgrep -P "$fish_pid" 2>/dev/null) # config.fish and conf.d jobs are the user's: never reaped
function _dc_own_kids --description "_dc_kill_children sub: Print this run's child PIDs, startup-file jobs excluded"
    for _k in (command pgrep -P "$fish_pid" 2>/dev/null); contains -- $_k $_RY_STARTUP_KIDS; or printf '%s\n' $_k; end
end
function _dc_kill_children --description "_dc_settle sub: Reap child PIDs (TERM → bounded grace → KILL)"
    command -q pgrep; and command -q kill; or return 0 # only pgrep tells this run's children from startup-file jobs
    set -l _kids (_dc_own_kids); set -q _kids[1]; or return 0 # no children → skip TERM/grace/KILL
    command kill -TERM -- $_kids 2>/dev/null
    set -l _grace 5 # 0.1s polls
    test -f /var/lib/pacman/db.lck; and set _grace 100 # pkg txn: up to 10s grace; -P matches direct children only
    for _gi in (command seq $_grace)
        set _kids (_dc_own_kids); set -q _kids[1]; or return 0
        command sleep 0.1 </dev/null 2>/dev/null
    end
    set _kids (_dc_own_kids); set -q _kids[1]; or return 0 # no children: skip KILL
    not set -q _FOOTER_WRITTEN; and _log "CLEANUP_CHILDREN_KILL: children of pid $fish_pid outlived the SIGTERM grace — sending SIGKILL"
    command kill -KILL -- $_kids 2>/dev/null
end

# ── CLEANUP: SETTLE + TOP-LEVEL ORCHESTRATOR (_dc_settle → _do_cleanup) ──
function _dc_settle --description "Reap children, revert mkinitcpio.conf, and sweep tmpfiles once, ahead of the footer"
    test "$_RY_SETTLE_DONE" = true; and return 0
    _dc_kill_children # the sudo keepalive; else defensive: handlers run after the job
    _dc_mki_revert >/dev/null; _dc_sweep_tmpfiles >/dev/null # no result goes to stdout: their sudo calls also run after the dispatch and in the signal and exit handlers, which write to the script's own stdout
    set -g _RY_SETTLE_DONE true # last: a signal mid-settle redoes all three (each re-entry safe)
end
function _do_cleanup --description "Top-level cleanup: reap children → revert → tmpfiles → fs sweep → lock release → globals"
    _dc_settle # no-op when the footer path settled first
    _dc_sweep_filesystem
    _dc_release_lock # sweeps run while the lock is still held
    _dc_erase_globals
end
set -g _RY_DO_CLEANUP_OURS true # _ry_exit runs _do_cleanup only once it is this one

# ── VERIFY COUNTERS + TEARDOWN + SIGNAL/EXIT HANDLERS ──
set -g VERIFY_OK 0; set -g VERIFY_FAIL 0; set -g VERIFY_WARN 0; set -g VERIFY_GEN_FAIL 0
function _teardown --argument-names mode --description "Unified cleanup: progress teardown, footer, resources"
    set -q -g _PROG_PINNED; and _progress_teardown # created only by _progress_init: no autoload probe
    set -l _code 0 # validate argv[2] numeric before footer
    test (count $argv) -ge 2; and string match -qr '^\d+$' -- "$argv[2]"; and set _code $argv[2]
    switch "$mode"
        case signal
            _dc_settle # reap, revert and tmpfile records precede the footer
            set -q _RY_PKG_INFLIGHT; and _idf_boot_crit_banner pacman # cut short mid-transaction: its hooks may not have run
            set -q _RY_BOOT_INFLIGHT; and _idf_boot_crit_banner interrupted # cut short mid-rebuild: initramfs or entries may be partial
            set -q _RY_BOOT_CRIT_PENDING; and _idf_boot_crit_banner signal # a failure the signal beat its banner to
            _write_footer "$_code" interrupted; _do_cleanup
        case exit
            _dc_settle # its records precede the footer
            _write_footer "$_code" ""; _do_cleanup
        case '*'
            _err "_teardown: unknown mode '$mode'"; return 1
    end
end
function _cleanup --on-signal INT --on-signal TERM --on-signal HUP --on-signal ABRT --description "Signal handler for INT/TERM/HUP/ABRT" # 128+N per signal; no QUIT: fish keeps SIGQUIT at SIG_IGN
    test "$_CLEANUP_DONE" = true; and return 0
    set -g _CLEANUP_DONE true; set -l _sig_label SIG$argv[1]; string match -q 'SIG*' -- "$argv[1]"; and set _sig_label "$argv[1]"
    test -z "$argv[1]"; and set _sig_label exit
    set -q _RY_HEADER_WRITTEN; and not set -q _FOOTER_WRITTEN; and _log "WARN: Caught $_sig_label — cleaning up..." # JSONL first, like _msg
    if not set -q _RY_OUTPUT_BROKEN
        echo "" >&2
        echo "[WARN] Caught $_sig_label — cleaning up..." >&2
    end
    set -l _sig_name (string replace -r '^SIG' '' -- "$_sig_label"); set -l _sig_exit ""
    for _sm in HUP:129 INT:130 TERM:143 ABRT:134 # 128+N per signal
        string match -q "$_sig_name:*" -- $_sm; and set _sig_exit (string split ':' -- $_sm)[2]; and break
    end
    if test -z "$_sig_exit"
        _log "CLEANUP_UNKNOWN_SIGNAL: argv[1]='$argv[1]' fallback_exit=130"; set _sig_exit 130
    end
    _teardown signal $_sig_exit
    set -q _RY_HEADER_WRITTEN; or set -q _RY_LOG_WRITTEN; or begin; _ry_rm_log; _ry_rm_new_dirs; end # nothing logged: its empty log and dirs go
    string match -qr '^[A-Z]+$' -- "$_sig_name"; and exec /bin/sh -c "kill -$_sig_name \$\$ 2>/dev/null; exit $_sig_exit" # fish swallows handler exit status: sh re-raises 128+N
    _ry_erase_handlers; exit $_sig_exit # fallback: fish exits with the interrupted job's status, not 128+N
end
functions -e _cleanup_startup # _cleanup now owns INT/TERM/HUP/ABRT
function _cleanup_on_exit --on-event fish_exit --description "Exit handler: ensure cleanup runs on fish_exit"
    set -l _exit_status $status
    if set -q _INTENDED_EXIT_CODE
        set _exit_status $_INTENDED_EXIT_CODE
    end
    test "$_CLEANUP_DONE" = true; and return 0
    _teardown exit $_exit_status
end

# ── EMBEDDED CONFIG: DESTINATIONS (_content_ FNS + _RY_POST_HOOKS MIRROR ORDER) ──
set -g SYSTEM_DESTINATIONS \
    "/boot/loader/loader.conf" "/etc/kernel/cmdline" "/etc/sdboot-manage.conf" "/etc/mkinitcpio.conf" \
    "/etc/systemd/resolved.conf.d/99-cachyos-resolved.conf" "/etc/systemd/logind.conf.d/99-cachyos-logind.conf" \
    "/etc/systemd/system/NetworkManager-dispatcher.service.d/logging.conf" "/etc/NetworkManager/conf.d/99-cachyos-nm.conf" \
    "/etc/iw-regdomain" "/etc/bluetooth/main.conf" "/etc/nftables.conf" "/etc/default/cpupower-service.conf" \
    "/etc/sysctl.d/95-ry-overrides.conf" "/etc/udev/rules.d/99-ry-perf.rules" "/etc/modprobe.d/60-ry-modules.conf"
set -g USER_DESTINATIONS "$HOME/.config/environment.d/10-environment.conf" "$HOME/.config/MangoHud/MangoHud.conf" "$HOME/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf"
set -l _ry_dst_count (count $SYSTEM_DESTINATIONS $USER_DESTINATIONS)
if test "$_ry_dst_count" -ne "$_RY_MANAGED_FILE_COUNT"; echo "[ERR] _RY_MANAGED_FILE_COUNT drift: declared=$_RY_MANAGED_FILE_COUNT computed=$_ry_dst_count" >&2; _ry_exit $EXIT_PREFLIGHT; end
set --erase _ry_dst_count

# ── EMBEDDED DATA: BOOTLOADER KEYS + KERNEL_PARAMS + MKINITCPIO ──
set -g LOADER_DEFAULT "@saved"; set -g LOADER_TIMEOUT 0; set -g LOADER_CONSOLE_MODE keep; set -g LOADER_EDITOR no
set -g SDBOOT_DEFAULT_ENTRY manual; set -g SDBOOT_OVERWRITE yes; set -g SDBOOT_REMOVE_EXISTING yes; set -g SDBOOT_REMOVE_OBSOLETE yes
set -g KERNEL_PARAMS amd_pstate=active btusb.enable_autosuspend=n fsck.mode=force fsck.repair=yes iommu=pt ipv6.disable=1 mt7925e.disable_aspm=1 nowatchdog \
    nvme_core.default_ps_max_latency_us=0 pcie_aspm.policy=performance processor.max_cstate=1 quiet split_lock_detect=off usbcore.autosuspend=-1 zswap.enabled=0
set -g MKINITCPIO_MODULES amdgpu
set -g MKINITCPIO_HOOKS base systemd autodetect microcode modconf kms keyboard sd-vconsole block filesystems fsck
set -g MKINITCPIO_COMPRESSION zstd; set -g MKINITCPIO_COMPRESSION_OPTIONS -3 # mkinitcpio prepends -T0 for zstd

# ── EMBEDDED DATA: SERVICE KEYS ──
set -g RESOLVED_MDNS no; set -g RESOLVED_LLMNR no
set -g NM_DISPATCHER_LOGLEVELMAX notice # drop info-level dispatcher spam, keep notice+
set -g COUNTRY US
set -g LOGIND_IGNORE_KEYS HandlePowerKey HandlePowerKeyLongPress HandleSuspendKey HandleSuspendKeyLongPress HandleHibernateKey HandleHibernateKeyLongPress HandleRebootKey HandleRebootKeyLongPress
set -g NM_WIFI_BACKEND wpa_supplicant; set -g NM_WIFI_POWERSAVE 2; set -g NM_LOG_LEVEL WARN # Wi-Fi PS off: MT7925/mt76 PS in software causes latency spikes
set -g CPUPOWER_GOVERNOR powersave # CPPC floor at min; EPP performance steers the firmware
set -g BT_AUTO_ENABLE true; set -g BT_FAST_CONNECTABLE true; set -g BT_RECONNECT_ATTEMPTS 3 # adapter auto-power-on; paired-sink reconnect retries
set -g WP_BLUEZ_ROLES a2dp_sink a2dp_source bap_sink bap_source # WirePlumber bluez5.roles; no hfp_*/hsp_*: no headset profile
set -g _RY_BLUEZ_ROLES hsp_hs hsp_ag hfp_hf hfp_ag a2dp_sink a2dp_source bap_sink bap_source bap_bcast_sink bap_bcast_source asha_sink # role names PipeWire parses
set -g GPU_DPM_LEVEL high # gfx1151 DPM; high pins clocks, gating stays active
set -g _RY_DPM_LEVELS auto low high manual profile_standard profile_min_sclk profile_min_mclk profile_peak perf_determinism # power_dpm_force_performance_level levels; amdgpu's write parser also takes profile_exit, which only leaves a profile_* level: excluded
set -g EPP_PREFERENCE performance; set -g _RY_EPP_LEVELS default performance balance_performance balance_power power # accepted set; udev-pinned per CPU; 7.1-7.2 dynamic_epp blocks it
set -g BLACKLIST_AMDXDNA false # false + iommu=pt enables the NPU

# ── EMBEDDED DATA: ENV_VARS + SYSCTL_VALUES ──
set -g ENV_VARS "DXVK_LOG_LEVEL=none" "GSK_RENDERER=gl" "MANGOHUD=1" "MANGOHUD_DLSYM=1" "MESA_SHADER_CACHE_MAX_SIZE=16G" "POWERDEVIL_NO_DDCUTIL=1" "PROTON_LOCAL_SHADER_CACHE=1" \
    "RADV_PERFTEST=nggc,nircache" "SDL_GAMECONTROLLER_IGNORE_DEVICES=0x3434/0x0e20,0x3434/0xd030,0x3434/0x0b00" "VKD3D_DEBUG=none" "VKD3D_SHADER_DEBUG=none" "WINEDEBUG=-all"
set -g SYSCTL_VALUES "kernel.nmi_watchdog=0" "net.core.default_qdisc=fq" "net.ipv4.tcp_congestion_control=bbr" "net.ipv4.tcp_notsent_lowat=16384" "net.ipv4.tcp_slow_start_after_idle=0" \
    "vm.compaction_proactiveness=0" "vm.max_map_count=2147483642" "vm.watermark_boost_factor=0" "vm.watermark_scale_factor=125"

# ── EMBEDDED DATA: PACKAGES (ADD / DEL / VULKAN) ──
set -g PKGS_ADD \
    nvme-cli cachyos-gaming-meta cachyos-gaming-applications cachyos-benchmarker lib32-mesa mkinitcpio-firmware fd sd dust procs \
    bottom htop lm_sensors rtkit realtime-privileges pipewire-jack nftables pacman-contrib # pacman-contrib: pactree + paccache
set -g PKGS_DEL plymouth cachyos-plymouth-bootanimation cachyos-plymouth-theme breeze-plymouth plymouth-kcm micro cachyos-micro-settings cachy-update kdeconnect
set -g EXPECTED_VULKAN_PKGS vulkan-radeon lib32-vulkan-radeon # chwd Vulkan drivers; a missing one becomes a -Syu target

# ── EMBEDDED DATA: UNITS (MASK / EXPECTED) + THRESHOLDS + CPU MATCH ──
set -g MASK ananicy-cpp.service power-profiles-daemon.service NetworkManager-wait-online.service avahi-daemon.service avahi-daemon.socket ufw.service \
    sleep.target suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target # avahi+resolved: mDNS off by design; ufw: nft owns the ruleset
set -g EXPECTED_SERVICES fstrim.timer NetworkManager.service cpupower.service nftables.service bluetooth.service # enabled in phase 4
set -g _RY_PKG_MANAGED_SERVICES NetworkManager.service
set -g BOOT_SPACE_CRIT 200; set -g BOOT_SPACE_WARN 500; set -g ROOT_AVAIL_CRIT 2; set -g ROOT_AVAIL_WARN 5 # disk thresholds: /boot MiB, / GiB
set -g EXPECTED_CPU_MATCH "Ryzen AI Max"

# ── RUNTIME INIT: ROOT UUID + ROOT LAYOUT + CACHE PRECOMPUTE ──
function _ir_resolve_root_uuid --description "Cache root UUID into _ROOT_UUID"
    set -g _ROOT_UUID; set -l _fm_rc 127 # probe first: fish prints its own not-found error past 2>/dev/null
    command -q findmnt; and begin; set -g _ROOT_UUID (command findmnt -f -no UUID / 2>/dev/null); set _fm_rc $status; end
    set -l _reason "findmnt failed (rc=$_fm_rc)"; test "$_fm_rc" -eq 0; and set _reason "findmnt returned no UUID"; test "$_fm_rc" -eq 127; and set _reason "findmnt absent"
    if test -n "$_ROOT_UUID"; and not string match -qr '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\z' -- "$_ROOT_UUID"
        set _reason "invalid UUID shape (got: $_ROOT_UUID)"
        set -g _ROOT_UUID # reset, not erased: no universal surfaces
    end
    test -n "$_ROOT_UUID"; and begin; _log "ROOT_UUID_OK: uuid=$_ROOT_UUID"; return 0; end
    switch "$MODE"
        case install
            _err_loud "Cannot detect root UUID ($_reason) — /etc/kernel/cmdline cannot be generated"
            _log "ROOT_UUID_UNAVAILABLE: $_reason — fatal: mode=$MODE renders /etc/kernel/cmdline"; _pre_dispatch_exit $EXIT_PREFLIGHT
        case install-file # only cmdline embeds root=UUID
            set -l _cmdline_canon; command -q realpath; and set _cmdline_canon (command realpath -m -- /etc/kernel/cmdline 2>/dev/null)
            if test "$INSTALL_FILE_TARGET" = /etc/kernel/cmdline; or begin; test -n "$_cmdline_canon"; and test "$INSTALL_FILE_TARGET" = "$_cmdline_canon"; end
                _err_loud "Cannot detect root UUID ($_reason) — /etc/kernel/cmdline cannot be generated"
                _log "ROOT_UUID_UNAVAILABLE: $_reason — fatal: mode=$MODE renders /etc/kernel/cmdline"; _pre_dispatch_exit $EXIT_PREFLIGHT
            end
            _warn "Cannot detect root UUID ($_reason) — only /etc/kernel/cmdline embeds it; continuing for --install-file $INSTALL_FILE_TARGET"
            _log "ROOT_UUID_UNAVAILABLE: $_reason — install-file target=$INSTALL_FILE_TARGET does not embed root=UUID; continuing"
        case '*'
            _log "ROOT_UUID_UNAVAILABLE: mode=$MODE reason=$_reason — non-fatal for this mode"
    end
end
function _ir_check_root_layout --description "Refuse a root the shipped cmdline and HOOKS cannot mount on their own: btrfs subvolume, ZFS, device-mapper, md RAID"
    set -l _cm false; set -l _mk false # this run renders /etc/kernel/cmdline, /etc/mkinitcpio.conf
    switch "$MODE"
        case install
            set _cm true; set _mk true
        case install-file # as the root UUID gate: the literal path or its canonical form
            for _f in /etc/kernel/cmdline /etc/mkinitcpio.conf
                set -l _fc; command -q realpath; and set _fc (command realpath -m -- $_f 2>/dev/null)
                test "$INSTALL_FILE_TARGET" = $_f; or begin; test -n "$_fc"; and test "$INSTALL_FILE_TARGET" = "$_fc"; end; or continue
                if test $_f = /etc/kernel/cmdline; set _cm true; else; set _mk true; end
            end
    end
    test "$_cm" = true; or test "$_mk" = true; or return 0
    command -q findmnt; or return 0 # absent: the root UUID gate and the dependency check refuse
    set -l _fst (command findmnt -f -no FSTYPE / 2>/dev/null); set -l _fsr (command findmnt -f -no FSROOT / 2>/dev/null)
    if test "$_cm" = true; and test "$_fst" = btrfs; and test -n "$_fsr"; and test "$_fsr" != /
        _err_loud "Root is btrfs subvolume $_fsr — ry-install supports no btrfs subvolume root; the /etc/kernel/cmdline it ships carries no rootflags=subvol=, so this root mounts where sdboot-manage's own root probe adds it to the entries, as systemd-boot-manager 25 does, while a UKI built from the file mounts the default subvolume, the top level unless btrfs subvolume set-default changed it — refusing to deploy"
        _log "ROOT_LAYOUT_REFUSED: fstype=btrfs fsroot=$_fsr"; _pre_dispatch_exit $EXIT_PREFLIGHT
    end
    set -l _src (command findmnt -f -nvo SOURCE / 2>/dev/null); set -l _dev # -v: no [/subvolume] suffix
    if test "$_fst" = zfs # reached by mkinitcpio.conf: a ZFS dataset has no root UUID
        _err_loud "Root is ZFS dataset $_src — ry-install supports no ZFS root; the HOOKS it ships carry no zfs hook — refusing to deploy"
        _log "ROOT_LAYOUT_REFUSED: fstype=zfs source=$_src"; _pre_dispatch_exit $EXIT_PREFLIGHT
    end
    string match -q -- '/dev/*' "$_src"; and command -q realpath; and set _dev (command realpath -e -- "$_src" 2>/dev/null)
    test -n "$_dev"; or set _dev "$_src" # realpath absent or failed: judge the source as named
    if string match -qr -- '^/dev/(dm-|md|mapper/)' "$_dev" # device-mapper (LUKS, LVM) or md RAID; a plain partition or loop device passes
        set -l _on "$_src"; test "$_dev" = "$_src"; or set _on "$_src ($_dev)" # the resolved node only where it differs from the source
        _err_loud "Root is on $_on — ry-install supports no device-mapper or md RAID root; the HOOKS and /etc/kernel/cmdline it ships carry no sd-encrypt, lvm2, mdadm_udev, or rd.luks.* to assemble one — refusing to deploy"
        _log "ROOT_LAYOUT_REFUSED: source=$_src dev=$_dev"; _pre_dispatch_exit $EXIT_PREFLIGHT
    end
end
function _ir_precompute_caches --description "Precompute tmpdir / Wi-Fi-backend / canonical-dst caches" # canon list index-aligned to source
    set -g _SYS_TMP_DIRS
    for _d in $SYSTEM_DESTINATIONS; set -l _dir (command dirname -- "$_d"); contains -- "$_dir" $_SYS_TMP_DIRS; or set -ga _SYS_TMP_DIRS "$_dir"; end
    set -g _USR_TMP_DIRS
    for _d in $USER_DESTINATIONS; set -l _dir (command dirname -- "$_d"); contains -- "$_dir" $_USR_TMP_DIRS; or set -ga _USR_TMP_DIRS "$_dir"; end
    set -g _RY_PROFILE_USES_WIFI_BACKEND false
    for _d in $SYSTEM_DESTINATIONS
        if string match -q '*nm.conf' -- "$_d"; set -g _RY_PROFILE_USES_WIFI_BACKEND true; break; end
    end
    set -g _RY_CANON_SYSTEM_DSTS
    for _d in $SYSTEM_DESTINATIONS; set -ga _RY_CANON_SYSTEM_DSTS (command -q realpath; and command realpath -m -- "$_d" 2>/dev/null; or echo "$_d"); end
    set -g _RY_CANON_USER_DSTS
    for _d in $USER_DESTINATIONS; set -ga _RY_CANON_USER_DSTS (command -q realpath; and command realpath -m -- "$_d" 2>/dev/null; or echo "$_d"); end
    set -l _sys_in (count $SYSTEM_DESTINATIONS); set -l _sys_out (count $_RY_CANON_SYSTEM_DSTS)
    if test "$_sys_in" -ne "$_sys_out"; _err_loud "BUG: _RY_CANON_SYSTEM_DSTS count drift: in=$_sys_in out=$_sys_out"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    set -l _usr_in (count $USER_DESTINATIONS); set -l _usr_out (count $_RY_CANON_USER_DSTS)
    if test "$_usr_in" -ne "$_usr_out"; _err_loud "BUG: _RY_CANON_USER_DSTS count drift: in=$_usr_in out=$_usr_out"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
end

# ── RUNTIME INIT: INVARIANT VALIDATION ──
function _ir_validate_counts --description "Refuse to deploy when array counts drift from expected"
    set -l _expect \
        KERNEL_PARAMS:15 \
        MKINITCPIO_HOOKS:11 \
        MKINITCPIO_MODULES:1 \
        LOGIND_IGNORE_KEYS:8 \
        WP_BLUEZ_ROLES:4 \
        ENV_VARS:12 \
        SYSCTL_VALUES:9 \
        PKGS_ADD:18 \
        PKGS_DEL:9 \
        MASK:11 \
        EXPECTED_VULKAN_PKGS:2 \
        EXPECTED_SERVICES:5 \
        _RY_PKG_MANAGED_SERVICES:1 \
        _RY_POST_HOOKS:18 \
        _RY_ARGPARSE_SPEC:3 \
        _RY_BOOT_CRITICAL_DSTS:4 \
        _RY_PHASE_NAMES:6 \
        _RY_BACKUP_TARGETS:4 \
        _RY_TMPDIR_GLOBS:4 \
        SYSTEM_DESTINATIONS:15 \
        USER_DESTINATIONS:3 \
        MKINITCPIO_COMPRESSION_OPTIONS:1 # drift tripwires; sync arrays + docs on change
    for _kv in $_expect
        set -l _parts (string split -m1 ':' -- "$_kv"); set -l _name $_parts[1]; set -l _want $_parts[2]; set -l _got (count $$_name)
        if test "$_got" -ne "$_want"; _err_loud "$_name count drift: got=$_got expected=$_want — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end
function _ir_validate_keys --description "Refuse to deploy on out-of-domain embedded keys and tokens; warn on dual-stack"
    for _k in BT_AUTO_ENABLE BT_FAST_CONNECTABLE BLACKLIST_AMDXDNA
        if not contains -- "$$_k" true false; _err_loud "$_k must be true|false (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in SDBOOT_OVERWRITE SDBOOT_REMOVE_EXISTING SDBOOT_REMOVE_OBSOLETE RESOLVED_MDNS RESOLVED_LLMNR
        if not contains -- "$$_k" yes no; _err_loud "$_k must be yes|no (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in LOADER_TIMEOUT BT_RECONNECT_ATTEMPTS
        if not string match -qr '^\d+\z' -- "$$_k"; _err_loud "$_k must be a non-negative integer (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    if not string match -qr '^[0-3]\z' -- "$NM_WIFI_POWERSAVE"; _err_loud "NM_WIFI_POWERSAVE must be 0|1|2|3 (got: "(string escape -- "$NM_WIFI_POWERSAVE")") — refusing to deploy (NetworkManager wifi.powersave accepts no other value)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if not string match -qr '^[A-Z][A-Z]\z' -- "$COUNTRY"; _err_loud "COUNTRY must be an ISO-3166-1 alpha-2 code (got: "(string escape -- "$COUNTRY")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if string match -qr '^(AA|Q[M-Z]|X[A-Z]|ZZ)\z' -- "$COUNTRY"; _err_loud "COUNTRY '$COUNTRY' is in the ISO-3166-1 user-assigned/reserved range (AA, QM-QZ, XA-XZ, ZZ) — not a real country code; would silently fall back to world regdomain; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if not contains -- "$GPU_DPM_LEVEL" $_RY_DPM_LEVELS; _err_loud "GPU_DPM_LEVEL must be one of "(string join '|' -- $_RY_DPM_LEVELS)" (got: "(string escape -- "$GPU_DPM_LEVEL")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end # value is interpolated unquoted into udev ATTR
    if not contains -- "$EPP_PREFERENCE" $_RY_EPP_LEVELS; _err_loud "EPP_PREFERENCE must be one of "(string join '|' -- $_RY_EPP_LEVELS)" (got: "(string escape -- "$EPP_PREFERENCE")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end # value is interpolated unquoted into udev ATTR
    for _r in $WP_BLUEZ_ROLES # spliced unquoted into SPA-JSON
        if not contains -- "$_r" $_RY_BLUEZ_ROLES; _err_loud "WP_BLUEZ_ROLES entries must be among "(string join '|' -- $_RY_BLUEZ_ROLES)" (got: "(string escape -- "$_r")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    if not string match -qr '^[a-z][a-z0-9_-]*\z' -- "$CPUPOWER_GOVERNOR"; _err_loud "CPUPOWER_GOVERNOR must match ^[a-z][a-z0-9_-]*\\z (got: "(string escape -- "$CPUPOWER_GOVERNOR")") — refusing to deploy (the domain _grep_cpupower_entry accepts)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if contains -- /etc/nftables.conf $SYSTEM_DESTINATIONS; and not contains -- ipv6.disable=1 $KERNEL_PARAMS # base ICMPv6 is accepted; a service needs its own rule
        _warn_loud "Dual-stack (KERNEL_PARAMS lacks ipv6.disable=1): the shipped ruleset accepts only the ICMPv6 base set over IPv6 — add any service-specific IPv6 rules to _content__etc_nftables.conf in both scripts and re-run (a hand edit to the managed /etc/nftables.conf is overwritten); this reminder repeats while the token is absent" # loud: install pins QUIET
    end
    if test "$BLACKLIST_AMDXDNA" = false; and begin; contains -- amd_iommu=off $KERNEL_PARAMS; or contains -- iommu=off $KERNEL_PARAMS; end # amdxdna probes -ENODEV without the IOMMU; iommu=off disables AMD-Vi
        _err_loud "BLACKLIST_AMDXDNA=false requires the IOMMU (drop amd_iommu=off / iommu=off; set iommu=pt) — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT
    end
    for _k in LOADER_DEFAULT LOADER_CONSOLE_MODE LOADER_EDITOR SDBOOT_DEFAULT_ENTRY NM_WIFI_BACKEND NM_LOG_LEVEL NM_DISPATCHER_LOGLEVELMAX MKINITCPIO_COMPRESSION
        if test -z "$$_k"; _err_loud "$_k must be non-empty — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in NM_WIFI_BACKEND NM_LOG_LEVEL NM_DISPATCHER_LOGLEVELMAX # one bare word: written as key=value
        if not string match -qr -- '^[A-Za-z0-9_-]+\z' "$$_k"; _err_loud "$_k must match ^[A-Za-z0-9_-]+\\z (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _lk in $LOGIND_IGNORE_KEYS # each becomes a <key>=ignore line in the logind drop-in
        if not string match -qr -- '^[A-Za-z]+\z' "$_lk"; _err_loud "LOGIND_IGNORE_KEYS entries must match ^[A-Za-z]+\\z (got: "(string escape -- "$_lk")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in SYSCTL_VALUES ENV_VARS # each entry is one drop-in line and a ry-verify row label: the generators refuse a control character, and a label prints it raw
        for _e in $$_k; string match -qr -- '[\x00-\x1f\x7f]' "$_e"; or continue; _err_loud "$_k entries must hold no control character (got: "(string escape -- "$_e" | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?')") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _ev in $ENV_VARS # environment.d drops an empty value and trims, unquotes, unescapes and expands a value: ry-verify compares it as written
        if string match -qr -- '^[^=]*=(\s|\z)|["\x27\\\\$]|\s\z' "$_ev"; _err_loud "ENV_VARS entries need a value with no quote, backslash, \$, or leading or trailing blank (got: "(string escape -- "$_ev" | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?')") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    set -l _scalar_metachar_re '[\s"`$;\\\\&|<>(){}*?\x27~!#]' # shell metachar class for scalars written to boot configs
    for _k in MKINITCPIO_COMPRESSION SDBOOT_DEFAULT_ENTRY LOADER_DEFAULT LOADER_CONSOLE_MODE LOADER_EDITOR
        if string match -qr -- "$_scalar_metachar_re" "$$_k"; _err_loud "$_k contains whitespace, quote, or shell metacharacter: "(string escape -- "$$_k")" — refusing to deploy (would corrupt a shell-sourced or parser-read boot config)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _co in $MKINITCPIO_COMPRESSION_OPTIONS # spliced into a shell array literal; flag charset only
        if not string match -qr -- '^-?[A-Za-z0-9]+\z' "$_co"; _err_loud "MKINITCPIO_COMPRESSION_OPTIONS token invalid: "(string escape -- "$_co")" — refusing to deploy (spliced into a shell-sourced array literal)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _kp in $KERNEL_PARAMS # spliced into boot configs; charset excludes shell metachars
        if not string match -qr -- '^[A-Za-z0-9._,=-]+\z' "$_kp"; _err_loud "KERNEL_PARAMS token invalid: "(string escape -- "$_kp")" — refusing to deploy (spliced into a shell-sourced boot config and the kernel cmdline)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _mt in $MKINITCPIO_MODULES $MKINITCPIO_HOOKS # plain names (no ? marker): presence checks take them literally
        if not string match -qr -- '^[A-Za-z0-9_-]+\z' "$_mt"; _err_loud "MKINITCPIO_MODULES/HOOKS token invalid: "(string escape -- "$_mt")" — refusing to deploy (plain names only; spliced into a shell-sourced array literal)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end
function _ir_validate_sets --description "Refuse to deploy when add and remove sets contradict each other"
    for _p in $PKGS_ADD # phase 2 installs, phase 4 -Rns removes: verify would assert both
        if contains -- "$_p" $PKGS_DEL; _err_loud (string escape -- "$_p")" is in both PKGS_ADD and PKGS_DEL — phase 4 would remove what phase 2 installed; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _p in $EXPECTED_VULKAN_PKGS # phase 2 installs a missing one, as it does PKGS_ADD
        if contains -- "$_p" $PKGS_DEL; _err_loud (string escape -- "$_p")" is in both EXPECTED_VULKAN_PKGS and PKGS_DEL — phase 4 would remove what phase 2 installed; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _u in $EXPECTED_SERVICES # phase 4 masks before it enables: enable would fail
        if contains -- "$_u" $MASK; _err_loud (string escape -- "$_u")" is in both MASK and EXPECTED_SERVICES — phase 4 masks before it enables; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _u in $_RY_PKG_MANAGED_SERVICES
        if contains -- "$_u" $MASK; _err_loud (string escape -- "$_u")" is in both MASK and _RY_PKG_MANAGED_SERVICES — a masked unit cannot be package-managed; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end
function _ir_validate_change_keys --description "Refuse to deploy when a change-key or boot-critical literal is not a managed destination" # restarts, PowerDevil, .ry.bak, boot taint
    for _k in /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf /etc/NetworkManager/conf.d/99-cachyos-nm.conf "$HOME/.config/environment.d/10-environment.conf" "$HOME/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf"
        if not contains -- "$_k" $SYSTEM_DESTINATIONS $USER_DESTINATIONS; _err_loud "'$_k' keys a phase restart but is not a managed destination — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in $_RY_BOOT_CRITICAL_DSTS # backup, post-write verify and boot taint key on these
        if not contains -- "$_k" $SYSTEM_DESTINATIONS; _err_loud "'$_k' is boot-critical but not a managed system destination — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end

# ── RUNTIME INIT: ORCHESTRATOR (_init_runtime) ──
function _ir_hw_risk --description "_init_runtime sub: What a wrong-CPU deploy of this run would set"
    test "$MODE" = install-file; or begin; echo "an incorrect kernel cmdline and initramfs MODULES"; return 0; end
    for _kv in "/etc/kernel/cmdline|an incorrect kernel cmdline" "/etc/sdboot-manage.conf|an incorrect kernel cmdline" "/etc/mkinitcpio.conf|incorrect initramfs MODULES" # literal or canonical, as the root UUID gate
        set -l _p (string split -m1 '|' -- $_kv); set -l _pc; command -q realpath; and set _pc (command realpath -m -- $_p[1] 2>/dev/null)
        if test "$INSTALL_FILE_TARGET" = $_p[1]; or begin; test -n "$_pc"; and test "$INSTALL_FILE_TARGET" = "$_pc"; end; echo $_p[2]; return 0; end
    end
    echo "only $INSTALL_FILE_TARGET, no kernel cmdline or initramfs MODULES"
end
function _init_runtime --description "Cache root UUID + root-layout and CPU-model gates + validate config + precompute caches"
    _log "KERNEL_RELEASE: "(command cat -- /proc/sys/kernel/osrelease 2>/dev/null | string match -rg -- '^(\S+)'; or echo unknown)
    _ir_resolve_root_uuid; _ir_check_root_layout
    if set -q EXPECTED_CPU_MATCH; and test -n "$EXPECTED_CPU_MATCH"
        set -l _rerun (string escape -- (string replace -r -- '^(?!.*/)' ./ (status filename | string collect) | string collect)); test "$MODE" = install-file; and set _rerun "$_rerun --install-file "(string escape -- "$INSTALL_FILE_TARGET") # this run's mode, as invoked
        set -l _cpu_model (string match -rg -- '^model name\s*:\s*(.*)$' (command cat -- /proc/cpuinfo 2>/dev/null))[1]
        if test -z "$_cpu_model"
            if test "$RY_INSTALL_SKIP_HARDWARE_CHECK" = 1 # fail-closed: empty model requires override
                _warn_loud "Hardware check (override): CPU model unreadable from /proc/cpuinfo — proceeding"
                _log "HARDWARE_MODEL_UNREADABLE_OVERRIDE: /proc/cpuinfo missing 'model name'"
            else
                _err_loud "Hardware check: CPU model unreadable from /proc/cpuinfo (no 'model name' field) — refusing to deploy"
                _err_loud_cont "  Deploying gfx1151/Strix Halo defaults without CPU validation risks "(_ir_hw_risk)
                _err_loud_cont "  Override (at your risk): RY_INSTALL_SKIP_HARDWARE_CHECK=1 $_rerun"
                _log "HARDWARE_MODEL_UNREADABLE_REFUSED: /proc/cpuinfo missing 'model name'"; _pre_dispatch_exit $EXIT_PREFLIGHT
            end
        else if not string match -q -i -- "*$EXPECTED_CPU_MATCH*" "$_cpu_model"
            if test "$RY_INSTALL_SKIP_HARDWARE_CHECK" = 1
                _warn_loud "Hardware mismatch (override): expected $EXPECTED_CPU_MATCH, detected: $_cpu_model"
                _log "HARDWARE_MISMATCH_OVERRIDE: expected=$EXPECTED_CPU_MATCH detected=$_cpu_model"
            else
                _err_loud "Hardware mismatch: profile $PROFILE_NAME expects $EXPECTED_CPU_MATCH, detected: $_cpu_model"
                _err_loud_cont "  Deploying gfx1151/Strix Halo defaults on a non-matching CPU would set "(_ir_hw_risk)
                _err_loud_cont "  Override (at your risk): RY_INSTALL_SKIP_HARDWARE_CHECK=1 $_rerun"
                _log "HARDWARE_MISMATCH_REFUSED: expected=$EXPECTED_CPU_MATCH detected=$_cpu_model"; _pre_dispatch_exit $EXIT_PREFLIGHT
            end
        else
            _log "HARDWARE_MATCH: expected=$EXPECTED_CPU_MATCH detected=$_cpu_model"
        end
    end
    _ir_validate_counts; _ir_validate_keys; _ir_validate_sets; _ir_validate_post_hooks; _ir_validate_change_keys
    for _bt in $_RY_BACKUP_TARGETS
        string match -qr -- '/(sysctl|environment)\.d/' "$_bt"; or continue
        _err_loud "_RY_BACKUP_TARGETS member "(string escape -- "$_bt")" uses a side-effecting content generator — _awf_postwrite_verify_restore re-run would mutate run state; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT
    end
    _ir_precompute_caches
    for _pn in $PKGS_ADD $PKGS_DEL $EXPECTED_VULKAN_PKGS
        if string match -q -- '-*' "$_pn"; _err_loud "Package name starts with dash: "(string escape -- "$_pn")" — pacman would parse as flag; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end

# ── CONTENT GENERATORS: BOOT (LOADER, CMDLINE, SDBOOT-MANAGE, MKINITCPIO) ──
function _content__boot_loader_loader.conf --description "Generate content for /boot/loader/loader.conf"
    printf '%s\n' "# ry-install: systemd-boot loader config (managed file, do not edit by hand)" "default $LOADER_DEFAULT" "timeout $LOADER_TIMEOUT" "console-mode $LOADER_CONSOLE_MODE" "editor $LOADER_EDITOR"
end
function _content__etc_kernel_cmdline --description "Generate content for /etc/kernel/cmdline"; test -z "$_ROOT_UUID"; and return $EXIT_GEN_NOUUID; printf '%s %s\n' "rw root=UUID=$_ROOT_UUID" (string join -- " " $KERNEL_PARAMS); end
function _content__etc_sdboot-manage.conf --description "Generate content for /etc/sdboot-manage.conf"
    printf '%s\n' \
        "# ry-install: sdboot-manage config (managed file, do not edit by hand)" \
        "LINUX_OPTIONS=\""(string join -- " " $KERNEL_PARAMS)"\"" \
        "LINUX_FALLBACK_OPTIONS=\"quiet\"" \
        "DEFAULT_ENTRY=\"$SDBOOT_DEFAULT_ENTRY\"" \
        "REMOVE_EXISTING=\"$SDBOOT_REMOVE_EXISTING\"" \
        "OVERWRITE_EXISTING=\"$SDBOOT_OVERWRITE\"" \
        "REMOVE_OBSOLETE=\"$SDBOOT_REMOVE_OBSOLETE\""
end
function _content__etc_mkinitcpio.conf --description "Generate content for /etc/mkinitcpio.conf"
    printf '%s\n' \
        "# ry-install: mkinitcpio config (managed file, do not edit by hand)" \
        "MODULES=($MKINITCPIO_MODULES)" \
        "BINARIES=()" \
        "FILES=()" \
        "HOOKS=($MKINITCPIO_HOOKS)" \
        "COMPRESSION=\"$MKINITCPIO_COMPRESSION\""
    if set -q MKINITCPIO_COMPRESSION_OPTIONS[1]; printf '%s\n' "COMPRESSION_OPTIONS=($MKINITCPIO_COMPRESSION_OPTIONS)"; end
end

# ── CONTENT GENERATORS: SYSTEM (RESOLVED → MODPROBE, DEPLOY ORDER) ──
function _content__etc_systemd_resolved.conf.d_99-cachyos-resolved.conf --description "Generate content for systemd-resolved drop-in"
    printf '%s\n' "# ry-install: systemd-resolved drop-in, link DNS from DHCP (managed file, do not edit by hand)" "[Resolve]" "MulticastDNS=$RESOLVED_MDNS" "LLMNR=$RESOLVED_LLMNR"
end
function _content__etc_systemd_logind.conf.d_99-cachyos-logind.conf --description "Generate content for systemd-logind drop-in"
    printf '%s\n' "# ry-install: systemd-logind drop-in, desktop power handling (managed file, do not edit by hand)"
    printf '%s\n' "[Login]"
    for key in $LOGIND_IGNORE_KEYS
        printf '%s\n' "$key=ignore"
    end
end
function _content__etc_systemd_system_NetworkManager-dispatcher.service.d_logging.conf --description "Generate content for NetworkManager-dispatcher logging drop-in (journal noise suppression)"
    printf '%s\n' "# ry-install: NetworkManager-dispatcher logging drop-in (managed file, do not edit by hand)" "# LogLevelMax drops info-level dispatcher lines (journald-logged; StandardError=null ineffective)" "[Service]" "LogLevelMax=$NM_DISPATCHER_LOGLEVELMAX"
end
function _content__etc_NetworkManager_conf.d_99-cachyos-nm.conf --description "Generate content for NetworkManager drop-in (wifi.backend from NM_WIFI_BACKEND)"
    printf '%s\n' "# ry-install: NetworkManager config, $NM_WIFI_BACKEND backend (managed file, do not edit by hand)" \
        "[main]" "autoconnect-retries-default=0" "" "[device]" "wifi.backend=$NM_WIFI_BACKEND" "" \
        "[device-no-p2p]" "match-device=type:wifi-p2p" "managed=0" "" \
        "[connection]" "wifi.powersave=$NM_WIFI_POWERSAVE" "" "[logging]" "level=$NM_LOG_LEVEL" "" "[connectivity]" "enabled=false"
end
function _content__etc_iw-regdomain --description "Generate content for /etc/iw-regdomain (CachyOS regdomain input)"; printf '%s\n' "# ry-install: wireless regulatory domain (managed file, do not edit by hand)" "COUNTRY=$COUNTRY"; end
function _content__etc_bluetooth_main.conf --description "Generate content for /etc/bluetooth/main.conf (adapter auto-power-on + paired-sink reconnect)"
    printf '%s\n' "# ry-install: BlueZ daemon config (managed file, do not edit by hand)" "[General]" "FastConnectable=$BT_FAST_CONNECTABLE" "" "[Policy]" "AutoEnable=$BT_AUTO_ENABLE" "ReconnectAttempts=$BT_RECONNECT_ATTEMPTS"
end
function _content__etc_nftables.conf --description "Generate content for nftables default-deny-inbound ruleset"
    printf '%s\n' \
        "#!/usr/bin/nft -f" \
        "# ry-install: default-deny-inbound ruleset, ufw masked (managed file, do not edit by hand)" \
        "flush ruleset" \
        "table inet filter {" \
        "    chain input {" \
        "        type filter hook input priority filter; policy drop;" \
        "        ct state invalid drop # early drop of invalid connections" \
        "        ct state established,related accept" \
        "        iif \"lo\" accept" \
        "        # IPv4 ICMP: inbound ping (echo-request) + error/PMTUD types (replies match ct established)" \
        "        icmp type { echo-request, destination-unreachable, time-exceeded, parameter-problem } accept" \
        "        # ICMPv6: inbound ping (echo-request) + NDP, MLD query, and error/PMTUD types (a desktop host's subset of RFC 4890 4.4.1); live on a boot without ipv6.disable=1" \
        "        icmpv6 type { echo-request, destination-unreachable, packet-too-big, time-exceeded, parameter-problem, nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, mld-listener-query } accept"
    printf '%s\n' \
        "    }" \
        "    chain forward { type filter hook forward priority filter; policy drop; }" \
        "    chain output { type filter hook output priority filter; policy accept; }" \
        "}"
end
function _content__etc_default_cpupower-service.conf --description "Generate content for cpupower-service.conf"; printf '%s\n' "# ry-install: cpupower.service governor, read via EnvironmentFile= (managed file, do not edit by hand)" "GOVERNOR='$CPUPOWER_GOVERNOR'"; end
function _content__etc_sysctl.d_95-ry-overrides.conf --description "Generate content for sysctl drop-in"
    printf '%s\n' "# ry-install: sysctl tunables, priority 95 loads after vendor 70-cachyos-settings.conf (managed file, do not edit by hand)"
    set -l _printed 0; set -g _RY_SYSCTL_BAD_ENTRIES
    for entry in $SYSCTL_VALUES
        if not string match -qr '^\s*[A-Za-z0-9._-]+\s*=\s*\S' -- "$entry"; set -ga _RY_SYSCTL_BAD_ENTRIES "$entry"; _log "SYSCTL_SKIP_MALFORMED: '$entry' (require key=value, key charset [A-Za-z0-9._-])"; continue; end
        if string match -qr '[\x00-\x1f\x7f]' -- "$entry"; set -ga _RY_SYSCTL_BAD_ENTRIES "$entry"; _log "SYSCTL_SKIP_CTRLCHAR: entry contains control character (newline/CR/etc) — refusing to emit"; continue; end
        set -l parts (string split -m1 '=' -- "$entry"); set -l key (string trim -- "$parts[1]"); set -l val (string trim -- "$parts[2]")
        printf '%s = %s\n' "$key" "$val"; set _printed (math $_printed + 1)
    end
    if test "$_printed" -ne (count $SYSCTL_VALUES); _log "SYSCTL_COUNT_MISMATCH: printed=$_printed expected="(count $SYSCTL_VALUES); return $EXIT_GEN_SYSCTL; end
end
function _content__etc_udev_rules.d_99-ry-perf.rules --description "Generate content for combined udev perf and input rules"
    printf '%s\n' \
        "# ry-install: udev performance and input rules (managed file, do not edit by hand)" \
        "# NVMe scheduler none (lowest tail latency; pins what cachyos-settings 60-ioschedulers.rules sets)" \
        'ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ENV{DEVTYPE}=="disk", ATTR{queue/scheduler}="none"' \
        "# AMD P-State EPP $EPP_PREFERENCE (CPPC hint)" \
        'ACTION=="add|change", SUBSYSTEM=="cpu", KERNEL=="cpu[0-9]*", ATTR{cpufreq/energy_performance_preference}="'$EPP_PREFERENCE'"' \
        "# GPU performance level $GPU_DPM_LEVEL (gfx1151)" \
        'ACTION=="add", KERNEL=="card[0-9]*", SUBSYSTEM=="drm", ENV{DEVTYPE}=="drm_minor", DRIVERS=="amdgpu", ATTR{device/power_dpm_force_performance_level}="'$GPU_DPM_LEVEL'"' \
        "# Xbox Wireless Controller ignored by libinput (games still read it directly)" \
        'ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event[0-9]*", ATTRS{name}=="Xbox Wireless Controller", ENV{LIBINPUT_IGNORE_DEVICE}="1"'
end
function _content__etc_modprobe.d_60-ry-modules.conf --description "Generate content for /etc/modprobe.d/60-ry-modules.conf (optional amdxdna blacklist)"
    printf '%s\n' \
        "# ry-install: module blacklist (managed file, do not edit by hand)"
    if test "$BLACKLIST_AMDXDNA" = true # false = NPU path (see BLACKLIST_AMDXDNA global)
        printf '%s\n' \
            "# blacklist amdxdna: XDNA NPU needs IOMMU, probes -ENODEV (ret -19) under amd_iommu=off" \
            "blacklist amdxdna"
    else
        printf '%s\n' \
            "# no directives: BLACKLIST_AMDXDNA=false (NPU path); MT7925 ASPM handled on the kernel command line"
    end
end

# ── CONTENT GENERATORS: USER ($HOME DOTFILES; ENVIRONMENT.D + MANGOHUD + WIREPLUMBER) ──
function _content_HOME_.config_environment.d_10-environment.conf --description "Generate content for ~/.config/environment.d/10-environment.conf"
    printf '%s\n' "# ry-install: session environment for systemd --user services and graphical sessions (managed file, do not edit by hand)"
    set -l _printed 0; set -g _RY_ENVD_BAD_ENTRIES
    for var in $ENV_VARS
        if not string match -qr '^[A-Za-z_][A-Za-z0-9_]*=' -- "$var"; set -ga _RY_ENVD_BAD_ENTRIES "$var"; _log "ENVD_SKIP_MALFORMED: '$var' (require KEY=value, KEY charset [A-Za-z_][A-Za-z0-9_]*)"; continue; end
        if string match -qr '[\x00-\x1f\x7f]' -- "$var"; set -ga _RY_ENVD_BAD_ENTRIES "$var"; _log "ENVD_SKIP_CTRLCHAR: entry contains control character (newline/CR/etc) — refusing to emit"; continue; end
        printf '%s\n' "$var"; set _printed (math $_printed + 1)
    end
    if test "$_printed" -ne (count $ENV_VARS); _log "ENVD_COUNT_MISMATCH: printed=$_printed expected="(count $ENV_VARS); return $EXIT_GEN_ENVD; end
end
function _content_HOME_.config_MangoHud_MangoHud.conf --description "Generate content for ~/.config/MangoHud/MangoHud.conf (readout-only HUD; Radeon 8060S / gfx1151)"
    printf '%s\n' \
        "# ry-install: MangoHud readout-only HUD (managed file, do not edit by hand)" \
        "horizontal" \
        "legacy_layout=0" \
        "position=top-left" \
        "toggle_hud=Shift_R+F12" \
        "fps" \
        "frametime" \
        "frame_timing" \
        "gpu_stats" \
        "gpu_temp" \
        "gpu_core_clock" \
        "gpu_power" \
        "cpu_stats" \
        "# cpu_temp intentionally disabled — enable if you want CPU temperature in the HUD" \
        "# cpu_custom_temp_sensor is inert here — MangoHud reads apu_cpu_temp from gpu_metrics before any hwmon lookup" \
        "cpu_mhz" \
        "cpu_power" \
        "vram" \
        "ram" \
        "font_size=20" \
        "text_outline=0" \
        "no_small_font" \
        "alpha=0.8" \
        "background_alpha=0.4"
end
function _content_HOME_.config_wireplumber_wireplumber.conf.d_51-ry-bluez-roles.conf --description "Generate content for the WirePlumber bluez5.roles drop-in (WP_BLUEZ_ROLES)"
    printf '%s\n' \
        "# ry-install: WirePlumber Bluetooth audio roles (managed file, do not edit by hand)"
    if string match -qr -- '^h[fs]p_' $WP_BLUEZ_ROLES # an hfp_*/hsp_* role: PipeWire offers a headset profile
        printf '%s\n' \
            "# hfp_*/hsp_* role present: headset profile offered for calls"
    else
        printf '%s\n' \
            "# no hfp_*/hsp_* role: no headset profile to drop to when an app opens a microphone"
    end
    printf '%s\n' \
        "monitor.bluez.properties = {" \
        "  bluez5.roles = [ $WP_BLUEZ_ROLES ]" \
        "}"
end

# ── CONTENT DISPATCH (_ry_get_file_content; FN NAME DERIVED VIA _content_fn_for) ──
function _content_fn_for --argument-names dst --description "Resolve the _content_ generator function name for a destination"; echo "_content_"(_dst_key "$dst"); end
function _ry_get_file_content --argument-names dst --description "Generate expected content for a destination (dispatcher)"; set -l fn (_content_fn_for "$dst"); functions -q $fn; or return $EXIT_GEN_NOFN; $fn; end

# ── SUDO CREDENTIAL CACHE + KEEPALIVE + COMMAND ESCALATION ──
function _ensure_sudo_cached --description "Cache sudo credential once before repeated sudo -n calls"
    _log "SUDO_CACHE_START"
    if not command -q sudo; _err "sudo credential cache failed: sudo not found"; _log "SUDO_CACHE_FAIL: sudo not found"; return 1; end
    set -l _sudo_err (sudo -n -v 2>&1 >/dev/null) # stderr kept in memory, no tmpfile; set keeps the cmdsub status
    set -l _rc $status; set -l _asked false
    if test "$_rc" -ne 0
        if test -t 0; and test -t 2
            set _sudo_err (sudo -v 2>&1 >/dev/null) # replaces stale stderr; the prompt goes to /dev/tty
            set _rc $status; set _asked true
        else
            set -l _nt "stdin/stderr is not a TTY — pre-cache via 'sudo -v' before running"; test -n "$_sudo_err[1]"; and set _nt "$_nt ($_sudo_err[1])"; set -p _sudo_err $_nt # the one ERR below names it, with sudo's own refusal
            _log "SUDO_CACHE_NONINTERACTIVE: stdin or stderr is not a tty — refusing to run sudo -v interactively"
        end
    end
    if test "$_rc" -eq 0; and not sudo -n true 2>/dev/null # -v can pass yet cache nothing: timestamp_timeout=0, verifypw
        set _rc 1; set _sudo_err "sudo -v left sudo -n unusable (likely timestamp_timeout=0 or verifypw)"
        if test "$_asked" = false; and test -t 0; and test -t 2 # -v passed unasked (verifypw): a command authenticates
            set -l _cmd_err (sudo true 2>&1 >/dev/null); set -l _cmd_rc $status # the prompt goes to /dev/tty; a failed one's stderr replaces the guess
            if test "$_cmd_rc" -ne 0; set -q _cmd_err[1]; and set _sudo_err $_cmd_err
            else if sudo -n true 2>/dev/null; set _rc 0; end
        end
    end
    if test "$_rc" -ne 0
        set -l _reason $_sudo_err[1]; _log "SUDO_CACHE_FAIL: $_reason"
        if test -n "$_reason"
            _err "sudo credential cache failed: $_reason"
        else
            _err "sudo credential cache failed"
        end
        return 1
    end
    _log "SUDO_CACHE_OK"; return 0
end
function _sudo_ready --description "Cache sudo, refuse tickets tied to the parent process, keep the ticket alive"
    _ensure_sudo_cached; or return 1
    if not command timeout --foreground --kill-after=1 30 sudo -n true 2>/dev/null # _run's shape: sudo under timeout(1)
        _log "SUDO_CACHE_PER_PARENT: sudo -n under timeout(1) refused"; _err "sudo credential cache failed: ticket is tied to the parent process — commands under timeout(1) cannot reuse it (likely timestamp_type=ppid)"; return 1
    end
    command sh -c 'trap "kill \$s 2>/dev/null; exit 0" TERM INT HUP; while kill -0 "$1" 2>/dev/null; do sleep 30 & s=$!; wait "$s"; kill -0 "$1" 2>/dev/null || exit 0; if ! sudo -n true 2>/dev/null; then exit 0; fi; done' ry-sudo-keepalive $fish_pid </dev/null >/dev/null 2>&1 &
    _log "SUDO_KEEPALIVE_START: pid=$last_pid interval=30s" # reaped by _dc_kill_children; unreaped (SIGKILL, no pgrep/kill) it exits at its next wake without re-arming
end
function _as --argument-names use_sudo --description "Prefix command with sudo or command based on use_sudo flag"
    if test (count $argv) -lt 2; _log "BUG: _as called without command (argv=$argv)"; return $EXIT_AS_MISUSE; end
    if test "$use_sudo" != true; and test "$use_sudo" != false; _log "BUG: _as called with non-bool use_sudo='$use_sudo' (argv=$argv)"; return $EXIT_AS_MISUSE; end
    if test "$use_sudo" = true
        sudo -n -- $argv[2..-1]
    else
        command $argv[2..-1]
    end
end
function _sudo_try --description "Run sudo -n, stdout dropped; its first stderr line lands in _RY_SUDO_ERR as ' (line)'"; set -g _RY_SUDO_ERR (sudo -n -- $argv 2>&1 >/dev/null)[1]; set -l _rc $status; set -q _RY_SUDO_ERR[1]; and set -g _RY_SUDO_ERR " ($_RY_SUDO_ERR)"; return $_rc; end
function _sudo_refused --description "True when sudo refused the last _run (try: the last _sudo_try) and the ticket is gone"; set -l _l $_RY_RUN_ERR_CAP[1]; test "$argv[1]" = try; and set _l (string sub -s 3 -- "$_RY_SUDO_ERR"); string match -q -- 'sudo: *' "$_l"; and not sudo -n true 2>/dev/null; end

# ── TMPFILE TRACKING + KEY DERIVATION ──
function _dst_key --argument-names path --description "Generator-name key for a destination path (HOME prefix → HOME, / → _)"
    set -l p $path
    set -l _hlen (string length -- "$HOME") # literal HOME-prefix match
    set -l _pfx (string sub -l (math $_hlen + 1) -- "$p" | string collect)
    if test "$p" = "$HOME"
        set p HOME
    else if test "$_pfx" = "$HOME/"
        set p "HOME"(string sub -s (math $_hlen + 1) -- "$p")
    end
    string replace -a / _ -- "$p"
end
function _ry_bak_path --argument-names dst --description "Slash-encoded .ry.bak path for dst under _RY_BACKUP_DIR"; string join '' -- "$_RY_BACKUP_DIR/" (string replace -a / _ -- "$dst") "$_RY_BACKUP_SUFFIX"; end
function _untrack_tmpfile --argument-names path --description "Remove a single literal path from _TRACKED_TMPFILES"
    set -l _new
    for _tf in $_TRACKED_TMPFILES; test "$_tf" = "$path"; and continue; set -a _new "$_tf"; end
    set -g _TRACKED_TMPFILES $_new # reset, not erased: no universal surfaces
end
function _rm_tmp --argument-names path use_sudo --description "Sudo-aware tmpfile/dir delete + untrack"
    test -n "$path"; or return 0
    test "$path" = /dev/null; and return 0
    set -l _rm_rc; set -l _is_dir false
    if test "$use_sudo" = true
        sudo -n test -d "$path" 2>/dev/null; and set _is_dir true
        if test "$_is_dir" = true
            sudo -n rm -rf --preserve-root -- "$path" 2>/dev/null
        else
            sudo -n rm -f -- "$path" 2>/dev/null
        end
        set _rm_rc $status
    else
        test -d "$path"; and set _is_dir true
        if test "$_is_dir" = true
            command rm -rf --preserve-root -- "$path" 2>/dev/null
        else
            command rm -f -- "$path" 2>/dev/null
        end
        set _rm_rc $status
    end
    set -l _gone false; test "$use_sudo" != true; and not test -e "$path"; and set _gone true
    if test "$_rm_rc" -eq 0; or test "$_gone" = true # sudo path untracks only on rm success
        _untrack_tmpfile "$path"
    else
        _log "RM_TMP_DEFER: path=$path use_sudo=$use_sudo is_dir=$_is_dir rc=$_rm_rc — left tracked for cleanup retry"
    end
end
function _track_tmpfile --argument-names path --description "Track a tmpfile/dir in _TRACKED_TMPFILES"; test -n "$path"; or return 0; test "$path" = /dev/null; and return 0; set -ga _TRACKED_TMPFILES "$path"; end
function _mktemp_or_null --description "Run mktemp; echo the path, or the /dev/null sentinel on failure"
    set -l _tf (command mktemp $argv 2>/dev/null)
    if test -z "$_tf"; echo /dev/null; _log "MKTEMP_OR_NULL_FAIL: args='$argv' — falling back to /dev/null sentinel"; return 0; end
    echo "$_tf"; return 0
end
function _tmp_dir --description "Tmp root (pinned /tmp)"; printf '%s' /tmp; end
set -g _RY_TMPDIR_OURS true # _dc_sweep_filesystem sweeps only once _tmp_dir is this one

# ── FILESYSTEM PROBES (SYMLINK, SYSTEM-DST, BYTE READ, BYTE COUNT) ──
function _is_symlink --argument-names path use_sudo --description "Sudo-aware test -L (rc 0/1/2 = symlink/not/sudo-lapse)"
    if test "$use_sudo" = true
        sudo -n true 2>/dev/null; or return 2
        sudo -n test -L "$path" 2>/dev/null
    else
        test -L "$path"
    end
end
function _is_system_dst --argument-names dst --description "True when dst is a system path (requires sudo to read)"
    set -l _p (string trim -r -c / -- "$dst"); for _u in $USER_DESTINATIONS; test "$_p" = "$_u"; or test "$_p" = (path dirname -- "$_u"); and return 1; end # HOME may sit under /etc or /boot
    string match -q '/etc/*' -- "$dst"; or string match -q '/boot/*' -- "$dst"
end
function _installed_bytes --argument-names dst --description "Raw bytes of installed file" # callers read $pipestatus[1] only
    set -l _bytes
    if _is_system_dst "$dst"
        sudo -n true 2>/dev/null; or return 2
        sudo -n test -f "$dst" -a -r "$dst" 2>/dev/null; or begin; sudo -n true 2>/dev/null; or return 2; return 1; end # a regular file only: cat waits on a FIFO for a writer
        set _bytes (sudo -n cat -- "$dst" 2>/dev/null | string collect --no-trim-newlines --allow-empty); set -l _ps $pipestatus
        if test "$_ps[1]" -ne 0; sudo -n true 2>/dev/null; or return 2; return 1; end
    else
        test -f "$dst" -a -r "$dst"; or return 1
        set _bytes (command cat -- "$dst" 2>/dev/null | string collect --no-trim-newlines --allow-empty); set -l _ps $pipestatus; test "$_ps[1]" -eq 0; or return 1
    end
    printf '%s' "$_bytes" # bare printf: an added newline would break the byte compare
    return 0
end
function _installed_size_is --argument-names dst bytes --description "True when dst's size (stat -L) equals the byte length of the bytes argument"
    set -l _su false; _is_system_dst "$dst"; and set _su true; set -l _sz (_as $_su stat -L -c '%s' -- "$dst" 2>/dev/null)
    test -n "$_sz"; and test "$_sz" = (printf '%s' "$bytes" | command wc -c | string trim --)
end

# ── JSON ESCAPE ──
function _json_str --description "Escape a string for safe JSON embedding (RFC 8259 mandatory + DEL; a raw byte becomes U+FFFD)"
    set -l s $argv[1]
    if not string match -qr -- '[\x00-\x1f"\x5c\x7f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' "$s"; printf '%s' "$s"; return 0; end # fast path: no escape needed (\x5c = backslash)
    set s "$s"x # sentinel: string collect would drop trailing newlines
    set s (string replace -ar -- '\x5c' '\x5c\x5c' "$s" | string collect) # backslash first; \x5c literals avoid grammar desync
    set s (string replace -ar -- '"' '\\\\"' "$s" | string collect); set s (string replace -ar -- '\n' '\\\\n' "$s" | string collect)
    set s (string replace -ar -- '\r' '\\\\r' "$s" | string collect); set s (string replace -ar -- '\t' '\\\\t' "$s" | string collect)
    set s (string replace -ar -- '\x08' '\\\\b' "$s" | string collect); set s (string replace -ar -- '\f' '\\\\f' "$s" | string collect)
    for _hex in 01 02 03 04 05 06 07 0b 0e 0f 10 11 12 13 14 15 16 17 18 19 1a 1b 1c 1d 1e 1f 7f; set s (string replace -ar -- '\x'$_hex '\\\\u00'$_hex "$s" | string collect); end # NUL omitted: fish strings cannot hold NUL
    set s (string replace -ar -- '[\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' \uFFFD "$s" | string collect) # a raw non-UTF-8 byte, or fish 3's code point past U+10FFFF: U+FFFD keeps the line UTF-8
    printf '%s' (string replace -r -- 'x$' '' "$s") # drop the sentinel
    return 0
end

# ── LOGGING + MESSAGING EMITTERS (JSONL + LEVELED STDERR) ──
function _log_section --argument-names name --description "Emit a section boundary marker line via _log"; _log "=== $name ==="; end
function _log --description "Append a timestamped JSONL line to LOG_FILE"
    set -q _RY_LOG_WRITE_FAIL; and test "$_RY_LOG_WRITE_FAIL" = true; and return 0
    test -n "$LOG_FILE"; or return 0 # skip when LOG_FILE unset
    set -q _RY_LOG_SUPPRESS_CREATE; and test "$_RY_LOG_SUPPRESS_CREATE" = true; and not test -f "$LOG_FILE"; and return 0 # skip lazy-create post-cleanup
    if not test -f "$LOG_FILE"
        set -l _prev_umask 022; set -q umask; and set _prev_umask $umask; set -g umask 0177; command install -m 0600 -- /dev/null "$LOG_FILE" 2>/dev/null
        set -l _create_rc $status; set -g umask $_prev_umask
        if test "$_create_rc" -ne 0; not set -q _RY_LOG_WRITE_FAIL; and set -g _RY_LOG_WRITE_FAIL true; return 0; end
    end
    set -l _ts (command date $_RY_TS_FMT); set -l raw "$argv"; set -l data (_json_str "$raw") # quoted: keeps embedded and trailing \n for _json_str
    _jsonl_write (printf '{"ts":"%s","event":"log","data":"%s"}' "$_ts" "$data"); set -l _write_rc $status
    test "$_write_rc" -eq 0; and not set -q _RY_LOG_WRITTEN; and set -g _RY_LOG_WRITTEN true
    if test "$_write_rc" -ne 0; and not set -q _RY_LOG_WRITE_FAIL; set -g _RY_LOG_WRITE_FAIL true; end
end
function _output_broken --description "Mark stderr gone after a failed write; log it once"
    set -q _RY_OUTPUT_BROKEN; and return 0; set -g _RY_OUTPUT_BROKEN true
    set -q _RY_HEADER_WRITTEN; and _log "STDERR_WRITE_FAIL: stderr consumer gone; continuing with JSONL log only"; return 0
end
function _msg_print --argument-names level --description "Internal: leveled message to stderr"
    set -l _force false
    set -l _msg_start 2 # _msg_start indexes msg in argv
    if test "$level" = --force; set _force true; set level $argv[2]; set _msg_start 3; end
    set -l msg (string join -- " " $argv[$_msg_start..]); test -z "$msg"; and return 0
    if test "$_force" = false; test "$QUIET" = false; or return 0; end
    set -q _RY_OUTPUT_BROKEN; and return 0
    if test "$_RY_NO_COLOR" = true; or not test -t 2; printf '[%s] %s\n' "$level" "$msg" >&2; or _output_broken; return 0; end # a failed write (EPIPE) marks stderr gone
    set -l _color normal
    switch "$level"
        case FAIL ERR
            set _color red
        case WARN
            set _color yellow
        case OK
            set _color green
        case INFO
            set _color blue
    end
    begin
        set_color $_color; printf '[%s]' "$level"; set_color normal; printf ' %s\n' "$msg"
    end >&2; or _output_broken
end
function _msg --argument-names level --description "Format and print a leveled status message"
    set -l msg (string join -- " " $argv[2..-1]); test -z "$msg"; and return 0
    _log "$level: $msg"
    switch "$level"
        case OK
            set -g VERIFY_OK (math $VERIFY_OK + 1)
        case FAIL ERR
            set -g VERIFY_FAIL (math $VERIFY_FAIL + 1)
        case WARN
            set -g VERIFY_WARN (math $VERIFY_WARN + 1)
    end
    _msg_print $argv
end
function _msg_nocount --argument-names level --description "Like _msg but skips VERIFY_* counter bump"; set -l msg (string join -- " " $argv[2..-1]); test -z "$msg"; and return 0; _log "$level: $msg"; _msg_print $argv; end
function _ok --description "Emit OK-level message and increment VERIFY_OK"; _msg OK $argv; return 0; end # always return 0 (callers chain via and)
function _fail --description "Emit FAIL-level message and increment VERIFY_FAIL"; _msg FAIL $argv; return 0; end
function _info --description "Emit INFO-level message (no counter)"; _msg INFO $argv; return 0; end
function _warn --description "Emit WARN-level message and increment VERIFY_WARN"; _msg WARN $argv; return 0; end
function _phase_record --argument-names check result evidence --description "Append a row to the install summary matrix and JSONL"
    set -l _e (string replace -ra '[\n\r│]' ' ' -- "$evidence"); set -l _c (string replace -ra '[\n\r│]' ' ' -- "$check"); set -l _r (string replace -ra '[\n\r│]' ' ' -- "$result")
    set -ga _RY_PHASE_RESULTS "$_c│$_r│$_e"; _log "PHASE_RESULT: check='$_c' result=$_r evidence='$_e'"
end

# ── MESSAGING: LOUD EMITTERS + PLAIN ECHO ──
function _err --description "Emit ERR-level message (force-prints to stderr when _RY_LOUD_ERR=true)"
    if set -q _RY_LOUD_ERR; and test "$_RY_LOUD_ERR" = true
        set -l msg (string join -- " " $argv); test -n "$msg"; or return 0 # as _msg: an empty message neither logs nor counts
        _log "ERR: $msg"; set -q VERIFY_FAIL; and set -g VERIFY_FAIL (math $VERIFY_FAIL + 1); _msg_print --force ERR $argv
    else
        _msg ERR $argv
    end
    return 0
end
function _err_cont --description "Continuation for _err: same routing, no VERIFY_FAIL bump"
    if set -q _RY_LOUD_ERR; and test "$_RY_LOUD_ERR" = true; _err_loud_cont $argv; else; _msg_nocount ERR $argv; end
end
function _err_recap --argument-names since --description "Recap _err: counts only when no fail was counted since VERIFY_FAIL read \$since"
    if test "$VERIFY_FAIL" -gt "$since"; _err_cont $argv[2..-1]; else; _err $argv[2..-1]; end
    return 0
end
function _err_loud --description "Fatal-preflight err: stderr regardless of QUIET"; set -l msg (string join -- " " $argv); test -n "$msg"; or return 0; _log "ERR: $msg"; set -q VERIFY_FAIL; and set -g VERIFY_FAIL (math $VERIFY_FAIL + 1); _msg_print --force ERR $argv; end
function _err_loud_cont --description "Continuation for _err_loud: same routing, no VERIFY_FAIL bump"; set -l msg (string join -- " " $argv); test -n "$msg"; or return 0; _log "ERR: $msg"; _msg_print --force ERR $argv; end
function _warn_loud --description "Loud warn: log, bump VERIFY_WARN, print to stderr regardless of QUIET" # mirrors _err_loud
    set -l msg (string join -- " " $argv); test -n "$msg"; or return 0 # as _msg: an empty message neither logs nor counts
    _log "WARN: $msg"; set -q VERIFY_WARN; and set -g VERIFY_WARN (math $VERIFY_WARN + 1); _msg_print --force WARN $argv
end
function _warn_loud_cont --description "Continuation for _warn_loud: same routing, no VERIFY_WARN bump"; set -l msg (string join -- " " $argv); test -n "$msg"; or return 0; _log "WARN: $msg"; _msg_print --force WARN $argv; end
function _echo --description "Print a plain message without level prefix"
    set -q argv[1]; and _log "ECHO: $argv"
    if test "$QUIET" = false; and not set -q _RY_OUTPUT_BROKEN; printf '%s\n' (string join ' ' -- $argv) >&2; or _output_broken; end
end

# ── PROGRESS BAR (PINNED BOTTOM ROW WITH SCROLL REGION) ──
function _progress_now --description "Monotonic seconds (cached uptime or epoch)"
    if set -q _PROG_CLOCK; and test "$_PROG_CLOCK" = uptime
        set -l _u (command cat -- /proc/uptime 2>/dev/null | string split -- ' ')[1]
        if string match -qr '^\d+(\.\d+)?$' -- "$_u"; set -g _PROG_NOW_LAST (math "floor($_u)"); printf '%s\n' $_PROG_NOW_LAST; return 0; end
        set -q _PROG_NOW_LAST; and printf '%s\n' $_PROG_NOW_LAST; and return 0 # freeze on read failure — never mix clock bases
    else if set -q _PROG_CLOCK
        command date +%s; return 0
    end
    set -l _u (command cat -- /proc/uptime 2>/dev/null | string split -- ' ')[1]
    if string match -qr '^\d+(\.\d+)?$' -- "$_u"; set -g _PROG_CLOCK uptime; set -g _PROG_NOW_LAST (math "floor($_u)"); printf '%s\n' $_PROG_NOW_LAST; return 0; end
    set -g _PROG_CLOCK epoch; command date +%s
end
function _progress_init --description "Open scroll region; draw initial bar"
    set -g _PROG_STEPS $_RY_PHASE_NAMES; set -g _PROG_CUR 0; set -g _PROG_RAN 0; set -g _PROG_TOTAL (count $_PROG_STEPS); test "$_PROG_TOTAL" -gt 0; or set -g _PROG_TOTAL 1
    set -g _PROG_START (_progress_now); set -g _PROG_STEP_START $_PROG_START; set -g _PROG_STEP_NAME ""; set -g _PROG_PINNED false
    test "$_RY_NO_COLOR" = true; and return 0
    test -t 2; or return 0
    command -q tput; or return 0
    set -q TMUX; and return 0
    set -q STY; and return 0
    set -q ZELLIJ; and return 0
    string match -q 'screen*' -- "$TERM"; and return 0
    set -q MOSH_CONNECTION; and return 0
    string match -q 'mosh*' -- "$TERM_PROGRAM"; and return 0
    set -l rows (command tput lines <&2 2>/dev/null) # stdin from the fd-2 tty: tput sizes via stdin/stderr
    string match -qr '^\d+$' -- "$rows"; or return 0
    test "$rows" -ge 10; or return 0
    set -l _cols (command tput cols <&2 2>/dev/null); string match -qr '^\d+$' -- "$_cols"; or return 0
    test "$_cols" -ge 64; or return 0 # min 64 cols; narrower corrupts scroll region
    set -g _PROG_ROWS $rows; set -g _PROG_PINNED true; set -l _scroll_bot (math $_PROG_ROWS - 1); printf '\n\e[1A\e[s\e[1;%dr\e[u' $_scroll_bot >&2 # make room, keep the cursor's row (DECSTBM homes it): no output overwrites the last printed line
    _progress_redraw "" 0
end
function _progress --argument-names name outcome --description "Advance the progress counter, log step end and start, redraw the bar"
    if not contains -- "$name" $_PROG_STEPS; _log "BUG: _progress called with unknown step name='$name' (known: $_PROG_STEPS) — refusing to mutate counter"; return 1; end
    set -g _PROG_CUR (math "min($_PROG_CUR + 1, $_PROG_TOTAL)"); set -l now (_progress_now); test "$outcome" = skip; or set -g _PROG_RAN $_PROG_CUR # a skip keeps the step numbering; Aborted shows the last step that ran
    test -n "$_PROG_STEP_NAME"; and _log "PROG_STEP_END: name=$_PROG_STEP_NAME secs="(math $now - $_PROG_STEP_START)
    set -g _PROG_STEP_NAME $name; set -g _PROG_STEP_START $now; set -l _outcome_marker; test -n "$outcome"; and set _outcome_marker " outcome=$outcome"
    _log "PROG_STEP_START: [$_PROG_CUR/$_PROG_TOTAL] $name$_outcome_marker"; test "$_PROG_PINNED" = true; or return 0
    _progress_redraw "$name" $_PROG_CUR
end
function _progress_redraw --argument-names name current --description "Redraw pinned progress bar at terminal bottom row"
    set -q _RY_OUTPUT_BROKEN; and return 0 # stderr consumer gone (a write failed)
    set -l pct (math "floor($current * 100 / $_PROG_TOTAL)"); set -l filled (math "floor($current * $_PROG_BAR_WIDTH / $_PROG_TOTAL)"); set -l empty (math "$_PROG_BAR_WIDTH - $filled"); set -l bar
    test "$filled" -gt 0; and set bar (string repeat -n $filled -- '█'); test "$empty" -gt 0; and set bar "$bar"(string repeat -n $empty -- '░')
    printf '\e[s\e[%d;1H\e[K[%s] %3d%% %s\e[u' $_PROG_ROWS "$bar" $pct "$name" >&2
end
function _progress_done --description "Finalize progress bar and log elapsed seconds"
    set -l _now (_progress_now); set -l elapsed (math $_now - $_PROG_START)
    test -n "$_PROG_STEP_NAME"; and _log "PROG_STEP_END: name=$_PROG_STEP_NAME secs="(math $_now - $_PROG_STEP_START)
    set -l _skip false; set -q _PROG_FINALIZED_SKIP; and test "$_PROG_FINALIZED_SKIP" = true; and set _skip true; _log "PROG_DONE: elapsed_secs=$elapsed skip=$_skip"
    set -q _RY_OUTPUT_BROKEN; and set -g _PROG_PINNED false # stderr consumer gone: skip terminal writes
    test "$_PROG_PINNED" = true; or return 0
    set -g _PROG_PINNED closing # not true: a WINCH must not re-pin, a teardown still resets
    printf '\e[r\e[%d;1H' $_PROG_ROWS >&2; set -g _PROG_PINNED false # DECSTBM homes the cursor: park it on the bar row before unpinning
    if test "$_skip" = true
        set -l pct (math "floor($_PROG_RAN * 100 / $_PROG_TOTAL)"); set -l filled (math "floor($_PROG_RAN * $_PROG_BAR_WIDTH / $_PROG_TOTAL)"); set -l empty (math "$_PROG_BAR_WIDTH - $filled"); set -l bar
        test "$filled" -gt 0; and set bar (string repeat -n $filled -- '█'); test "$empty" -gt 0; and set bar "$bar"(string repeat -n $empty -- '░') # the bar as the last step that ran drew it
        printf '\e[%d;1H\e[K[%s] %3d%% Aborted (%ds)\n' $_PROG_ROWS "$bar" $pct $elapsed >&2
    else
        printf '\e[%d;1H\e[K[%s] 100%% Done (%ds)\n' $_PROG_ROWS (string repeat -n $_PROG_BAR_WIDTH -- '█') $elapsed >&2
    end
end
function _progress_teardown --description "Clear pinned progress bar and reset scroll region (signal/abort path)"
    set -q _RY_OUTPUT_BROKEN; and set -g _PROG_PINNED false # stderr consumer gone: skip terminal writes
    set -q _PROG_PINNED; or return 0
    contains -- "$_PROG_PINNED" true closing; or return 0
    set -g _PROG_PINNED false # unpin before the write: a WINCH now must not re-pin
    printf '\e[r\e[%d;1H\e[K\n' $_PROG_ROWS >&2
end
function _progress_on_winch --on-signal WINCH --description "Re-anchor progress bar on terminal resize"
    set -q _RY_OUTPUT_BROKEN; and return 0 # stderr consumer gone (a write failed)
    set -q _PROG_PINNED; or return 0
    test "$_PROG_PINNED" = true; or return 0
    set -l _new_rows (command tput lines <&2 2>/dev/null) # stdin from the tty, as in _progress_init
    string match -qr '^\d+$' -- "$_new_rows"; or return 0
    if test "$_new_rows" -lt 10; set -g _PROG_ROWS $_new_rows; _progress_teardown; return 0; end # <10 rows: tear down (mirrors init)
    set -l _new_cols (command tput cols <&2 2>/dev/null)
    if string match -qr '^\d+$' -- "$_new_cols"; and test "$_new_cols" -lt 64; set -g _PROG_ROWS $_new_rows; _progress_teardown; return 0; end # <64 cols: tear down (mirrors init)
    set -g _PROG_ROWS $_new_rows
    printf '\e[r\e[%d;1H\e[K\n\e[1;%dr\e[%d;1H' $_PROG_ROWS (math $_PROG_ROWS - 1) (math $_PROG_ROWS - 1) >&2 # reset, clear, re-pin: a shrink strands a saved cursor
    _progress_redraw "$_PROG_STEP_NAME" $_PROG_CUR
end

# ── COMMAND RUNNER: _run HELPERS (STREAM EMIT + REDACTION + TIMEOUT RESOLUTION) ──
function _run_resolve_timeout --description "_run_effective_timeout and _fstab_atomic_replace sub: RY_RUN_TIMEOUT in seconds (0 = off)"
    if not set -q RY_RUN_TIMEOUT; echo $_RY_RUN_TIMEOUT_DEFAULT; return 0; end
    if test -z "$RY_RUN_TIMEOUT"; echo $_RY_RUN_TIMEOUT_DEFAULT; return 0; end
    if string match -qr '^[0-9]+\z' -- "$RY_RUN_TIMEOUT"
        set -l _sig (string replace -r '^0+(?=.)' '' -- "$RY_RUN_TIMEOUT") # leading zeros dropped
        if test (string length -- "$_sig") -gt 10; or test "$_sig" -gt 2147483647 # clamp past 2^31-1 s (68 y); length first: test fails at 2^63, fish math at 2^53
            if not set -q _RY_RUN_TIMEOUT_CLAMPED
                set -g _RY_RUN_TIMEOUT_CLAMPED true
                _warn_loud "RY_RUN_TIMEOUT=$RY_RUN_TIMEOUT exceeds 2147483647 — using 2147483647 s" # install pins QUIET
                _log "RY_RUN_TIMEOUT_CLAMPED: value=$RY_RUN_TIMEOUT — using 2147483647"
            end
            echo 2147483647; return 0
        end
        set -l _t (math "$RY_RUN_TIMEOUT"); echo $_t; return 0
    end
    if not set -q _RY_RUN_TIMEOUT_WARNED
        set -g _RY_RUN_TIMEOUT_WARNED true
        set -l _v (string escape -- "$RY_RUN_TIMEOUT" | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?') # quoted only where needed; C1 and fish 3's code point past U+10FFFF print as ?, a raw byte as \XHH
        _warn_loud "RY_RUN_TIMEOUT=$_v is invalid (expected non-negative integer; 0 to disable) — using default $_RY_RUN_TIMEOUT_DEFAULT s" # install pins QUIET
        _log "RY_RUN_TIMEOUT_INVALID: value=$RY_RUN_TIMEOUT — using default $_RY_RUN_TIMEOUT_DEFAULT"
    end
    echo $_RY_RUN_TIMEOUT_DEFAULT
end
function _run_emit_stream --argument-names label_tag tmpfile ret cap --description "_run sub: Capture stream, log, emit per QUIET/rc"
    test -s "$tmpfile"; or return 0
    set -l _total (command wc -l -- "$tmpfile" 2>/dev/null | string match -rg -- '^\s*(\d+)'); set -l _last_byte (command tail -c1 -- "$tmpfile" 2>/dev/null)
    test -n "$_last_byte"; and string match -qr '^\d+$' -- "$_total"; and set _total (math $_total + 1)
    set -l _captured; set -l _elided; set -l _tail_cap (math "min(100, floor($cap / 2))"); set -l _head_cap (math "max(1, $cap - $_tail_cap)"); set -l _need_tail false # head+tail<=cap, elided>=0 for cap>=1
    string match -qr '^\d+$' -- "$_total"; and test "$_total" -gt "$cap"; and set _need_tail true
    set -l _head_n $cap; test "$_need_tail" = true; and set _head_n $_head_cap
    for _l in (command head -n $_head_n -- "$tmpfile"); test (string length -- "$_l") -gt 2000; and set _l (string sub -l 2000 -- "$_l"); set -a _captured "$_l"; end # 2000-char/line cap for JSONL
    if test "$_need_tail" = true
        set -a _captured "[... "(math $_total - $_head_cap - $_tail_cap)" lines elided ...]"
        for _l in (command tail -n $_tail_cap -- "$tmpfile"); test (string length -- "$_l") -gt 2000; and set _l (string sub -l 2000 -- "$_l"); set -a _captured "$_l"; end
    end
    _log "$label_tag: "(string join -- " | " $_captured)
    test "$_need_tail" = true; and _log "$label_tag""_TRUNCATED: total_lines=$_total head_cap=$_head_cap tail_cap=$_tail_cap"
    if test "$_need_tail" = true # overflow: analysis inlined into JSONL; only reader lines kept
        set -l _bytes (command stat -c '%s' -- "$tmpfile" 2>/dev/null); string match -qr '^\d+$' -- "$_bytes"; or set _bytes 0
        set -l _sha (command sha256sum -- "$tmpfile" 2>/dev/null | string match -rg -- '^(\S+)'); test -n "$_sha"; or set _sha ERR
        set -l _mid_s (math $_head_cap + 1); set -l _mid_e (math $_total - $_tail_cap) # scan elided region only (head/tail already in JSONL)
        set _elided (command awk -v s=$_mid_s -v e=$_mid_e 'NR>e{exit} NR>=s && /^(error: |==> ERROR: |:: .* are in conflict)/ {print substr($0, 1, 2000)}' "$tmpfile" 2>/dev/null) # reader lines from the elided middle
        set -l _hits (command awk -v s=$_mid_s -v e=$_mid_e 'NR>e{exit} NR>=s && tolower($0) ~ /error|fatal|fail|warning|cannot|denied|conflict|corrupt|missing|unable/ {print NR": "$0; c++; if (c==10) exit}' "$tmpfile" 2>/dev/null)
        set -l _hits_capped
        for _h in $_hits; test (string length -- "$_h") -gt 2000; and set _h (string sub -l 2000 -- "$_h"); set -a _hits_capped "$_h"; end
        _log "$label_tag""_OVERFLOW_ANALYSIS: lines=$_total bytes=$_bytes sha256=$_sha elided="(math $_total - $_head_cap - $_tail_cap)" mid_diag_hits="(count $_hits_capped)" kept="(count $_elided)
        test (count $_hits_capped) -gt 0; and _log "$label_tag""_OVERFLOW_DIAG: "(string join -- ' | ' $_hits_capped)
        set -l _kl $_elided; test (count $_elided) -gt 15; and set _kl $_elided[1..10] "[... "(math (count $_elided) - 15)" kept lines elided ...]" $_elided[-5..-1] # first 10, last 5: the QUIET summary reads from the end
        set -q _elided[1]; and _log "$label_tag""_OVERFLOW_KEPT: "(string join -- ' | ' $_kl)
    end
    set -l _cap_all $_captured; set -q _elided[1]; and set _cap_all $_captured[1..(math $_head_cap + 1)] $_elided $_captured[(math $_head_cap + 2)..-1] # file order: kept lines follow the marker
    test "$label_tag" = STDERR; and set -g _RY_RUN_ERR_CAP $_cap_all # callers read it: an rc-0 pacman can still log errors
    test "$label_tag" = STDOUT; and set -g _RY_RUN_OUT_CAP $_cap_all
    if not set -q _RY_OUTPUT_BROKEN
        if test "$QUIET" = false
            printf '%s\n' $_cap_all >&2; or _output_broken
        else if test "$label_tag" = STDERR; and test "$ret" -ne 0
            set -l _show (string match -rie -- '^:: |\b(?:error|fatal|failed|cannot|denied|conflict)|\bexists in\b' $_cap_all)
            test (count $_show) -gt 0; or set _show $_cap_all # error lines come last: pacman --needed opens with warnings
            printf '%s\n' $_show[-5..-1] >&2; or _output_broken
        else if test "$ret" -ne 0 # stdout: pacman --noconfirm prints its package-conflict report there
            set -l _show (string match -r -- '^:: \S+ and \S+ are in conflict(?: \(.*\))?$' $_cap_all)
            if set -q _show[1]; printf '%s\n' $_show[-5..-1] >&2; or _output_broken; end
        end
    end
end
function _run_redact_cmd --description "_run sub: Logged cmd string with its temp-file names redacted"; string replace -ar -- '(/tmp/ry-|/\.ry-install\.|/ry-install\.mki-snap\.|\.ry\.(?:bak|orig)\.(?=\d+\.part\b))[A-Za-z0-9_.-]+' '$1[REDACTED]' (string join -- " " $argv); end # /etc/.ry-install.* and kin: mktemp beside the destination; .ry.bak.<pid>.part and kin: a backup copy's temp name
function _run_effective_timeout --description "_run sub: Resolve timeout; long-running pkg/boot/db ops get a floor, not the short default" # 0 = user disabled
    set -l _t (_run_resolve_timeout); set -l _effective_cmd $argv[1]
    if test "$_effective_cmd" = sudo
        set -l _skip_next false
        for _ec_arg in $argv[2..-1]
            if test "$_skip_next" = true; set _skip_next false; continue; end
            if contains -- "$_ec_arg" -h -u -g -p -C -D -R -T -U --user --group --prompt --close-from --chdir --chroot --command-timeout --other-user --host; set _skip_next true; continue; end # value-taking sudo flags (-h=host): skip flag+value
            string match -q -- '-*' "$_ec_arg"; and continue
            test "$_ec_arg" = env; and continue
            string match -qr -- '^[A-Za-z_][A-Za-z0-9_]*=' "$_ec_arg"; and continue
            set _effective_cmd $_ec_arg; break
        end
    end
    set _effective_cmd (string replace -r -- '.*/' '' "$_effective_cmd") # by name: command -v adds only the directory
    set -g _RY_RUN_TIMEOUT_SIG TERM 10; test "$_effective_cmd" = pacman; and set -g _RY_RUN_TIMEOUT_SIG INT 600 # signal, then seconds to SIGKILL: on INT pacman ends the package or hooks in progress and unlocks db.lck; TERM kills it holding the lock
    if contains -- "$_effective_cmd" pacman mkinitcpio sdboot-manage bootctl paccache updatedb pkgfile
        if test "$_t" -eq 0 2>/dev/null; echo 0; return 0; end # RY_RUN_TIMEOUT=0 opt-out: honor it, emit 0
        if test "$_t" -lt "$_RY_LONGOP_FLOOR" 2>/dev/null # raise a shorter timeout to the long-op floor (0 opt-out kept above)
            _log "TIMEOUT_LONGOP_FLOOR: cmd=$_effective_cmd raising $_t""s → $_RY_LONGOP_FLOOR""s (long-running pkg/boot/db op; short SIGKILL would bypass rollback)"
            set _t $_RY_LONGOP_FLOOR
        end
    end
    echo "$_t"
end

# ── COMMAND RUNNER: _run ENTRY (CAPTURE + TIMEOUT DISPATCH; RC PASSTHROUGH) ──
function _run --description "Execute a command with logging, stdout/stderr capture, and timeout enforcement"
    set -g _RY_RUN_ERR_CAP; set -g _RY_RUN_OUT_CAP; set -g _RY_RUN_TIMED_OUT # per call, before any early return: no reader sees a stale capture
    if test (count $argv) -eq 0; _log "BUG: _run called with no arguments"; return $EXIT_RUN_MISUSE; end
    if string match -q -- '-*' "$argv[1]"; _log "BUG: _run called with dash-prefixed argv[1]='$argv[1]' — refusing to run it"; return $EXIT_RUN_MISUSE; end
    set -l log_cmd (_run_redact_cmd $argv); _log "RUN: $log_cmd"; set -l _run_dir (command mktemp -d -p (_tmp_dir) "ry-run.$fish_pid.XXXXXX" 2>/dev/null)
    _track_tmpfile "$_run_dir"
    if test -z "$_run_dir"; or not test -d "$_run_dir"
        _log "RUN_ABORT: mktemp -d failed for cmd=$log_cmd — refusing to execute without stderr capture"
        _err_cont "_run: cannot allocate a capture directory for stdout/stderr — aborting command" # each caller counts the failed command
        return $EXIT_RUN_TMPFAIL
    end
    set -l stderr_tmp "$_run_dir/stderr"; set -l stdout_tmp "$_run_dir/stdout"; set -l _run_timeout (_run_effective_timeout $argv); set -l _t0 (_progress_now)
    if test "$_run_timeout" -gt 0 2>/dev/null
        command timeout --foreground --signal=$_RY_RUN_TIMEOUT_SIG[1] --kill-after=$_RY_RUN_TIMEOUT_SIG[2] "$_run_timeout" $argv </dev/null >"$stdout_tmp" 2>"$stderr_tmp" # SIGKILL after the grace
    else
        command $argv </dev/null >"$stdout_tmp" 2>"$stderr_tmp"
    end
    set -l ret $status; set -l _t1 (_progress_now); set -l _cap 500; _run_emit_stream STDERR "$stderr_tmp" $ret $_cap; _run_emit_stream STDOUT "$stdout_tmp" $ret $_cap
    _rm_tmp "$_run_dir" false
    if test "$_run_timeout" -gt 0 2>/dev/null; and test -n "$_t0"; and test -n "$_t1"; and test (math $_t1 - $_t0) -ge "$_run_timeout" # monotonic; rc alone misreads a child's own 124 or 137
        if test "$ret" -eq 124
            _log "TIMEOUT_TERM: timeout="$_run_timeout"s sig=$_RY_RUN_TIMEOUT_SIG[1] cmd=$log_cmd"; set -g _RY_RUN_TIMED_OUT $_run_timeout
        else if test "$ret" -eq 137
            _log "TIMEOUT_KILL: timeout="$_run_timeout"s cmd=$log_cmd (SIGKILL after $_RY_RUN_TIMEOUT_SIG[2]""s grace)"; set -g _RY_RUN_TIMED_OUT $_run_timeout
        end
    end
    _log "EXIT: $ret cmd=$log_cmd"; return $ret
end

# ── PREFLIGHT GATES: DEPS + SYSTEMD FLOOR + NETWORK + TIME SYNC + DISK ──
function _ry_check_deps --description "Verify required commands, GNU df --output, and the systemd 250 floor"
    _log "DEPS_CHECK_START"; set -l missing
    for cmd in pacman systemctl mkinitcpio sdboot-manage bootctl findmnt sha256sum timeout mktemp awk grep curl getent id sudo head df mv sync tee stat find cp chmod chown install cat rm date wc tail basename dirname mkdir rmdir touch env sleep cmp ln readlink uname
        command -q $cmd; or set -a missing $cmd
    end
    if test (count $missing) -gt 0; _err "Missing required commands: $missing"; _log "DEPS_CHECK_FAIL: missing=$missing"; return 1; end
    if not command env LC_ALL=C df --output=avail / >/dev/null 2>&1; _err "df(1) lacks --output flag — GNU coreutils required (busybox/uutils not supported)"; _log "DEPS_CHECK_FAIL: df lacks --output"; return 1; end
    _resolve_systemd_ver
    if test -z "$_RY_SYSTEMD_VER"; _err "Cannot determine systemd version (systemctl --version unparsable) — refusing to install (systemd ≥ 250 is a hard requirement)"; _log "DEPS_CHECK_FAIL: systemd version unparsable"; return 1; end
    if test "$_RY_SYSTEMD_VER" -lt 250; _err "systemd $_RY_SYSTEMD_VER < 250 — preflight gate; upgrade systemd before install"; _log "DEPS_CHECK_FAIL: systemd $_RY_SYSTEMD_VER < 250"; return 1; end
    set -l _opt_missing
    for cmd in modinfo pgrep tput ping realpath ip kill; command -q $cmd; or set -a _opt_missing $cmd; end
    test (count $_opt_missing) -gt 0; and _warn_loud "Expected tools not found (from base packages): $_opt_missing"; _log "DEPS_CHECK_OK"; return 0
end
function _ry_check_network --description "Verify network connectivity"
    _log "NET_CHECK_START"; set -l _idx 0; set -l _crc 0
    for _host in archlinux.org cloudflare.com
        set _idx (math $_idx + 1)
        command curl -q -sf -o /dev/null --connect-timeout 3 --max-time 5 "https://$_host" >/dev/null 2>/dev/null; set _crc $status # -q first: no ~/.curlrc options steer the rc checks below
        if test "$_crc" -eq 0
            if test "$_idx" -eq 1
                _ok "Network connectivity: OK"
            else
                _ok "Network connectivity: OK (fallback host)"
            end
            _log "NET_CHECK_OK: $_host"; return 0
        end
        _log "NET_CHECK_HOST_FAIL: host=$_host curl_rc=$_crc"
    end
    if contains -- "$_crc" 58 77 # curl could not load its certificates: no handshake tried
        _err "Network connectivity: curl cannot load its certificates (curl rc=$_crc) — check SSL_CERT_FILE and CURL_CA_BUNDLE, or reinstall ca-certificates"
        set -g _RY_NET_FAIL_EVIDENCE "CA store unreadable (curl rc=$_crc)"; _log "NET_CHECK_FAIL: $_RY_NET_FAIL_EVIDENCE"; return 1
    end
    if contains -- "$_crc" 35 51 60 83 90 91 # TLS failed after connect: clock skew or a TLS proxy
        _err "Network connectivity: TLS handshake or certificate rejected (curl rc=$_crc) — check the clock (timedatectl) or a TLS-intercepting proxy"
        set -g _RY_NET_FAIL_EVIDENCE "TLS rejected (curl rc=$_crc)"; _log "NET_CHECK_FAIL: $_RY_NET_FAIL_EVIDENCE"; return 1
    end
    set -l _icmp_ok false; set -l _icmp_ran false
    if command -q ping
        for _ip in 1.1.1.1 8.8.8.8
            set -l _pe (command env LC_ALL=C ping -4 -c 1 -W 3 "$_ip" 2>&1 >/dev/null); and begin; set _icmp_ok true; break; end # -4: ping reports the refused IPv4 socket, not the IPv6 one ipv6.disable=1 refuses
            string match -qr -- 'socket: (Operation not permitted|Permission denied)' $_pe; or set _icmp_ran true # a socket refusal sent nothing
        end
    end
    if test "$_icmp_ok" = true
        _err "Network connectivity: HTTPS or DNS unreachable (raw-IP ICMP works; check /etc/resolv.conf or 443 egress)"
        set -g _RY_NET_FAIL_EVIDENCE "HTTPS/DNS unreachable (raw-IP ICMP ok)"
    else if test "$_icmp_ran" = false # no probe ran: never report the raw IPs as down
        set -l _why "ping not installed"; command -q ping; and set _why "ping cannot open an ICMP socket"
        _err "Network connectivity: FAILED — cannot reach archlinux.org or cloudflare.com over HTTPS ($_why: raw-IP check skipped)"
        set -g _RY_NET_FAIL_EVIDENCE "2 HTTPS hosts unreachable; raw IPs unprobed"
    else
        _err "Network connectivity: FAILED — cannot reach archlinux.org, cloudflare.com, 1.1.1.1, or 8.8.8.8"
        set -g _RY_NET_FAIL_EVIDENCE "2 HTTPS hosts and 2 raw IPs unreachable"
    end
    _log "NET_CHECK_FAIL: $_RY_NET_FAIL_EVIDENCE"; return 1
end
function _ry_check_time_sync --description "Verify NTP sync (warn-only; no remediation)"
    _log "TIME_SYNC_CHECK_START"
    if not command -q timedatectl; _warn "  Time sync: timedatectl not found — cannot verify (pacman signature checks may fail on a skewed clock)"; _log "TIME_SYNC_CHECK_SKIP: timedatectl absent"; return 1; end
    set -l _synced (command timedatectl show -p NTPSynchronized --value 2>/dev/null | string trim --)
    if test "$_synced" = yes; _ok "  Time sync: NTP synchronized"; _log "TIME_SYNC_CHECK_OK"; return 0; end
    if test -z "$_synced"; _warn "  Time sync: timedatectl query failed (no NTPSynchronized value) — cannot verify (pacman signature checks may fail on a skewed clock)"; _log "TIME_SYNC_CHECK_SKIP: timedatectl show -p NTPSynchronized returned nothing"; return 1; end
    _warn "  Time sync: clock NOT NTP-synchronized (NTPSynchronized=$_synced) — pacman signature checks may fail; enable an NTP client manually (sudo timedatectl set-ntp true)"
    _log "TIME_SYNC_CHECK_UNSYNCED: NTPSynchronized=$_synced"; return 1
end
function _check_avail --argument-names path divisor unit crit warn --description "Compare available bytes at path against crit/warn thresholds (in scaled units)"
    set -l _b (command env LC_ALL=C df --output=avail -B1 -- "$path" 2>/dev/null | command tail -n 1 | string trim --); set -l _v ""
    test -n "$_b"; and string match -qr '^\d+$' -- "$_b"; and set _v (math "floor($_b / $divisor)")
    if test -z "$_v"; or not string match -qr '^\d+$' -- "$_v"
        _log "DISK_CHECK_UNPARSABLE: path=$path raw='$_b'"; _err "Cannot determine disk space for $path (df --output=avail returned unparsable output) — refusing to install"; return 1
    end
    set -l _disp "$_v$unit"; test "$_v" -eq 0; and test "$_b" -gt 0; and set _disp "<1$unit"
    if test "$_v" -lt "$crit"
        _err "Insufficient disk space on $path: $_disp available, need $crit$unit minimum"; return 1
    else if test "$_v" -lt "$warn"
        _warn_loud "Low disk space on $path: $_disp available" # loud: install pins QUIET, and preflight records this gate as WARN
    else
        _ok "Disk space on $path: $_disp available"
    end
    return 0
end
function _ry_check_disk_space --description "Verify sufficient free disk space for installation"
    _log "DISK_CHECK_START"
    if not _check_avail / 1073741824 GiB $ROOT_AVAIL_CRIT $ROOT_AVAIL_WARN; _log "DISK_CHECK_FAIL: /"; return 1; end
    set -l _boot_mnt (command findmnt -no TARGET -T /boot 2>/dev/null | string trim --)[-1] # mount holding /boot: a link resolves
    if test -n "$_boot_mnt"; and test "$_boot_mnt" != /
        if not _check_avail /boot 1048576 MiB $BOOT_SPACE_CRIT $BOOT_SPACE_WARN; _log "DISK_CHECK_FAIL: /boot"; return 1; end
    else
        _info "  /boot is not a separate mount — its free space is covered by the / check"
        _log "DISK_CHECK_BOOT_NOT_SEPARATE: mount holding /boot='$_boot_mnt' (/ or none); skipping dedicated /boot gate"
    end
    _log "DISK_CHECK_OK"; return 0
end

# ── MKINITCPIO HOOK + MODULE VALIDATORS (ORDERING INVARIANTS) ──
function _mkinitcpio_hook_exists --argument-names hook --description "Find a HOOKS entry's build script in an initcpio install dir (0 found, 1 absent, 2 sudo lapsed)"
    test -z "$hook"; and return 1
    for _d in /etc/initcpio/install /usr/lib/initcpio/install; test -f "$_d/$hook"; and return 0; end # this user first: no sudo exec per hook
    sudo -n true 2>/dev/null; or return 2 # lapsed: no verdict either way
    for _d in /etc/initcpio/install /usr/lib/initcpio/install; sudo -n test -f "$_d/$hook" 2>/dev/null; and return 0; end # mkinitcpio reads them as root
    return 1
end
function _vmh_existence_only --description "_ry_validate_mkinitcpio_hooks sub: Existence-only path: one _ok, _warn, or _fail row per hook"
    set -l errors 0
    for hook in $argv
        test -z "$hook"; and continue
        _mkinitcpio_hook_exists "$hook"; set -l _he $status
        if test "$_he" -eq 0
            _ok "  $hook: exists"
        else if test "$_he" -eq 2
            _warn "  $hook: cannot check (sudo cache lapsed)"; set errors (math $errors + 1)
        else
            _fail "  $hook: NOT FOUND"; set errors (math $errors + 1)
        end
    end
    test "$errors" -eq 0
end
function _vmh_order_checks --description "_ry_validate_mkinitcpio_hooks sub: Hook ordering"
    set -l hooks $argv; set -l errors 0
    if test (count $hooks) -eq 0; echo 0; return 0; end
    if test "$hooks[1]" != base; _err "mkinitcpio hook order: 'base' must be first (found: $hooks[1])"; set errors (math $errors + 1); end
    set -l _seen_hooks
    for hook in $hooks
        if contains -- "$hook" $_seen_hooks
            _err "Duplicate mkinitcpio hook: $hook"; set errors (math $errors + 1)
        else
            set -a _seen_hooks "$hook"
        end
    end
    set -l order_checks "systemd:autodetect" "autodetect:microcode" "autodetect:modconf" "systemd:sd-vconsole" "systemd:keyboard" "keyboard:sd-vconsole" "modconf:kms" "block:filesystems" # pair BEFORE:AFTER
    for check in $order_checks
        set -l _sp (string split ':' -- "$check"); set -l hook_before $_sp[1]; set -l hook_after $_sp[2]; set -l idx_a 0; set -l idx_b 0
        for i in (command seq (count $hooks)); test "$hooks[$i]" = "$hook_before"; and set idx_a $i; test "$hooks[$i]" = "$hook_after"; and set idx_b $i; end
        if test "$idx_a" -gt 0; and test "$idx_b" -gt 0; and test "$idx_a" -ge "$idx_b"; _err "mkinitcpio hook order: '$hook_before' must come before '$hook_after'"; set errors (math $errors + 1); end
    end
    set -l _fsck_idx 0 # fsck must be last
    for i in (command seq (count $hooks)); test "$hooks[$i]" = fsck; and set _fsck_idx $i; and break; end
    if test "$_fsck_idx" -gt 0; and test "$_fsck_idx" -ne (count $hooks); _err "mkinitcpio hook order: 'fsck' must be last (found at position $_fsck_idx of "(count $hooks)")"; set errors (math $errors + 1); end
    echo $errors
end
function _ry_validate_mkinitcpio_hooks --description "Validate mkinitcpio HOOKS ordering and presence"
    set -l existence_only false; set -l hooks
    if test (count $argv) -gt 0; and test "$argv[1]" = --existence-only
        set existence_only true; set hooks $argv[2..-1]
    else
        set hooks $MKINITCPIO_HOOKS
    end
    if test "$existence_only" = true; _vmh_existence_only $hooks; return $status; end
    set -l errors 0
    for hook in $hooks
        _mkinitcpio_hook_exists "$hook"; set -l _he $status; test "$_he" -eq 0; and continue
        set errors (math $errors + 1); if test "$_he" -eq 2; _err "Cannot check mkinitcpio hook (sudo cache lapsed): $hook"; else; _err "Invalid mkinitcpio hook: $hook"; end
    end
    set -l _order_errs (_vmh_order_checks $hooks); string match -qr '^\d+$' -- "$_order_errs"; or set _order_errs 0; set errors (math $errors + $_order_errs)
    test "$errors" -eq 0
end
function _ry_validate_mkinitcpio_modules --description "Validate mkinitcpio MODULES entries against every installed kernel"
    if not command -q modinfo; _warn_loud_cont "  mkinitcpio MODULES: modinfo not found — module presence not verified"; _log "MKINITCPIO_MODULES_SKIP: modinfo absent"; return 0; end # the dependency gate counted it
    set -l _kvers # mkinitcpio -P builds the installed kernels, not the running one
    for _pb in /usr/lib/modules/*/pkgbase; set -a _kvers (command basename -- (command dirname -- "$_pb")); end
    set -l _errors 0
    for mod in $MKINITCPIO_MODULES
        set -l _miss
        if test (count $_kvers) -eq 0
            command modinfo -- "$mod" >/dev/null 2>&1; or set _miss "running kernel"
        else
            for _kv in $_kvers; command modinfo -k "$_kv" -- "$mod" >/dev/null 2>&1; or set -a _miss "$_kv"; end
        end
        test (count $_miss) -eq 0; and continue
        if test "$mod" = amdgpu
            _err "Required module not found: amdgpu for $_miss (gfx1151 KMS depends on it) — refusing to deploy"; set _errors (math $_errors + 1)
        else
            _warn_loud "Module may not exist: $mod for $_miss (continuing anyway)" # loud: install pins QUIET
        end
    end
    test "$_errors" -eq 0
end

# ── CONFIG-FORMAT VALIDATORS (KV, KPARAM, SYSCTL, INI) ──
function _grep_kv --argument-names dst --description "Validate kv pairs (loader.conf space-sep; sdboot-manage.conf eq-sep)"
    test (count $argv) -lt 2; and _log "BUG: _grep_kv called without content (dst=$dst)"; and return 2
    set -l content $argv[2..-1]; set -l keys; set -l sep
    switch "$dst"
        case '*/loader.conf'
            set keys default timeout console-mode editor; set sep ' '
        case '*/sdboot-manage.conf'
            set keys LINUX_OPTIONS LINUX_FALLBACK_OPTIONS DEFAULT_ENTRY REMOVE_EXISTING OVERWRITE_EXISTING REMOVE_OBSOLETE; set sep '='
        case '*'
            _log "BUG: _grep_kv called for unsupported dst=$dst"; return 2
    end
    set -l _sep_re (string escape --style=regex -- "$sep"); set -l _missing_keys
    for key in $keys
        set -l _key_re (string escape --style=regex -- "$key"); string match -qr -- "^$_key_re$_sep_re" $content; or set -a _missing_keys "$key"
    end
    for key in $_missing_keys; _fail "  $dst: missing key '$key'"; end
    test (count $_missing_keys) -eq 0
end
function _grep_kparam --argument-names dst --description "Validate cmdline has root=UUID, rw, all KERNEL_PARAMS"
    test (count $argv) -lt 2; and _log "BUG: _grep_kparam called without content (dst=$dst)"; and return 2
    set -l _missing_toks; string match -qr -- '(^|\s)root=UUID=' $argv[2..-1]; or set -a _missing_toks "root=UUID="
    string match -qr -- '(^|\s)rw(\s|$)' $argv[2..-1]; or set -a _missing_toks rw
    for _kp in $KERNEL_PARAMS
        set -l _kp_re (string escape --style=regex -- "$_kp"); string match -qr -- "(^|\s)$_kp_re(\s|\$)" $argv[2..-1]; or set -a _missing_toks "$_kp"
    end
    for _tok in $_missing_toks; _fail "  $dst: missing required token '$_tok'"; end
    test (count $_missing_toks) -eq 0
end
function _grep_sysctl_kv --argument-names dst --description "Validate sysctl.d has ≥1 'key = value' line"
    test (count $argv) -lt 2; and _log "BUG: _grep_sysctl_kv called without content (dst=$dst)"; and return 2
    string match -qr '^[a-zA-Z._0-9-]+\s*=\s*\S' -- $argv[2..-1]; or begin
        _fail "  $dst: no 'key = value' lines found"; return 1
    end
    return 0
end
function _grep_ini_header --argument-names dst --description "Validate ≥1 [Section] header present"
    test (count $argv) -lt 2; and _log "BUG: _grep_ini_header called without content (dst=$dst)"; and return 2
    string match -qr '^\[[^]]+\]$' -- $argv[2..-1]; or begin
        _fail "  $dst: no [Section] header found"; return 1
    end
    return 0
end

# ── CONFIG-FORMAT VALIDATORS: ENTRY GREPS (MODPROBE → WIREPLUMBER) ──
function _grep_modprobe_entry --argument-names dst --description "Validate modprobe.d content: comment-only ok, else every non-comment line is a directive"
    test (count $argv) -lt 2; and _log "BUG: _grep_modprobe_entry called without content (dst=$dst)"; and return 2
    for _line in $argv[2..-1]
        string match -qr '^[[:space:]]*(#|$)' -- "$_line"; and continue # comment or blank ok
        string match -qr '^[[:space:]]*(options|blacklist|install|remove|alias|softdep)[[:space:]]+\S' -- "$_line"; or begin
            _fail "  $dst: non-directive line (expected options/blacklist/install/remove/alias/softdep): $_line"; return 1
        end
    end
    return 0
end
function _grep_regdomain_entry --argument-names dst --description "Validate a COUNTRY=<ISO-3166 alpha-2> line (/etc/iw-regdomain; # comments allowed)"
    test (count $argv) -lt 2; and _log "BUG: _grep_regdomain_entry called without content (dst=$dst)"; and return 2
    string match -qr '^[[:space:]]*COUNTRY=[A-Z][A-Z][[:space:]]*$' -- $argv[2..-1]; or begin
        _fail "  $dst: no COUNTRY=<ISO-3166 alpha-2> line found"; return 1
    end
    return 0
end
function _grep_udev_entry --argument-names dst --description "Validate ≥1 udev rule line (KEY{...}op match/assignment, # comments allowed)"
    test (count $argv) -lt 2; and _log "BUG: _grep_udev_entry called without content (dst=$dst)"; and return 2
    string match -qr '^[[:space:]]*[A-Z][A-Z_]*(\{[^}]*\})?[[:space:]]*(==|!=|\+=|:=|=)' -- $argv[2..-1]; or begin
        _fail "  $dst: no udev rule directive (KEY[{attr}]op\"val\") found"; return 1
    end
    return 0
end
function _grep_nft_entry --argument-names dst --description "Validate nftables ruleset skeleton (table + chain); loaded via nft -f, not INI" # nft has no [Section]
    test (count $argv) -lt 2; and _log "BUG: _grep_nft_entry called without content (dst=$dst)"; and return 2
    string match -qr '^[[:space:]]*table[[:space:]]+\S' -- $argv[2..-1]; or begin
        _fail "  $dst: no nftables 'table <family> <name>' declaration found"; return 1
    end
    string match -qr '^[[:space:]]*chain[[:space:]]+\S' -- $argv[2..-1]; or begin
        _fail "  $dst: no nftables 'chain' declaration found"; return 1
    end
    return 0
end
function _grep_envd_entry --argument-names dst --description "Validate ≥1 KEY=value line (environment.d)"
    test (count $argv) -lt 2; and _log "BUG: _grep_envd_entry called without content (dst=$dst)"; and return 2
    string match -qr '^[A-Za-z_][A-Za-z0-9_]*=\S' -- $argv[2..-1]; or begin
        _fail "  $dst: no KEY=value line found"; return 1
    end
    return 0
end
function _grep_cpupower_entry --argument-names dst --description "Validate a GOVERNOR='<name>' line (cpupower-service.conf)"
    test (count $argv) -lt 2; and _log "BUG: _grep_cpupower_entry called without content (dst=$dst)"; and return 2
    string match -qr -- "^GOVERNOR='[a-z][a-z0-9_-]*'\$" $argv[2..-1]; or begin
        _fail "  $dst: no GOVERNOR='<name>' line found"; return 1
    end
    return 0
end
function _grep_mangohud_entry --argument-names dst --description "Validate ≥1 MangoHud directive line (bareword token or key=value; # comments allowed)"
    test (count $argv) -lt 2; and _log "BUG: _grep_mangohud_entry called without content (dst=$dst)"; and return 2
    string match -qr '^[a-z][a-z0-9_]*(=\S+)?[[:space:]]*$' -- $argv[2..-1]; or begin
        _fail "  $dst: no MangoHud directive (bareword or key=value) found"; return 1
    end
    return 0
end
function _grep_wireplumber_entry --argument-names dst --description "Validate a monitor.bluez.properties block that sets bluez5.roles (WirePlumber SPA-JSON)"
    test (count $argv) -lt 2; and _log "BUG: _grep_wireplumber_entry called without content (dst=$dst)"; and return 2
    string match -qr '^monitor\.bluez\.properties = \{$' -- $argv[2..-1]; or begin
        _fail "  $dst: no monitor.bluez.properties block found"; return 1
    end
    string match -qr '^  bluez5\.roles = \[( [a-z0-9_]+)+ \]$' -- $argv[2..-1]; or begin
        _fail "  $dst: no bluez5.roles = [ <role> ... ] line found"; return 1
    end
    return 0
end

# ── CONFIG-FORMAT VALIDATORS: DISPATCH + ORCHESTRATOR ──
function _rvc_dispatch --argument-names dst --description "Validate single embedded content by format family"
    set -l _content $argv[2..-1]
    switch "$dst" # user files by suffix first; system arms anchored (HOME varies)
        case '*/.config/environment.d/10-environment.conf'
            _grep_envd_entry "$dst" $_content
        case '*/.config/MangoHud/MangoHud.conf'
            _grep_mangohud_entry "$dst" $_content
        case '*/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf'
            _grep_wireplumber_entry "$dst" $_content
        case /boot/loader/loader.conf /etc/sdboot-manage.conf
            _grep_kv "$dst" $_content
        case /etc/kernel/cmdline
            _grep_kparam "$dst" $_content
        case '/etc/sysctl.d/*'
            _grep_sysctl_kv "$dst" $_content
        case '/etc/modprobe.d/*'
            _grep_modprobe_entry "$dst" $_content
        case /etc/iw-regdomain
            _grep_regdomain_entry "$dst" $_content
        case '/etc/udev/rules.d/*'
            _grep_udev_entry "$dst" $_content
        case /etc/nftables.conf
            _grep_nft_entry "$dst" $_content
        case /etc/default/cpupower-service.conf
            _grep_cpupower_entry "$dst" $_content
        case /etc/mkinitcpio.conf
            test (count $_content) -eq 0; and _log "BUG: _rvc_dispatch called without content (dst=$dst)"; and return 2
            string match -qr '^MODULES=\(' -- $_content; or begin; _fail "  $dst: no MODULES=() line"; return 1; end
            string match -qr '^HOOKS=\(' -- $_content; or begin; _fail "  $dst: no HOOKS=() line"; return 1; end
            string match -qr '^COMPRESSION="' -- $_content; or begin; _fail "  $dst: no COMPRESSION= line"; return 1; end
            return 0
        case '*'
            _grep_ini_header "$dst" $_content
    end
end
function _ry_validate_configs --description "Run all embedded config validators"
    _log "CONFIG_CHECK_START"; _info "Validating configuration syntax..."
    set -l _bad; set -l _f0 $VERIFY_FAIL # each failed check counts its own line
    _ry_validate_mkinitcpio_hooks; or set -a _bad MKINITCPIO_HOOKS; _ry_validate_mkinitcpio_modules; or set -a _bad MKINITCPIO_MODULES
    for dst in $SYSTEM_DESTINATIONS $USER_DESTINATIONS
        set -l fn (_content_fn_for "$dst")
        if not functions -q $fn; _fail "  $dst: content generator '$fn' not found"; set -a _bad "$dst"; continue; end
        set -l content ($fn)
        if test "$status" -ne 0; _fail "  $dst: content generator failed"; set -a _bad "$dst"; continue; end
        _rvc_dispatch "$dst" $content; or set -a _bad "$dst"
    end
    set -l errors (count $_bad) # preflight prints this recap, not the QUIET rows
    if test "$errors" -gt 0; _err_recap $_f0 "Validation failed in $errors check(s): "(string join -- ', ' $_bad); _log "CONFIG_CHECK_FAIL: errors=$errors"; return $EXIT_PREFLIGHT; end
    _ok "All configurations validated"; _log "CONFIG_CHECK_OK"; return 0
end

# ── ATOMIC FILE INSTALL: RENDER → SYMLINK CHECK → CHMOD → MV -T; BYTES, MODE/OWNER REPAIR ──
function _ry_content_bytes --argument-names dst --description "Raw bytes of embedded content" # pipestatus[1]=gen rc
    set -l _content (_ry_get_file_content "$dst" 2>/dev/null | string collect --no-trim-newlines --allow-empty); set -l _ps $pipestatus
    test "$_ps[1]" -ne 0; and return "$_ps[1]"
    printf '%s' "$_content"
end
function _awf_render_to_tmp --argument-names dst tmpfile use_sudo --description "_atomic_write_file sub: Pipe content generator into tee"
    set -l _tee_err (_mktemp_or_null -p (_tmp_dir) "ry-tee-err.$fish_pid.XXXXXX"); _track_tmpfile "$_tee_err"
    _ry_get_file_content "$dst" | _as $use_sudo tee -- "$tmpfile" >/dev/null 2>"$_tee_err"; set -l _ps $pipestatus
    if test "$_ps[1]" -ne 0
        switch "$_ps[1]"
            case $EXIT_GEN_NOFN
                _err "Not a managed destination: $dst"
            case $EXIT_GEN_NOUUID
                _err "Content generator missing prerequisite global _ROOT_UUID: $dst"
            case $EXIT_GEN_SYSCTL
                if set -q _RY_SYSCTL_BAD_ENTRIES; and test (count $_RY_SYSCTL_BAD_ENTRIES) -gt 0
                    _err "Content generator assertion failed (output count mismatch): $dst — malformed entries: "(string escape -- $_RY_SYSCTL_BAD_ENTRIES | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' | string join ', ')
                else
                    _err "Content generator assertion failed (output count mismatch): $dst"
                end
            case $EXIT_GEN_ENVD
                if set -q _RY_ENVD_BAD_ENTRIES; and test (count $_RY_ENVD_BAD_ENTRIES) -gt 0
                    _err "Content generator assertion failed (output count mismatch): $dst — malformed entries: "(string escape -- $_RY_ENVD_BAD_ENTRIES | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' | string join ', ')
                else
                    _err "Content generator assertion failed (output count mismatch): $dst"
                end
            case '*'
                _err "Content generator failed for $dst (rc=$_ps[1])"
        end
        _rm_tmp "$_tee_err" false; return 1
    end
    if test "$_ps[2]" -eq "$EXIT_AS_MISUSE"
        _fail "→ $dst (BUG: _as called with non-bool use_sudo='$use_sudo' in render pipe)"; _rm_tmp "$_tee_err" false; return 1
    end
    if test "$_ps[2]" -ne 0
        set -l _tee_msg ""; test -n "$_tee_err"; and test -s "$_tee_err"; and set _tee_msg " tee_err="(command head -n 1 -- "$_tee_err" | string trim --)
        set -l _why ""; string match -q -- ' tee_err=sudo: *' "$_tee_msg"; and not sudo -n true 2>/dev/null; and begin; set _why " — sudo cache lapsed"; set _tee_msg ""; end # sudo refused the tee
        _fail "→ $dst (write to temp failed$_why)$_tee_msg"; _rm_tmp "$_tee_err" false; return 1
    end
    _rm_tmp "$_tee_err" false; return 0
end
function _awf_symlink_check --argument-names dst tmpfile use_sudo --description "_atomic_write_file sub: Probe tmpfile for post-write symlink swap"
    _is_symlink "$tmpfile" $use_sudo; set -l _sym_rc $status
    if test "$_sym_rc" -eq 0; _fail "→ $dst (temp file replaced with a symlink during write — aborting)"; return 1; end
    test "$_sym_rc" -eq 2; and _fail "→ $dst (sudo cache lapsed during post-write symlink check — aborting)"; and return 1
    return 0
end
function _ry_mode_drift --argument-names dst use_sudo perms --description "Emit the current mode when it differs from the managed contract, else nothing"
    string match -q '/boot/*' -- "$dst"; and return 1 # vfat synthesizes modes from mount options
    _is_symlink "$dst" $use_sudo; test $status -ne 1; and return 1 # a link (or a lapsed probe): its own mode is moot
    set -l _cur (_as $use_sudo stat -c '%a' -- "$dst" 2>/dev/null | string trim --); test -z "$_cur"; and return 1
    test "$_cur" = (string replace -r '^0+(?=.)' '' -- "$perms"); and return 1
    printf '%s' (string pad -w 4 -c 0 -- "$_cur") # 0644 form, as the contract
end
function _ry_owner_drift --argument-names dst --description "Emit a system dst's owner when it is not root:root, else nothing"
    string match -q '/boot/*' -- "$dst"; and return 1 # vfat synthesizes owners from mount options
    _is_symlink "$dst" true; test $status -ne 1; and return 1 # a link (or a lapsed probe): its owner is moot
    set -l _ow (sudo -n stat -c '%U:%G' -- "$dst" 2>/dev/null | string trim --); test -n "$_ow"; and test "$_ow" != root:root; or return 1
    printf '%s' "$_ow"
end
function _ry_mode_repair --argument-names dst use_sudo perms --description "_ry_install_file sub: Restore the managed mode and root owner after content-unchanged drift"
    set -l cur (_ry_mode_drift "$dst" "$use_sudo" "$perms") # read before any chown: it clears setuid/setgid
    set -l _ow; test "$use_sudo" = true; and set _ow (_ry_owner_drift "$dst")
    test "$use_sudo" = true; and not string match -q '/boot/*' -- "$dst"; and test -z "$cur$_ow"; and not sudo -n true 2>/dev/null; and begin; _log "MODE_DRIFT_UNPROBED: dst=$dst (sudo lapse: mode and owner unread)"; return 0; end # the next sudo step reports it
    if test -n "$_ow"
        if _run sudo -n chown -h root:root -- "$dst"
            _warn "  $dst: owner $_ow repaired to root:root (content unchanged)"; _log "OWNER_DRIFT_REPAIRED: dst=$dst from=$_ow"
        else
            set -l _why "chown failed"; set -l _key OWNER_DRIFT_REPAIR_FAIL
            _sudo_refused; and begin; set _why "chown not run (sudo cache lapsed)"; set _key OWNER_DRIFT_REPAIR_LAPSE; end # sudo refused it
            _warn_loud "  $dst: owner $_ow is not root:root and $_why — repair by hand"; _log "$_key: dst=$dst from=$_ow"
        end
    end
    test -z "$cur"; and return 0
    set -l _sp; test "$use_sudo" = true; and set _sp sudo -n
    if _run $_sp chmod -- $perms "$dst"
        _warn "  $dst: mode $cur repaired to $perms (content unchanged)"; _log "MODE_DRIFT_REPAIRED: dst=$dst from=$cur to=$perms"
    else
        set -l _why "chmod failed"; set -l _key MODE_DRIFT_REPAIR_FAIL
        _sudo_refused; and begin; set _why "chmod not run (sudo cache lapsed)"; set _key MODE_DRIFT_REPAIR_LAPSE; end # sudo refused it
        _warn_loud "  $dst: mode $cur differs from $perms and $_why — repair by hand"; _log "$_key: dst=$dst from=$cur to=$perms"
    end
end
function _awf_finalize_mv --argument-names dst tmpfile use_sudo perms --description "_atomic_write_file sub: Run chmod + sudo cache check + flush + atomic mv + directory flush"
    set -l _sp; test "$use_sudo" = true; and set _sp sudo -n
    if not _run $_sp chmod -- $perms "$tmpfile"
        set -l _why ""; _sudo_refused; and set _why " — sudo cache lapsed" # sudo refused it
        _fail "→ $dst (chmod failed$_why)"; return 1
    end
    if test "$use_sudo" = true; and not sudo -n true 2>/dev/null; _fail "→ $dst (sudo cache lapsed before atomic mv — aborting)"; return 1; end
    if not _run $_sp sync -- "$tmpfile" # the bytes on disk before the rename names them: vfat ($BOOT) keeps no journal
        set -l _why ""; _sudo_refused; and set _why " — sudo cache lapsed" # sudo refused it
        _fail "→ $dst (flush before the atomic move failed$_why)"; return 1
    end
    if not _run $_sp mv -T -- "$tmpfile" "$dst"
        set -l _why ""; _sudo_refused; and set _why " — sudo cache lapsed" # sudo refused it
        _fail "→ $dst (atomic move failed$_why)"; return 1
    end
    _run $_sp sync -- (command dirname -- "$dst"); or _log "FSYNC_DIR_FAIL: $dst" # the rename itself on disk; the file is in place either way
    return 0
end

# ── ATOMIC FILE INSTALL: BACKUP + POST-WRITE VERIFY/RESTORE + CONTENT PREVALIDATE ──
function _awf_copy_whole --argument-names use_sudo src dst --description "_awf_make_backup sub: Copy src to dst whole or not at all (a temp name, then a rename)"
    set -l _sp; test "$use_sudo" = true; and set _sp sudo -n
    set -l _tmp "$dst.$fish_pid.part"; _track_tmpfile "$_tmp" # a signal between the copy and the rename: the sweep removes it
    if _run $_sp cp -p -T --remove-destination -- "$src" "$_tmp"; and _run $_sp sync -- "$_tmp"; and _run $_sp mv -T -- "$_tmp" "$dst" # -T + unlink + O_EXCL create, flush, then rename(2): never writes through a symlink or leaves a cut-short copy
        _untrack_tmpfile "$_tmp"; _run $_sp sync -- (command dirname -- "$dst"); or _log "FSYNC_DIR_FAIL: $dst"; return 0 # a write-once .ry.orig a crash emptied would stay empty
    end
    _rm_tmp "$_tmp" $use_sudo; return 1 # dst keeps what it held: an older copy outlives a failed one
end
function _awf_mark_absent --argument-names dst use_sudo --description "_awf_make_backup sub: Record once that dst did not exist before ry-install first wrote it"
    set -l _bak (_ry_bak_path "$dst"); set -l _base (string replace -r -- '\.ry\.bak$' '' "$_bak")
    for _c in "$_bak" "$_base.ry.orig" "$_base.ry.absent" "$dst$_RY_BACKUP_SUFFIX" "$dst.ry.orig" # any copy at all: the file existed before
        _as $use_sudo test -e "$_c" 2>/dev/null; and return 0
    end
    test -d "$_RY_BACKUP_DIR"; or command mkdir -m 0700 -- "$_RY_BACKUP_DIR" 2>/dev/null; or _log "BACKUP_DIR_MKDIR_FAIL: $_RY_BACKUP_DIR"
    if command touch -- "$_base.ry.absent" 2>/dev/null
        _log "BACKUP_ABSENT_MARKED: $dst did not exist before ry-install → $_base.ry.absent"
    else
        _warn_loud "  $dst: .ry.absent marker failed — a later rewrite's .ry.orig holds ry-install's own content, so remove $dst on uninstall"; _log "BACKUP_ABSENT_FAIL: $_base.ry.absent" # loud: install pins QUIET
    end
end
function _awf_make_backup --argument-names dst use_sudo --description "_atomic_write_file and _fstab_atomic_replace sub: Create the .ry.bak copy before overwrite"
    set -l _bak (_ry_bak_path "$dst"); set -g _RY_BACKUP_LAST "" # the .ry.bak this call wrote: restore trusts only that one
    if test "$use_sudo" = true
        if not sudo -n test -f "$dst" 2>/dev/null
            sudo -n true 2>/dev/null; and begin; _awf_mark_absent "$dst" $use_sudo; return 0; end # absent: nothing to back up, but the uninstall must know
            _warn "  $dst: backup skipped — existence probe inconclusive (sudo cache lapsed)"; _log "BACKUP_SKIP_SUDO_LAPSE: dst=$dst probe=existence"; return 0
        end
    else
        test -f "$dst"; or begin; _awf_mark_absent "$dst" $use_sudo; return 0; end
    end
    _is_symlink "$_bak" $use_sudo; set -l _bak_sym_rc $status
    if test "$_bak_sym_rc" -eq 2 # sudo lapse: skip backup vs cp through possible symlink
        _warn "  $dst: backup skipped — symlink probe on $_bak inconclusive (sudo cache lapsed)"; _log "BACKUP_SKIP_SUDO_LAPSE: dst=$dst probe=symlink bak=$_bak"
        return 0
    end
    if test "$_bak_sym_rc" -eq 0 # never cp through a pre-existing symlink at the backup path
        _as $use_sudo rm -f -- "$_bak" 2>/dev/null; and _log "BACKUP_SYMLINK_REMOVED: $_bak"
    end
    test -d "$_RY_BACKUP_DIR"; or command mkdir -m 0700 -- "$_RY_BACKUP_DIR" 2>/dev/null; or _log "BACKUP_DIR_MKDIR_FAIL: $_RY_BACKUP_DIR" # made on first use: no early exit has one to remove
    set -l _orig (string replace -r -- '\.ry\.bak$' .ry.orig "$_bak"); set -l _orig_lost false; set -l _keep_bak false # write-once: the oldest copy there is, the one the uninstall restores
    if not _as $use_sudo test -e "$_orig" 2>/dev/null; and not _as $use_sudo test -e (string replace -r -- '\.ry\.orig$' .ry.absent "$_orig") 2>/dev/null # a marked file had no original
        set -l _from "$dst"
        for _c in "$_bak" "$dst$_RY_BACKUP_SUFFIX" "$dst.ry.orig" # newest to oldest, the oldest wins: .ry.bak, and the copies beside the file from before 7.174.0 and 7.176.0
            _as $use_sudo test -f "$_c" -a -s "$_c" 2>/dev/null; and not _as $use_sudo test -L "$_c" 2>/dev/null; and set _from "$_c" # an empty or cut-short copy never seeds it
        end
        if _awf_copy_whole $use_sudo "$_from" "$_orig"
            _log "BACKUP_ORIG_CREATED: $_from → $_orig"
        else
            _log "BACKUP_ORIG_FAIL: $_from → $_orig (the next rewrite retries)"; test "$_from" = "$dst"; and set _orig_lost true # no older copy: dst holds the only original
            test "$_from" = "$_bak"; and set _keep_bak true # the retry's source: rewriting that .ry.bak now would lose the oldest copy
        end
    end
    if test "$_keep_bak" = true
        _warn_loud "  $dst: .ry.orig copy from $_bak failed — that .ry.bak, the oldest copy there is, is kept for the retry, so this rewrite has no .ry.bak of the current file"; _log "BACKUP_KEPT: $_bak (.ry.orig seed failed; the next rewrite retries)" # loud: install pins QUIET
    else if _awf_copy_whole $use_sudo "$dst" "$_bak"
        _log "BACKUP_CREATED: $dst → $_bak"; set -g _RY_BACKUP_LAST "$_bak"
    else
        set -l _why failed; set -l _key BACKUP_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key BACKUP_LAPSE; end # sudo refused it
        _warn_loud "  $dst: backup to $_bak $_why — proceeding (atomic write still protects the original on write failure)"; _log "$_key: $dst → $_bak" # loud: install pins QUIET; the deploy and fstab rows read PASS
        test "$_key" = BACKUP_FAIL; and test "$_orig_lost" = true; and _warn_loud_cont "  $dst: its .ry.orig failed too — no copy of the original remains, and a later rewrite's .ry.orig holds ry-install's own content" # a lapse fails the move as well
    end
    return 0
end
function _awf_postwrite_verify_restore --argument-names dst use_sudo --description "_atomic_write_file sub: Re-read installed bytes vs expected; restore .ry.bak on mismatch"
    set -l _bak (_ry_bak_path "$dst"); set -l _expected (_ry_content_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _gen_ps $pipestatus
    if test "$_gen_ps[1]" -ne 0; _warn "  $dst: post-write verify skipped (content generator re-run rc=$_gen_ps[1])"; _log "POSTWRITE_VERIFY_SKIP: dst=$dst reason=gen_rerun rc=$_gen_ps[1]"; return 0; end
    set -l _actual (_installed_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _ib_ps $pipestatus
    if test "$_ib_ps[1]" -eq 2; _warn "  $dst: post-write verify skipped (sudo cache lapsed during the read-back)"; _log "POSTWRITE_VERIFY_SKIP: dst=$dst reason=read_lapse rc=2"; return 0; end # rc 1, unreadable with sudo valid: fails below
    test "$_expected" = "$_actual"; and _installed_size_is "$dst" "$_expected"; and return 0 # size: fish strings stop at NUL
    if test "$_expected" = "$_actual"; and test "$use_sudo" = true; and not sudo -n true 2>/dev/null # text equal, size unprobed: no verdict
        _warn "  $dst: post-write verify skipped (sudo cache lapsed during the size probe)"; _log "POSTWRITE_VERIFY_SKIP: dst=$dst reason=size_lapse"; return 0
    end
    test "$MODE" = install; and begin; set -g _RY_BOOT_TAINTED true; _boot_refuse_mark; end # pending before any [FAIL]: each one forks
    set -l _why content; set -l _szk ""; set -l _fm "mismatch — installed bytes differ from expected"; test "$_ib_ps[1]" -eq 1; and set _why unreadable; and set _fm "failed — the installed file cannot be read back"
    _fail "→ $dst (post-write verification $_fm)"
    if test "$_expected" = "$_actual" # text equal: bytes after a NUL
        set _why size; set -l _sz (_as $use_sudo stat -L -c '%s' -- "$dst" 2>/dev/null); test -n "$_sz"; and set _szk " expected_bytes="(printf '%s' "$_expected" | command wc -c | string trim --)" actual_bytes=$_sz"
    end
    set -l _esha (printf '%s' "$_expected" | command sha256sum 2>/dev/null | string match -rg -- '^(\S+)'; or echo ERR); set -l _ask "" # no digest reads ERR, as in ry-verify
    test "$_why" = unreadable; or set _ask " actual_content_sha="(printf '%s' "$_actual" | command sha256sum 2>/dev/null | string match -rg -- '^(\S+)'; or echo ERR) # unreadable: no bytes to hash
    _log "POSTWRITE_VERIFY_FAIL: dst=$dst reason=$_why expected_content_sha=$_esha$_ask$_szk" # field names as ry-verify's VERIFY_STATIC_MISMATCH
    set -l _has_bak false
    if test "$_RY_BACKUP_LAST" != "$_bak" # an older run's .ry.bak would roll back past this run's start
        _as $use_sudo test -f "$_bak" 2>/dev/null; and _log "POSTWRITE_RESTORE_STALE: dst=$dst — $_bak was not written this run; not restoring it"
    else if test "$use_sudo" = true
        sudo -n test -f "$_bak" 2>/dev/null; and set _has_bak true; or sudo -n true 2>/dev/null; or set _has_bak lapsed
    else
        test -f "$_bak"; and set _has_bak true
    end
    if test "$_has_bak" = lapsed; _err_cont "  $dst: backup probe inconclusive (sudo cache lapsed) — restore by hand: sudo cp -- "(string join ' ' -- (string escape -- "$_bak" "$dst")); _log "POSTWRITE_RESTORE_SUDO_LAPSE: dst=$dst bak=$_bak"; return 1; end # the mismatch FAIL counted
    if test "$_has_bak" = false; _err_cont "  $dst: no backup from this run ($_bak) to restore"; _log "POSTWRITE_RESTORE_NOBAK: dst=$dst"; return 1; end # the mismatch FAIL counted
    set -l _spr; test "$use_sudo" = true; and set _spr sudo -n
    set -l _rt (_as $use_sudo mktemp -p (command dirname -- "$dst") .ry-install.XXXXXX 2>/dev/null); _track_tmpfile "$_rt" # dst's dir: the mv is a rename
    if test -n "$_rt"; and _run $_spr cp -p -T --remove-destination -- "$_bak" "$_rt"; and _run $_spr sync -- "$_rt"; and _run $_spr mv -T -- "$_rt" "$dst"
        _untrack_tmpfile "$_rt"; _run $_spr sync -- (command dirname -- "$dst"); or _log "FSYNC_DIR_FAIL: $dst"; _warn "  $dst: restored from $_bak after verification failure"; _log "POSTWRITE_RESTORE_OK: dst=$dst"
    else
        set -l _how FAILED; set -l _key POSTWRITE_RESTORE_FAIL; set -l _ref false # _ref: sudo refused the mktemp, the cp or the mv
        if test -n "$_rt"; string match -q -- 'sudo: *' $_RY_RUN_ERR_CAP[1]; and set _ref true; else if test "$use_sudo" = true; set _ref true; end
        test "$_ref" = true; and not sudo -n true 2>/dev/null; and begin; set _how "not run (sudo cache lapsed)"; set _key POSTWRITE_RESTORE_LAPSE; end # sudo refused it
        _rm_tmp "$_rt" $use_sudo; _err_cont "  $dst: restore from $_bak $_how — file may be inconsistent"; _log "$_key: dst=$dst" # the mismatch FAIL counted
    end
    return 1
end
function _nft_kmods_gone --description "Echo the running kernel release when its module tree is gone but an installed kernel's exists"
    set -l _kv (command uname -r 2>/dev/null); test -n "$_kv"; or return 1
    test -d "/usr/lib/modules/$_kv/kernel"; or test -e "/usr/lib/modules/$_kv/pkgbase"; and return 1 # running kernel's package still installed: not an upgrade
    for _pb in /usr/lib/modules/*/pkgbase; echo $_kv; return 0; end # no installed kernel at all: monolithic/container, not an upgrade
    return 1
end
function _awf_content_prevalidate --argument-names dst tmpfile use_sudo --description "_atomic_write_file sub: Dst-specific rendered-bytes validation before commit"
    switch "$dst"
        case /etc/nftables.conf
            if not command -q nft # --install-file may run before nftables is installed
                _warn "  $dst: nft(8) absent — pre-deploy ruleset validation skipped"; _log "NFT_PREVALIDATE_SKIP: nft absent"; return 0
            end
            set -l _sp; test "$use_sudo" = true; and set _sp sudo -n; _run $_sp nft -c -f "$tmpfile"; set -l _nc_rc $status
            if test "$_nc_rc" -eq "$EXIT_RUN_TMPFAIL" # _run made no capture dir: nft never ran
                _fail "  $dst: nft -c did not run (no capture directory) — refusing to deploy (live ruleset and installed file unchanged)"
                _log "NFT_PREVALIDATE_NORUN: $dst rc=$_nc_rc"; return 1
            end
            if contains -- "$_nc_rc" 124 137 # timeout(1) or a kill: no verdict on the ruleset
                _fail "  $dst: nft -c timed out or was killed (rc=$_nc_rc) — refusing to deploy (live ruleset and installed file unchanged)"
                _log "NFT_PREVALIDATE_TIMEOUT: $dst rc=$_nc_rc"; return 1
            end
            if test "$_nc_rc" -ne 0
                if test "$use_sudo" = true; and _sudo_refused # sudo refused nft -c: no verdict
                    _fail "  $dst: nft -c could not run (sudo cache lapsed) — refusing to deploy (live ruleset and installed file unchanged)"
                    _log "NFT_PREVALIDATE_LAPSE: $dst rc=$_nc_rc"; return 1
                end
                set -l _gk (_nft_kmods_gone)
                if test -n "$_gk" # environment, not the ruleset: still fail-closed
                    _fail "  $dst: nft -c failed — running kernel $_gk has no module tree (/usr/lib/modules/$_gk/kernel gone: upgraded since boot), so netfilter modules cannot load; refusing to deploy (live ruleset and installed file unchanged)"
                    test "$MODE" = install-file; and _info "  Next: reboot into the new kernel, then re-run "(string escape -- (string replace -r -- '^(?!.*/)' ./ (status filename | string collect) | string collect))" --install-file /etc/nftables.conf" # full install: the summary hint
                    _log "NFT_PREVALIDATE_ENV_FAIL: $dst kernel=$_gk modules=absent"; set -g _RY_NFT_KMODS_GONE "$_gk"; return 1
                end
                _fail "  $dst: rendered ruleset failed nft -c — refusing to deploy (live ruleset and installed file unchanged)"; _log "NFT_PREVALIDATE_FAIL: $dst"; return 1
            end
            _log "NFT_PREVALIDATE_OK: $dst"
    end
    return 0
end

# ── ATOMIC FILE INSTALL: PUBLIC ENTRY (_ry_install_file → mkdir 0755 → _atomic_write_file) ──
function _atomic_write_file --argument-names dst perms use_sudo --description "Atomic file write; rc 0 ok, rc 1 any failure"
    set -l dst_dir (command dirname -- "$dst"); set -l _is_bt false; contains -- "$dst" $_RY_BACKUP_TARGETS; and set _is_bt true
    set -l tmpfile (_as $use_sudo mktemp -p "$dst_dir" .ry-install.XXXXXX 2>/dev/null)
    if test -z "$tmpfile"
        set -l _why ""; test "$use_sudo" = true; and not sudo -n true 2>/dev/null; and set _why " — sudo cache lapsed"; _fail "→ $dst (mktemp failed$_why)"; return 1
    end
    _track_tmpfile "$tmpfile"
    if not _awf_render_to_tmp "$dst" "$tmpfile" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end
    if not _awf_symlink_check "$dst" "$tmpfile" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end
    if not _awf_content_prevalidate "$dst" "$tmpfile" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end
    test "$_is_bt" = true; and _awf_make_backup "$dst" $use_sudo # back up after render+symlink-probe
    set -l _owed_pre (_pending_apply_load); _pending_apply_save "$dst" # owed before the bytes land: a signal after the move keeps it
    _awf_finalize_mv "$dst" "$tmpfile" $use_sudo "$perms"; set -l _fin_rc $status
    if test "$_fin_rc" -ne 0; _rm_tmp "$tmpfile" $use_sudo; contains -- "$dst" $_owed_pre $_RY_DEPLOY_CHANGED_DSTS; or _pending_apply_drop "$dst"; return $_fin_rc; end # never landed: owes nothing
    _untrack_tmpfile "$tmpfile"
    if test "$_is_bt" = true; and not _awf_postwrite_verify_restore "$dst" $use_sudo; return 1; end
    set -l _tag ""; set -q _RY_DEPLOY_TAG; and test -n "$_RY_DEPLOY_TAG"; and set _tag " [$_RY_DEPLOY_TAG]" # caller-scoped deploy label (e.g. pre-Syu seed)
    _ok "→ $dst$_tag"; return 0
end
function _ry_mkdir_0755 --argument-names use_sudo dir --description "Create dirs via mkdir -p with umask pinned at 0022 (ry-verify rejects group-writable dirs)"
    test -d "$dir"; and return 0 # an existing parent needs no mkdir, so no sudo call to lapse
    set -l _pmk 022; set -q umask; and set _pmk $umask; set -g umask 0022
    if test "$use_sudo" = true
        _run sudo -n mkdir -p -m 0755 -- "$dir"
    else
        _run mkdir -p -m 0755 -- "$dir"
    end
    set -l _rc $status; set -g umask $_pmk; return $_rc
end
function _ry_install_file --argument-names dst use_sudo --description "Install a single embedded config to its destination"
    set -l dir (command dirname -- "$dst")
    if not _ry_mkdir_0755 "$use_sudo" "$dir"; set -l _why ""; test "$use_sudo" = true; and _sudo_refused; and set _why " (sudo cache lapsed)"; _fail "Cannot create directory: $dir$_why"; return 1; end
    set -l perms 0644; test "$use_sudo" = false; and set perms 0600
    set -l _new_bytes (_ry_content_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _gen_rc $pipestatus[1]
    set -l _cur_bytes ""; set -l _read_rc -1 # fn scope: shared by the probe and compare branches
    if test "$_gen_rc" -eq 0
        set _cur_bytes (_installed_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set _read_rc $pipestatus[1]
        _is_symlink "$dst" $use_sudo; and set _read_rc -1; and _log "SYMLINK_DST: dst=$dst — replacing symlink with a regular file"
        if test "$_read_rc" -eq 0; and test "$_new_bytes" = "$_cur_bytes"; and _installed_size_is "$dst" "$_new_bytes" # size: fish strings stop at NUL
            set -l _tag ""; set -q _RY_DEPLOY_TAG; and test -n "$_RY_DEPLOY_TAG"; and set _tag " [$_RY_DEPLOY_TAG]"
            set -g _RY_DEPLOY_IDEMPOTENT_COUNT (math $_RY_DEPLOY_IDEMPOTENT_COUNT + 1); _ry_mode_repair "$dst" "$use_sudo" "$perms"
            _ok "→ $dst (unchanged)$_tag"; return 0
        end
        test "$_read_rc" -eq 2; and _log "SKIP_PROBE_SUDO_LAPSE: dst=$dst — re-deploying"
    end
    _atomic_write_file "$dst" "$perms" "$use_sudo"; set -l _aw_rc $status
    test "$_aw_rc" -eq 0; and set -g _RY_DEPLOY_CHANGED_COUNT (math $_RY_DEPLOY_CHANGED_COUNT + 1); and set -ga _RY_DEPLOY_CHANGED_DSTS "$dst"; return $_aw_rc
end

# ── MISC HELPERS: WI-FI ROUTE, USER BUS + USER UNITS ──
function _is_wifi_active_route --description "True when the default route's device is wireless, or has a virtual-link name prefix while any wireless interface is up"
    command -q ip; or return 1
    set -l _def_iface ""
    for _af in -4 -6; set _def_iface (command ip $_af route show default 2>/dev/null | command awk '/^default/ {for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}'); test -n "$_def_iface"; and break; end
    if test -z "$_def_iface" # default route may live in a non-main table
        for _af in -4 -6; set _def_iface (command ip $_af route show default table all 2>/dev/null | command awk '/^default/ {for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}'); test -n "$_def_iface"; and break; end
    end
    test -z "$_def_iface"; and return 1
    test -d "/sys/class/net/$_def_iface/wireless"; and return 0
    switch "$_def_iface"
        case 'tun*' 'tap*' 'wg*' 'ppp*' 'gre*' 'sit*' 'ip6tnl*' 'ipip*' 'br*' 'macvlan*' 'macvtap*' 'vlan*' 'bond*' 'geneve*' 'vxlan*' 'nlmon*' # fish lacks [..] globs
            for _phy in /sys/class/net/*/wireless
                test -d "$_phy"; or continue
                set -l _name (command basename -- (command dirname -- "$_phy")); set -l _state (command cat -- "/sys/class/net/$_name/operstate" 2>/dev/null | string trim --)
                test "$_state" = up; and return 0
            end
    end
    return 1
end
function _has_user_bus_active --description "True when a user bus socket exists or the user systemd manager answers"
    set -q XDG_RUNTIME_DIR; and test -S "$XDG_RUNTIME_DIR/bus"; and return 0
    set -l _user_state (command timeout --foreground --kill-after=1 5 systemctl --user is-system-running 2>/dev/null | string trim --); test -n "$_user_state"; and test "$_user_state" != offline; and return 0 # a hung manager costs 5 s, not sd-bus's 90 s
    return 1
end
function _has_powerdevil --description "True when the user manager has plasma-powerdevil.service (try-restart of an absent unit exits 5)"; test (command systemctl --user list-unit-files --no-legend -- plasma-powerdevil.service 2>/dev/null | count) -gt 0; end
function _has_wireplumber --description "True when the user manager has wireplumber.service (try-restart of an absent unit exits 5)"; test (command systemctl --user list-unit-files --no-legend -- wireplumber.service 2>/dev/null | count) -gt 0; end

# ── INSTALL PHASE 1: PREFLIGHT ──
function _ip_bail_prep --description "_install_preflight sub: Bail prep: clear _RY_LOUD_ERR, mark progress skip"; set --erase _RY_LOUD_ERR; set -g _PROG_FINALIZED_SKIP true; end
function _install_preflight --description "Run all preflight checks before installation"
    _progress Preflight
    set -g _RY_LOUD_ERR true; set -l _chks _sudo_ready _ry_check_deps _ry_check_disk_space; set -l _chk_labels "Preflight: sudo credential cache" "Preflight: dependency check" "Preflight: disk space"; set -l _i 1
    if test (count $_chk_labels) -ne (count $_chks); _err_loud "BUG: _chk_labels size drift (got "(count $_chk_labels)" expected "(count $_chks)")"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    for _chk in $_chks
        set -l _w0 $VERIFY_WARN # a gate that warns and passes records WARN
        if $_chk; set -l _r PASS; set -l _e ok; test "$VERIFY_WARN" -gt "$_w0"; and begin; set _r WARN; set _e "see [WARN] above"; end; _phase_record $_chk_labels[$_i] $_r "$_e"; set _i (math $_i + 1); continue; end # _i advances past a passed gate only
        _phase_record $_chk_labels[$_i] FAIL "see JSONL log"; _ip_bail_prep; return $EXIT_PREFLIGHT
    end
    set -l _bp (_resolve_boot_path) # ESP gates before -Syu or Configuration writes under /boot
    if test -z "$_bp"; _phase_record "Preflight: ESP" FAIL "cannot resolve \$BOOT"; _err "Cannot resolve \$BOOT path — refusing to install"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    _esp_layout_ok "$_bp"; set -l _lo $status; if test "$_lo" -ne 0; set -l _c "$_RY_ESP_LAYOUT (need /boot)"; test "$_lo" -eq 2; and set _c "not checked (sudo cache lapsed)"; _phase_record "Preflight: ESP" FAIL "$_c"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    if not _sdboot_fallback_vfat_ok; _phase_record "Preflight: ESP" FAIL "fallback /boot not vfat (fstype=$_RY_SDBOOT_REFUSE_FS)"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    _phase_record "Preflight: ESP" PASS "$_bp"
    if test -f /var/lib/pacman/db.lck # a locked db fails -Syu anyway; stop before anything is deployed
        _phase_record "Preflight: pacman lock" FAIL "/var/lib/pacman/db.lck present"
        _err "pacman database is locked (/var/lib/pacman/db.lck) — another pacman may be running, or it is a stale lock from a crashed run"
        _err_cont "  Remove the lock file manually if no pacman process is active"; _ip_bail_prep; return $EXIT_PREFLIGHT
    end
    _phase_record "Preflight: pacman lock" PASS "unlocked"
    if not _ry_check_network
        set -l _net_ev "2 HTTPS hosts and 2 raw IPs unreachable" # fallback; _RY_NET_FAIL_EVIDENCE overrides
        set -q _RY_NET_FAIL_EVIDENCE; and test -n "$_RY_NET_FAIL_EVIDENCE"; and set _net_ev "$_RY_NET_FAIL_EVIDENCE"
        _phase_record "Preflight: network reachability" FAIL "$_net_ev"
        _err_cont "Network required for package installation — aborting"; _ip_bail_prep; return $EXIT_PREFLIGHT
    end
    _phase_record "Preflight: network reachability" PASS "ok"
    if _ry_check_time_sync
        _phase_record "Preflight: time sync" PASS "NTP synchronized"
    else
        _phase_record "Preflight: time sync" WARN "clock not NTP-synced or unverifiable"
    end
    set -l _w0 $VERIFY_WARN # a MODULES entry modinfo cannot find warns, and validation passes
    if not _ry_validate_configs; _phase_record "Preflight: config validation" FAIL "see JSONL log"; _err_cont "Configuration validation failed — aborting"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    set -l _r PASS; set -l _e ""; test "$VERIFY_WARN" -gt "$_w0"; and set _r WARN; and set _e "; see [WARN] above"
    _phase_record "Preflight: config validation" $_r "$_RY_MANAGED_FILE_COUNT/$_RY_MANAGED_FILE_COUNT destinations$_e"; set --erase _RY_LOUD_ERR; return 0
end

# ── MKINITCPIO.CONF: SNAPSHOT + REVERT (CP + CMP BYTE-EXACT) ──
function _mr_fail --argument-names step what --description "_mr_copy_cmp_verify and _mr_chmod_chown_mv sub: ERR + log a failed or sudo-refused revert step"
    set -l _how "failed at $step"; set -l _key MKINITCPIO_REVERT_FAIL; set -l _f " failed"
    _sudo_refused try; and begin; set _how "not run at $step (sudo cache lapsed)"; set _key MKINITCPIO_REVERT_LAPSE; set _f ""; end # sudo refused it
    _err "  /etc/mkinitcpio.conf revert $_how — the current file may reference uninstalled modules"; _log "$_key: $what$_f$_RY_SUDO_ERR"
end
function _mr_copy_cmp_verify --argument-names backup_file _mki_tmp --description "_mkinitcpio_revert sub: Run cp + byte-exact content verify (cmp)"
    if not _sudo_try cp -- "$backup_file" "$_mki_tmp"; _mr_fail copy "cp $backup_file"; return 1; end
    if not command -q cmp
        _log "MKINITCPIO_REVERT_CMP_SKIP: cmp(1) absent — byte-exact verify skipped (cp rc=0 is the only gate)"; return 0
    end
    _sudo_try cmp -s -- "$backup_file" "$_mki_tmp"; set -l _crc $status; test "$_crc" -eq 0; and return 0 # cmp -s: rc 1 on a mismatch, 2 on trouble (silent)
    _sudo_refused try; and begin; _mr_fail cmp cmp; return 1; end # sudo refused it
    set -l _why "content mismatch between backup and tmp"; test "$_crc" -eq 1; and test -z "$_RY_SUDO_ERR"; or set _why "rc=$_crc$_RY_SUDO_ERR" # a line beside rc 1 may be sudo refusing
    _err "  /etc/mkinitcpio.conf revert failed at cmp — $_why"; _log "MKINITCPIO_REVERT_FAIL: cmp $_why"; return 1
end
function _mr_chmod_chown_mv --argument-names _mki_tmp --description "_mkinitcpio_revert sub: Run chmod/chown --reference + flush + atomic mv"
    if not _sudo_try chmod --reference=/etc/mkinitcpio.conf -- "$_mki_tmp"; _mr_fail chmod chmod; return 1; end
    if not _sudo_try chown --reference=/etc/mkinitcpio.conf -- "$_mki_tmp"; _mr_fail chown chown; return 1; end
    if not _sudo_try sync -- "$_mki_tmp"; _mr_fail flush sync; return 1; end # the bytes on disk before the rename names them
    if not _sudo_try mv -T -- "$_mki_tmp" /etc/mkinitcpio.conf; _mr_fail "atomic mv" mv; return 1; end
    _sudo_try sync -- /etc; or _log "FSYNC_DIR_FAIL: /etc/mkinitcpio.conf" # the rename itself on disk
    return 0
end
function _mkinitcpio_revert --argument-names backup_file --description "Restore /etc/mkinitcpio.conf from backup path (pacman -Syu rollback)"
    if test -z "$backup_file"; _err "  /etc/mkinitcpio.conf revert: empty backup_file path"; _log "MKINITCPIO_REVERT_FAIL: empty path"; return 1; end
    if not sudo -n true 2>/dev/null; _err "  /etc/mkinitcpio.conf revert not run (sudo cache lapsed) — the current file may reference uninstalled modules"; _log "MKINITCPIO_REVERT_LAPSE: probe"; return 1; end
    if not sudo -n test -f "$backup_file" 2>/dev/null
        _err "  /etc/mkinitcpio.conf revert failed at probe — backup file missing: $backup_file"; _log "MKINITCPIO_REVERT_FAIL: backup file missing $backup_file"
        return 1
    end
    if command -q cmp; and sudo -n cmp -s -- "$backup_file" /etc/mkinitcpio.conf 2>/dev/null; _log "MKINITCPIO_REVERT_NOOP: /etc/mkinitcpio.conf already matches $backup_file"; return 0; end # the seed never landed: no rewrite, no restored WARN
    set -l _mki_tmp (sudo -n mktemp -p /etc .ry-install.mki.XXXXXX 2>/dev/null) # tmpfile in dst parent: same-FS mv -T atomic
    _track_tmpfile "$_mki_tmp"
    if test -z "$_mki_tmp"
        set -l _how "failed at mktemp"; set -l _key MKINITCPIO_REVERT_FAIL; set -l _f " failed"; sudo -n true 2>/dev/null; or begin; set _how "not run at mktemp (sudo cache lapsed)"; set _key MKINITCPIO_REVERT_LAPSE; set _f ""; end
        _err "  /etc/mkinitcpio.conf revert $_how — the current file may reference uninstalled modules"; _log "$_key: mktemp$_f"; return 1
    end
    if sudo -n test -L "$_mki_tmp" 2>/dev/null
        _rm_tmp "$_mki_tmp" true; _err "  /etc/mkinitcpio.conf revert failed at symlink check — the current file may reference uninstalled modules"
        _log "MKINITCPIO_REVERT_FAIL: tmp is a symlink"; return 1
    end
    if not _mr_copy_cmp_verify "$backup_file" "$_mki_tmp"; _rm_tmp "$_mki_tmp" true; return 1; end
    if not _mr_chmod_chown_mv "$_mki_tmp"; _rm_tmp "$_mki_tmp" true; return 1; end
    _untrack_tmpfile "$_mki_tmp"; _warn "  /etc/mkinitcpio.conf restored to pre-install content"; _log "MKINITCPIO_REVERT_OK: restored backup from $backup_file"; return 0
end
function _ip_snapshot_mkinitcpio --description "_install_packages sub: Snapshot /etc/mkinitcpio.conf for rollback"
    set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false; set -g _RY_MKI_REVERTED false
    if not sudo -n test -f /etc/mkinitcpio.conf 2>/dev/null
        sudo -n true 2>/dev/null; or begin; _warn "  mkinitcpio.conf snapshot skipped: sudo cache lapsed (rollback will be unavailable)"; _log "MKINITCPIO_SNAPSHOT_LAPSE: probe"; return 0; end
        _log "MKINITCPIO_SNAPSHOT_SKIP: /etc/mkinitcpio.conf absent (no rollback copy; a failed -Syu keeps the seeded conf)"; return 0
    end
    set -g _RY_MKI_SNAP_TRY true # a signal from here may strand an untracked snapshot: swept
    sudo -n install -d -m 0700 -o root -g root /run/ry-install 2>/dev/null
    set -l _snap (sudo -n mktemp -p /run/ry-install ry-install.mki-snap.$fish_pid.XXXXXX 2>/dev/null) # PID-scoped: the exit sweep finds an untracked one
    if test -z "$_snap"
        set -l _why "mktemp failed"; set -l _key MKINITCPIO_SNAPSHOT_FAIL; sudo -n true 2>/dev/null; or begin; set _why "sudo cache lapsed"; set _key MKINITCPIO_SNAPSHOT_LAPSE; end
        _warn "  mkinitcpio.conf snapshot skipped: $_why (rollback will be unavailable)"; _log "$_key: mktemp"; return 0
    end
    _track_tmpfile "$_snap"
    if not _sudo_try cp -- /etc/mkinitcpio.conf "$_snap"
        set -l _why "cp failed"; set -l _key MKINITCPIO_SNAPSHOT_FAIL
        _sudo_refused try; and begin; set _why "sudo cache lapsed"; set _key MKINITCPIO_SNAPSHOT_LAPSE; end # sudo refused it
        _rm_tmp "$_snap" true; _warn "  mkinitcpio.conf snapshot skipped: $_why (rollback will be unavailable)"; _log "$_key: cp$_RY_SUDO_ERR"; return 0
    end
    set -g _RY_MKI_BACKUP_FILE "$_snap"; set -g _RY_MKI_HAD_ORIG true # revert chmods --reference=destination
    _log "MKINITCPIO_SNAPSHOT_OK: $_snap"
end
function _ip_snapshot_settle --description "_install_packages sub: Keep the mkinitcpio.conf snapshot after a failed revert, else drop it"
    if test -n "$_RY_MKI_BACKUP_FILE"; and test "$_RY_MKI_REVERT_FAILED" = true # failed revert: keep snapshot (tmpfs, lost on reboot)
        _untrack_tmpfile "$_RY_MKI_BACKUP_FILE"
        _warn_loud_cont "  mkinitcpio.conf snapshot preserved (until reboot): $_RY_MKI_BACKUP_FILE — restore it before any mkinitcpio -P: sudo cp -- $_RY_MKI_BACKUP_FILE /etc/mkinitcpio.conf" # loud: install pins QUIET; the revert ERR counted
        _log "MKINITCPIO_SNAPSHOT_PRESERVED: $_RY_MKI_BACKUP_FILE (revert failed)"
    else if test -n "$_RY_MKI_BACKUP_FILE"
        set -l _snap "$_RY_MKI_BACKUP_FILE"; set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false # reset before the rm: no stale restore hint
        _rm_tmp "$_snap" true
    end
    set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false # reset, not erased: no universal surfaces
    sudo -n rmdir /run/ry-install 2>/dev/null # reclaim empty snapshot dir
end

# ── INSTALL PHASE 2: PACKAGES (CONFLICT HOLDS + SWAP + RESULT PREDICATES + SEED REVERT) ──
function _ip_conflict_held --description "_ip_pacman_invoke sub: Members missing by name that conflict either way with installed packages"
    set -l _have (command pacman -Qq 2>/dev/null) # names: pacman -Q NAME falls back to a provider
    set -l _theirs (command env LC_ALL=C COLUMNS=0 pacman -Qi 2>/dev/null | string match -rg -- '^Conflicts With\s*:\s*(.*\S)' | string split -n -- ' ' | string replace -r -- '[<>=].*$' '' | string match -v -- None) # COLUMNS=0: no wrapped list lines
    for _p in $argv
        contains -- "$_p" $_have; and continue # by name: -Syu upgrades it in place
        set -l _si (command env LC_ALL=C COLUMNS=0 pacman -Si -- "$_p" 2>/dev/null); set -l _hit false
        for _n in $_p (string match -rg -- '^Provides\s*:\s*(.*\S)' $_si | string split -n -- ' ' | string replace -r -- '[<>=].*$' '')
            contains -- "$_n" $_theirs; and set _hit true # an installed package declares it: a -git or -bin build
        end
        for _c in (string match -rg -- '^Conflicts With\s*:\s*(.*\S)' $_si | string split -n -- ' ' | string match -v -- None)
            test "$_hit" = true; and break
            command pacman -T -- "$_c" >/dev/null 2>&1; and set _hit true # rc 0: an installed package is or provides it
        end
        test "$_hit" = true; and printf '%s\n' "$_p"
    end
end
function _ip_conflict_dep_held --description "_ip_syu_pass sub: Missing members pulling a package that -Syu reported in conflict"
    set -l _in (string match -rg -- '^:: (\S+) and \S+ are in conflict' $_RY_RUN_OUT_CAP $_RY_RUN_ERR_CAP) # incoming side: name, or name-ver-rel
    set -q _in[1]; or return 0
    set -l _have (command pacman -Qq 2>/dev/null)
    for _p in $argv
        contains -- "$_p" $_have; and continue # by name: -Syu upgrades it in place
        for _t in (command env LC_ALL=C pacman -Sp --needed --print-format '%n' -- "$_p" 2>/dev/null) # print-only: no lock, no conflict check
            string match -qr -- '^'(string escape --style=regex -- "$_t")'(-[^-]+-[^-]+)?$' $_in; or continue
            _log "PKG_CONFLICT_DEP_HELD: $_p (its transaction pulls $_t, which -Syu reported in conflict)"; printf '%s\n' "$_p"; break
        end
    end
end
function _ip_conflict_swap --description "_ip_pacman_invoke sub: Install held packages alone; pacman removes what they conflict with"
    set -l _pre (command pacman -Qq 2>/dev/null) # the swap's removals: names gone afterwards
    set -g _RY_PKG_INFLIGHT true # an interrupted transaction skips its hooks: banner on teardown
    if _run sudo -n LC_ALL=C.UTF-8 pacman -S --needed --noconfirm --ask=4 -- $argv # --ask=4 answers yes to 'Remove X?'; --noconfirm alone says N
        set --erase -g _RY_PKG_INFLIGHT; _pacman_hook_errors "the conflict swap" _RY_PKG_SWAP_HOOK_ERR PKG_HOOK_ERROR
        set -l _post (command pacman -Qq 2>/dev/null); set -l _gone (for _p in $_pre; contains -- "$_p" $_post; or echo $_p; end)
        set -l _ev "removed "(string join -- ', ' $_gone); set -q _gone[1]; or set _ev "nothing removed"
        set -q _pre[1]; and set -q _post[1]; or set _ev "removals unknown (pacman -Qq failed)" # an empty list must not read as all removed
        _ok "Conflict swap: $argv installed; $_ev"; _log "PKG_CONFLICT_SWAP_OK: $argv ($_ev)"; set -g _RY_PKG_SWAP_EV "$_ev"; return 0
    end
    _taint; set --erase -g _RY_PKG_INFLIGHT # pending before any [ERR]: each one forks
    set -l _how failed; set -l _key PKG_CONFLICT_SWAP_FAIL; _sudo_refused; and begin; set _how "not run (sudo cache lapsed)"; set _key PKG_CONFLICT_SWAP_LAPSE; end # sudo refused it
    _err "Conflict swap $_how: $argv — by hand: sudo pacman -Syu $argv, answering y to the removal"; _log "$_key: $argv"; set -ga _RY_PKG_FAIL_EV "conflict swap "(string replace -- ' cache lapsed' '' "$_how"); return 1 # QUIET hides the ERR: the -Syu row names it
end
function _pacman_hook_errors --argument-names what flag key --description "Flag an rc-0 pacman run whose hooks or scriptlets logged errors: WARN, JSONL key, set flag"
    set -l _hits (string match -r -- '^error: .*|^==> ERROR: .*' $_RY_RUN_ERR_CAP $_RY_RUN_OUT_CAP | string match -rv -- '^error: failed retrieving file ') # alpm: a failed hook is an error line, rc 0; mirror fallback is not
    set -q _hits[1]; or return 0
    set -g $flag true; _warn "pacman reported hook or scriptlet errors during $what: $_hits[1]"; _log "$key: $what: "(string join -- ' | ' $_hits)
end
function _pacman_nocommit --argument-names rc --description "True when a failed pacman run committed nothing: it never ran, or no package changed"
    test "$rc" -eq "$EXIT_RUN_TMPFAIL"; and return 0 # _run made no capture dir: pacman never ran
    set -q _RY_RUN_ERR_CAP[1]; or return 1 # silent: a timeout or kill may have cut a commit short
    if not string match -qrv -- '^sudo: ' $_RY_RUN_ERR_CAP; and not set -q _RY_RUN_OUT_CAP[1]; return 0; end # sudo's lines alone: it refused, pacman never ran
    set -l _pre 'failed to (init|prepare) transaction|failed to synchronize all databases|target not found: ' # before alpm commits
    set -l _chk 'failed to retrieve some files|download library error|invalid url for server|error invoking external downloader|invalid or corrupted package|conflicting files|not enough free disk space|failed to run transaction hooks' # each stops alpm before it changes a package: a failed download (curl error, DNS, XferCommand) ends before the first one
    string match -qr -- "^error: ($_pre|failed to commit transaction \\(($_chk))" $_RY_RUN_ERR_CAP
end
function _ip_seed_revert --description "_ip_pacman_invoke and _install_packages sub: Restore the pre-seed mkinitcpio.conf"
    test "$_RY_MKI_HAD_ORIG" = true; and test -n "$_RY_MKI_BACKUP_FILE"; or return 0
    if not _mkinitcpio_revert "$_RY_MKI_BACKUP_FILE"; set -g _RY_MKI_REVERT_FAILED true; _boot_refuse_mark; _err_cont "mkinitcpio revert failed — boot state may be inconsistent; aborting"; else; set -g _RY_MKI_REVERTED true; end # reverted: phase 3 must not re-deploy over the rollback
end

# ── INSTALL PHASE 2: PACKAGES (pacman -Syu PASSES + -Syyu RETRY) ──
function _ip_syu_pass --description "_ip_pacman_invoke sub: Run -Syu; again while a failure names a conflict a missing member pulls"
    for _n in (command seq (math (count $_RY_PKG_ALL) + 1)) # every re-pass holds at least one more member: bounded
        set -l _tx (for _p in $_RY_PKG_ALL; contains -- "$_p" $_RY_PKG_HELD; or echo $_p; end) # this pass's members
        set -g _RY_PKG_INFLIGHT true # an interrupted transaction skips its hooks: banner on teardown
        _run sudo -n LC_ALL=C.UTF-8 pacman $argv -- $_tx; set -l _pr $status # C.UTF-8: English for the echo filter, UTF-8 paths still extract
        if test "$_pr" -eq 0
            set -q _RY_PKG_PAST_PREPARE; and set -g _RY_BOOT_CRIT_PENDING true # a failed pass's skipped hooks: owed until Boot's rebuild
            set --erase -g _RY_PKG_INFLIGHT; return 0
        end
        if _pacman_nocommit $_pr # alpm committed nothing
            set -q _RY_PKG_PAST_PREPARE; or set --erase -g _RY_PKG_INFLIGHT # an earlier pass past prepare keeps the mark
        else
            set -g _RY_PKG_PAST_PREPARE true # failed past prepare: its hooks may not have run
        end
        set -l _add (_ip_conflict_dep_held $_tx) # alpm stops at the first refused conflict: one per pass
        set -q _add[1]; or return 1
        set -ga _RY_PKG_HELD $_add; set -ga _RY_PKG_DEP_HELD $_add; set argv (string replace -- -Syyu -Syu $argv) # a re-pass need not re-download the dbs
        _warn_loud "pacman stopped on a dependency conflict — re-running without $_add, which the swap installs after -Syu" # loud: the failed pass's errors are on screen
        _log "PKG_CONFLICT_HELD: $_RY_PKG_HELD (re-pass $_n after a dependency conflict)"
    end
    return 1
end
function _ip_pacman_invoke --description "_ip_run_and_verify sub: Run full pacman -Syu --needed (partial upgrades forbidden — Arch policy)"
    set -l _pacman_first -Syu --needed --noconfirm; set -l _pacman_retry -Syyu --needed --noconfirm
    if test -f /var/lib/pacman/db.lck
        _taint; _err "pacman database is locked (/var/lib/pacman/db.lck) — another pacman may be running, or it is a stale lock from a crashed run"
        _err_cont "  Skipping package install — remove the lock file manually if no pacman process is active"
        set -ga _RY_PKG_FAIL_EV "pacman database locked"; _ip_seed_revert; return 1 # nothing installed: the seed must not outlive it
    end
    _info "System upgrade proceeding unattended — review archlinux.org/news and cachyos.org/blog post-install"
    set -l _have (command pacman -Qq 2>/dev/null); or set _have; set -g _RY_PKG_ALL (for _p in $argv; contains -- "$_p" $_have; or echo $_p; end) # targets: missing by name only, all if unread: naming an installed one overrides IgnorePkg and downgrades a newer local build
    set -g _RY_PKG_DEP_HELD; set -g _RY_PKG_HELD (_ip_conflict_held $argv) # held: --noconfirm answers N to 'Remove X?', aborting all of -Syu
    set -q _RY_PKG_HELD[1]; and _log "PKG_CONFLICT_HELD: $_RY_PKG_HELD (an installed package conflicts; installed after -Syu)"
    set -l _q_pre (command pacman -Q 2>/dev/null | command sha256sum 2>/dev/null | string match -rg -- '^(\S+)'); test "$pipestatus[1]" -eq 0; or set _q_pre "" # name+version fingerprint; empty pre/post = fail-open true
    if not _ip_syu_pass $_pacman_first
        if _sudo_refused # sudo refused the pass: a retry would be refused too
            _taint; set --erase -g _RY_PKG_INFLIGHT; _err "Package installation not run (sudo cache lapsed) — no -Syyu retry"; set -ga _RY_PKG_FAIL_EV "-Syu not run (sudo)"
            _ip_seed_revert; return 1
        end
        if test -f /var/lib/pacman/db.lck # a pass killed, or running on past its grace, keeps the lock: the retry could not take it
            set -l _how "failed, and /var/lib/pacman/db.lck is held"; set -l _ev failed
            set -q _RY_RUN_TIMED_OUT[1]; and set _how "hit its $_RY_RUN_TIMED_OUT""s limit (RY_RUN_TIMEOUT) and still holds /var/lib/pacman/db.lck"; and set _ev "timed out"
            _taint; set --erase -g _RY_PKG_INFLIGHT; _err "pacman -Syu $_how — another pacman may be running, or the pass died holding it"
            _err_cont "  Skipping the -Syyu retry — remove the lock file manually if no pacman process is active"
            set -ga _RY_PKG_FAIL_EV "-Syu $_ev (db locked)"; _ip_seed_revert; return 1
        end
        set -l _failed failed; set -q _RY_RUN_TIMED_OUT[1]; and set _failed "timed out at its $_RY_RUN_TIMED_OUT""s limit (RY_RUN_TIMEOUT)"
        _warn_loud_cont "Package installation $_failed — retrying with forced database re-sync (handles transient mirror staleness; will not resolve a conflict no missing member pulls — see JSONL log for the failed pass's output)..." # loud: install pins QUIET; the retry's outcome counts it once
        set -g _RY_PKG_HELD (_ip_conflict_held $argv); for _p in $_RY_PKG_DEP_HELD; contains -- "$_p" $_RY_PKG_HELD; or set -ga _RY_PKG_HELD "$_p"; end # -y refreshed the sync db: re-hold
        set -q _RY_PKG_HELD[1]; and _log "PKG_CONFLICT_HELD: $_RY_PKG_HELD (re-read for the -Syyu retry)"
        if not _ip_syu_pass $_pacman_retry
            _taint; set --erase -g _RY_PKG_INFLIGHT # pending before any [ERR]: each one forks
            if test -f /var/lib/pacman/db.lck
                set -l _how "became locked during install — aborting"; set -q _RY_RUN_TIMED_OUT[1]; and set _how "is still locked: the -Syyu retry hit its $_RY_RUN_TIMED_OUT""s limit (RY_RUN_TIMEOUT) — remove the lock file manually if no pacman process is active"
                _err "pacman database $_how"; set -ga _RY_PKG_FAIL_EV "pacman database locked mid-run"
            else if _sudo_refused # sudo refused the retry: pacman never ran
                _err "Package installation failed — the -Syyu retry never ran (sudo cache lapsed)"; set -ga _RY_PKG_FAIL_EV "-Syu failed; -Syyu not run (sudo)"
            else
                set -l _how "failed after retry"; set -q _RY_RUN_TIMED_OUT[1]; and set _how "failed after retry — the -Syyu retry hit its $_RY_RUN_TIMED_OUT""s limit (RY_RUN_TIMEOUT)"
                _err "Package installation $_how"; set -ga _RY_PKG_FAIL_EV "-Syu and -Syyu retry failed"
            end
            _ip_seed_revert; return 1
        end
        _warn "Package installation passed on the -Syyu retry — the first pass failed (see JSONL log)" # the failed pass's one count
    end
    set -g _RY_MKI_HAD_ORIG false # -Syu passed: its hooks built from the seed, which stays
    set -g SYSTEM_UPGRADED true; _pacman_hook_errors "pacman -Syu" _RY_PKG_HOOK_ERR PKG_HOOK_ERROR # the passing pass's capture
    set -q _RY_PKG_HELD[1]; and _ip_conflict_swap $_RY_PKG_HELD # same db as -Syu: no partial upgrade; failure reads as missing
    set -l _q_post (command pacman -Q 2>/dev/null | command sha256sum 2>/dev/null | string match -rg -- '^(\S+)'); test "$pipestatus[1]" -eq 0; or set _q_post "" # a failed -Q still hashes: the digest of nothing
    if test -n "$_q_pre"; and test -n "$_q_post"; and test "$_q_pre" = "$_q_post"
        set -g SYSTEM_UPGRADED false; _log "PKG_STATE_UNCHANGED: pacman -Q fingerprint identical pre/post -Syu (no-op upgrade)"
    end
    return 0
end

# ── INSTALL PHASE 2: PACKAGES (MARK EXPLICIT + VERIFY + ORCHESTRATOR) ──
function _mark_pkgs_add_explicit --description "Re-mark installed PKGS_ADD explicit so -Rns cannot orphan them"
    test "$_RY_ADD_EXPLICIT_OK" = true; and return 0 # -D idempotent: one success per run
    if test -f /var/lib/pacman/db.lck; _log "PKG_ASEXPLICIT_SKIP: pacman db locked"; return 1; end
    set -l _add_present (command pacman -Qq -- $PKGS_ADD 2>/dev/null)
    if not set -q _add_present[1]; _log "PKG_ASEXPLICIT_SKIP: no PKGS_ADD package found by pacman -Qq"; return 0; end
    if not _run sudo -n LC_ALL=C.UTF-8 pacman -D --asexplicit -- $_add_present
        set -l _why ""; set -l _key PKG_ASEXPLICIT_FAIL; set -l _wm "  Could not mark PKGS_ADD packages explicit"; _sudo_refused; and begin; set _why " (sudo cache lapsed)"; set _key PKG_ASEXPLICIT_LAPSE; set _wm "  PKGS_ADD explicit re-mark not run (sudo cache lapsed)"; end
        set _wm "$_wm — orphan-removal exemption not guaranteed for any member pre-installed as a dependency"
        if set -q _RY_ADD_EXPLICIT_WARNED; _msg_nocount WARN "$_wm"; else; set -g _RY_ADD_EXPLICIT_WARNED true; _warn "$_wm"; end # a retry from Services failing again counts once
        _log "$_key: pacman -D --asexplicit returned non-zero$_why for: $_add_present"; return 1
    end
    set -g _RY_ADD_EXPLICIT_OK true; _log "PKG_ASEXPLICIT_OK: marked explicit ("(count $_add_present)"): $_add_present"; return 0
end
function _ip_run_and_verify --description "_install_packages sub: Run pacman -Syu + verify + revalidate hooks"
    set -l _f0 $VERIFY_FAIL # a failure counted from here: the missing-package recap adds none
    set -l pkgs_to_install $argv; set -l _fn_err false; set -g _RY_PKG_FAIL_EV; set -g _RY_PKG_SWAP_EV; set -g _RY_PKG_HOOK_ERR false; set -g _RY_PKG_SWAP_HOOK_ERR false # row evidence for _install_packages
    if not _ip_pacman_invoke $pkgs_to_install; _taint; set _fn_err true; end
    _mark_pkgs_add_explicit # whatever the -Syu result: -D only changes install reason
    _info "Verifying package installation..."
    if not command -q pacman; _taint; _err "pacman binary unavailable after install — cannot verify package state"; set -ga _RY_PKG_FAIL_EV "pacman gone"; return 1; end # vanished pacman must not read as all-present
    set -l _have (command pacman -Qq 2>/dev/null); set -l _pq_rc $status
    set -l missing_pkgs (for _p in $pkgs_to_install; contains -- "$_p" $_have; or printf '%s\n' "$_p"; end) # by name, as ry-verify: -T counts a provider
    if test "$_pq_rc" -ne 0
        _taint; _err "pacman -Qq failed (rc=$_pq_rc) — cannot verify install state"; set _fn_err true; set -ga _RY_PKG_FAIL_EV "pacman -Qq rc=$_pq_rc"
    else if test (count $missing_pkgs) -gt 0
        _taint; _err_recap $_f0 "Missing packages: $missing_pkgs"
        _msg_nocount WARN "  Install manually: sudo pacman -Syu --needed $missing_pkgs" # -Syu: the failed run already synced the db
        set _fn_err true; set -ga _RY_PKG_FAIL_EV (count $missing_pkgs)" missing"
    else
        _ok "All packages verified installed"
    end
    if not _ry_validate_mkinitcpio_hooks --existence-only $MKINITCPIO_HOOKS
        _taint; _err_cont "Post-pacman: declared MKINITCPIO_HOOKS not all confirmed on disk"
        _err_cont "  pacman -Syu may have removed or renamed a hook this profile references"
        _err_cont "  Inspect: ls /usr/lib/initcpio/{install,hooks}/ /etc/initcpio/{install,hooks}/"; set _fn_err true; set -ga _RY_PKG_FAIL_EV "HOOKS missing on disk"
    end
    test "$_fn_err" = false
end
function _install_packages --description "Install managed packages via pacman -Syu"
    set -l _fn_err false; _progress Packages; _info "Package installation..."; set -l pkgs_to_install $PKGS_ADD; set -g SYSTEM_UPGRADED false; _ip_snapshot_mkinitcpio
    set -g _RY_DEPLOY_TAG "pre-Syu seed"; set -l _seed_n $_RY_DEPLOY_CHANGED_COUNT # tag seed deploy vs phase 3
    if not _ry_install_file "/etc/mkinitcpio.conf" true
        set --erase _RY_DEPLOY_TAG; _taint; _err_cont "Failed to pre-deploy mkinitcpio.conf before package install"
        _err_cont "Aborting package installation — mkinitcpio.conf must be in place before -Syu"
        _ip_seed_revert; test "$_RY_MKI_HAD_ORIG" = true; or set -g _RY_MKI_REVERTED true # landed bytes go back (a match no-ops); no snapshot: nothing rolls back, but Configuration still holds the file
        _ip_snapshot_settle; set -l _c "mkinitcpio.conf pre-deploy failed"; sudo -n true 2>/dev/null; or set _c "mkinitcpio.conf pre-deploy not run (sudo)"
        _phase_record "Packages: pacman -Syu" FAIL "$_c"; return 1
    end
    set --erase _RY_DEPLOY_TAG
    if test "$_RY_DEPLOY_CHANGED_COUNT" = "$_seed_n"; and test -n "$_RY_MKI_BACKUP_FILE"; set -l _snap "$_RY_MKI_BACKUP_FILE"; set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false; _rm_tmp "$_snap" true; _log "MKINITCPIO_SNAPSHOT_DROPPED: seed unchanged (nothing to roll back)"; end
    set -l _have (command pacman -Qq 2>/dev/null); or set _have $EXPECTED_VULKAN_PKGS; for _v in $EXPECTED_VULKAN_PKGS; contains -- "$_v" $_have; or set -a pkgs_to_install "$_v"; end # absent only, none if unread: an installed one overrides IgnorePkg
    if test (count $pkgs_to_install) -gt 0; _ip_run_and_verify $pkgs_to_install; or set _fn_err true; end
    _ip_snapshot_settle
    set -l _pk_ev (string join -- ', ' $_RY_PKG_FAIL_EV); set -l _swap_ev "$_RY_PKG_SWAP_EV"; set -l _hook_err "$_RY_PKG_HOOK_ERR"; set -l _swap_hook "$_RY_PKG_SWAP_HOOK_ERR"; set --erase _RY_PKG_FAIL_EV _RY_PKG_SWAP_EV _RY_PKG_HOOK_ERR _RY_PKG_SWAP_HOOK_ERR
    if test "$_fn_err" = true
        test -n "$_pk_ev"; or set _pk_ev "see JSONL log"; _phase_record "Packages: pacman -Syu" FAIL "$_pk_ev"
    else
        set -l _syu_ev "system upgraded (full -Syu)"; set -l _syu_r PASS; test "$SYSTEM_UPGRADED" = true; or set _syu_ev "no package changes (-Syu no-op)"
        set -q _RY_PKG_PAST_PREPARE; and set _syu_r WARN; and set _syu_ev "a pass failed mid-transaction" # its hooks may not have run
        test "$_hook_err" = true; and set _syu_r WARN; and set _syu_ev "$_syu_ev, pacman hook error" # as the PKGS_DEL row
        _phase_record "Packages: pacman -Syu" $_syu_r "$_syu_ev"
    end
    if test -n "$_swap_ev"
        set -l _swap_r PASS; test "$_swap_hook" = true; and set _swap_r WARN; and set _swap_ev "pacman hook error; $_swap_ev"
        _phase_record "Packages: conflict swap" $_swap_r "$_swap_ev" # names what the swap removed
    end
    test "$_fn_err" = false
end

# ── INSTALL PHASE 3: CONFIGURATION (SYSTEM + USER CONFIG FILES, ATOMIC WRITES) ──
function _isf_deploy_set --argument-names use_sudo phase --description "Deploy all destinations from argv[3..]"
    set -l _had_failure false
    for dst in $argv[3..]
        if test "$dst" = /etc/mkinitcpio.conf; and test "$_RY_MKI_REVERTED" = true
            _msg_nocount WARN "  /etc/mkinitcpio.conf held at pre-install content — -Syu failed or was skipped (pacman database locked, seed deploy failed), so the seed was rolled back or never landed (re-run once pacman succeeds)" # the failure's ERR counted, and any restore WARN
            _log "DEPLOY_HELD: /etc/mkinitcpio.conf (MKINITCPIO_REVERT_OK or _NOOP this run, or a failed seed with no snapshot; a re-deploy would land the seed without -Syu)"; continue
        end
        if not _ry_install_file "$dst" $use_sudo # an owed apply is on file before its bytes land
            set _had_failure true; contains -- "$dst" $_RY_BOOT_CRITICAL_DSTS; and _taint
        end
    end
    if test "$_had_failure" = true; _err_cont "$phase file installation failed"; return 1; end
    return 0
end
function _install_system_files --description "Deploy all embedded config files"
    set -l _fn_err false; _progress Configuration; _info "Installing system configuration files..."; _log_section "INSTALL SYSTEM FILES"
    if not _isf_deploy_set true System $SYSTEM_DESTINATIONS; set -g INSTALL_HAD_ERRORS true; set _fn_err true; end
    _info "Installing user configuration files..."; _log_section "INSTALL USER FILES"
    if not _isf_deploy_set false User $USER_DESTINATIONS; set -g INSTALL_HAD_ERRORS true; set _fn_err true; end
    test "$_fn_err" = true; and return 1
    return 0
end

# ── INSTALL PHASE 4: FSTAB OPTS (EXT4 SCAN + AWK REWRITE + PARITY/SIZE GATES) ──
function _fstab_needs_change --description "Scan ext4 entries for missing noatime/lazytime/commit=10"
    set -g _RY_FSTAB_NEEDS_CHANGE false; set -g _RY_FSTAB_COMMIT_OVERRIDES; set -g _RY_FSTAB_MALFORMED; set -l _malformed_warned false
    for line in $argv
        set -l opts_field (printf '%s\n' "$line" | command awk '{ print $4 }')
        if string match -qr '^[0-9]+$' -- "$opts_field"
            _log "FSTAB_SKIP_MALFORMED: digits-only opts field (likely absent options column): $line"; set -ga _RY_FSTAB_MALFORMED "$line"
            if test "$_malformed_warned" = false
                _warn "  /etc/fstab: ext4 entry with a digits-only options field (options column missing) — left untouched; review manually: $line"; set _malformed_warned true
            end
            continue
        end
        if not string match -qr '(^|,)noatime(,|$)' -- "$opts_field"; or not string match -qr '(^|,)lazytime(,|$)' -- "$opts_field"
            or not string match -qr '(^|,)commit=10(,|$)' -- "$opts_field"
            or test (count (string match -ra -- '(?:^|,)commit=' "$opts_field")) -ne 1 # ext4 applies the last commit=: keep exactly one
            or string match -qr '(^|,)(defaults|relatime|atime|strictatime|nolazytime)(,|$)' -- "$opts_field" # tokens ry-verify rejects must force rewrite
            set -g _RY_FSTAB_NEEDS_CHANGE true
            for _c in (string match -rag -- '(?:^|,)commit=([0-9]+)(?=,|$)' "$opts_field"); test "$_c" != 10; and set -ga _RY_FSTAB_COMMIT_OVERRIDES "$_c"; end
        end
    end
end
function _far_build_awk_script --description "_far_awk_rewrite sub: Emit awk script for ext4 mount-opt rewrite"
    string join -- \n \
        '/^[ \t]*#/ || NF < 4 { print; next }' \
        '$3 != "ext4" { print; next }' \
        '$4 ~ /^[0-9]+$/ { print; next }' \
        '$4 ~ /(^|,)noatime(,|$)/ && $4 ~ /(^|,)lazytime(,|$)/ && $4 ~ /(^|,)commit=10(,|$)/ && $4 !~ /(^|,)(defaults|relatime|atime|strictatime|nolazytime)(,|$)/ && (t = $4) != "" && gsub(/(^|,)commit=/, "", t) == 1 { print; next }' \
        '{' \
        '    n = split($4, opts, ",")' \
        '    has_noat = 0; has_lazy = 0; out = ""' \
        '    for (i = 1; i <= n; i++) {' \
        '        o = opts[i]' \
        '        if (o == "") continue' \
        '        if (o == "relatime" || o == "atime" || o == "strictatime" || o == "nolazytime") continue' \
        '        if (o == "defaults") continue' \
        '        if (o ~ /^commit=/) continue' \
        '        if (o == "noatime") has_noat = 1' \
        '        if (o == "lazytime") has_lazy = 1' \
        '        out = (out == "" ? o : out "," o)' \
        '    }' \
        '    if (!has_noat)  out = (out == "" ? "noatime"  : out ",noatime")' \
        '    if (!has_lazy)  out = (out == "" ? "lazytime" : out ",lazytime")' \
        '    out = (out == "" ? "commit=10" : out ",commit=10")' \
        '    pos = 1' \
        '    for (f = 1; f <= 3; f++) {' \
        '        match(substr($0, pos), /[^ \t]+/); pos += RSTART + RLENGTH - 1' \
        '        match(substr($0, pos), /[ \t]+/);  pos += RSTART + RLENGTH - 1' \
        '    }' \
        '    match(substr($0, pos), /[^ \t]+/)' \
        '    print substr($0, 1, pos + RSTART - 2) out substr($0, pos + RSTART + RLENGTH - 1)' \
        '}'
end
function _far_awk_rewrite --argument-names tmpfstab --description "_fstab_atomic_replace sub: Rewrite fstab with awk into tmpfstab via tee"
    set -l _awk_script (_far_build_awk_script | string collect); set -l _tee_err (_mktemp_or_null -p (_tmp_dir) "ry-fstab-tee-err.$fish_pid.XXXXXX"); set -l _awk_err (_mktemp_or_null -p (_tmp_dir) "ry-fstab-awk-err.$fish_pid.XXXXXX")
    _track_tmpfile "$_tee_err"; _track_tmpfile "$_awk_err"
    sudo -n awk "$_awk_script" /etc/fstab 2>"$_awk_err" | sudo -n tee -- "$tmpfstab" >/dev/null 2>"$_tee_err" # awk runs as root
    set -l _ps $pipestatus
    if test "$_ps[1]" -ne 0; or test "$_ps[2]" -ne 0
        set -l _ps_str (string join , -- $_ps); test -z "$_ps_str"; and set _ps_str "(empty)"
        set -l _awk_msg ""; test -n "$_awk_err"; and test -s "$_awk_err"; and set _awk_msg " awk_err="(command head -n 1 -- "$_awk_err" | string trim --)
        set -l _tee_msg ""; test -n "$_tee_err"; and test -s "$_tee_err"; and set _tee_msg " tee_err="(command head -n 1 -- "$_tee_err" | string trim --)
        set -l _how "failed (pipestatus=$_ps_str)$_awk_msg$_tee_msg"; string match -qr -- ' (awk|tee)_err=sudo: ' "$_awk_msg$_tee_msg"; and not sudo -n true 2>/dev/null; and set _how "not run (sudo cache lapsed)" # sudo refused awk or tee
        _rm_tmp "$_awk_err" false; _rm_tmp "$_tee_err" false; _fail "  /etc/fstab: awk/tee rewrite $_how"; return 1
    end
    _rm_tmp "$_awk_err" false; _rm_tmp "$_tee_err" false
    set -l _src_lines (sudo -n awk 'END{print NR}' /etc/fstab 2>/dev/null); set -l _tmp_lines (sudo -n awk 'END{print NR}' "$tmpfstab" 2>/dev/null) # awk is 1-in-1-out: counts must match
    if string match -qr '^[0-9]+$' -- "$_src_lines"; and string match -qr '^[0-9]+$' -- "$_tmp_lines"
        if test "$_src_lines" -ne "$_tmp_lines"
            _fail "  /etc/fstab: rewrite changed line count ($_src_lines → $_tmp_lines) — refusing to install (awk is 1-in-1-out)"
            _log "FSTAB_LINECOUNT_MISMATCH: src=$_src_lines tmp=$_tmp_lines"; return 1
        end
    else
        _log "FSTAB_LINECOUNT_PROBE_SKIP: src='$_src_lines' tmp='$_tmp_lines' (non-numeric; falling back to size gate + findmnt)"
    end
    set -l _tmp_size (sudo -n stat -c '%s' -- "$tmpfstab" 2>/dev/null); set -l _src_size (command stat -c '%s' -- /etc/fstab 2>/dev/null); set -l _min_size 20
    if string match -qr '^[0-9]+$' -- "$_src_size"; and test "$_src_size" -gt 80
        set _min_size (math "floor($_src_size / 4)")
    end
    if test -z "$_tmp_size"; and not sudo -n true 2>/dev/null; _fail "  /etc/fstab: rewrite size probe not run (sudo cache lapsed) — refusing to install"; return 1; end # a lapse is not a short file
    if not string match -qr '^[0-9]+$' -- "$_tmp_size"; or test "$_tmp_size" -lt "$_min_size"
        _fail "  /etc/fstab: rewrite produced a suspiciously small temp file ($_tmp_size bytes < $_min_size) — refusing to install"; return 1
    end
    return 0
end

# ── INSTALL PHASE 4: FSTAB ATOMIC REPLACE (FINDMNT GATE) + _install_fstab_opts ──
function _far_ref_fail --argument-names op tmpfstab --description "_fstab_atomic_replace sub: FAIL a failed or refused cp --preserve=mode or chown --reference"; set -l _w "failed$_RY_SUDO_ERR"; _sudo_refused try; and set _w "not run (sudo cache lapsed)"; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: $op $_w"; end
function _fstab_atomic_replace --description "Atomic /etc/fstab rewrite (mktemp + awk + verify + mv)"
    set -l tmpfstab (sudo -n mktemp -p /etc .ry-install.fstab.XXXXXX 2>/dev/null) # tmpfile in dst parent: same-FS mv -T atomic
    if test -z "$tmpfstab"; set -l _why ""; sudo -n true 2>/dev/null; or set _why " (sudo cache lapsed)"; _fail "  /etc/fstab: mktemp failed$_why"; return 1; end
    _track_tmpfile "$tmpfstab"
    if sudo -n test -L "$tmpfstab" 2>/dev/null; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: temp file is a symlink — aborting"; return 1; end
    if not _far_awk_rewrite "$tmpfstab"; _rm_tmp "$tmpfstab" true; return 1; end
    if not _sudo_try cp --attributes-only --preserve=mode -- /etc/fstab "$tmpfstab"; _far_ref_fail "cp --preserve=mode" "$tmpfstab"; return 1; end # GNU cp copies the mode bits with any POSIX ACL; chmod --reference copies the bits alone
    if not _sudo_try chown --reference=/etc/fstab -- "$tmpfstab"; _far_ref_fail "chown --reference" "$tmpfstab"; return 1; end
    if command -q findmnt
        set -l _vt (_run_resolve_timeout); set -l _vto timeout --foreground --kill-after=10 $_vt # it stats every target; timeout(1) reads 0 as no limit
        set -l _verify_out (command $_vto sudo -n LC_ALL=C.UTF-8 findmnt --verify --tab-file "$tmpfstab" 2>&1); set -l _vrc $status; set -l _new_e # C.UTF-8: the parse-error match reads untranslated lines
        if contains -- "$_vrc" 124 137; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: findmnt --verify timed out or was killed (rc=$_vrc) — refusing to rewrite (fstab unchanged)"; _log "FSTAB_VERIFY_TIMEOUT: rc=$_vrc timeout=$_vt"; return 1; end # no verdict
        if test "$_vrc" -ne 0; and string match -q -- 'sudo: *' $_verify_out[1]; and not sudo -n true 2>/dev/null; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: findmnt --verify not run (sudo cache lapsed) — refusing to rewrite (fstab unchanged)"; return 1; end # no verdict
        set -l _tmp_e (string match -r -- '^\s*\[E\].*' $_verify_out) (string match -rg -- '(parse error at line \d+) -- ignored$' $_verify_out) # an [E] or parse error the original carries is not ours
        if test "$_vrc" -ne 0; and set -q _tmp_e[1]
            set -l _old_e (command $_vto sudo -n LC_ALL=C.UTF-8 findmnt --verify --tab-file /etc/fstab 2>&1 | string match -r -- '^\s*\[E\].*|parse error at line \d+(?= -- ignored$)')
            for _l in $_tmp_e; contains -- "$_l" $_old_e; or set -a _new_e "$_l"; end
            set -q _new_e[1]; or begin; set _vrc 0; _log "FSTAB_VERIFY_PREEXISTING: "(string join -- ' | ' $_tmp_e); end
        end
        if test "$_vrc" -ne 0
            _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: findmnt --verify failed:"; _log "FSTAB_VERIFY_OUT: "(string join -- ' | ' $_verify_out)
            set -l _vsel $_new_e # new entries; none: findmnt itself failed (sudo, read)
            set _vsel $_vsel[1..3]; set -q _vsel[1]; or set _vsel (string match -rv -- '^\s*$' $_verify_out)[1..3] # findmnt's summary line leads
            for _vl in $_vsel; _msg_nocount FAIL "    "(string trim -- "$_vl"); end
            return 1
        end
    else
        _fail "  /etc/fstab: findmnt absent — refusing to rewrite (--verify gate is mandatory; findmnt is a hard dependency)"; _log "FSTAB_VERIFY_REFUSED: findmnt not found"
        _rm_tmp "$tmpfstab" true; return 1
    end
    _awf_make_backup /etc/fstab true # fstab gate is findmnt --verify
    if not _run sudo -n sync -- "$tmpfstab" # the bytes on disk before the rename names them
        set -l _why ""; _sudo_refused; and set _why " (sudo cache lapsed)" # sudo refused it
        _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: flush before the atomic move failed$_why"; return 1
    end
    if not _run sudo -n mv -T -- "$tmpfstab" /etc/fstab
        set -l _why ""; _sudo_refused; and set _why " (sudo cache lapsed)" # sudo refused it
        _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: atomic move failed$_why"; return 1
    end
    _untrack_tmpfile "$tmpfstab"; _run sudo -n sync -- /etc; or _log "FSYNC_DIR_FAIL: /etc/fstab" # the rename itself on disk
    return 0
end
function _install_fstab_opts --description "Add noatime,lazytime,commit=10 to ext4 fstab entries"
    set -g _RY_FSTAB_EVIDENCE "noatime,lazytime,commit=10"; set -g _RY_FSTAB_RESULT PASS # PASS=applied/conformant WARN=malformed SKIP=no fstab --=no ext4
    if not test -f /etc/fstab; _warn "  /etc/fstab not found — skipping"; set -g _RY_FSTAB_EVIDENCE "fstab absent — skipped"; set -g _RY_FSTAB_RESULT SKIP; return 0; end
    set -l _su false
    if not test -r /etc/fstab
        if not sudo -n test -r /etc/fstab 2>/dev/null; set -l _why "not readable (even via sudo) — cannot rewrite (check fstab permissions)"; sudo -n true 2>/dev/null; or set _why "not user-readable and the sudo cache lapsed — cannot rewrite"; _fail "  /etc/fstab $_why"; return 1; end
        _info "  /etc/fstab not user-readable — using sudo for read+rewrite"; set _su true
    end
    set -l ext4_lines (_as $_su awk "$_RY_AWK_EXT4_FILTER" /etc/fstab 2>/dev/null); set -l _scan_rc $status; set -l _short (_as $_su awk "$_RY_AWK_EXT4_MALFORMED_FILTER" /etc/fstab 2>/dev/null); or set _scan_rc $status
    if test "$_scan_rc" -ne 0; _fail "  /etc/fstab: ext4 scan failed (awk rc=$_scan_rc) — not rewritten"; _log "FSTAB_SCAN_FAIL: awk rc=$_scan_rc"; return 1; end # empty must not read as no ext4 entries
    for _sl in $_short; _log "FSTAB_SKIP_MALFORMED: too few fields (options column absent): $_sl"; end # never tuned; ry-verify WARNs them
    test (count $_short) -gt 0; and _warn "  /etc/fstab: ext4-like entry with too few fields — left untouched; review manually: $_short[1]"
    if test -z "$ext4_lines"
        _info "  No ext4 entries in /etc/fstab"; set -g _RY_FSTAB_EVIDENCE "no ext4 entries"; set -g _RY_FSTAB_RESULT --
        test (count $_short) -gt 0; and set -g _RY_FSTAB_RESULT WARN; and set -g _RY_FSTAB_EVIDENCE "no ext4 entries; "(count $_short)" malformed row(s) untouched"
        return 0
    end
    _fstab_needs_change $ext4_lines
    set -l _wf_n (math (count $ext4_lines) - (count $_RY_FSTAB_MALFORMED)); set -l _mal_n (math (count $_RY_FSTAB_MALFORMED) + (count $_short)); set --erase _RY_FSTAB_MALFORMED # left untouched; ry-verify WARNs them: the row must not read PASS
    set -l _ev_ok "already conformant"; set -l _ev_new "applied noatime,lazytime,commit=10"
    if test "$_mal_n" -gt 0; set -g _RY_FSTAB_RESULT WARN; set _ev_ok "conformant; $_mal_n malformed ext4 row(s) untouched"; set _ev_new "applied; $_mal_n malformed ext4 row(s) untouched"; end # fits the 50-column cell
    if test "$_wf_n" -eq 0; set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; _log "FSTAB_OPTS_NOOP: no well-formed ext4 row"; set -g _RY_FSTAB_EVIDENCE "no well-formed ext4 rows; $_mal_n malformed untouched"; return 0; end # nothing tuned: not conformant
    if test "$_RY_FSTAB_NEEDS_CHANGE" = false
        set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; _ok "  /etc/fstab: ext4 entries already have noatime,lazytime,commit=10"
        _log "FSTAB_OPTS_NOOP: ext4 entries already conformant"; set -g _RY_FSTAB_EVIDENCE "$_ev_ok"; return 0
    end
    if test -L /etc/fstab; set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; _fail "  /etc/fstab is a symlink — refusing to rewrite (resolve the symlink first)"; return 1; end # mv -T would replace the link: one that needs no rewrite reads as the file it names
    test (count $_RY_FSTAB_COMMIT_OVERRIDES) -gt 0; and _warn "  /etc/fstab: replacing existing commit= value(s) with commit=10: $_RY_FSTAB_COMMIT_OVERRIDES"
    set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; not _fstab_atomic_replace; and return 1
    _ok "  /etc/fstab: noatime,lazytime,commit=10 applied to ext4 entries"; _log "FSTAB_OPTS: noatime,lazytime,commit=10 applied"; set -g _RY_FSTAB_EVIDENCE "$_ev_new"
    return 0
end

# ── INSTALL PHASE 4: RESOLVED RESTART (CONF.D DROP-IN CHANGED OR STILL OWED) ──
function _configure_services_resolved_restart --description "Restart systemd-resolved when its conf.d drop-in changed this run or is still owed"
    if not test -f /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf; and not sudo -n test -f /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf 2>/dev/null # a 0700 conf.d hides it from this user
        set -l _why "drop-in absent"; set -l _owe "drop-in absent"; set -l _r SKIP; test -x /etc/systemd/resolved.conf.d; or not test -e /etc/systemd/resolved.conf.d; or sudo -n true 2>/dev/null; or begin; set _why "drop-in unreadable (sudo cache lapsed)"; set _owe "sudo lapsed"; end
        contains -- /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf $_RY_DEPLOY_CHANGED_DSTS (_pending_apply_load); and begin; _warn "systemd-resolved restart owed but not run — $_why"; set _r WARN; set _why "$_owe; restart owed (applies next boot)"; end # the cell fits 50 columns
        _phase_record "Services: resolved restart" $_r "$_why"; return 0
    end
    if not contains -- /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf $_RY_DEPLOY_CHANGED_DSTS (_pending_apply_load) # unchanged and none owed: no DNS blip
        _log "RESOLVED_RESTART_SKIP_UNCHANGED: drop-in not changed this run, no restart owed"
        _phase_record "Services: resolved restart" SKIP "drop-in unchanged (no restart pending)"; return 0
    end
    if _run sudo -n systemctl restart -- systemd-resolved.service
        _phase_record "Services: resolved restart" PASS "systemd-resolved restarted"
        _pending_apply_drop /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf # applied: a re-run owes nothing
    else
        set -l _why "restart failed"; set -l _cell "restart failed (applies next boot)"; set -l _key RESOLVED_RESTART_FAIL
        _sudo_refused; and begin; set _why "restart not run (sudo cache lapsed)"; set _cell "not run (sudo cache lapsed); applies next boot"; set _key RESOLVED_RESTART_LAPSE; end # sudo refused it
        _warn "systemd-resolved $_why — drop-in still applies at next boot (non-fatal)"; _log "$_key: context=services"
        _phase_record "Services: resolved restart" WARN "$_cell"
    end
    return 0
end

# ── INSTALL PHASE 4: PKGS_DEL REMOVAL (RDEP-AWARE VIA PACTREE) ──
function _csp_filter_rdeps --argument-names pkg --description "Emit \$pkg when no external installed rdeps; emit nothing (blocked)"
    if not command -q pactree
        if not set -q _RY_PACTREE_MISSING_WARNED
            set -g _RY_PACTREE_MISSING_WARNED true; _warn "pactree not found (install pacman-contrib) — reverse-dependency safety bypassed for PKGS_DEL"
            _log "PACTREE_MISSING: pacman-contrib not installed; rdep filter disabled"
        end
        _log "PACTREE_BYPASS: pkg=$pkg emitted unfiltered (pacman -R will refuse on live rdeps)"; printf '%s\n' "$pkg"; return 0
    end
    set -l _pkg_re (string escape --style=regex -- "$pkg"); set -l _t $PACTREE_TIMEOUT_S
    set -l _raw (command timeout --foreground --kill-after=5 "$_t" pactree -ru -- "$pkg" 2>/dev/null); set -l _prc $status # --foreground: SIGINT reaches child
    if test "$_prc" -ne 0 # the row must not read 'no PKGS_DEL members installed'
        _warn "  $pkg: pactree probe failed — skipping for safety"; _log "PACTREE_PROBE_FAIL: pkg=$pkg rc=$_prc (124/137: timeout; else missing pkg or db error)"
        set -ga _RY_PKG_REMOVE_SKIPS "$pkg:probe-failed"; return 0
    end
    set -l _trimmed (string trim -- $_raw); set -l _stripped (string replace -r '[=<>].*$' '' -- $_trimmed); set -l _nonempty (string match -rv -- '^$' $_stripped); set -l _rdeps_raw (string match -rv -- "^$_pkg_re\$" $_nonempty); set -l _rdeps
    for _r in $_rdeps_raw; contains -- "$_r" $PKGS_DEL; and continue; set -a _rdeps "$_r"; end
    if test (count $_rdeps) -gt 0
        _info "  $pkg: skipped (reverse dependencies: $_rdeps)"; set -ga _RY_PKG_REMOVE_SKIPS "$pkg"; return 0
    end
    printf '%s\n' "$pkg"
end
function _csp_pacman_rm --description "_csp_remove_pkgs sub: One pacman removal, marked in flight (its hooks rebuild the initramfs)"
    set -g _RY_PKG_INFLIGHT true # an interrupted transaction skips its hooks: banner on teardown
    _run sudo -n LC_ALL=C.UTF-8 pacman $argv # C.UTF-8: the hook-error match reads untranslated lines
    set -l _rc $status; test "$_rc" -ne 0; and not _pacman_nocommit $_rc; and set -g _RY_BOOT_CRIT_PENDING true # cut short past prepare: hooks owed until Boot's rebuild
    set --erase -g _RY_PKG_INFLIGHT; return $_rc
end
function _csp_remove_pkgs --description "Remove pkgs via pacman -Rns, per-pkg retry on batch failure"
    if test -f /var/lib/pacman/db.lck
        _err "pacman database is locked (/var/lib/pacman/db.lck) — another pacman may be running, or it is a stale lock from a crashed run"
        _err_cont "  Skipping package removal — remove the lock file manually if no pacman process is active"; set -g INSTALL_HAD_ERRORS true
        set -g _RY_PKG_REMOVE_DBLOCK true; return 0
    end
    set -l _rm_op -Rns # -s cascade only once PKGS_ADD reads explicit
    if not _mark_pkgs_add_explicit # its -D failure warned
        if _sudo_refused; _warn "PKGS_DEL removal not run (sudo cache lapsed)"; set -g _RY_PKG_REMOVE_LAPSE true; _log "PKG_REMOVE_BATCH_LAPSE: $argv"; return 0; end # the batch is refused too
        _msg_nocount WARN "  PKGS_ADD not confirmed explicit — PKGS_DEL removal held; a re-run removes them with -Rns"; _log "PKG_REMOVE_HELD_EXPLICIT: $argv (-Rn would orphan their dependencies, which no re-run removes)"; set -g _RY_PKG_REMOVE_HELD true; return 0
    end
    if _csp_pacman_rm $_rm_op --noconfirm -- $argv
        _ok "Removed: $argv"; _log "PKG_REMOVE_BATCH_OK: $argv"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + (count $argv))
        _pacman_hook_errors "PKGS_DEL removal" _RY_PKG_REMOVE_HOOK_ERR PKG_REMOVE_HOOK_ERROR; return 0
    end
    if test -f /var/lib/pacman/db.lck; _err "pacman database became locked during removal — aborting"; set -g INSTALL_HAD_ERRORS true; set -g _RY_PKG_REMOVE_DBLOCK true; _log "PKG_REMOVE_BATCH_FAIL_DBLOCK: $argv"; return 0; end
    if _sudo_refused; _warn "PKGS_DEL removal not run (sudo cache lapsed) — no per-package retry"; set -g _RY_PKG_REMOVE_LAPSE true; _log "PKG_REMOVE_BATCH_LAPSE: $argv"; return 0; end # a retry is refused too
    _msg_nocount WARN "Batch removal failed — retrying individually to identify failures" # each package the retry fails counts
    _log "PKG_REMOVE_BATCH_FAIL: $argv"; set -l _retry_installed (command pacman -Qq 2>/dev/null)
    if test "$status" -ne 0; _warn "pacman -Qq failed during retry — aborting per-package removal"; _log "PKG_REMOVE_RETRY_QQ_FAIL: pacman -Qq returned non-zero"; return 0; end
    set -l _retry_failed; set -l _now $_retry_installed
    for pkg in $argv
        contains -- "$pkg" $_retry_installed; or begin; _log "PKG_REMOVE_BATCH_GONE: $pkg (absent after the failed batch)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); continue; end # the failed batch took it
        if not contains -- "$pkg" $_now # gone since the snapshot: an earlier member's cascade took it
            _log "PKG_REMOVE_CASCADE_OK: $pkg (an earlier member's $_rm_op removed it)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); continue
        end
        if not _csp_pacman_rm $_rm_op --noconfirm -- "$pkg"
            set -a _retry_failed "$pkg" # judged after the loop: a later member's cascade can still take it
        else
            _log "PKG_REMOVE_OK: $pkg"
            set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); _pacman_hook_errors "PKGS_DEL removal" _RY_PKG_REMOVE_HOOK_ERR PKG_REMOVE_HOOK_ERROR
            set -l _q (command pacman -Qq 2>/dev/null); and set _now $_q # its -s cascade can take a later member
        end
    end
    test (count $_retry_failed) -gt 0; or return 0
    set -l _left (command pacman -Qq 2>/dev/null); set -l _left_rc $status
    for pkg in $_retry_failed
        if test "$_left_rc" -eq 0; and not contains -- "$pkg" $_left
            _log "PKG_REMOVE_CASCADE_OK: $pkg (own $_rm_op failed; a later member's $_rm_op removed it)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1)
        else if test "$_left_rc" -eq 0; and _csp_pacman_rm $_rm_op --noconfirm -- "$pkg" # its dependents went after it: a retry can succeed
            _log "PKG_REMOVE_OK: $pkg (retried after the later members)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1)
            _pacman_hook_errors "PKGS_DEL removal" _RY_PKG_REMOVE_HOOK_ERR PKG_REMOVE_HOOK_ERROR; set -l _q (command pacman -Qq 2>/dev/null); and set _left $_q
        else
            set -l _why ""; set -l _key PKG_REMOVE_FAIL
            _sudo_refused; and begin; set _why " (sudo cache lapsed)"; set _key PKG_REMOVE_LAPSE; end # sudo refused it
            _warn "Failed to remove $pkg$_why"; _log "$_key: $pkg"
        end
    end
end
function _configure_services_pkg_remove --description "Remove PKGS_DEL packages (rdep-aware via pactree)"
    if not command -q pacman; _warn "pacman not found — skipping PKGS_DEL removal"; _phase_record "Services: PKGS_DEL removal" SKIP "pacman not found"; return 0; end
    if test "$_RY_BOOT_TAINTED" = true # -Rns runs pacman's initramfs hook, which Boot now refuses
        _msg_nocount WARN "PKGS_DEL removal held — an earlier phase failed this run; a clean re-run removes them" # the tainting failure counted
        _log "PKG_REMOVE_HELD: boot state tainted (Boot refuses its rebuild; a removal would trigger one via pacman hooks)"
        _phase_record "Services: PKGS_DEL removal" SKIP "held: boot state tainted this run"; return 0
    end
    set -g _RY_PKG_REMOVE_SKIPS; set -g _RY_PKGS_REMOVED_COUNT 0; set -g _RY_PKG_REMOVE_DBLOCK false; set -g _RY_PKG_REMOVE_LAPSE false; set -g _RY_PKG_REMOVE_HELD false; set -g _RY_PKG_REMOVE_HOOK_ERR false; set -l to_del
    set -l _del_installed (command pacman -Qq 2>/dev/null)
    if test "$status" -ne 0 # -Q takes no db.lck: a local-db read error; empty would misreport
        _warn "pacman -Qq failed (local database read error) — skipping PKGS_DEL removal"; _log "PKG_REMOVE_QQ_FAIL: pacman -Qq returned non-zero"
        _phase_record "Services: PKGS_DEL removal" WARN "pacman query failed — skipped"; return 0
    end
    set -l _del_list $PKGS_DEL
    for pkg in $_del_list
        contains -- "$pkg" $_del_installed; or continue
        for _emit in (_csp_filter_rdeps "$pkg"); test -z "$_emit"; and continue; contains -- "$_emit" $to_del; and continue; set -a to_del "$_emit"; end
    end
    set -l _skip_count (count $_RY_PKG_REMOVE_SKIPS); set -l _del_count (count $to_del); set -l _pf (count (string match -- '*:probe-failed' $_RY_PKG_REMOVE_SKIPS))
    set -l _skw rdep-skipped; test "$_pf" -gt 0; and set _skw skipped; and test "$_pf" -eq "$_skip_count"; and set _skw probe-failed # the row names the skip kind
    if test "$_skip_count" -gt 0
        if string match -qv -- '*:probe-failed' $_RY_PKG_REMOVE_SKIPS; set -l _sk "required by other installed packages"; test "$_pf" -gt 0; and set _sk "$_sk, or pactree probe failed"; _warn "  Skipped ($_sk): $_RY_PKG_REMOVE_SKIPS"; else; _msg_nocount WARN "  Skipped (pactree probe failed): $_RY_PKG_REMOVE_SKIPS"; end # rdep skips print INFO only; each probe failure warned
        _log "PKG_REMOVE_SKIPS: $_RY_PKG_REMOVE_SKIPS"
    end
    if test "$_del_count" -gt 0; _log "PKG_REMOVE_REQUESTED: $to_del"; _csp_remove_pkgs $to_del; end
    if test "$_RY_PKG_REMOVE_DBLOCK" = true
        _phase_record "Services: PKGS_DEL removal" FAIL "pacman database locked — 0 of $_del_count removed"
    else if test "$_RY_PKG_REMOVE_HELD" = true
        _phase_record "Services: PKGS_DEL removal" WARN "held: PKGS_ADD not confirmed explicit"
    else if test "$_RY_PKG_REMOVE_LAPSE" = true
        set -l _lw "not run (sudo cache lapsed)"; test "$_skip_count" -gt 0; and set _lw "$_lw, $_skip_count $_skw"; _phase_record "Services: PKGS_DEL removal" WARN "$_lw"
    else if test "$_del_count" -eq 0; and test "$_skip_count" -eq 0
        _phase_record "Services: PKGS_DEL removal" "--" "no PKGS_DEL members installed"
    else if test "$_del_count" -eq 0
        _phase_record "Services: PKGS_DEL removal" WARN "$_skip_count $_skw"
    else if test "$_RY_PKG_REMOVE_HOOK_ERR" = true
        set -l _hk "removed $_RY_PKGS_REMOVED_COUNT of $_del_count, pacman hook error"; test "$_skip_count" -gt 0; and set _hk "$_hk, $_skip_count $_skw"
        _phase_record "Services: PKGS_DEL removal" WARN "$_hk"
    else if test "$_RY_PKGS_REMOVED_COUNT" -lt "$_del_count"
        set -l _rm_ev "removed $_RY_PKGS_REMOVED_COUNT of $_del_count"; sudo -n true 2>/dev/null; or set _rm_ev "$_rm_ev (sudo cache lapsed)"
        test "$_skip_count" -gt 0; and set _rm_ev "$_rm_ev, $_skip_count $_skw"; _phase_record "Services: PKGS_DEL removal" WARN "$_rm_ev"
    else if test "$_skip_count" -gt 0
        _phase_record "Services: PKGS_DEL removal" WARN "removed $_RY_PKGS_REMOVED_COUNT, $_skip_count $_skw"
    else
        _phase_record "Services: PKGS_DEL removal" PASS "removed $_RY_PKGS_REMOVED_COUNT package(s)"
    end
    return 0
end

# ── INSTALL PHASE 4: MASK + FIREWALL HANDOFF (NFTABLES LIVE BEFORE UFW FLUSH) ──
function _csm_filter_units --description "_configure_services_mask sub: Pre-filter unit list"
    for _unit in $argv # per-unit avoids batched positional drift
        set -l _state (command systemctl is-enabled -- $_unit 2>/dev/null | string trim --)
        if test "$_state" = masked
            set -l _act (command systemctl show --value --property=ActiveState -- $_unit 2>/dev/null); contains -- "$_act" active activating reloading refreshing; or begin; _log "MASK_ALREADY: $_unit"; continue; end # as ry-verify: a start job in flight runs too
            _log "MASK_ACTIVE_RETRY: $_unit (masked but still running: mask --now stops it)"
        end
        if test -z "$_state"; and test "$_RY_SYSTEMD_VER" -ge 253 2>/dev/null # 253+ answers not-found for a missing unit: empty is a failed query
            _log "MASK_PROBE_EMPTY: $_unit (is-enabled printed nothing; masking it anyway)"; printf '%s\n' "$_unit"; continue
        end
        if test -z "$_state"; or test "$_state" = not-found # systemd 253+ prints not-found; 250-252 print nothing
            set -l _act (command systemctl show --value --property=ActiveState -- $_unit 2>/dev/null); contains -- "$_act" active activating reloading refreshing; or begin; _info "Mask skip (unit not installed): $_unit"; _log "MASK_NOT_INSTALLED: $_unit"; continue; end # ry-verify fails one still running
            _log "MASK_GONE_ACTIVE: $_unit (unit file gone but still running: mask --now stops it)"
        end
        printf '%s\n' "$_unit"
    end
end
function _csm_retry_individual --description "_configure_services_mask sub: Per-unit retry after batch mask failed"
    set -l _ret 0; set -g _RY_MASK_STOP_FAILS; set -g _RY_MASK_FAILS # the mask row names them: stop fails WARN, mask fails FAIL
    for _unit in $argv
        if _run sudo -n systemctl mask --now -- $_unit
            _ok "Masked: $_unit"
        else
            set -l _state (command systemctl is-enabled -- $_unit 2>/dev/null | string trim --)
            if _sudo_refused # sudo refused the mask: no stop failure
                _err "Failed to mask: $_unit (sudo cache lapsed; is-enabled=$_state)"; _log "MASK_LAPSE: unit=$_unit is-enabled=$_state"
                set -ga _RY_MASK_FAILS $_unit; set _ret 1
            else if test "$_state" = masked # --now stops only after a successful mask: the stop failed
                _warn_loud "Masked but failed to stop: $_unit (stays inactive from next boot)" # loud: install pins QUIET
                _log "MASK_OK_STOP_FAIL: unit=$_unit"; set -ga _RY_MASK_STOP_FAILS $_unit
            else
                _err "Failed to mask: $_unit (is-enabled=$_state)"; _log "MASK_FAIL: unit=$_unit is-enabled=$_state"; set -ga _RY_MASK_FAILS $_unit; set _ret 1
            end
        end
    end
    return $_ret
end
function _nft_input_drop_live --description "True when live inet/filter/input chain has policy drop (rc 2: unprobed, sudo cache lapsed)"
    command -q nft; or return 1; sudo -n true 2>/dev/null; or return 2
    set -l _in_chain (_as true env LC_ALL=C nft list chain inet filter input 2>/dev/null)
    string match -qr -- '^\s*type filter hook input\b.*\spolicy drop;' $_in_chain; and return 0 # hook line only: a rule comment naming "policy drop" must not pass
    sudo -n true 2>/dev/null; or return 2; return 1 # a lapse at the read is no verdict
end
function _csm_enable_nftables_first --description "_configure_services_mask sub: Activate nftables before the ufw flush + mask"
    contains -- ufw.service $MASK; or return 0
    contains -- nftables.service $EXPECTED_SERVICES; or begin; _warn "nftables.service is not in EXPECTED_SERVICES — the default-deny cannot be confirmed live before the ufw flush"; _log "NFT_PRE_ENABLE_UNMANAGED: nftables.service not in EXPECTED_SERVICES"; return 1; end # the ufw lines that follow restate it
    if _nft_input_drop_live; _log "NFT_PRE_ENABLE_SKIP: ruleset already live"; return 0; end
    command systemctl is-enabled --quiet -- nftables.service 2>/dev/null; or set -g _RY_NFT_FIRST_ENABLED true # the enable row counts it as this run's
    _run sudo -n systemctl enable --now -- nftables.service; _nft_input_drop_live; set -l _nl $status
    if test "$_nl" -eq 0
        _ok "nftables.service enabled — default-deny ruleset confirmed live before the ufw flush (oneshot: unit state reads inactive)"; _log "NFT_PRE_ENABLE_OK"; return 0
    end
    set -l _why "NOT confirmed live"; set -l _key "NFT_PRE_ENABLE_FAIL: live ruleset unconfirmed"; test "$_nl" -eq 2; and begin; set _why "not probed (sudo cache lapsed)"; set _key "NFT_PRE_ENABLE_LAPSE: live ruleset unprobed"; end
    _warn "nftables default-deny ruleset $_why before the ufw flush"; _log "$_key"; return 1
end
function _csm_prepare_ufw_masking --argument-names nft_live --description "_configure_services_mask sub: Flush ufw before its mask (rc 1 withheld, 2 firewall unconfirmed)"
    if test "$nft_live" != true
        set -l _ufs (command systemctl is-enabled -- ufw.service 2>/dev/null | string trim --)
        if test "$_ufs" = masked # masked earlier (ufw binary or not): nothing filters until nft is up
            if not sudo -n true 2>/dev/null # the nft probe needs sudo: unprobed is not down
                _warn_loud_cont "SECURITY: host firewall unverified — ufw.service is masked and the nftables ruleset could not be probed (sudo cache lapsed)" # loud; nftables-first counted it
                _log "UFW_MASK_DEFERRED: nft_live=$nft_live (ufw.service already masked; nftables unprobed: sudo cache lapsed)"; return 2
            end
            _warn_loud_cont "SECURITY: no host firewall live — ufw.service is masked and the nftables default-deny is not confirmed; diagnose: systemctl status nftables.service; sudo nft -c -f /etc/nftables.conf" # loud; nftables-first counted it
            _log "UFW_MASK_DEFERRED: nft_live=$nft_live (ufw.service already masked: no default-deny live)"; return 2
        end
        command -q ufw; or return 0 # binary absent: nothing to flush
        _msg_nocount WARN "ufw.service mask withheld this run — nftables default-deny not confirmed live; mask --now stops ufw (ufw-init stop flushes) and would leave the host unfirewalled until reboot; re-run after nftables.service starts" # nftables-first counted it
        _log "UFW_MASK_DEFERRED: nft_live=$nft_live (ufw.service left unmasked to avoid an unfirewalled window)"; return 1
    end
    command -q ufw; or return 0 # binary absent: nothing to flush
    set -l _state (command systemctl is-active -- ufw.service 2>/dev/null | string trim --)
    if test "$_state" = active
        if _run sudo -n ufw --force disable
            _ok "ufw disabled — netfilter rules flushed (nftables default-deny live)"; _log "UFW_RULE_FLUSH_OK"
        else
            set -l _why failed; set -l _key UFW_RULE_FLUSH_FAIL
            _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key UFW_RULE_FLUSH_LAPSE; end # sudo refused it
            _warn "ufw --force disable $_why — withholding the ufw.service mask this run so a stop-triggered flush never fires in an unknown state"
            _log "$_key: mask deferred"; return 1
        end
    else
        _log "UFW_RULE_FLUSH_SKIP: ufw.service is-active=$_state"
    end
    set -l _ufs (command systemctl is-enabled -- ufw.service 2>/dev/null | string trim --); set -l _say _warn; set -l _mk "masked next"
    test "$_ufs" = masked; and set _say _info; and set _mk "already masked" # steady-state posture note
    $_say "SECURITY: ufw rules inert (flushed or already inactive) — ufw.service $_mk by profile; nftables default-deny-inbound is the active host firewall"
    _log "SECURITY_POSTURE: ufw rules inert, ufw.service is-enabled=$_ufs ($_mk); nftables default-deny-inbound active (/etc/nftables.conf)"; return 0
end
function _configure_services_mask --description "Apply MASK list; batch-mask with per-unit retry"
    set -l safe_mask $MASK; set -l _res PASS; set -l _held ""
    if contains -- ufw.service $safe_mask # nftables-first: mask --now stops ufw; default-deny first
        set -l _nft_live false; _csm_enable_nftables_first; and set _nft_live true; _csm_prepare_ufw_masking $_nft_live; set -l _pu_rc $status
        if test "$_pu_rc" -ne 0
            set safe_mask (string match -v -- ufw.service $safe_mask); set _res WARN; set _held "; ufw.service withheld, re-run"
            test "$_pu_rc" -eq 2; and set _held "; no firewall: nftables down"; and not sudo -n true 2>/dev/null; and set _held "; firewall unprobed (sudo)" # ufw masked earlier: nft down or unprobed
        end
    end
    if test (count $safe_mask) -eq 0
        if test -n "$_held"; _phase_record "Services: mask units" WARN "nothing masked$_held"; return 0; end # MASK held only ufw.service
        _phase_record "Services: mask units" "--" "MASK list empty"; return 0
    end
    set -l _to_mask (_csm_filter_units $safe_mask)
    if test (count $_to_mask) -eq 0
        set -l _all_ev "all "(count $safe_mask)" already masked or not installed"; test -n "$_held"; and set _all_ev "rest masked/absent$_held" # held form fits the 50-column cell
        _phase_record "Services: mask units" $_res "$_all_ev"; return 0
    end
    set -l _mask_count (count $_to_mask)
    if _run sudo -n systemctl mask --now -- $_to_mask
        _phase_record "Services: mask units" $_res "masked $_mask_count unit(s)$_held"; return 0
    end
    if _sudo_refused # sudo refused the batch: a per-unit retry is refused too
        _err "Unit mask not run (sudo cache lapsed) — no per-unit retry"; _log "MASK_BATCH_LAPSE: $_to_mask"
        _phase_record "Services: mask units" FAIL "not run (sudo cache lapsed)$_held; units: $_to_mask"; return 1
    end
    _msg_nocount WARN "Batch mask failed — retrying individually to identify failures" # each unit the retry fails counts
    _log "MASK_BATCH_FAIL: $_to_mask"; _csm_retry_individual $_to_mask; set -l _rc $status
    if test "$_rc" -eq 0; and test (count $_RY_MASK_STOP_FAILS) -gt 0
        _phase_record "Services: mask units" WARN "masked$_held; stop failed: $_RY_MASK_STOP_FAILS" # the note leads: 50-column cell
    else if test "$_rc" -eq 0
        _phase_record "Services: mask units" $_res "$_mask_count masked (retry)$_held"
    else
        set -l _mw failed; sudo -n true 2>/dev/null; or set _mw "failed (sudo cache lapsed)"
        set -l _sf ""; test (count $_RY_MASK_STOP_FAILS) -gt 0; and set _sf "; "(count $_RY_MASK_STOP_FAILS)" unstopped"; _phase_record "Services: mask units" FAIL "$_mw$_held$_sf; units: $_RY_MASK_FAILS"
    end
    return $_rc
end

# ── INSTALL PHASE 4: ENABLE UNITS + REGDOM + ORCHESTRATOR (_install_configure_services) ──
function _cse_collect_units --description "Collect system units to enable"
    set -l _enable; set -g _RY_ENABLE_MISSING # absent units: the enable row WARNs, as ry-verify does
    for _exp in $EXPECTED_SERVICES
        set -l _st (command systemctl is-enabled -- "$_exp" 2>/dev/null | string trim --)
        if test -z "$_st"; and test "$_RY_SYSTEMD_VER" -ge 253 2>/dev/null # 253+ answers not-found for a missing unit: empty is a failed query
            _log "ENABLE_PROBE_EMPTY: unit=$_exp (is-enabled printed nothing; enabling it anyway)"; set -a _enable "$_exp"
        else if test -z "$_st"; or test "$_st" = not-found # an enable would fail: skip it
            _warn "$_exp: not installed — skipping enable"; _log "ENABLE_NOT_INSTALLED: unit=$_exp"; set -ga _RY_ENABLE_MISSING "$_exp"
        else if test "$_st" = enabled; and contains -- "$_exp" $_RY_PKG_MANAGED_SERVICES # enabled already (the CachyOS installer enables NetworkManager; no systemd preset does): left as is
            _ok "$_exp: already enabled (left as is)"; _log "ENABLE_ALREADY: unit=$_exp (left as is)"
        else
            set -a _enable "$_exp"
        end
    end
    test (count $_enable) -gt 0; and printf '%s\n' $_enable
end
function _cse_batch_enable --description "Batch enable system units (rc 2: sudo cache lapsed)"
    set -g _RY_ENABLE_START_FAILS; set -g _RY_ENABLE_FAILS # the enable row names them: start fails WARN, enable fails FAIL
    test (count $argv) -eq 0; and return 0
    _run sudo -n systemctl enable --now -- $argv; and return 0
    if _sudo_refused # sudo refused the batch: a per-unit retry is refused too
        _err "Unit enable not run (sudo cache lapsed) — no per-unit retry"; _log "ENABLE_BATCH_LAPSE: $argv"
        set -g INSTALL_HAD_ERRORS true; set -ga _RY_ENABLE_FAILS $argv; return 2
    end
    _msg_nocount WARN "Batch enable failed — retrying individually to identify failures" # each unit the retry fails counts
    _log "ENABLE_BATCH_FAIL: $argv"; set -l _ret 0
    for _unit in $argv
        if _run sudo -n systemctl enable --now -- $_unit
            _ok "Enabled: $_unit"
        else
            set -l _enabled_state (command systemctl is-enabled -- $_unit 2>/dev/null | string trim --)
            if _sudo_refused # sudo refused the enable: no start failure
                _err "Failed to enable: $_unit (sudo cache lapsed; is-enabled=$_enabled_state)"; _log "ENABLE_LAPSE: unit=$_unit is-enabled=$_enabled_state"
                set -g INSTALL_HAD_ERRORS true; set -ga _RY_ENABLE_FAILS $_unit; set _ret 1
            else if contains -- "$_enabled_state" enabled alias static indirect generated # persistent states only: linked* read not-enabled (is-enabled rc 1)
                _warn_loud "Enabled but failed to start: $_unit (will activate at next boot if config is fixed)" # loud: install pins QUIET
                _warn_loud_cont "  Diagnose: systemctl status $_unit; journalctl -u $_unit -b"; _log "ENABLE_OK_START_FAIL: unit=$_unit is-enabled=$_enabled_state"
                set -ga _RY_ENABLE_START_FAILS $_unit
            else
                _err "Failed to enable: $_unit (is-enabled=$_enabled_state)"; _log "ENABLE_FAIL: unit=$_unit is-enabled=$_enabled_state"; set -g INSTALL_HAD_ERRORS true; set -ga _RY_ENABLE_FAILS $_unit; set _ret 1
            end
        end
    end
    return $_ret
end
function _cse_start_preset --argument-names batch_rc --description "_configure_services_enable sub: Start an already-enabled _RY_PKG_MANAGED_SERVICES unit that is not running"
    for _u in $_RY_PKG_MANAGED_SERVICES
        contains -- "$_u" $EXPECTED_SERVICES; or continue; contains -- "$_u" $argv[2..]; and continue # argv[2..]: the batch's units, reported there
        set -l _st (command systemctl is-enabled -- "$_u" 2>/dev/null | string trim --); test "$_st" = enabled; or continue # the already-enabled branch skipped only these
        set -l _act (command systemctl show --value --property=ActiveState -- "$_u" 2>/dev/null); contains -- "$_act" active activating reloading refreshing; and continue
        if test "$batch_rc" != 2; and _run sudo -n systemctl start -- "$_u" # start only: it is enabled already
            _ok "Started: $_u (already enabled; was $_act)"; _log "PRESET_START_OK: unit=$_u was=$_act"
        else
            set -l _why "failed to start"; set -l _hint "will activate at next boot if config is fixed"; set -l _key PRESET_START_FAIL
            test "$batch_rc" = 2; or _sudo_refused; and begin; set _why "not started (sudo cache lapsed)"; set _hint "starts at next boot"; set _key PRESET_START_LAPSE; end # sudo refused it, or the batch (rc 2): no start ran
            _warn_loud "Enabled but $_why: $_u ($_hint)" # loud: install pins QUIET
            test "$_key" = PRESET_START_FAIL; and _warn_loud_cont "  Diagnose: systemctl status $_u; journalctl -u $_u -b"; _log "$_key: unit=$_u was=$_act"; set -ga _RY_ENABLE_START_FAILS "$_u"
        end
    end
end
function _configure_services_enable --description "Batch-enable system units (per-unit retry on batch failure)"
    set -l _ret 0; set -l _units (_cse_collect_units); set -l _enable_count (count $_units); set -l _pre_en 0 # already enabled: enable --now only re-asserts them — except the oneshot nftables.service: --now re-runs nft -f (flush ruleset), the step that applies a changed nftables.conf in a full run
    for _u in $_units; test "$_u" = nftables.service; and set -q _RY_NFT_FIRST_ENABLED; and continue; command systemctl is-enabled --quiet -- $_u 2>/dev/null; and set _pre_en (math $_pre_en + 1); end # nftables-first enabled it this run
    test "$_enable_count" -gt 0; and _log "ENABLE_PRE_ENABLED: $_pre_en/$_enable_count already enabled"
    _cse_batch_enable $_units; set -l _be $status; _cse_start_preset $_be $_units # after the batch: it resets the lists the row reads
    if test "$_be" -ne 0
        set -l _ew "enable failed"; test "$_be" -eq 2; and set _ew "not run (sudo cache lapsed)" # rc 2: sudo refused the batch
        test "$_be" -ne 2; and not sudo -n true 2>/dev/null; and set _ew "$_ew (sudo cache lapsed)"
        set -l _sf ""; test (count $_RY_ENABLE_START_FAILS) -gt 0; and set _sf "; "(count $_RY_ENABLE_START_FAILS)" unstarted"; _phase_record "Services: enable units" FAIL "$_ew$_sf; units: $_RY_ENABLE_FAILS"
        set _ret 1
    else if test (count $_RY_ENABLE_START_FAILS) -gt 0
        _phase_record "Services: enable units" WARN "enabled, not started: $_RY_ENABLE_START_FAILS"
    else if test "$_enable_count" -eq 0; and set -q _RY_ENABLE_MISSING[1]
        _phase_record "Services: enable units" WARN "not installed: $_RY_ENABLE_MISSING"
    else if test "$_enable_count" -eq 0
        _phase_record "Services: enable units" "--" "no units to enable"
    else if set -q _RY_ENABLE_MISSING[1]
        _phase_record "Services: enable units" WARN "$_enable_count enabled; not installed: $_RY_ENABLE_MISSING" # the note leads: 50-column cell
    else if test "$_pre_en" -eq "$_enable_count"
        _phase_record "Services: enable units" PASS "all $_enable_count already enabled"
    else
        _phase_record "Services: enable units" PASS "enabled "(math $_enable_count - $_pre_en)" of $_enable_count unit(s), $_pre_en already enabled"
    end
    return $_ret
end
function _apply_wireless_regdom --description "Apply the wireless regulatory domain (\$COUNTRY) at runtime"
    set -g _RY_REGDOM_RESULT WARN; set -g _RY_REGDOM_EVIDENCE ""
    if not command -q iw
        _warn "  Wireless regulatory domain: iw(8) absent — $COUNTRY not applied until iw is installed (cachyos-iw-set-regdomain needs it)"
        set -g _RY_REGDOM_EVIDENCE "iw(8) absent — not applied (install iw)"; return 0
    end
    _info "  Wireless regulatory domain → $COUNTRY"
    if _run sudo -n iw reg set "$COUNTRY"
        set -g _RY_REGDOM_RESULT PASS; set -g _RY_REGDOM_EVIDENCE "country $COUNTRY set"; return 0
    end
    set -l _ev "iw reg set failed"; _sudo_refused; and set _ev "sudo cache lapsed" # refused: iw never ran
    _warn "$_ev ($COUNTRY) — applies via /etc/iw-regdomain (cachyos-iw-set-regdomain)"
    set -g _RY_REGDOM_RESULT WARN; set -g _RY_REGDOM_EVIDENCE "$_ev — applies via /etc/iw-regdomain"; return 0
end
function _install_configure_services --description "Phase 4: fstab opts, resolved restart, package removal, mask, enable, regdom"
    _progress Services; _info "Post-installation tasks..."; set -l _ret 0
    if _install_fstab_opts
        _phase_record "Services: fstab options" "$_RY_FSTAB_RESULT" "$_RY_FSTAB_EVIDENCE"
    else
        set -l _fe "see JSONL log"; sudo -n true 2>/dev/null; or set _fe "sudo cache lapsed — see JSONL log"; _phase_record "Services: fstab options" FAIL "$_fe"; set _ret 1
    end
    _configure_services_resolved_restart; _configure_services_pkg_remove; _configure_services_mask; or set _ret 1; _configure_services_enable; or set _ret 1
    _apply_wireless_regdom; _phase_record "Services: regulatory domain" "$_RY_REGDOM_RESULT" "$_RY_REGDOM_EVIDENCE"; return $_ret
end

# ── BOOT PATH RESOLUTION (ESP + $BOOT VIA BOOTCTL / FINDMNT) + VFAT FALLBACK GUARD ──
function _bootctl_dir --argument-names flag logtag fallnote --description "Probe bootctl path (user then sudo); empty on failure"
    command -q bootctl; or return 0
    set -l _p (command env -u SYSTEMD_ESP_PATH -u SYSTEMD_XBOOTLDR_PATH -u SYSTEMD_RELAX_ESP_CHECKS -u SYSTEMD_RELAX_XBOOTLDR_CHECKS bootctl $flag 2>/dev/null | string trim -- | string trim -r -c / --) # root's view: sudo's env_reset and sdboot-manage's pacman hooks never see these
    if test -z "$_p"
        set _p (sudo -n bootctl $flag 2>/dev/null | string trim -- | string trim -r -c / --); set -l _bc_ps $pipestatus
        test "$_bc_ps[1]" -ne 0; and _log "$logtag: bootctl $flag rc=$_bc_ps[1] (sudo lapse or bootctl error); $fallnote"
    end
    printf '%s' "$_p"
end
function _resolve_esp --description "Resolve EFI system partition path (cached; empty result also cached)"
    if set -q -g _RY_ESP_TRIED; printf '%s' "$_RY_ESP_PATH"; return 0; end
    set -l _p (_bootctl_dir -p ESP_BOOTCTL_PIPE_FAIL "falling through to findmnt"); set -g _RY_ESP_VIA bootctl # the ESP layout check reads how
    if test -z "$_p"; or begin; not test -d "$_p"; and not sudo -n test -d "$_p" 2>/dev/null; end
        set -g _RY_ESP_VIA findmnt
        for _candidate in /efi /boot/efi /boot/EFI /boot # only independently-mounted vfat (plain dir: findmnt empty)
            set -l _fs (command findmnt -no FSTYPE -- "$_candidate" 2>/dev/null | string trim -- | string match -v -- autofs)[-1] # topmost real entry (an automounted ESP prints autofs, then vfat)
            if test "$_fs" = vfat; set _p "$_candidate"; break; end
        end
    end
    if test -z "$_p"; or begin; not test -d "$_p"; and not sudo -n test -d "$_p" 2>/dev/null; end
        if test -d /boot; or sudo -n test -d /boot 2>/dev/null
            set _p /boot; set -g _RY_ESP_FALLBACK true; set -g _RY_ESP_VIA fallback; _warn "  ESP autodetect failed — defaulting to /boot; verify the systemd-boot mount: findmnt /boot"
            _log "ESP_RESOLVE_FALLBACK: bootctl/findmnt failed, defaulting to /boot"
        else
            _msg_nocount INFO "  ESP autodetect failed AND /boot is not a directory — cannot resolve boot path" # each caller grades an empty $BOOT
            _log "ESP_RESOLVE_HARD_FAIL: bootctl/findmnt failed AND /boot missing"; set _p ""; set -g _RY_ESP_VIA none
        end
    else
        set -g _RY_ESP_FALLBACK false
    end
    set -g _RY_ESP_PATH "$_p"; set -g _RY_ESP_TRIED true; printf '%s' "$_p"
end
function _resolve_boot_path --description "Resolve \$BOOT (XBOOTLDR if present, else ESP) per BLS (cached; empty result also cached)"
    if set -q -g _RY_BOOT_TRIED; printf '%s' "$_RY_BOOT_PATH"; return 0; end
    set -l _p (_bootctl_dir -x BOOT_BOOTCTL_PIPE_FAIL "falling through to ESP"); set -g _RY_BOOT_VIA bootctl # with no ESP from -p: an XBOOTLDR
    test -z "$_p"; or begin; not test -d "$_p"; and not sudo -n test -d "$_p" 2>/dev/null; end; and begin; set _p (_resolve_esp); set -g _RY_BOOT_VIA esp; end
    set -g _RY_BOOT_PATH "$_p"; set -g _RY_BOOT_TRIED true; printf '%s' "$_p"
end
function _sdboot_fallback_vfat_ok --description "Refuse sdboot when ESP fell back to a non-vfat /boot (rc 0=ok 1=refuse)"
    set -q -g _RY_ESP_TRIED; or _resolve_esp >/dev/null # the ESP resolver sets the flag; bootctl -x skips it
    set -q _RY_ESP_FALLBACK; and test "$_RY_ESP_FALLBACK" = true; or return 0
    set -l _boot_fs (command findmnt -n -o FSTYPE /boot 2>/dev/null | string trim -- | string match -v -- autofs)[-1] # topmost real entry (autofs placeholder ignored; none → refuse)
    if test "$_boot_fs" = vfat; return 0; end
    test -n "$_boot_fs"; or set _boot_fs none # not a mount point: findmnt prints nothing
    set -g _RY_SDBOOT_REFUSE_FS "$_boot_fs"; set -g _RY_BOOT_REFUSED true # gate refusal: the banner must not prescribe the gen by hand
    _err "ESP autodetect fell back to /boot, which is not vfat (fstype=$_boot_fs) — refusing to continue"
    _err_cont "  No vfat ESP found (bootctl failed; /boot fstype=$_boot_fs) — mount the ESP, then re-run"
    _log "SDBOOT_APPLY_REFUSED: esp_fallback=true boot_fstype=$_boot_fs"; return 1
end
function _esp_layout_ok --argument-names bp --description "_install_preflight and _ry_do_install_file sub: ESP mounted at /boot or /boot linked to it, \$BOOT on it (no XBOOTLDR)"
    set -l _esp (_resolve_esp); set -l _rb; command -q realpath; and set _rb (command realpath -- /boot 2>/dev/null); test -n "$_rb"; or set _rb /boot # /boot linked to the ESP: loader.conf still lands there
    set -l _xb false; test "$_RY_BOOT_VIA" = bootctl; and test "$_RY_ESP_VIA" != bootctl; and set _xb true # bootctl -x found $BOOT, -p no ESP
    if test "$_xb" = true; and not sudo -n true 2>/dev/null # -p may have failed for the lapse alone
        set -g _RY_ESP_LAYOUT "ESP unresolved, sudo cache lapsed"; _err "Cannot resolve the ESP (sudo cache lapsed) — re-run"; _log "ESP_LAYOUT_LAPSE: boot=$bp"; return 2 # 2: sudo lapse
    end
    test "$_xb" = false; and test "$bp" = "$_esp"; and test "$_esp" = "$_rb"; and return 0
    set -g _RY_ESP_LAYOUT "ESP=$_esp, \$BOOT=$bp"; test "$_xb" = true; and set -g _RY_ESP_LAYOUT "XBOOTLDR \$BOOT=$bp, no ESP found"; and test "$_RY_ESP_VIA" = findmnt; and test "$_esp" != "$bp"; and set -g _RY_ESP_LAYOUT "XBOOTLDR \$BOOT=$bp, ESP=$_esp" # findmnt's vfat: one bootctl -p rejected or never searched
    _err "The ESP must be mounted at /boot, or /boot link to it, with no XBOOTLDR ($_RY_ESP_LAYOUT) — systemd-boot reads loader.conf only from the ESP"
    _log "ESP_LAYOUT_REFUSED: esp=$_esp boot=$bp boot_dir=$_rb esp_via=$_RY_ESP_VIA boot_via=$_RY_BOOT_VIA"; return 1
end

# ── BOOT SANITY: ENTRIES + KERNEL/INITRAMFS PROBES + SIZE SCAN ──
function _enum_boot_entries --argument-names boot --description "Enumerate \$boot/loader/entries/*.conf"
    set -g _RY_BOOT_ENUM_OK true
    set -l _basenames (sudo -n find -H "$boot/loader/entries" -maxdepth 1 -type f -iname '*.conf' ! -name '.*' ! -iname 'auto-*' -printf '%f\0' 2>/dev/null | string split0); set -l _ps $pipestatus # as systemd-boot lists them
    if test "$_ps[1]" -ne 0; set -g _RY_BOOT_ENUM_OK false; set -g _RY_BOOT_COUNT 0; _log "BOOT_ENUM_FAIL: boot=$boot pipestatus=$_ps (sudo lapse or read error)"; return 0; end
    set -g _RY_BOOT_COUNT (count $_basenames)
end
function _pbs_check_boot_files --argument-names boot glob label --description "_boot_sanity sub: Enumerate \$glob in \$boot root"
    set -l errors 0; set -l files (sudo -n find -H "$boot" -maxdepth 1 -name "$glob" -type f -print0 2>/dev/null | string split0); set -l _ps $pipestatus
    test (count $files) -gt 1; and set files (path sort -- $files)
    if test "$_ps[1]" -ne 0
        set -g _RY_BOOT_CRIT_PENDING true; set -l _why "read error"; sudo -n true 2>/dev/null; or begin; set _why "sudo cache lapsed"; set -g _RY_BOOT_LAPSE_NAMED true; end; _err "Cannot enumerate $boot/ for $glob ($_why)" # pending before any [ERR]: each one forks
        set errors (math $errors + 1)
    else if test (count $files) -eq 0
        set -g _RY_BOOT_CRIT_PENDING true; _err "No $label found in $boot/"; set errors (math $errors + 1)
    else
        for f in $files
            sudo -n test -s "$f" 2>/dev/null; and continue
            set -g _RY_BOOT_CRIT_PENDING true; set errors (math $errors + 1)
            sudo -n true 2>/dev/null; or begin; set -g _RY_BOOT_LAPSE_NAMED true; _err "Cannot probe $label images in $boot/ (sudo cache lapsed)"; break; end # one lapse, one ERR
            _err "Zero-byte $label image: $f"
        end
    end
    echo $errors
end
function _pbs_entry_path_ok --argument-names boot conf path --description "_pbs_entry_valid sub: A BLS path resolves inside \$BOOT to a non-empty regular file"
    set -l rel (string replace -r '^/+' '' -- "$path")
    if string match -q '*/../*' -- "/$rel/"; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  Loader entry uses parent-directory traversal: $conf ($path)"; return 1; end
    set -l canon
    if command -q realpath
        set canon (sudo -n realpath -m -- "$boot/$rel" 2>/dev/null) # as root: a 0700 $BOOT hides its symlinks from this user
    else
        if not set -q _RY_REALPATH_ABSENT_WARNED # warn once per run
            set -g _RY_REALPATH_ABSENT_WARNED true
            _msg_nocount WARN "  realpath(1) absent — loader-entry canonicalization downgraded to textual join (symlink escapes undetectable)" # the dependency gate counted it
            _log "REALPATH_ABSENT_FALLBACK: boot-entry canonicalization textual-only (traversal still rejected)"
        end
        set canon (string replace -ra '/+' '/' -- "$boot/$rel") # realpath absent: normalized join
    end
    if test -z "$canon"; sudo -n true 2>/dev/null; or return 3; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  Loader entry path could not be canonicalized: $conf ($path)"; return 1; end
    set -l _boot_re (string escape --style=regex -- "$boot")
    if not string match -qr -- "^"$_boot_re"(/|\$)" "$canon"; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  Loader entry escapes \$BOOT boundary: $conf → $canon"; return 1; end
    sudo -n test -f "$canon" 2>/dev/null; and sudo -n test -s "$canon" 2>/dev/null; and return 0 # a directory passes -s alone
    sudo -n true 2>/dev/null; or return 3; return 1 # 3: sudo lapsed, the caller names it once
end
function _pbs_entry_valid --argument-names boot conf --description "_pbs_check_entries sub: Probe one entry (rc 0 ok, 1 broken, 2 not linux, 3 sudo lapse)"
    set -l _ls (sudo -n grep -E '^[[:space:]]*(linux|initrd)[[:space:]]' -- "$conf" 2>/dev/null); set -l _grc $status # 2: a read error
    set -l _kl (string match -rg -- '^\s*linux\s+(.*\S)' $_ls)[-1] # systemd-boot keeps the last linux line
    if test -z "$_kl"
        sudo -n true 2>/dev/null; or return 3
        test "$_grc" -gt 1; and begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: unreadable (read error)"; return 1; end # as ry-verify
        return 2 # efi or chainload entry: no kernel to probe
    end
    _pbs_entry_path_ok "$boot" "$conf" "$_kl"; set -l _po $status; test "$_po" -eq 3; and return 3
    test "$_po" -eq 0; or begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: kernel path rejected, or not a non-empty file: $_kl"; return 1; end
    set -l _irs (string match -rg -- '^\s*initrd\s+(.*\S)' $_ls); set -q _irs[1]; or begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: no initrd line (the kernel would boot without an initramfs)"; return 1; end
    for _ir in $_irs # BLS: one path per initrd line; every one must load
        _pbs_entry_path_ok "$boot" "$conf" "$_ir"; set -l _pi $status; test "$_pi" -eq 3; and return 3
        test "$_pi" -eq 0; or begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: initrd path rejected, or not a non-empty file: $_ir"; return 1; end
    end
    return 0
end
function _pbs_check_entries --argument-names boot --description "_boot_sanity sub: Every linux entry in \$BOOT/loader/entries has its kernel + initrds"
    set -l errors 0; set -l confs (sudo -n find -H "$boot/loader/entries" -maxdepth 1 -iname '*.conf' ! -name '.*' ! -iname 'auto-*' -type f -print0 2>/dev/null | string split0); set -l _cf_ps $pipestatus # as systemd-boot lists them
    test (count $confs) -gt 1; and set confs (path sort -- $confs)
    if test "$_cf_ps[1]" -ne 0
        set -g _RY_BOOT_CRIT_PENDING true # a failed listing fails the check: mark before the probes
        if not sudo -n true 2>/dev/null
            set -g _RY_BOOT_LAPSE_NAMED true; _err "Cannot enumerate $boot/loader/entries (sudo cache lapsed)"
        else if not sudo -n test -d "$boot/loader/entries" 2>/dev/null
            _err "Bootloader entries directory missing: $boot/loader/entries"
        else
            _err "Cannot enumerate $boot/loader/entries (read error)"
        end
        echo 1; return 0
    end
    if test (count $confs) -eq 0; set -g _RY_BOOT_CRIT_PENDING true; _err "No bootloader entries in $boot/loader/entries/"; echo 1; return 0; end
    set -l _linux 0; set -l _lapsed false
    for conf in $confs
        _pbs_entry_valid "$boot" "$conf"; set -l _ev $status; test "$_ev" -eq 2; and continue
        if test "$_ev" -eq 3; set -g _RY_BOOT_CRIT_PENDING true; set -g _RY_BOOT_LAPSE_NAMED true; _err "Boot entry $conf and later ones unverified (sudo cache lapsed)"; set errors (math $errors + 1); set _lapsed true; break; end # one lapse, one ERR
        set _linux (math $_linux + 1)
        test "$_ev" -eq 0; or begin; set -g _RY_BOOT_CRIT_PENDING true; _err "Boot entry broken (unreadable, or kernel or initrd missing or invalid): $conf"; set errors (math $errors + 1); end
    end
    if test "$_linux" -eq 0; and test "$_lapsed" = false; set -g _RY_BOOT_CRIT_PENDING true; _err "No boot entry in $boot/loader/entries/ has a linux line naming a kernel"; set errors (math $errors + 1); end
    echo $errors
end
function _boot_sanity --description "Verify boot artifacts are viable after rebuild"
    set -l _boot (_resolve_boot_path)
    test -n "$_boot"; or begin; set -g _RY_BOOT_CRIT_PENDING true; _err "BUG: boot sanity reached with \$BOOT unresolved — the ESP gates refuse that"; return 1; end
    set -l _f0 $VERIFY_FAIL # each failed probe counts its own line
    set -g _RY_BOOT_LAPSE_NAMED false; set -l _k (_pbs_check_boot_files "$_boot" 'vmlinuz-*' kernel); set -l _i 0; set -l _e 0; set -l _l 0 # one lapse, one ERR
    if sudo -n true 2>/dev/null; set _i (_pbs_check_boot_files "$_boot" 'initramfs-*.img' initramfs); else; set _l 1; end
    if test "$_l" -eq 0; and sudo -n true 2>/dev/null; set _e (_pbs_check_entries "$_boot"); else; set _l 1; end
    test "$_RY_BOOT_LAPSE_NAMED" = true; and set _l 0 # the probe that met the lapse named and counted it
    test "$_l" -eq 1; and begin; set -g _RY_BOOT_CRIT_PENDING true; _err "Boot sanity: the later probes did not run (sudo cache lapsed)"; end # unverified fails
    for _v in _k _i _e; string match -qr '^\d+$' -- "$$_v"; or set $_v 1; end
    set -l errors (math $_k + $_i + $_e + $_l)
    if test "$errors" -gt 0
        set -g _RY_BOOT_CRIT_PENDING true; _err_recap $_f0 "Boot sanity check failed ($errors error(s))" # the DO NOT REBOOT banner that follows carries the steps
        return 1
    end
    set --erase -g _RY_BOOT_CRIT_PENDING # passed: every earlier mark is void (the entries count's, and the hooks a cut-short pacman owed until this rebuild)
    _ok "Boot sanity: vmlinuz present, initramfs non-zero, entries valid"; return 0
end

# ── INSTALL PHASE 5: REBUILD SUBS (TAINT GATE + SDBOOT GEN + BOOTCTL + ENTRIES + SKIP ROWS) ──
function _irb_skip_post_mki --description "_install_rebuild_boot and _irb_taint_gate sub: SKIP rows for sdboot-gen, bootctl update, sanity"
    _phase_record "Boot: sdboot-manage gen" SKIP "aborted"; _phase_record "Boot: bootctl update" SKIP "aborted"; _phase_record "Boot: post-rebuild sanity" SKIP "aborted"
end
function _run_rc_cell --argument-names rc --description "_irb_sdboot_apply and _install_rebuild_boot sub: Row cell for a failed _run rc"
    test "$rc" -eq "$EXIT_RUN_TMPFAIL" 2>/dev/null; and echo "not run (no capture directory)"; and return 0
    _sudo_refused; and echo "not run (sudo cache lapsed)"; and return 0 # sudo refused it
    echo "rc=$rc"
end
function _irb_step_err --argument-names step cell note --description "_irb_sdboot_apply and _install_rebuild_boot sub: ERR a boot step that failed or did not run"
    if string match -q -- 'not run*' "$cell"; _err "$step $cell"; else; _err "$step failed$note"; end
end
function _irb_sdboot_apply --description "_install_rebuild_boot sub: Run sdboot-manage gen + bootctl update"
    if not _sdboot_fallback_vfat_ok
        _phase_record "Boot: sdboot-manage gen" FAIL "ESP fallback to /boot not vfat (fstype=$_RY_SDBOOT_REFUSE_FS)"
        _phase_record "Boot: bootctl update" SKIP "aborted"; return $EXIT_BOOT_CRIT
    end
    _run sudo -n sdboot-manage gen; set -l _rc $status
    if test "$_rc" -ne 0
        set -l _cell (_run_rc_cell $_rc); _irb_step_err "sdboot-manage gen" "$_cell"; _err_cont "CRITICAL: Bootloader update failed — aborting remaining steps"
        _phase_record "Boot: sdboot-manage gen" FAIL "$_cell"
        _phase_record "Boot: bootctl update" SKIP "aborted"; return $EXIT_BOOT_CRIT
    end
    _phase_record "Boot: sdboot-manage gen" PASS "rc=0"
    _run sudo -n bootctl --graceful update; set _rc $status # not sdboot-manage update: through 21 it exits 0 whatever bootctl returns; from 22 it exits 1 when the loader is current (set -e, no --graceful)
    if test "$_rc" -ne 0
        set -l _cell (_run_rc_cell $_rc); _irb_step_err "bootctl update" "$_cell" " (EFI binary refresh)"
        _err_cont "CRITICAL: Bootloader binary update failed — aborting remaining steps"
        _phase_record "Boot: bootctl update" FAIL "$_cell"; return $EXIT_BOOT_CRIT
    end
    _phase_record "Boot: bootctl update" PASS "rc=0"; return 0
end
function _irb_verify_entries --argument-names boot --description "_install_rebuild_boot and _post_boot_apply sub: Re-enumerate boot entries post-rebuild"
    _enum_boot_entries "$boot"
    if test "$_RY_BOOT_ENUM_OK" = false
        set -g _RY_BOOT_CRIT_PENDING true; set -l _why "missing or read error"; sudo -n true 2>/dev/null; or set _why "sudo cache lapsed"; _msg_nocount WARN "Boot entries: cannot enumerate $boot/loader/entries ($_why)" # the sanity check after fails and counts it
    else
        set -l entry_count $_RY_BOOT_COUNT
        if test "$entry_count" -gt 0
            _ok "Boot entries: $entry_count found in $boot/loader/entries/"
        else
            set -g _RY_BOOT_CRIT_PENDING true; _err_cont "No boot entries found in $boot/loader/entries/" # the sanity check after fails and counts it
            set -g INSTALL_HAD_ERRORS true
        end
    end
end
function _check_boot_taint_gate --description "_irb_taint_gate and _post_boot_apply sub: Verify boot state not tainted"
    if set -q _RY_MKI_REVERT_FAILED; and test "$_RY_MKI_REVERT_FAILED" = true
        _boot_refuse_mark; _err_cont "Refusing to rebuild the initramfs — mkinitcpio.conf revert failed (boot state inconsistent)" # refused: fix + re-run; the revert ERR counted
        _err_cont "  Manual recovery required before re-running"; return 1
    end
    if test "$_RY_BOOT_TAINTED" = true
        _boot_refuse_mark; _err_cont "Refusing to rebuild the initramfs — an earlier phase of THIS run tainted package or boot-critical config state" # that phase counted it
        _err_cont "  (mkinitcpio.conf, kernel cmdline, loader, sdboot-manage, or pacman -Syu/package-verify failed)"
        _err_cont "  Resolve the cause manually, then re-run (idempotent)"; return 2
    end
    return 0
end
function _irb_taint_gate --description "_install_rebuild_boot sub: Verify mkinitcpio.conf is consistent and boot state is not tainted"
    _check_boot_taint_gate; set -l _gate_rc $status; test "$_gate_rc" -eq 0; and return 0
    _boot_refuse_mark # the gate set it too; kept for this caller
    if test "$_gate_rc" -eq 1
        set -l _c "mkinitcpio.conf revert failed"; sudo -n true 2>/dev/null; or set _c "mkinitcpio.conf revert not run (sudo)"; _phase_record "Boot: mkinitcpio -P" SKIP "$_c"
    else
        _phase_record "Boot: mkinitcpio -P" SKIP "boot state tainted by an earlier phase"
    end
    _irb_skip_post_mki; return $EXIT_BOOT_CRIT
end

# ── INSTALL PHASE 5: REBUILD ORCHESTRATOR (_install_rebuild_boot) ──
function _install_rebuild_boot --description "Regenerate initramfs and bootloader entries"
    _progress Boot; _irb_taint_gate; set -l _tg_rc $status; test "$_tg_rc" -ne 0; and return $_tg_rc
    set -g _RY_BOOT_INFLIGHT true # a signal from here leaves a partial rebuild: banner on teardown
    set -q SYSTEM_UPGRADED; and test "$SYSTEM_UPGRADED" = true; and _ok "System upgraded during package installation"
    _run sudo -n mkinitcpio -P; set -l _mk_rc $status
    if test "$_mk_rc" -ne 0
        set -l _cell (_run_rc_cell $_mk_rc); _irb_step_err mkinitcpio "$_cell"; _err_cont "CRITICAL: Boot rebuild failed — aborting remaining steps"
        _phase_record "Boot: mkinitcpio -P" FAIL "$_cell"; _irb_skip_post_mki; return $EXIT_BOOT_CRIT
    end
    _phase_record "Boot: mkinitcpio -P" PASS "rc=0"; set -l _boot (_resolve_boot_path) # the preflight ESP gate cached it: never empty here
    _irb_sdboot_apply
    set -l _sb_rc $status; test "$_sb_rc" -ne 0; and set -g _RY_BOOT_CRIT_PENDING true; set --erase _RY_BOOT_INFLIGHT # rebuild done: sanity reads only, as _post_boot_apply
    if test "$_sb_rc" -ne 0; _phase_record "Boot: post-rebuild sanity" SKIP "aborted"; return $_sb_rc; end
    _irb_verify_entries "$_boot"
    if not _boot_sanity
        set -g _RY_BOOT_CRIT_PENDING true; _err_cont "CRITICAL: Boot sanity failed — aborting remaining steps"
        set -l _c "see JSONL log"; sudo -n true 2>/dev/null; or set _c "sudo cache lapsed — see JSONL log"; _phase_record "Boot: post-rebuild sanity" FAIL "$_c"; return $EXIT_BOOT_CRIT
    end
    _phase_record "Boot: post-rebuild sanity" PASS "vmlinuz+initramfs+entries OK"; return 0
end

# ── INSTALL PHASE 6: FINALIZE (PACCACHE TRIM + PENDING-APPLY LEDGER) ──
function _if_trim_pacman_cache --description "Trim pacman cache: paccache -rk2 then -ruk0, else pacman -Sc"
    set -l _upgraded false; set -l _removed_n 0; set -q SYSTEM_UPGRADED; and test "$SYSTEM_UPGRADED" = true; and set _upgraded true
    set -q _RY_PKGS_REMOVED_COUNT; and set _removed_n $_RY_PKGS_REMOVED_COUNT
    if test "$_upgraded" = false; and test "$_removed_n" -eq 0
        _log "PACMAN_CACHE_TRIM_SKIP: no upgrade and no removals this run"; _phase_record "Finalize: pacman cache trim" SKIP "no upgrade or removals this run"; return 0
    end
    set -l _reason "upgrade"; test "$_upgraded" = false; and set _reason "removals=$_removed_n"
    if command -q paccache
        set -l _pc_ok true; set -l _pl false # -k last-wins, -u blacklists installed: separate invocations
        _run sudo -n paccache -rk2; or begin; set _pc_ok false; _sudo_refused; and set _pl true; end # refused: nothing ran
        test "$_pl" = true; or _run sudo -n paccache -ruk0; or begin; _sudo_refused; and test "$_pc_ok" = true; and set _pl half; set _pc_ok false; end # half: -rk2 ran, sudo refused -ruk0
        if test "$_pc_ok" = true
            _phase_record "Finalize: pacman cache trim" PASS "paccache -rk2 + -ruk0 ($_reason)"
        else
            set -l _w "failed (paccache)"; set -l _c "paccache failed"; set -l _k PACMAN_CACHE_TRIM_FAIL
            test "$_pl" = true; and begin; set _w "not run (sudo cache lapsed)"; set _c "paccache not run (sudo cache lapsed)"; set _k PACMAN_CACHE_TRIM_LAPSE; end # sudo refused the first call
            test "$_pl" = half; and begin; set _w "cut short: paccache -ruk0 not run (sudo cache lapsed)"; set _c "paccache -ruk0 not run (sudo cache lapsed)"; set _k PACMAN_CACHE_TRIM_LAPSE; end
            _warn "pacman cache trim $_w"; _log "$_k: tool=paccache"; _phase_record "Finalize: pacman cache trim" WARN "$_c"
        end
    else
        if _run sudo -n LC_ALL=C.UTF-8 pacman -Sc --noconfirm
            _phase_record "Finalize: pacman cache trim" PASS "pacman -Sc ($_reason)"
        else
            set -l _w "failed (pacman -Sc)"; set -l _c "pacman -Sc failed"; set -l _k PACMAN_CACHE_TRIM_FAIL
            _sudo_refused; and begin; set _w "not run (sudo cache lapsed)"; set _c "pacman -Sc not run (sudo cache lapsed)"; set _k PACMAN_CACHE_TRIM_LAPSE; end # sudo refused it
            _warn "pacman cache trim $_w"; _log "$_k: tool=pacman-Sc"; _phase_record "Finalize: pacman cache trim" WARN "$_c"
        end
    end
    return 0
end
function _pending_apply_load --description "Emit the applies an earlier run of this boot still owes; drop a stale marker"
    if not test -f "$_RY_HOME_DIR/pending-apply" # a regular file only: cat waits on a FIFO for a writer, and the save's tee for a reader
        test -p "$_RY_HOME_DIR/pending-apply"; and begin; _log "PENDING_APPLY_STALE: a FIFO, not a marker — nothing owed"; command rm -f -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null; end; return 0
    end
    set -l _pa (command cat -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null); test (count $_pa) -gt 1; or return 0
    set -l _b (command cat -- /proc/sys/kernel/random/boot_id 2>/dev/null | string trim --)
    if test "$_pa[1]" != "boot $_b"; _log "PENDING_APPLY_STALE: marker from another boot or unstamped ('$_pa[1]') — nothing owed"; test -n "$_b"; and command rm -f -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null; return 0; end
    printf '%s\n' $_pa[2..]; return 0
end
function _pending_apply_write --description "Write the boot-stamped owed list via tee (save, drop, Finalize)"
    set -l _b (command cat -- /proc/sys/kernel/random/boot_id 2>/dev/null | string trim --) # boot-stamped: NM and the user session re-read the files at boot
    printf '%s\n' "boot $_b" $argv | command tee -- "$_RY_HOME_DIR/pending-apply" >/dev/null 2>/dev/null # tee: fish prints its own redirection errors past 2>/dev/null
    test "$pipestatus[2]" -eq 0
end
function _pending_apply_save --description "Persist owed applies past a run that stops before making them (Finalize settles them)"
    set -l _ad /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf /etc/NetworkManager/conf.d/99-cachyos-nm.conf "$HOME/.config/environment.d/10-environment.conf" "$HOME/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf"
    set -q argv[1]; and not contains -- "$argv[1]" $_ad; and return 0 # argv: a file about to land; others owe no apply
    set -l _prev (_pending_apply_load); set -l _owed
    for _d in $_ad
        contains -- "$_d" $_RY_DEPLOY_CHANGED_DSTS $_prev $argv; and set -a _owed "$_d"
    end
    test (count $_owed) -gt 0; or return 0
    test "$_owed" = "$_prev"; and return 0 # already on file for this boot: no rewrite, no log line per deploy
    if _pending_apply_write $_owed; _log "PENDING_APPLY_SAVED: $_owed"; else; _log "PENDING_APPLY_SAVE_FAIL: $_RY_HOME_DIR/pending-apply"; end
    return 0
end
function _pending_apply_drop --argument-names dst --description "Strike an entry from the owed list: applied (resolved restart, post-hooks) or never landed"
    set -l _all (_pending_apply_load); contains -- "$dst" $_all; or return 0 # not owed this boot: leave the file alone
    set -l _left; for _e in $_all; test "$_e" = "$dst"; or set -a _left "$_e"; end
    if set -q _left[1]
        if _pending_apply_write $_left; _log "PENDING_APPLY_DROPPED: $dst"; else; _log "PENDING_APPLY_SAVE_FAIL: $_RY_HOME_DIR/pending-apply"; end
        return 0
    end
    command rm -f -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null; and _log "PENDING_APPLY_DROPPED: $dst (nothing left owed)"; or _log "PENDING_APPLY_CLEAR_FAIL: $_RY_HOME_DIR/pending-apply"; return 0
end

# ── INSTALL PHASE 6: FINALIZE (NM + WIREPLUMBER RESTARTS + ORCHESTRATOR) ──
function _if_nm_restart --description "Restart NetworkManager so the deployed wifi.backend/powersave drop-in applies"
    if test "$_RY_PROFILE_USES_WIFI_BACKEND" = false; _info "NetworkManager not managed — skipping the restart"; _phase_record "Finalize: NetworkManager restart" SKIP "NetworkManager backend not active"; return 0; end
    if not contains -- /etc/NetworkManager/conf.d/99-cachyos-nm.conf $argv # unchanged bytes, none owed: no reconnect blip on idempotent re-runs
        _log "NM_RESTART_SKIP_UNCHANGED: drop-in not changed this run, no restart owed"
        _phase_record "Finalize: NetworkManager restart" SKIP "drop-in unchanged (no restart pending)"; return 0
    end
    if not command -q NetworkManager
        _warn "NetworkManager config deployed but NetworkManager not installed — restart skipped; drop-in applies once installed or at next boot"
        _log "NM_RESTART_SKIP_NO_NM: context=finalize"; _phase_record "Finalize: NetworkManager restart" WARN "NetworkManager not installed"; return 0
    end
    if _is_wifi_active_route
        _warn "NetworkManager restart deferred — Wi-Fi is, or may be under, the active route; drop-in applies at next boot"
        _info "  Or, after switching to ethernet: sudo systemctl restart NetworkManager"; _log "NM_RESTART_DEFERRED: reason=wifi_active_route context=finalize"
        set -g _RY_NM_RESTART_DEFERRED true # the restart stays owed: _install_finalize re-files it
        _phase_record "Finalize: NetworkManager restart" DEFER "over Wi-Fi — applies next boot"; return 0
    end
    _info "NetworkManager will restart (D-Bus disconnect expected)"
    if not _run sudo -n systemctl restart -- NetworkManager.service
        set -l _why "restart failed"; set -l _cell "restart failed (applies next boot)"; set -l _key NM_RESTART_FAIL
        _sudo_refused; and begin; set _why "restart not run (sudo cache lapsed)"; set _cell "not run (sudo cache lapsed); applies next boot"; set _key NM_RESTART_LAPSE; end # sudo refused it
        _warn "NetworkManager $_why — drop-in still applies at next boot (non-fatal)"; _log "$_key: context=finalize"; _phase_record "Finalize: NetworkManager restart" WARN "$_cell"; return 0 # failed or not run: nothing to settle
    else
        _phase_record "Finalize: NetworkManager restart" PASS "restarted"
    end
    set -l _nm_delay $NM_RESTART_DELAY; string match -qr '^\d+\z' -- "$_nm_delay"; or set _nm_delay 3 # guard non-integer override
    command sleep $_nm_delay </dev/null 2>/dev/null; or _warn "Sleep interrupted during the NetworkManager restart settle window"; return 0
end
function _if_wireplumber_restart --description "Try-restart WirePlumber so a changed or owed bluez5.roles drop-in applies"
    if not contains -- "$HOME/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf" $argv # unchanged bytes, none owed: no audio blip
        _log "WIREPLUMBER_RESTART_SKIP_UNCHANGED: drop-in not changed this run, no restart owed"
        _phase_record "Finalize: WirePlumber restart" SKIP "bluez5.roles unchanged (no restart pending)"; return 0
    end
    if not _has_user_bus_active
        _info "Skipping WirePlumber restart (no active user bus) — bluez5.roles applies at next graphical login"; _log "WIREPLUMBER_RESTART_SKIP: no active user bus"
        _phase_record "Finalize: WirePlumber restart" SKIP "no active user bus (applies at next login)"; return 0
    end
    if not _has_wireplumber
        _log "WIREPLUMBER_RESTART_SKIP: wireplumber.service not installed"; _phase_record "Finalize: WirePlumber restart" SKIP "wireplumber.service not installed"
        return 0
    end
    if _run systemctl --user try-restart -- wireplumber.service # try-restart: never starts it outside a session
        _phase_record "Finalize: WirePlumber restart" PASS "bluez5.roles changed or owed; restarts if running"
    else
        _warn "wireplumber.service restart failed — bluez5.roles applies at next login (non-fatal)"; _log "WIREPLUMBER_RESTART_FAIL: context=finalize"
        _phase_record "Finalize: WirePlumber restart" WARN "restart failed (non-fatal)"
    end
    return 0
end
function _install_finalize --description "Finalize: user reload, PowerDevil re-apply, WirePlumber restart, cache trim, NM restart"
    _progress Finalize
    set -l _owed (_pending_apply_load); set -l _apply $_RY_DEPLOY_CHANGED_DSTS $_owed # + owed by an earlier run this boot (unfinished or deferred)
    set -l _pd_res SKIP; set -l _pd_ev "environment.d unchanged (no restart pending)" # one row per run, like the restart siblings
    if _has_user_bus_active
        if _run systemctl --user daemon-reload
            _phase_record "Finalize: systemctl --user reload" PASS "user bus active"
            if contains -- "$HOME/.config/environment.d/10-environment.conf" $_apply # reload re-ran env generators — re-apply to PowerDevil
                if not _has_powerdevil
                    set _pd_ev "plasma-powerdevil.service not installed"
                else if _run systemctl --user try-restart -- plasma-powerdevil.service # try-restart: never starts it outside a session
                    set _pd_res PASS; set _pd_ev "environment.d changed or owed"
                else
                    _warn "plasma-powerdevil.service restart failed — POWERDEVIL_NO_DDCUTIL applies at next login (non-fatal)"; _log "POWERDEVIL_RESTART_FAIL: context=finalize"
                    set _pd_res WARN; set _pd_ev "restart failed (non-fatal)"
                end
            end
        else
            _warn "systemctl --user daemon-reload failed — re-login refreshes the user session (non-fatal)"; _log "USER_DAEMON_RELOAD_FAIL: context=finalize"
            _phase_record "Finalize: systemctl --user reload" WARN "daemon-reload failed (non-fatal)"; contains -- "$HOME/.config/environment.d/10-environment.conf" $_apply; and set _pd_ev "user daemon-reload failed"
        end
    else
        _info "Skipping systemctl --user daemon-reload (no active user bus — log in graphically or enable-linger)"; _log "USER_DAEMON_RELOAD_SKIP: no active user bus"
        _phase_record "Finalize: systemctl --user reload" SKIP "no active user bus"; contains -- "$HOME/.config/environment.d/10-environment.conf" $_apply; and set _pd_ev "no active user bus (applies at next login)"
    end
    _phase_record "Finalize: PowerDevil env re-apply" $_pd_res "$_pd_ev"; _if_wireplumber_restart $_apply; _if_trim_pacman_cache; _if_nm_restart $_apply
    if set -q _RY_NM_RESTART_DEFERRED # deferred over Wi-Fi: a re-run this boot still owes the restart
        if test "$_owed" = /etc/NetworkManager/conf.d/99-cachyos-nm.conf # on file alone already: no rewrite, no second SAVED row
        else if _pending_apply_write /etc/NetworkManager/conf.d/99-cachyos-nm.conf
            _log "PENDING_APPLY_SAVED: /etc/NetworkManager/conf.d/99-cachyos-nm.conf"
            set -l _gone (string match -v -- /etc/NetworkManager/conf.d/99-cachyos-nm.conf $_owed); set -q _gone[1]; and _log "PENDING_APPLY_DROPPED: $_gone (Finalize ran)"
        else
            _log "PENDING_APPLY_SAVE_FAIL: $_RY_HOME_DIR/pending-apply"
        end
    else
        if command rm -f -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null; set -q _owed[1]; and _log "PENDING_APPLY_DROPPED: $_owed (Finalize ran)"; else; _log "PENDING_APPLY_CLEAR_FAIL: $_RY_HOME_DIR/pending-apply (a re-run this boot re-applies)"; end # Finalize ran: each owed apply is done or handed to reboot/login
    end
    return 0
end

# ── PHASE DISPATCH (_rdi_run_phases + OPTIONAL INDEXERS) ──
function _rrp_optional_indexer --argument-names cmd label --description "_rdi_run_phases sub: Run an optional indexer (updatedb / pkgfile) and record phase"
    set -l flag $argv[3..-1]
    if not command -q $cmd; _phase_record "Packages: $label" "--" "not installed"; return 0; end
    if _run sudo -n $cmd $flag
        _phase_record "Packages: $label" PASS "ok"
    else
        set -l _why "failed (non-fatal)"; set -l _key INDEXER_FAIL; _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key INDEXER_LAPSE; end
        _warn "$label $_why"; _log "$_key: cmd=$cmd ($_why)"; _phase_record "Packages: $label" WARN "$_why"
    end
end
function _rdi_run_phases --description "_ry_do_install sub: Run pkgs/sys/services phases"
    not _install_packages; and set -g INSTALL_HAD_ERRORS true
    if set -q _RY_MKI_REVERT_FAILED; and test "$_RY_MKI_REVERT_FAILED" = true
        for _sk in "Packages: updatedb" "Packages: pkgfile --update" "Configuration: file deployment" "Services: fstab options" "Services: resolved restart" "Services: PKGS_DEL removal" "Services: mask units" "Services: enable units" "Services: regulatory domain"
            _phase_record "$_sk" SKIP "aborted"
        end
        _err_cont "Aborting remaining phases: mkinitcpio.conf revert failed (boot state inconsistent)"
        _progress Configuration skip; _progress Services skip # the step count stays 6: Boot is 5/6
        return 0
    end
    _rrp_optional_indexer updatedb updatedb; _rrp_optional_indexer pkgfile "pkgfile --update" --update
    set -g _RY_DEPLOY_CHANGED_COUNT 0; set -g _RY_DEPLOY_IDEMPOTENT_COUNT 0; set -g _RY_DEPLOY_CHANGED_DSTS # phase-3 scope
    if _install_system_files
        set -l _cfg_res PASS; set -l _cfg_ev "$_RY_DEPLOY_CHANGED_COUNT deployed, $_RY_DEPLOY_IDEMPOTENT_COUNT idempotent"
        test "$_RY_MKI_REVERTED" = true; and set _cfg_res WARN; and set _cfg_ev "$_cfg_ev, mkinitcpio.conf held" # seed rollback stands: -Syu failed or was skipped
        _phase_record "Configuration: file deployment" $_cfg_res "$_cfg_ev"
    else
        set -g INSTALL_HAD_ERRORS true; set -l _dw "see JSONL"; sudo -n true 2>/dev/null; or set _dw "sudo cache lapsed"
        _phase_record "Configuration: file deployment" FAIL "$_RY_DEPLOY_CHANGED_COUNT deployed, $_RY_DEPLOY_IDEMPOTENT_COUNT idempotent, $_dw"
    end
    _pending_apply_save # owed restarts outlive a run that stops before making them
    _install_configure_services; or set -g INSTALL_HAD_ERRORS true; test "$INSTALL_HAD_ERRORS" = true; and return 1
    return 0
end

# ── RUN-SUMMARY MATRIX RENDERER (STDERR-ONLY; JSONL IS THE DURABLE RECORD) ──
function _rdi_elapsed --description "_rdi_render_matrix sub: Format elapsed seconds since _PROG_START as 'Ns' or 'Nm Ms'"
    set -q _PROG_START; or begin; printf '%s' "?"; return 0; end
    set -l _now (_progress_now); set -l _secs (math $_now - $_PROG_START)
    if test "$_secs" -lt 60
        printf '%ds' $_secs
    else
        set -l _m (math "floor($_secs / 60)"); set -l _s (math "$_secs - $_m * 60"); printf '%dm %ds' $_m $_s
    end
end
function _rdi_render_matrix --description "_rdi_summary and _ry_do_install sub: Render the install phase summary as aligned columns"
    test (count $_RY_PHASE_RESULTS) -eq 0; and return 0
    set -l _w_c 34; set -l _w_e 50; set -l _rule (string repeat -n (math "$_w_c + $_w_e + 11") -- '─')
    set -l _mtx_pass 0; set -l _mtx_warn 0; set -l _mtx_fail 0; set -l _mtx_defer 0; set -l _mtx_skip 0; set -l _mtx_na 0
    set -q _RY_OUTPUT_BROKEN; or printf '%s\n' "" "ry-install v$VERSION — RUN SUMMARY" $_rule >&2; or _output_broken # stderr gone: tally and log only
    for _row in $_RY_PHASE_RESULTS
        set -l _p (string split '│' -- $_row)
        test (string length -- $_p[1]) -gt "$_w_c"; and _log "MATRIX_TRUNCATED: check "(string length -- $_p[1])" > $_w_c chars: $_p[1]"
        test (string length -- $_p[3]) -gt "$_w_e"; and _log "MATRIX_TRUNCATED: evidence "(string length -- $_p[3])" > $_w_e chars: $_p[3]"
        set -q _RY_OUTPUT_BROKEN; or printf '  %s  %s  %s\n' (string pad -r -w 5 -- $_p[2]) (string pad -r -w $_w_c -- (string sub -l $_w_c -- $_p[1])) (string sub -l $_w_e -- $_p[3]) >&2; or _output_broken
        switch "$_p[2]"
            case PASS; set _mtx_pass (math $_mtx_pass + 1)
            case WARN; set _mtx_warn (math $_mtx_warn + 1)
            case FAIL; set _mtx_fail (math $_mtx_fail + 1)
            case DEFER; set _mtx_defer (math $_mtx_defer + 1)
            case SKIP; set _mtx_skip (math $_mtx_skip + 1)
            case '*'; set _mtx_na (math $_mtx_na + 1)
        end
    end
    set -l _v PASS; test "$_mtx_warn" -gt 0; and set _v PASS-WITH-WARNINGS; test "$_mtx_fail" -gt 0; and set _v FAIL
    set -q _RY_BOOT_CRIT_HIT; and test "$_RY_BOOT_CRIT_HIT" = true; and set _v FAIL-BOOT-CRITICAL
    set -q _RY_PREFLIGHT_ABORT; and test "$_RY_PREFLIGHT_ABORT" = true; and set _v PREFLIGHT # preflight abort = exit 3, not FAIL
    set -l _next "reboot · ./ry-verify.fish in the ry-verify clone"
    test "$_v" = PASS-WITH-WARNINGS; and set _next "review WARN above · reboot · ./ry-verify.fish in the ry-verify clone"
    contains -- "$_v" FAIL FAIL-BOOT-CRITICAL PREFLIGHT; and set _next "review FAIL/WARN above · re-run install (idempotent)"
    set -l _tot "  Totals : $_mtx_pass PASS · $_mtx_warn WARN · $_mtx_fail FAIL · $_mtx_defer DEFER · $_mtx_skip SKIP · $_mtx_na N/A" "  Elapsed: "(_rdi_elapsed)"   ·   Verdict: $_v"
    set -q _RY_OUTPUT_BROKEN; or printf '%s\n' $_rule $_tot "  Log    : $LOG_FILE" "  Next   : $_next" "" >&2; or _output_broken
    _log "MATRIX_RENDERED: rows="(count $_RY_PHASE_RESULTS)" pass=$_mtx_pass warn=$_mtx_warn fail=$_mtx_fail defer=$_mtx_defer skip=$_mtx_skip na=$_mtx_na verdict=$_v"
end

# ── INSTALL SUMMARY: FINAL VERDICT + MANUAL STEPS + DO-NOT-REBOOT GATE ──
function _idf_boot_crit_banner --argument-names why --description "Forced DO-NOT-REBOOT recovery banner (full install, --install-file, signal teardown)"
    set -q -g _RY_BOOT_TRIED; or _resolve_boot_path >/dev/null; set -q -g _RY_ESP_TRIED; or _resolve_esp >/dev/null # steps read both
    set -l _head "DO NOT REBOOT — boot-critical failure (verdict: FAIL-BOOT-CRITICAL)"
    test "$MODE" = install-file; and set _head "DO NOT REBOOT — boot-critical failure (exit 4)" # --install-file prints no verdict
    test "$why" = interrupted; and set _head "DO NOT REBOOT — interrupted during the boot rebuild (initramfs or entries may be partial)"
    test "$why" = signal; and set _head "DO NOT REBOOT — boot-critical failure, then a signal ended the run" # no verdict or exit 4 follows
    test "$why" = pacman; and set _head "DO NOT REBOOT — interrupted during pacman (its post-transaction hooks, the initramfs among them, may not have run)"
    _log "ERR: $_head"; _msg_print --force ERR "$_head" # force bypasses QUIET
    set -l _bb /boot; test -n "$_RY_BOOT_PATH"; and set _bb "$_RY_BOOT_PATH" # resolved $BOOT; /boot when it stayed unresolved
    set -l _fix "  2. Rebuild: sudo mkinitcpio -P && sudo sdboot-manage gen && sudo bootctl --graceful update"
    test "$why" = pacman; and set _fix "  2. Let pacman finish: sudo pacman -Syu — the re-run then rebuilds the initramfs and entries"
    test "$why" = pacman; and test -f /var/lib/pacman/db.lck; and command -q pgrep; and not command pgrep -x pacman >/dev/null; and set _fix "  2. pacman died holding its lock: sudo rm /var/lib/pacman/db.lck && sudo pacman -Syu — the re-run then rebuilds the initramfs and entries" # SIGTERM or SIGKILL: no unlock
    test "$_RY_ESP_FALLBACK" = true; and set _fix "  2. Check the ESP mount (findmnt /boot), then re-run — ESP autodetect fell back to /boot: no sdboot-manage gen by hand"
    set -q _RY_BOOT_REFUSED; and set _fix "  2. Resolve the earlier FAIL row — a gate refused the boot rebuild; the re-run completes it"
    set -l _lw false; set -q _RY_LOG_WRITE_FAIL; and test "$_RY_LOG_WRITE_FAIL" = true; and set _lw true # _log stops at the first failed write: read after the head's _log
    set -q _RY_BOOT_REFUSED; and test -n "$why"; and set _fix "  2. Resolve the failure the JSONL log records — the boot rebuild refuses until it is fixed; the re-run completes it" # a signal can precede the matrix
    set -q _RY_BOOT_REFUSED; and test -n "$why"; and test "$_lw" = true; and set _fix "  2. Resolve the earlier failure (JSONL log writes failed, so the log may not hold it) — the boot rebuild refuses until it is fixed; the re-run completes it"
    set -q _RY_BOOT_REFUSED; and test "$MODE" = install-file; and test -z "$why"; and set _fix "  2. Resolve the [ERR] above — a gate refused the boot rebuild; the re-run completes it" # no matrix
    set -l _rerun "  3. Re-run ry-install (idempotent) — only reboot once the verdict is PASS or PASS-WITH-WARNINGS"
    test "$MODE" = install-file; and set _rerun "  3. Re-run the same --install-file (idempotent) — only reboot once it exits 0"
    set -l _lg "JSONL log captures the exact failure: $LOG_FILE"; test "$_lw" = true; and set _lg "JSONL log writes failed — the failure may be missing from: $LOG_FILE"
    for _bcl in "Recovery steps:" "  1. Inspect: sudo ls -la "(string escape -- "$_bb")"/; sudo bootctl list" "$_fix" "$_rerun" "$_lg"
        _log "INFO: $_bcl"; _msg_print --force INFO "$_bcl"
    end
    set --erase -g _RY_BOOT_CRIT_PENDING # printed in full: a teardown must not repeat it
end
function _rdi_hint --description "_rdi_summary sub: Forced manual-step line (install pins QUIET, which hides _info)"; _log "INFO: "(string join -- " " $argv); _msg_print --force INFO $argv; end
function _rdi_summary --description "_ry_do_install sub: Matrix, then the DO NOT REBOOT banner or the forced manual steps"
    if test "$INSTALL_HAD_ERRORS" = true # install pins QUIET: the matrix prints; these lines are JSONL-only
        _log "ECHO: INSTALLATION FINISHED WITH ERRORS"; _log "ERR: Some steps had errors — review log for details"
    else
        _log "ECHO: INSTALLATION COMPLETE"
    end
    _rdi_render_matrix
    if set -q _RY_BOOT_CRIT_HIT; and test "$_RY_BOOT_CRIT_HIT" = true
        _idf_boot_crit_banner; return 0
    end
    _log "INFO: Manual steps required:"; _log "INFO:   1. Start a new shell to pick up new commands (bash: hash -r; fish rescans PATH automatically)"
    set -l _rb "REBOOT to apply kernel cmdline and module changes"; test "$INSTALL_HAD_ERRORS" = true; and not set -q _RY_NFT_KMODS_GONE; and set _rb "Re-run ry-install (idempotent), then REBOOT to apply kernel cmdline and module changes" # nftables modules gone: its manual step below says reboot first
    _log "INFO:   2. $_rb" # on screen: the matrix Next line, or the nftables manual step below
    set -l _post_uname (command getent passwd $_MY_UID 2>/dev/null | command head -n 1 | command awk -F: '{print $1}'); set -l _post_q (string escape -- "$_post_uname") # single resolve; quoted for the printed command
    if command -q pacman; and command pacman -Qq realtime-privileges >/dev/null 2>&1
        if test -n "$_post_uname"; and not contains -- realtime (command id -Gn -- "$_post_uname" 2>/dev/null | string split -- ' ')
            _rdi_hint "Manual step: sudo usermod -aG realtime $_post_q (then log out and back in) — PipeWire RT scheduling"
        end
    end
    set -q _RY_NFT_KMODS_GONE; and _rdi_hint "Manual step: /etc/nftables.conf NOT deployed — running kernel $_RY_NFT_KMODS_GONE's modules are gone (upgraded since boot), so nft -c could not validate it; reboot, then re-run "(string escape -- (string replace -r -- '^(?!.*/)' ./ (status filename | string collect) | string collect))
    test "$SYSTEM_UPGRADED" = true; and _rdi_hint "Manual step: -Syu ran unattended — review archlinux.org/news and cachyos.org/blog for this upgrade's notes"
    _log "INFO: Post-reboot verification: ./ry-verify.fish in the ry-verify clone"
    if test "$INSTALL_HAD_ERRORS" = true; _log "WARN: Done (with errors — see above)"; else; _log "OK: Done!"; end
end

# ── INSTALL: TOP-LEVEL ORCHESTRATOR (PREFLIGHT → PHASES → BOOT → FINALIZE) ──
function _ry_do_install --description "Full installation: preflight, packages, configs, services, boot, finalize"
    _log_section "INSTALLATION START"; _log "VERSION: $VERSION"; _log "MODE: unattended"; _echo "ry-install v$VERSION"; _progress_init; _install_preflight
    set -l _pre_rc $status
    if test "$_pre_rc" -ne 0; set -g _RY_PREFLIGHT_ABORT true; _progress_done; _rdi_render_matrix; _log_section "INSTALLATION END"; return $EXIT_PREFLIGHT; end
    _rdi_run_phases # rc discarded
    _install_rebuild_boot
    set -l _boot_rc $status; test "$_boot_rc" -eq "$EXIT_BOOT_CRIT"; and set -g _RY_BOOT_CRIT_PENDING true; set --erase _RY_BOOT_INFLIGHT # pending first: no gap
    test "$_boot_rc" -ne 0; and set -g INSTALL_HAD_ERRORS true
    if test "$_boot_rc" -eq "$EXIT_BOOT_CRIT"
        _err_cont "Boot-critical failure — skipping finalization" # the DO NOT REBOOT banner after the matrix carries the steps
        set -g _PROG_FINALIZED_SKIP true; set -g _RY_BOOT_CRIT_HIT true; _progress Finalize skip
        for _sk in "Finalize: systemctl --user reload" "Finalize: PowerDevil env re-apply" "Finalize: WirePlumber restart" "Finalize: pacman cache trim" "Finalize: NetworkManager restart"; _phase_record "$_sk" SKIP "aborted"; end
    else
        _install_finalize
    end
    _progress_done; _rdi_summary; test "$_boot_rc" -eq "$EXIT_BOOT_CRIT"; and _log "INSTALL_BAILOUT: boot-critical failure → returning EXIT_BOOT_CRIT"
    _log_section "INSTALLATION END"; test "$_boot_rc" -eq "$EXIT_BOOT_CRIT"; and return $EXIT_BOOT_CRIT
    test "$INSTALL_HAD_ERRORS" = true; and return $EXIT_FAIL
    return $EXIT_OK
end

# ── --install-file: DISPATCH TABLE + ORCHESTRATOR ──
set -g _RY_POST_HOOKS \
    "/boot/loader/loader.conf|loader" "/etc/kernel/cmdline|cmdline" "/etc/sdboot-manage.conf|loader" "/etc/mkinitcpio.conf|boot" \
    "*/resolved.conf.d/*|resolved" "*/logind.conf.d/*|logind" "*/NetworkManager-dispatcher.service.d/*|nmdispatch" "*/NetworkManager/conf.d/*|nm" \
    "/etc/iw-regdomain|regdom" "/etc/bluetooth/main.conf|bluetooth" "/etc/nftables.conf|nft" "/etc/default/cpupower-service.conf|cpupower" \
    "*/sysctl.d/*|sysctl" "/etc/udev/rules.d/*|udev" "*/modprobe.d/*|modprobe" "*/environment.d/*|envd" \
    "*/MangoHud/MangoHud.conf|mangohud" "*/wireplumber.conf.d/*|wireplumber"
function _ir_validate_post_hooks --description "Refuse to deploy when a _RY_POST_HOOKS tag lacks a handler or breaks destination mirror" # mirrors _ir_validate_keys
    set -l _seen_tags; set -l _mirror_dsts $SYSTEM_DESTINATIONS $USER_DESTINATIONS; set -l _mirror_n (count $_mirror_dsts)
    if test (count $_RY_POST_HOOKS) -ne "$_mirror_n"; _err_loud "_RY_POST_HOOKS count "(count $_RY_POST_HOOKS)" does not mirror destination count $_mirror_n — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    for _i in (command seq $_mirror_n)
        set -l _mparts (string split -m1 '|' -- "$_RY_POST_HOOKS[$_i]"); set -l _mpat $_mparts[1]
        if not string match -q "$_mpat" -- "$_mirror_dsts[$_i]"; _err_loud "_RY_POST_HOOKS mirror break at index $_i: pattern '$_mpat' does not match destination '$_mirror_dsts[$_i]' — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _entry in $_RY_POST_HOOKS
        set -l _parts (string split -m1 '|' -- "$_entry"); set -l _tag $_parts[2]
        if test -z "$_tag"; _err_loud "_RY_POST_HOOKS entry has empty tag: '$_entry' — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
        contains -- "$_tag" $_seen_tags; and continue
        set -a _seen_tags "$_tag"
        if not functions -q "_post_$_tag"; _err_loud "_RY_POST_HOOKS tag '$_tag' has no handler '_post_$_tag' (entry '$_entry') — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end
function _post_hook_for_target --argument-names target --description "Return post-hook tag for a single target path" # index mirror of SYSTEM_ + USER_DESTINATIONS
    set -l _i (contains -i -- "$target" $SYSTEM_DESTINATIONS $USER_DESTINATIONS); or return 1
    set -l _parts (string split -m1 '|' -- "$_RY_POST_HOOKS[$_i]")
    string match -q "$_parts[1]" -- "$target"; or return 1 # the validator's mirror, re-checked
    echo "$_parts[2]"
end
function _idf_use_sudo_for_dst --argument-names target --description "Resolve managed-dst membership + emit sudo flag (true=system, false=user, empty=not-managed)"
    set -g _RY_RESOLVED_MANAGED_DST ""; set -l _idx 1
    for dst in $SYSTEM_DESTINATIONS
        if test "$target" = "$dst"; or test "$target" = "$_RY_CANON_SYSTEM_DSTS[$_idx]"; set -g _RY_RESOLVED_MANAGED_DST "$dst"; echo true; return 0; end
        set _idx (math $_idx + 1)
    end
    set _idx 1
    for dst in $USER_DESTINATIONS
        if test "$target" = "$dst"; or test "$target" = "$_RY_CANON_USER_DSTS[$_idx]"; set -g _RY_RESOLVED_MANAGED_DST "$dst"; echo false; return 0; end
        set _idx (math $_idx + 1)
    end
    return 1
end
function _idf_dispatch_hook --argument-names target tag --description "Dispatch a post-hook tag to its _post_<tag> handler"
    if test -z "$tag"; or not functions -q "_post_$tag"; _err "Internal: unknown post-hook tag '$tag' (target=$target)"; return 1; end
    _post_$tag "$target"
end
function _ry_do_install_file --argument-names target --description "Install a single named config file (caller-canonicalized path)"
    _log_section "INSTALL-FILE START"; set -l _use_sudo (_idf_use_sudo_for_dst "$target")
    if test -z "$_use_sudo"
        _err "Not a managed file: $target"; _info "Managed files:"
        for dst in $SYSTEM_DESTINATIONS $USER_DESTINATIONS; _echo "  $dst"; end
        _log_section "INSTALL-FILE END"; return $EXIT_USAGE
    end
    set -l _mdst "$_RY_RESOLVED_MANAGED_DST" # literal dst; canonical key may diverge
    _echo "── ry-install v$VERSION — Install Single File ──"
    set -l _if_content (_ry_get_file_content "$_mdst" 2>/dev/null) # format-validate before write (preflight parity)
    if test "$status" -ne 0; _err "Content generator failed for $_mdst — refusing to deploy"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    set -l _f0 $VERIFY_FAIL; if not _rvc_dispatch "$_mdst" $_if_content; _err_recap $_f0 "Embedded content failed format validation for $_mdst — refusing to deploy"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    set -l _if_tag (_post_hook_for_target "$_mdst") # 'boot' = mkinitcpio.conf, the one file whose change needs mkinitcpio -P (modconf copies 60-ry-modules.conf too; no image holds amdxdna)
    if test "$_use_sudo" = true; and not _sudo_ready; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    if contains -- "$_mdst" $_RY_BOOT_CRITICAL_DSTS; and not _ry_check_deps; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end # the boot cascade needs the install deps
    if contains -- "$_mdst" $_RY_BOOT_CRITICAL_DSTS # the cascade's ESP gates, before the write
        set -l _bp (_resolve_boot_path)
        if test -z "$_bp"; _err "Cannot resolve \$BOOT path — refusing to deploy $_mdst"; _log "INSTALL_FILE_BOOT_UNRESOLVED: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
        _esp_layout_ok "$_bp"; set -l _lo $status; if test "$_lo" -ne 0; set -l _k INSTALL_FILE_ESP_LAYOUT_REFUSED; test "$_lo" -eq 2; and set _k INSTALL_FILE_ESP_LAYOUT_LAPSE; _log "$_k: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
        if not _sdboot_fallback_vfat_ok; _log "INSTALL_FILE_SDBOOT_REFUSED: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    end
    if test "$_if_tag" = boot # HOOKS/MODULES and disk space (preflight parity): refuse pre-write
        set -l _mki_ok true; _ry_validate_mkinitcpio_hooks; or set _mki_ok false; _ry_validate_mkinitcpio_modules; or set _mki_ok false
        if test "$_mki_ok" = false; _err_cont "mkinitcpio HOOKS/MODULES failed validation — refusing to deploy $_mdst"; _log "INSTALL_FILE_MKI_VALIDATE_FAIL: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
        if not _ry_check_disk_space; _log "INSTALL_FILE_DISK_FAIL: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end # the rebuild writes images under /boot
    end
    set -l _changed_before $_RY_DEPLOY_CHANGED_COUNT
    if not _ry_install_file "$_mdst" $_use_sudo; _log "INSTALL_FILE_WRITE_FAIL: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_FAIL; end # its [FAIL] line names the failure
    set -l _hook_rc 0; set -l _apply false # post-hook on byte change or an owed apply; boot-critical dsts on every run
    test "$_RY_DEPLOY_CHANGED_COUNT" -gt "$_changed_before"; and set _apply true
    if test "$_apply" = false; and contains -- "$_mdst" $_RY_BOOT_CRITICAL_DSTS # a failed cascade leaves the bytes current: a re-run must rebuild
        set _apply true; _info "  $_mdst unchanged — re-running the boot cascade (a failed rebuild leaves no trace in the file)"; _log "POST_HOOK_BOOT_RERUN: target=$_mdst (bytes identical; boot cascade re-run)"
    end
    if test "$_apply" = false; and contains -- "$_mdst" (_pending_apply_load) # a failed or deferred live-apply leaves the bytes current: the ledger still owes it
        set _apply true; _info "  $_mdst unchanged — re-running its owed live-apply (an earlier run this boot left it unapplied)"; _log "POST_HOOK_OWED_RERUN: target=$_mdst (bytes identical; pending-apply owes it)"
    end
    if test "$_apply" = true
        if test -n "$_if_tag"
            _idf_dispatch_hook "$_mdst" "$_if_tag"; set _hook_rc $status
        else
            _log "POST_HOOK_NONE: target=$_mdst (no _RY_POST_HOOKS pattern matched — live-apply skipped; file deployed)"
            _warn "No post-hook matched $_mdst — file deployed but not live-applied; apply by hand"
        end
    else
        _log "POST_HOOK_SKIP_UNCHANGED: target=$_mdst (bytes identical; no live-apply)"
    end
    if test "$_hook_rc" -eq "$EXIT_BOOT_CRIT"; set -g _RY_BOOT_CRIT_HIT true; _idf_boot_crit_banner; end
    _log_section "INSTALL-FILE END"; return $_hook_rc
end

# ── POST-HOOKS: BOOT (BOOT, CMDLINE, LOADER; TAINT GATE → CASCADE → ENTRIES → SANITY) ──
function _pb_cascade_fail --argument-names step target rc --description "_pb_rebuild_cascade sub: ERR + log a cascade step that failed, did not run, or that sudo refused"
    set -l _why failed; set -l _key POST_BOOT_REBUILD_FAIL; set -l _ls $step; string match -q -- '* *' $step; and set _ls "'$step'"
    test "$rc" -eq "$EXIT_RUN_TMPFAIL" 2>/dev/null; and begin; set _why "not run (no capture directory)"; set _key POST_BOOT_REBUILD_NORUN; end # _run made no capture dir: the step never ran
    _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_BOOT_REBUILD_LAPSE; end # sudo refused it
    _err "$step $_why"; _log "$_key: step=$_ls target=$target rc=$rc"
end
function _pb_rebuild_cascade --argument-names target skip_mki --description "_post_boot_apply sub: Run mkinitcpio -P + sdboot-manage gen + bootctl update"
    set -l _rc 0 # each step's rc, read before the test: in an 'if not _run' body, $status reads 0
    if test "$skip_mki" != true
        _run sudo -n mkinitcpio -P; set _rc $status
        if test "$_rc" -ne 0; _pb_cascade_fail mkinitcpio "$target" $_rc; return $EXIT_BOOT_CRIT; end
    end
    if not _sdboot_fallback_vfat_ok; _log "POST_BOOT_SDBOOT_REFUSED: target=$target"; return $EXIT_BOOT_CRIT; end
    _run sudo -n sdboot-manage gen; set _rc $status
    if test "$_rc" -ne 0; _pb_cascade_fail "sdboot-manage gen" "$target" $_rc; return $EXIT_BOOT_CRIT; end
    _run sudo -n bootctl --graceful update; set _rc $status
    if test "$_rc" -ne 0; _pb_cascade_fail "bootctl update" "$target" $_rc; return $EXIT_BOOT_CRIT; end
    return 0
end
function _post_boot_apply --argument-names target skip_mki --description "Shared post-hook body: taint gate + cascade + entry verify + sanity"
    _check_boot_taint_gate; set -l _gate_rc $status
    if test "$_gate_rc" -ne 0
        set -g _RY_BOOT_CRIT_PENDING true # the gate set it too; kept for this caller
        _log "POST_BOOT_REFUSED: target=$target gate_rc=$_gate_rc"; return $EXIT_BOOT_CRIT
    end
    set -g _RY_BOOT_INFLIGHT true # a signal from here leaves a partial rebuild: banner on teardown
    _pb_rebuild_cascade "$target" "$skip_mki"
    set -l _cas_rc $status; test "$_cas_rc" -ne 0; and set -g _RY_BOOT_CRIT_PENDING true; set --erase _RY_BOOT_INFLIGHT # pending first: no gap
    if test "$_cas_rc" -ne 0; _err_cont "CRITICAL: Boot rebuild cascade failed"; return $_cas_rc; end # _ry_do_install_file prints the banner
    _irb_verify_entries (_resolve_boot_path) # an ESP gate ran before any boot write: never empty here
    _boot_sanity; or begin; set -g _RY_BOOT_CRIT_PENDING true; return $EXIT_BOOT_CRIT; end # it names the failure
    return 0
end
function _post_boot --argument-names target --description "Post-hook: mkinitcpio -P + sdboot-manage gen + bootctl update"; _post_boot_apply "$target" false; end
function _post_cmdline --argument-names target --description "Post-hook: sdboot-manage gen + bootctl update only (cmdline is not an initramfs input)"
    set -l _sbm (command pacman -Q -- systemd-boot-manager 2>/dev/null | string match -rg -- '^\S+ (?:\d+:)?(\d+)') # 22 builds the options line from this file alone; from 23, LINUX_OPTIONS follows it, and an unknown version reads as 23 and later
    set -l _from "from $target, then LINUX_OPTIONS in /etc/sdboot-manage.conf"; test -n "$_sbm"; and test "$_sbm" -lt 22; and set _from "from LINUX_OPTIONS in /etc/sdboot-manage.conf, not $target"
    test -n "$_sbm"; and test "$_sbm" -eq 22; or _info "  sdboot-manage builds the entries' options $_from — for a KERNEL_PARAMS change, --install-file /etc/sdboot-manage.conf too"
    _post_boot_apply "$target" true
end
function _post_loader --argument-names target --description "Post-hook: sdboot-manage gen + bootctl update only (loader.conf, sdboot-manage.conf: not initramfs inputs)"
    if test "$target" = /etc/sdboot-manage.conf
        set -l _sbm (command pacman -Q -- systemd-boot-manager 2>/dev/null | string match -rg -- '^\S+ (?:\d+:)?(\d+)') # 21 builds the options line from LINUX_OPTIONS alone, 22 from /etc/kernel/cmdline alone; from 23, LINUX_OPTIONS follows it, and an unknown version reads as 23 and later
        set -l _from "from /etc/kernel/cmdline, then LINUX_OPTIONS in $target"; test -n "$_sbm"; and test "$_sbm" -eq 22; and set _from "from /etc/kernel/cmdline, not $target"
        test -n "$_sbm"; and test "$_sbm" -lt 22; or _info "  sdboot-manage builds the entries' options $_from — for a KERNEL_PARAMS change, --install-file /etc/kernel/cmdline too"
    end
    _post_boot_apply "$target" true
end

# ── POST-HOOKS: NON-BOOT LIVE-APPLY (SERVICE/CONFIG; FAILURES NON-FATAL, EXIT 0) ──
function _post_resolved --argument-names target --description "Post-hook: restart systemd-resolved"
    if not _run sudo -n systemctl restart -- systemd-resolved.service
        set -l _why "restart failed"; set -l _key POST_RESOLVED_RESTART_FAIL
        _sudo_refused; and begin; set _why "restart not run (sudo cache lapsed)"; set _key POST_RESOLVED_RESTART_LAPSE; end # sudo refused it
        _warn "systemd-resolved $_why — drop-in applies at next boot (non-fatal; file deployed)"; _log "$_key: target=$target"; return 0
    end
    _ok "systemd-resolved restarted — drop-in applied"
    _pending_apply_drop "$target" # applied: a later run owes nothing
    return 0
end
function _post_logind --argument-names target --description "Post-hook: notify logind change (applies at next boot or on SIGHUP reload)"; _info "Logind config $target changed — applies at next boot, or now via: sudo systemctl kill -s HUP systemd-logind"; return 0; end
function _post_nmdispatch --argument-names target --description "Post-hook: daemon-reload after NetworkManager-dispatcher logging drop-in change"
    if not _run sudo -n systemctl daemon-reload
        set -l _why failed; set -l _key POST_NMDISPATCH_RELOAD_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_NMDISPATCH_RELOAD_LAPSE; end # sudo refused it
        _warn "systemctl daemon-reload $_why — dispatcher LogLevelMax applies at next boot (non-fatal; file deployed)"
        _log "$_key: target=$target"; return 0
    end
    _ok "systemctl daemon-reload done — dispatcher LogLevelMax=$NM_DISPATCHER_LOGLEVELMAX applies at its next activation"; return 0
end
function _post_nm --argument-names target --description "Post-hook: restart NetworkManager; deferred when Wi-Fi is, or may be under, the active route"
    if not command -q NetworkManager
        _warn "NetworkManager config deployed but NetworkManager not installed — restart skipped; drop-in applies once installed or at next boot"
        _log "POST_NM_SKIP_NO_NM: target=$target"; _pending_apply_drop "$target"; return 0
    end
    if _is_wifi_active_route
        _warn "NetworkManager config deployed but restart deferred — Wi-Fi is, or may be under, the active route"
        _info "  Config change will not take effect until next boot or a manual restart"; _log "POST_NM_RESTART_DEFERRED: reason=wifi_active_route target=$target"
        _pending_apply_save "$target" # filed before the write; rewrites only if that save failed
        return 0
    end
    if _run sudo -n systemctl restart -- NetworkManager.service
        _ok "NetworkManager restarted — drop-in applied"; _pending_apply_drop "$target" # applied: a later run owes nothing
    else
        set -l _why "restart failed"; set -l _key POST_NM_RESTART_FAIL
        _sudo_refused; and begin; set _why "restart not run (sudo cache lapsed)"; set _key POST_NM_RESTART_LAPSE; end # sudo refused it
        _warn "NetworkManager $_why — drop-in applies at next boot (non-fatal; file deployed)"; _log "$_key: target=$target"
    end
    return 0
end
function _post_sysctl --argument-names target --description "Post-hook: apply sysctl tunables"
    if not command -q sysctl
        _warn "sysctl(8) not found — tunables apply at next boot via systemd-sysctl.service"
        _info "  Install procps-ng for immediate apply: sudo pacman -Syu procps-ng"; _log "POST_SYSCTL_SKIP_NO_SYSCTL: target=$target"; return 0
    end
    _run sudo -n sysctl --system; set -l _sc_rc $status
    if test "$_sc_rc" -ne 0
        set -l _why "a sysctl.d key failed; the keys that loaded are live"; set -l _next "  Fix or drop the key sysctl rejected above, then: sudo sysctl --system"
        set -l _w "failed (rc=$_sc_rc)"; set -l _key POST_SYSCTL_APPLY_FAIL
        set -l _nr false; test "$_sc_rc" -eq "$EXIT_RUN_TMPFAIL"; or contains -- "$_sc_rc" 124 137; and set _nr true # no capture dir, timeout or kill
        test "$_nr" = true; and begin; set _w "did not run or finish (rc=$_sc_rc)"; set _key POST_SYSCTL_APPLY_NORUN; set _why "the tunables apply at next boot"; set _next "  Retry: sudo sysctl --system"; end
        _sudo_refused; and begin; set _w "not run (sudo cache lapsed)"; set _key POST_SYSCTL_APPLY_LAPSE; set _why "the tunables apply at next boot"; set _next "  Retry: sudo sysctl --system"; end # sudo refused it
        _warn "sysctl --system $_w — $_why (non-fatal; file deployed)"
        _info "$_next"; _log "$_key: target=$target rc=$_sc_rc"; return 0
    end
    _ok "sysctl tunables applied (sysctl --system)"; return 0
end
function _post_mangohud --argument-names target --description "Post-hook: notify MangoHud.conf change (read at next game/Vulkan app launch)"
    _info "MangoHud $target changed — read at the next game or Vulkan app launch (no service restart needed)"
    _info "  Toggle the HUD in-app with Shift_R+F12 (MangoHud default)"; return 0
end
function _post_envd --argument-names target --description "Post-hook: env-generator re-run + PowerDevil re-apply after environment.d change"
    _info "environment.d $target changed — log out and back in (or restart the user session) to apply session-wide"
    _info "  Active systemd --user services retain the old environment until restarted"
    if not _has_user_bus_active
        _info "  No active user bus — POWERDEVIL_NO_DDCUTIL applies at next graphical login"; _log "POST_ENVD_SKIP: no active user bus target=$target"; return 0
    end
    if not _run systemctl --user daemon-reload # re-runs systemd.environment-generator(7)
        _warn "systemctl --user daemon-reload failed — environment.d applies at next login (non-fatal; file deployed)"; _log "POST_ENVD_RELOAD_FAIL: target=$target"
        return 0
    end
    if not _has_powerdevil; _ok "environment.d re-applied — user manager reloaded (no plasma-powerdevil.service)"; _log "POST_ENVD_NO_POWERDEVIL: target=$target"; _pending_apply_drop "$target"; return 0; end
    if not _run systemctl --user try-restart -- plasma-powerdevil.service # try-restart: never starts it outside a session
        _warn "plasma-powerdevil.service restart failed — POWERDEVIL_NO_DDCUTIL applies at next login (non-fatal; file deployed)"
        _log "POST_ENVD_POWERDEVIL_FAIL: target=$target"; return 0
    end
    _ok "environment.d re-applied — user manager reloaded, plasma-powerdevil.service try-restarted (restarts only if running)"
    _pending_apply_drop "$target" # applied: a later run owes nothing
    return 0
end
function _post_wireplumber --argument-names target --description "Post-hook: try-restart wireplumber.service so the bluez5.roles drop-in applies"
    if not _has_user_bus_active
        _info "No active user bus — bluez5.roles applies at next graphical login"; _log "POST_WIREPLUMBER_SKIP: no active user bus target=$target"; return 0
    end
    if not _has_wireplumber
        _info "wireplumber.service not installed — bluez5.roles applies once WirePlumber runs"; _log "POST_WIREPLUMBER_SKIP: no wireplumber.service target=$target"
        _pending_apply_drop "$target"; return 0
    end
    if not _run systemctl --user try-restart -- wireplumber.service # try-restart: never starts it outside a session
        _warn "wireplumber.service restart failed — bluez5.roles applies at next login (non-fatal; file deployed)"; _log "POST_WIREPLUMBER_RESTART_FAIL: target=$target"
        return 0
    end
    _ok "wireplumber.service try-restarted (restarts only if running) — bluez5.roles applies as it starts"
    _pending_apply_drop "$target" # applied: a later run owes nothing
    return 0
end

# ── POST-HOOKS: HARDWARE + FIREWALL (CPUPOWER, NFT, REGDOM, BT, UDEV, MODPROBE) ──
function _post_cpupower --argument-names target --description "Post-hook: restart cpupower.service after /etc/default/cpupower-service.conf change"
    if not test -e /usr/lib/systemd/system/cpupower.service # the cpupower package ships the unit
        _warn "cpupower-service.conf deployed but cpupower not installed — restart skipped; the governor applies once cpupower is installed"
        _log "POST_CPUPOWER_SKIP_NO_UNIT: target=$target"; return 0
    end
    set -l _cen (command systemctl is-enabled -- cpupower.service 2>/dev/null | string trim --); test -n "$_cen"; or set _cen unknown # only an enabled unit sets the governor at boot
    set -l _cb "applies at next boot"; test "$_cen" = enabled; or set _cb "is not applied at boot (cpupower.service is $_cen; the full install enables it)"
    test "$_cen" = masked; and set _cb "is not applied at boot (cpupower.service is masked)"
    if not _run sudo -n systemctl restart -- cpupower.service
        set -l _why failed; set -l _key POST_CPUPOWER_RESTART_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_CPUPOWER_RESTART_LAPSE; end # sudo refused it
        _warn "cpupower.service restart $_why — governor change $_cb (non-fatal; file deployed)"
        test "$_cen" = enabled; and _info "  Governor from /etc/default/cpupower-service.conf re-applies at next boot"; _log "$_key: target=$target is-enabled=$_cen"; return 0
    end
    _ok "cpupower.service restarted — governor applied"
    test "$_cen" = enabled; or begin; _warn "cpupower governor live until reboot only — it $_cb"; _log "POST_CPUPOWER_NOT_ENABLED: target=$target is-enabled=$_cen"; end
    return 0
end
function _post_nft --argument-names target --description "Post-hook: validate, then restart nftables.service to reload the ruleset"
    if not command -q nft # prevalidate already warned; nothing can load the ruleset yet
        _msg_nocount WARN "nft(8) not installed — /etc/nftables.conf deployed but not validated or loaded; the full install adds nftables and enables nftables.service" # prevalidate counted it
        _log "POST_NFT_SKIP_NO_NFT: target=$target"; return 0
    end
    _run sudo -n nft -c -f /etc/nftables.conf; set -l _nc_rc $status
    if test "$_nc_rc" -eq "$EXIT_RUN_TMPFAIL" # _run made no capture dir: nft never ran
        _warn "nft -c did not run (no capture directory) — ruleset not reloaded; retry: sudo nft -c -f /etc/nftables.conf && sudo systemctl restart nftables.service"
        _log "POST_NFT_VALIDATE_NORUN: target=$target rc=$_nc_rc"; return 0
    end
    if contains -- "$_nc_rc" 124 137 # timeout(1) or a kill: no verdict on the ruleset
        _warn "nft -c timed out or was killed (rc=$_nc_rc) — ruleset not reloaded; retry: sudo nft -c -f /etc/nftables.conf && sudo systemctl restart nftables.service"
        _log "POST_NFT_VALIDATE_TIMEOUT: target=$target rc=$_nc_rc"; return 0
    end
    if test "$_nc_rc" -ne 0
        set -l _w "failed on the deployed /etc/nftables.conf (it passed before the write: environment)"; set -l _key POST_NFT_VALIDATE_FAIL; _sudo_refused; and begin; set _w "not run (sudo cache lapsed)"; set _key POST_NFT_VALIDATE_LAPSE; end # sudo refused it
        _warn "nft -c $_w — not reloaded; reboot, or retry: sudo nft -c -f /etc/nftables.conf && sudo systemctl restart nftables.service"
        _log "$_key: target=$target"; return 0
    end
    set -l _nen (command systemctl is-enabled -- nftables.service 2>/dev/null | string trim --); test -n "$_nen"; or set _nen unknown # only an enabled unit loads the ruleset at boot
    set -l _nb "applies when the service next starts (at next boot)"; set -l _retry "sudo systemctl restart nftables.service"
    test "$_nen" = enabled; or set _nb "is not loaded at boot (nftables.service is $_nen; the full install enables it)"
    test "$_nen" = masked; and set _nb "is not loaded at boot (nftables.service is masked)"; and set _retry "sudo systemctl unmask nftables.service && sudo systemctl enable --now nftables.service"
    if _run sudo -n systemctl restart -- nftables.service # oneshot re-runs nft -f (no ExecReload)
        _ok "nftables ruleset applied (systemctl restart — oneshot re-runs nft -f)"
        test "$_nen" = enabled; or begin; _warn "nftables ruleset live until reboot only — it $_nb"; _log "POST_NFT_NOT_ENABLED: target=$target is-enabled=$_nen"; end
    else
        set -l _why failed; set -l _key POST_NFT_RESTART_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_NFT_RESTART_LAPSE; end # sudo refused it
        _warn "nftables restart $_why — validated ruleset $_nb; retry: $_retry"
        _log "$_key: target=$target"
    end
    return 0
end
function _post_regdom --argument-names target --description "Post-hook: apply wireless regdom after /etc/iw-regdomain change"
    _apply_wireless_regdom
    switch "$_RY_REGDOM_RESULT"
        case PASS
            _ok "Wireless regulatory domain $COUNTRY applied (iw reg set)"; _log "POST_REGDOM_APPLY_OK: target=$target"
        case WARN
            set -l _key POST_REGDOM_APPLY_FAIL; string match -q -- 'sudo cache lapsed*' "$_RY_REGDOM_EVIDENCE"; and set _key POST_REGDOM_APPLY_LAPSE
            string match -q -- 'iw(8) absent*' "$_RY_REGDOM_EVIDENCE"; and set _key POST_REGDOM_SKIP_NO_IW; _log "$_key: target=$target"
    end
    return 0
end
function _post_bluetooth --argument-names target --description "Post-hook: try-restart bluetooth.service (only if running) after /etc/bluetooth/main.conf change"
    if not test -e /usr/lib/systemd/system/bluetooth.service # bluez ships the unit; bluetoothctl comes from bluez-utils
        _warn "bluetooth/main.conf deployed but bluez not installed — restart skipped; keys apply once bluez is installed or at next boot"
        _log "POST_BT_SKIP_NO_BLUEZ: target=$target"; return 0
    end
    if _run sudo -n systemctl try-restart -- bluetooth.service
        _ok "bluetooth.service try-restarted (restarts only if running)"
    else
        set -l _why failed; set -l _key POST_BT_RESTART_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_BT_RESTART_LAPSE; end # sudo refused it
        _warn "bluetooth.service try-restart $_why — config applies at next boot (non-fatal; file deployed)"; _log "$_key: target=$target"
    end
    return 0
end
function _post_udev --argument-names target --description "Post-hook: reload udev rules + retrigger block/cpu devices after /etc/udev/rules.d/* change"
    if not command -q udevadm
        _warn "udevadm(8) not found — rules not reloaded; udevd re-reads changed rules on its next event"; _log "POST_UDEV_SKIP_NO_UDEVADM: target=$target"; return 0
    end
    _resolve_systemd_ver
    if set -q _RY_SYSTEMD_VER; and test "$_RY_SYSTEMD_VER" -ge 254 # udevadm verify landed in v254
        _run sudo -n udevadm verify -- "$target"; set -l _uv_rc $status
        if test "$_uv_rc" -eq "$EXIT_RUN_TMPFAIL"; or contains -- "$_uv_rc" 124 137; or begin; test "$_uv_rc" -ne 0; and _sudo_refused; end # no capture dir, timeout(1), a kill or a sudo lapse: no verdict
            set -l _w "gave no verdict for $target (rc=$_uv_rc)"; set -l _key POST_UDEV_VERIFY_NORUN; _sudo_refused; and begin; set _w "not run for $target (sudo cache lapsed)"; set _key POST_UDEV_VERIFY_LAPSE; end # sudo refused it
            _warn "udevadm verify $_w — not reloaded or re-triggered, but udevd re-reads changed rules on its next event; retry: sudo udevadm verify $target && sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=block --subsystem-match=cpu --action=change"
            _log "$_key: target=$target rc=$_uv_rc"; return 0
        end
        if test "$_uv_rc" -ne 0
            _warn "udevadm verify failed for $target — devices not re-triggered, but udevd re-reads changed rules on its next event: fix its generator in both scripts, then re-run "(string escape -- (string replace -r -- '^(?!.*/)' ./ (status filename | string collect) | string collect))" --install-file $target"
            _log "POST_UDEV_VERIFY_FAIL: target=$target"; return 0
        end
    else
        set -l _sv (set -q _RY_SYSTEMD_VER; and echo "unavailable (systemd $_RY_SYSTEMD_VER < 254)"; or echo "skipped (systemd version unknown)")
        _warn "udevadm verify $_sv — reloading $target unvalidated; check the rule by hand if you edited it"
        _log "POST_UDEV_VERIFY_SKIP: target=$target udevadm verify $_sv; reloading rule unvalidated"
    end
    if not _run sudo -n udevadm control --reload-rules
        set -l _why failed; set -l _key POST_UDEV_RELOAD_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_UDEV_RELOAD_LAPSE; end # sudo refused it
        _warn "udevadm control --reload-rules $_why — udevd re-reads changed rules on its next event; existing devices update at next boot (non-fatal; file deployed)"
        _info "  Retry: sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=block --subsystem-match=cpu --action=change"
        _log "$_key: target=$target"; return 0
    end
    if _run sudo -n udevadm trigger --subsystem-match=block --subsystem-match=cpu --action=change # drm and input rules take effect on device add (boot, reconnect)
        _ok "udev rules reloaded; block and cpu devices re-triggered"
    else
        set -l _why failed; set -l _key POST_UDEV_TRIGGER_FAIL
        _sudo_refused; and begin; set _why "not run (sudo cache lapsed)"; set _key POST_UDEV_TRIGGER_LAPSE; end # sudo refused it
        _warn "udevadm trigger $_why — scheduler/EPP apply at next boot or device event"; _log "$_key: target=$target"
    end
    return 0
end
function _post_modprobe --argument-names target --description "Post-hook: notify reboot needed for a modprobe.d change"
    _info "modprobe.d $target changed — modprobe reads it at module load: reboot, or rmmod/modprobe the affected module"
    _info "  No initramfs rebuild needed for this file"; return 0
end

# ── PRE-DISPATCH EXIT (ARGPARSE-ERROR + EARLY-BAIL LOG CLEANUP) ──
function _pre_dispatch_log_cleanup --description "_pre_dispatch_exit sub: Suppress lazy JSONL creation; before the header _ry_exit removes the empty log and dirs, after it appends a bail footer"; set -g _RY_LOG_SUPPRESS_CREATE true; end
function _pre_dispatch_exit --argument-names code --description "Pre-dispatch teardown: log/dir cleanup before the header, a bail footer after it; then exit"; _pre_dispatch_log_cleanup; _ry_exit $code; end
function _early_usage_exit --description "Print usage error to stderr, remove pre-dispatch log, exit EXIT_USAGE"; echo "[ERR] $argv" >&2; _ry_show_help >&2; _pre_dispatch_exit $EXIT_USAGE; end

# ── MAIN: ARGPARSE + MODE SELECTION ──
set -g MODE install; set -g INSTALL_FILE_TARGET ""
set -l _ORIG_ARGV $argv; set -g _RY_LOG_SUPPRESS_CREATE true # header not written: a _log must not create the JSONL ahead of it
argparse --name=(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (command basename -- (status filename | string collect) | string collect)) $_RY_ARGPARSE_SPEC -- $argv 2>/dev/null
set -l _argparse_rc $status
if test "$_argparse_rc" -ne 0
    set -l _ap_msg (begin; argparse --name=(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (command basename -- (status filename | string collect) | string collect)) $_RY_ARGPARSE_SPEC -- (string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' $_ORIG_ARGV) 2>&1 >/dev/null; end) # re-parse in a cmdsub block for the message: no /tmp file
    set -q _ap_msg[1]; and set _ap_msg (printf '%s\n' $_ap_msg[1..3] | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' | string join -- '; ' | string trim --)
    test -n "$_ap_msg"; or set _ap_msg "Invalid arguments: "(string join ' ' -- (string escape -- $_ORIG_ARGV | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?'))
    echo "[ERR] $_ap_msg" >&2
    _ry_show_help >&2
    _pre_dispatch_exit $EXIT_USAGE
end
if set -q _flag_help; _ry_show_help; or _pre_dispatch_exit $EXIT_FAIL; _pre_dispatch_exit $EXIT_OK; end
if set -q _flag_version; echo "v$VERSION"; or _pre_dispatch_exit $EXIT_FAIL; _pre_dispatch_exit $EXIT_OK; end
if set -q _flag_install_file
    set -g MODE install-file; test (count $_flag_install_file) -gt 1; and _early_usage_exit "--install-file given "(count $_flag_install_file)" times — one managed file per run" # argparse collects repeats; never drop one silently
    set -l _if_val "$_flag_install_file[1]"
    test -z "$_if_val"; and _early_usage_exit "--install-file requires a non-empty absolute path"
    if string match -qr -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' "$_if_val"; _early_usage_exit "--install-file path contains a control character or a non-UTF-8 byte — refusing to deploy (no managed path has one)"; end # a raw byte, or fish 3's code point past U+10FFFF
    if not string match -q -- '/*' "$_if_val"
        if string match -qr -- '^--(verify|check|help|version)$' "$_if_val"
            _early_usage_exit "--install-file got the flag $_if_val as its value — pass an absolute path: --install-file <path> or --install-file=<path>"
        else if string match -q -- '-*' "$_if_val"
            _early_usage_exit "--install-file requires an absolute path argument (got flag: "(string escape -- "$_if_val")")"
        else
            _early_usage_exit "--install-file requires an absolute path (got: "(string escape -- "$_if_val")")"
        end
    end
    set -l _byte_len (printf '%s' "$_if_val" | command wc -c | string trim --)
    if not string match -qr '^\d+$' -- "$_byte_len"; _early_usage_exit "--install-file path byte-length probe failed (wc -c returned '$_byte_len') — refusing to deploy"; end
    test "$_byte_len" -gt 4095; and _early_usage_exit "--install-file path exceeds PATH_MAX (4096 bytes with the terminating NUL)"
    for _comp in (string split / -- "$_if_val") # NAME_MAX 255 per component
        test (string length -- "$_comp") -gt 63; or continue # 63 chars of at most 4 UTF-8 bytes stay under 255: no fork
        test (printf '%s' "$_comp" | command wc -c | string trim --) -gt 255; and _early_usage_exit "--install-file path component exceeds NAME_MAX (255 bytes): "(string escape -- "$_comp")
    end
    set --erase _comp
    set -l _canon; command -q realpath; and set _canon (command realpath -m -- "$_if_val" 2>/dev/null)
    if test -n "$_canon"
        set -g INSTALL_FILE_TARGET "$_canon"
    else
        echo "[WARN] realpath -m gave no path for "(string escape -- "$_if_val")" (failed or absent) — using literal path; managed-file validation may not match" >&2; set -ga _RY_PERM_FIX_NOTICES "INSTALL_FILE_REALPATH_FAIL: $_if_val (literal path used)"
        set -g INSTALL_FILE_TARGET "$_if_val"
    end
end
test (count $argv) -gt 0; and _early_usage_exit "Unexpected positional argument(s): "(string join ' ' -- (string escape -- $argv | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?'))
if test "$MODE" = install-file # a usage check: settle membership before the _init_runtime gates
    set -l _if_managed false
    for _d in $SYSTEM_DESTINATIONS $USER_DESTINATIONS
        set -l _dc; command -q realpath; and set _dc (command realpath -m -- "$_d" 2>/dev/null)
        if test "$INSTALL_FILE_TARGET" = "$_d"; or test "$INSTALL_FILE_TARGET" = "$_dc"; set _if_managed true; break; end
    end
    set --erase _d
    if test "$_if_managed" = false; echo "[ERR] Not a managed file: "(string escape -- "$INSTALL_FILE_TARGET") >&2; echo "[INFO] Managed files:" >&2; printf '  %s\n' $SYSTEM_DESTINATIONS $USER_DESTINATIONS >&2; _pre_dispatch_exit $EXIT_USAGE; end
end
test "$MODE" != install; and set -g QUIET false

# ── MAIN: LOG RENAME + 0600 CREATE + JSONL HEADER ──
set -l mode_label $MODE
set -l new_log "$LOG_DIR/$mode_label-$TIMESTAMP.jsonl"; set -l old_log "$LOG_FILE"; set -l _log_rename_ok true
if test -f "$old_log"; and test "$old_log" != "$new_log"
    if not command mv -T -- "$old_log" "$new_log" 2>/dev/null
        if command cp -pT -- "$old_log" "$new_log" 2>/dev/null
            command rm -f -- "$old_log" 2>/dev/null
            echo "[WARN] Log rename via mv failed; recovered via cp+rm: $old_log → $new_log" >&2; set -ga _RY_PERM_FIX_NOTICES "LOG_RENAME_CP_FALLBACK: $old_log → $new_log"
        else
            set _log_rename_ok false # old path stays writable: keep logging there
            echo "[WARN] Log rename failed (mv and cp both): $old_log → $new_log (keeping old path)" >&2; set -ga _RY_PERM_FIX_NOTICES "LOG_RENAME_FAIL: kept $old_log"
        end
    end
end
test "$_log_rename_ok" = true; and set -g LOG_FILE "$new_log"
if test -L "$LOG_FILE"; command rm -f -- "$LOG_FILE" 2>/dev/null; echo "[WARN] Pre-existing LOG_FILE was a symlink — removed; will re-create with 0600" >&2; set -ga _RY_PERM_FIX_NOTICES "LOG_SYMLINK_REMOVED: $LOG_FILE"; end
if not test -f "$LOG_FILE"
    set -l _prev_umask 022; set -q umask; and set _prev_umask $umask
    set -g umask 0177
    if not command install -m 0600 -- /dev/null "$LOG_FILE" 2>/dev/null
        if not command touch -- "$LOG_FILE" 2>/dev/null; set -g umask $_prev_umask; echo "[ERR] Failed to create log file: $LOG_FILE" >&2; _ry_exit $EXIT_PREFLIGHT; end
        if not command chmod -- 600 "$LOG_FILE" 2>/dev/null; set -g umask $_prev_umask; command rm -f -- "$LOG_FILE" 2>/dev/null; echo "[ERR] Failed to set 0600 on log file: $LOG_FILE" >&2; _ry_exit $EXIT_PREFLIGHT; end
    end
    set -g umask $_prev_umask
else
    command chmod -- 600 "$LOG_FILE" 2>/dev/null
end
set -l _argv_parts; set -l _argv_in (status filename | string collect) $_ORIG_ARGV
for _r in $_argv_in; set -a _argv_parts '"'(_json_str "$_r" | string collect --allow-empty)'"'; end
set --erase _r
set -l _argv_json '['(string join -- ',' $_argv_parts)']'; set -l _verbose_json false
test "$QUIET" = false; and set _verbose_json true
set -l _hdr_ts (command date $_RY_TS_FMT) # quoted below: an empty date must not shift the fields
_jsonl_write (printf '{"ts":"%s","event":"header","version":"%s","profile":"%s","mode":"%s","verbose":%s,"argv":%s}' "$_hdr_ts" "$VERSION" "$PROFILE_NAME" "$MODE" "$_verbose_json" "$_argv_json")
if test "$status" -eq 0
    set -g _RY_HEADER_WRITTEN true
else
    not set -q _RY_LOG_WRITE_FAIL; and set -g _RY_LOG_WRITE_FAIL true
end
set --erase _RY_LOG_SUPPRESS_CREATE # header attempted: _log may create the JSONL from here
if set -q _RY_PERM_FIX_NOTICES
    for _n in $_RY_PERM_FIX_NOTICES; _log "$_n"; end
    set --erase _RY_PERM_FIX_NOTICES _n
end

# ── MAIN: RUNTIME INIT + LOCK + MODE DISPATCH + FOOTER ──
set -g _RY_EXIT_CODE 0
_init_runtime
switch "$MODE"
    case install-file install
        _acquire_lock; or begin; set -l _lk_rc $status; _log "ERR: lock not acquired: $LOCK_DIR"; set -g VERIFY_FAIL (math $VERIFY_FAIL + 1); test "$_lk_rc" -eq 3; and _pre_dispatch_exit $EXIT_PREFLIGHT; _pre_dispatch_exit $EXIT_LOCK; end # its [ERR] printed: count it once
end
switch "$MODE"
    case install-file
        _ry_do_install_file "$INSTALL_FILE_TARGET" >/dev/null; _set_exit $status # no result goes to stdout: on a terminal, sudo's pam_systemd writes an OSC 3008 start/end pair per sudo session
    case install
        _ry_do_install >/dev/null; _set_exit $status
    case '*'
        _log "ERR: Unknown mode: $MODE"
        _msg_print --force ERR "Unknown mode: $MODE"
        _set_exit $EXIT_USAGE
end
_dc_settle # reap and tmpfile records precede the footer
_write_footer "$_RY_EXIT_CODE" ""
set -q _RY_LOG_WRITE_FAIL; and test "$_RY_LOG_WRITE_FAIL" = true; and not set -q _RY_OUTPUT_BROKEN; and echo "[WARN] Log writes failed during this run — JSONL may be incomplete or removed (check disk space / file permissions under $LOG_DIR)" >&2
not set -q _RY_LOG_WRITE_FAIL; and not set -q _RY_OUTPUT_BROKEN; and echo "[INFO] Log file: $LOG_FILE" >&2
exit $_RY_EXIT_CODE
