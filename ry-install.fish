#!/usr/bin/env fish
# ry-install v7.314.0 (2027-01-02) — CachyOS config manager for the Beelink GTR9 Pro (gfx1151)
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ryan Musante
function _ry_sigint --on-signal INT --description "Until the startup signal stub: re-raise, 130"; builtin status is-interactive; or exec /bin/sh -c 'kill -INT $$; exit 130'; end # the first statement: fish ends on a SIGINT with the last status (0 or 1) where no handler is set or one calls exit; a shell that sources this file goes on
if begin; set -l IFS; set -l fish_read_limit 1073741824; begin; set -lx LC_ALL C; status filename | string match -qr -- '^(-|Standard input|/dev/(stdin|fd/0)|/proc/self/fd/0)$'; end; or not test -f (builtin printf %s (status filename)); or status stack-trace | string length -q --; or not begin; read -l _g1; and read -l _g2; and string match -q -- '# ry-install v*' "$_g2"; end < (builtin printf %s (status filename)); end; builtin functions -e _ry_sigint; builtin echo "[ERR] ry-install: must be run as a file, not sourced or piped (use ./ry-install.fish)" >&2; builtin exit 1; end # LC_ALL=C for the words Standard input alone: before 4.2, fish would then look for a path it decoded as EUC-JP under other bytes; status language set (fish 4.3+) outranks it: a sourced run's stack trace is never empty, a piped script names no regular file, and a top-level eval names its caller's file, whose line 2 is not this header; line 12's read limit: an inherited one shorter than the path would fail each substitution and let a FIFO through; an empty IFS and printf stand in for string collect --allow-empty, which fish before 3.4 lacks: one word, less a newline the path ends in (none for an empty name, but status filename always prints one); builtin: until line 13 a user's function named echo, exit, or printf would run in its place

# ── HEADER: VERSION + EXIT CODES + INHERITED STATE + PROFILE CONSTANTS ──
set -g VERSION "7.314.0"; set -g EXIT_OK 0; set -g EXIT_FAIL 1; set -g EXIT_USAGE 2; set -g EXIT_PREFLIGHT 3; set -g EXIT_BOOT_CRIT 4; set -g EXIT_LOCK 5
set -g EXIT_GEN_NOFN 11; set -g EXIT_GEN_NOUUID 12; set -g EXIT_GEN_SYSCTL 13; set -g EXIT_GEN_ENVD 14 # internal gen-fail sentinels (fn return only)
set -g EXIT_AS_MISUSE 250; set -g EXIT_RUN_TMPFAIL 251; set -g EXIT_RUN_MISUSE 255 # internal sentinels (fn return only)
status job-control none; set -g IFS \n\ \t; set -g fish_read_limit 1073741824 # config.fish job control, IFS, or read limit would steer this run
builtin functions -e (builtin -n) # so would a user's function or alias named like a builtin (config.fish, autoload): it outranks the builtin, and an exit that detaches tmux ends no run; an erased name is never autoloaded
for _h in (functions --handlers-type variable | string replace -rf -- '^(?!Event variable$)\S+ (.+)' '$1'); functions -e -- $_h; end; set --erase _h # so would a hook on a variable: a user's on PWD, such as zoxide's, at the cd below, or fish's own on fish_user_paths, which puts a directory back in front of PATH when fish_add_path runs in another shell; string replace -f stands in for string match -g, which fish before 3.4 lacks
set -l _ry_irx '^_(?:(?:RY|PROG|KCONFIG)_[A-Z0-9_]*|flag_[A-Za-z0-9_]+|CLEANUP_DONE|FOOTER_WRITTEN|INTENDED_EXIT_CODE|TRACKED_TMPFILES|SYS_TMP_DIRS|USR_TMP_DIRS|ROOT_UUID|MY_UID|ORIG_ARGV)$' # internal names, argparse _flag_* included
for _iv in (set -g -n | string match -r -- $_ry_irx); set --erase -g $_iv; end; set --erase _iv # inherited internal state never steers a run
set -g QUIET true; set -g MODE bootstrap; set -gu LOG_FILE ""; set -gu LOG_DIR ""; set -gu _RY_BACKUP_DIR ""; set -gu _RY_HOME_NEW false; set -gu _RY_LOGROOT_NEW false; set -gu _RY_LOGDIR_NEW false # pinned pre-argparse (signal footers); inherited paths never ours
set -gu LOCK_DIR ""; set -gu LOCK_FILE "" # inherited lock paths never ours: cleanup tests -n
set -g _RY_RUN_TIMEOUT_DEFAULT 3600; set -g _RY_LONGOP_FLOOR 7200; set -g _RY_TS_FMT '+%Y-%m-%dT%H:%M:%S.%3N%z'
set -g PACTREE_TIMEOUT_S 60
set -g PROFILE_NAME gtr9_pro; set -g PROFILE_DESC "Beelink GTR9 Pro — Ryzen AI Max+ 395 / Radeon 8060S"; set -g _RY_MANAGED_FILE_COUNT 18
set -g _RY_PHASE_NAMES Preflight Packages Configuration Services Boot Finalize
set -g -- _RY_ARGPARSE_SPEC h/help v/version install-file=+ # one spec source (root guard + argparse); =+ keeps every repeat

# ── STARTUP SIGNAL STUB (UNTIL _cleanup IS DEFINED) + SIGQUIT OBSERVER ──
set -gu _RY_MVPROBE_DIR "" # mv -T probe dir; pinned empty: inherited values are never swept
set -g _RY_ON_HUP --on-signal HUP; test -f /proc/self/status; and string match -qr -- '^SigIgn:\s*[0-9a-f]*[13579bdf]$' </proc/self/status; and set -g _RY_ON_HUP # ignored on entry, as nohup(1) leaves it: a handler would end that for this run and each command it starts; probe first: without /proc fish prints its own error
function _cleanup_startup --on-signal INT --on-signal TERM $_RY_ON_HUP --on-signal ABRT --description "Startup signal stub until _cleanup is defined: re-raise 128+N" # no handler: fish ends on a SIGINT between commands with exit 0
    set -q -g _CLEANUP_DONE; and test "$_CLEANUP_DONE" = true; and return 0 # a bail in progress keeps its exit code
    set -l _n (string replace -r '^SIG' '' -- "$argv[1]"); set -l _x 130 # stays defined: an unobserved signal cuts it short
    for _sm in HUP:129 INT:130 TERM:143 ABRT:134; string match -q "$_n:*" -- $_sm; and set _x (string split ':' -- $_sm)[2]; end
    test -n "$_RY_MVPROBE_DIR"; and for _try in 1 2 3 4 5; set -l _ps $_RY_MVPROBE_DIR/.ry-mvprobe.$fish_pid.*; set -q _ps[1]; or break; command rm -f -- $_ps 2>/dev/null; end # a signal can beat the probe's rm; a killed rm is redone
    test -n "$LOG_DIR"; and _ry_rm_log # the claimed, still-empty log
    test -n "$LOG_DIR"; and _ry_rm_new_dirs # startup logs nothing: only its empty dirs go
    echo "[WARN] Caught SIG$_n during startup — exiting" >&2; string match -qr '^[A-Z]+$' -- "$_n"; and exec /bin/sh -c "kill -$_n \$\$; exit $_x" 2>/dev/null
    functions -e _cleanup_startup; exit $_x # fallback: fish exits with the interrupted job's status, not 128+N
end
functions -e _ry_sigint # _cleanup_startup has taken over
function _quit_observed --on-signal QUIT --description "Never runs: fish ignores SIGQUIT, but unless a function observes it, a command that dies of one (Ctrl-\\) ends fish, too, without cleanup"; end

# ── HELP TEXT ──
function _ry_show_help --description "Display usage information and available options"
    printf '%s\n' \
        "" \
        "ry-install v$VERSION — CachyOS config manager" \
        "Profile: $PROFILE_DESC" \
        "Paired with ry-verify.fish; $_RY_MANAGED_FILE_COUNT embedded configs, no bundled dependencies" \
        "" \
        "Usage: "(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (status filename | string collect))" [OPTIONS]" \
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
        "      package, boot, and database commands get at least $_RY_LONGOP_FLOOR s;" \
        "      queries such as pacman -Q are not capped" \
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

# ── FISH VERSION CHECK (OLDER FISH LACKS BUILTIN OPTIONS USED BELOW) ──
set -l _fish_ver $FISH_VERSION; set -l _fish_parts (string split '.' -- "$_fish_ver"); set -l _fish_minor (string replace -r '[^0-9].*' '' -- "$_fish_parts[2]"); test -z "$_fish_minor"; and set _fish_minor 0
if not string match -qr '^\d+$' -- "$_fish_parts[1]"; or not string match -qr '^\d+$' -- "$_fish_minor"; echo "[ERR] fish version unparsable: '$_fish_ver'" >&2; exit $EXIT_PREFLIGHT; end
set -l _fish_ok 0
test "$_fish_parts[1]" -gt 3; and set _fish_ok 1
test "$_fish_parts[1]" -eq 3; and test "$_fish_minor" -ge 6; and set _fish_ok 1
if test "$_fish_ok" -eq 0; echo "[ERR] fish 3.6+ required (found: $_fish_ver)" >&2; exit $EXIT_PREFLIGHT; end
set --erase _fish_ver _fish_parts _fish_minor _fish_ok

# ── PATH HARDENING + SUDO WRAPPER (BEFORE FIRST EXTERNAL COMMAND: ID -u) ──
set -l _ry_path_new
for _ry_p in /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin $PATH
    string match -q -- '/*' $_ry_p; or continue # drop empty/relative PATH entries
    not contains -- $_ry_p $_ry_path_new; and set -a _ry_path_new $_ry_p
end
set -gx PATH $_ry_path_new
set --erase _ry_path_new _ry_p
function sudo --description "Pin sudo(8): a user's sudo function or alias (config.fish, autoload) never wraps a privileged call"; if test -t 0; command sudo $argv </dev/null; else; command sudo $argv; end; end # before any sudo call; a defined function is never autoloaded; sudo (use_pty) puts a terminal on its stdin in raw mode and hands each key, Ctrl-C included, to the command it runs; a password prompt reads /dev/tty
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
function _set_exit --argument-names _code --description "Set both _RY_EXIT_CODE and _INTENDED_EXIT_CODE"; set -g _RY_EXIT_CODE $_code; set -g _INTENDED_EXIT_CODE $_code; end
function _ry_root_usage --description "Root-guard usage error: print help + msg to stderr, exit EXIT_USAGE"; _ry_show_help >&2; echo "[ERR] $argv" >&2; _ry_exit $EXIT_USAGE; end # msg last: the help alone fills a terminal of 24 rows

# ── ROOT GUARD + COLOR/TTY + FISH FEATURE CHECK + UNIVERSAL-STATE GUARD ──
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
if not status test-feature regex-easyesc; echo "[ERR] fish feature regex-easyesc is off — JSONL escaping needs it (drop no-regex-easyesc from fish_features)" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -l _ry_iu (set -U -n | string match -r -- $_ry_irx); set --erase _ry_irx # set -q sees a universal: refuse it
if set -q _ry_iu[1]; echo "[ERR] fish universal variable(s) named like internal state: $_ry_iu — clear with: set --erase -U $_ry_iu" >&2; _ry_exit $EXIT_PREFLIGHT; end
set --erase _ry_iu

# ── TMP ROOT (PINNED /tmp) + COREUTILS PROBES ──
set -gx TMPDIR /tmp # pin tmp to /tmp; shadows an inherited or universal TMPDIR
set -gx SYSTEMD_COLORS 0 # an exported SYSTEMD_COLORS=1 colors a pipe too: systemctl --version would not parse
set -g _RY_SELF (string escape -- (string replace -r -- '^(?!.*/)' ./ (status filename | string collect) | string collect)); test -x (status filename | string collect); or set -g _RY_SELF "fish $_RY_SELF" # this script as a printed command names it: as invoked, and with fish where the execute bit is missing; set before the cd below, as the path can be relative
set -g _RY_SELF_PATH (path resolve -- (status filename | string collect) | string collect) # absolute, for the digest _ir_run_identity logs after that cd
if not test -w /tmp; echo "[ERR] Cannot write to /tmp" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q true; or not command -q test; echo "[ERR] GNU coreutils true(1) and test(1) required (every sudo -n probe runs them)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q timeout; echo "[ERR] GNU coreutils timeout(1) required (limits the run time of each command)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command timeout --foreground --kill-after=1 1 true 2>/dev/null; echo "[ERR] timeout(1) lacks --foreground/--kill-after (need GNU coreutils ≥ 8.x; busybox/uutils not supported)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q find; echo "[ERR] GNU findutils find(1) required (tmpfile sweeps and boot-entry enumeration)" >&2; _ry_exit $EXIT_PREFLIGHT; end
builtin cd / # a command such as find fails when it cannot return to the directory it starts in: the user may not enter root's /root, nor root a FUSE mount of the user's own
if not command find /dev/null -maxdepth 0 -printf '' 2>/dev/null; echo "[ERR] find(1) lacks -maxdepth/-printf (need GNU findutils; busybox/uutils not supported)" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -l _cu_missing; for _cu in basename cat chmod cp dirname env head install ln mkdir mktemp mv readlink rm rmdir seq sha256sum sleep sync tail tee touch truncate uname wc; command -q $_cu; or set -a _cu_missing "$_cu(1)"; end
if set -q _cu_missing[1]; echo "[ERR] GNU coreutils $_cu_missing required (used before or without the dependency check)" >&2; _ry_exit $EXIT_PREFLIGHT; end # gated here: fish skips the body of an if not whose command is missing, so the checks below would never fire
set --erase _cu _cu_missing
if not command -q sh; echo "[ERR] sh(1) required (keeps the sudo ticket alive)" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -g _RY_MVPROBE_DIR /tmp; set -l _ry_mv_a (command mktemp -p /tmp ".ry-mvprobe.$fish_pid.XXXXXX" 2>/dev/null); set -l _ry_mv_b (command mktemp -p /tmp ".ry-mvprobe.$fish_pid.XXXXXX" 2>/dev/null) # PID-scoped: the stub sweeps them
if test -z "$_ry_mv_a"; or test -z "$_ry_mv_b"; command rm -f -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; echo "[ERR] mktemp(1) failed — cannot allocate probe files for the mv -T capability check (/tmp is writable; check inode/space limits)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command mv -fT -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; command rm -f -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; echo "[ERR] mv(1) lacks -T no-target-directory (need GNU coreutils ≥ 8.x; busybox not supported)" >&2; _ry_exit $EXIT_PREFLIGHT; end # -f: under a umask such as 0277 the probe files are read-only, and on a terminal mv would ask, unseen
command rm -f -- "$_ry_mv_a" "$_ry_mv_b" 2>/dev/null; set --erase _ry_mv_a _ry_mv_b; set -g _RY_MVPROBE_DIR "" # probe done: nothing to sweep
if not command -q stat; echo "[ERR] GNU coreutils stat(1) required (used for mode/owner verification)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not command -q date; echo "[ERR] GNU coreutils date(1) required (used for log names and timestamps)" >&2; _ry_exit $EXIT_PREFLIGHT; end
if not string match -qr '^[+-]\d{4}$' -- (command date '+%z' 2>/dev/null); echo "[ERR] date(1) lacks %z timezone offset support (need GNU coreutils ≥ 8.x; rejects empty or literal-%z output)" >&2; _ry_exit $EXIT_PREFLIGHT; end

# ── TIMESTAMPS + HOME + LOG_DIR ──
set -l _ry_now (command env LC_ALL=C date '+%Y-%m-%d|%Y%m%d-%H%M%S%z'); set -l _ry_dt (string split -m1 '|' -- "$_ry_now"); set -g DATE_LABEL $_ry_dt[1]; set -g TIMESTAMP (string join -- '-' $_ry_dt[2] $fish_pid); set --erase _ry_now _ry_dt
if test -z "$HOME"; or not string match -q -- '/*' "$HOME"; or not test -d "$HOME"; or string match -qr -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' "$HOME" # a control character or a raw byte (fish 3's code point past U+10FFFF, too) would reach every printed path
    set -gx HOME (command getent passwd $_MY_UID 2>/dev/null | command head -n 1 | command awk -F: '{print $6}')
    if test -z "$HOME"; or not string match -q -- '/*' "$HOME"; or not test -d "$HOME"; or string match -qr -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' "$HOME"; echo "[ERR] Cannot determine HOME directory" >&2; _ry_exit $EXIT_PREFLIGHT; end
end
set -l _ry_home (string trim -r -c / -- "$HOME") # trailing slashes only: a trailing space is part of the path
if test -z "$_ry_home"; or not test -d "$_ry_home"; echo "[ERR] HOME '$HOME' resolves to empty/non-directory after normalization: '$_ry_home'" >&2; _ry_exit $EXIT_PREFLIGHT; end
set -gx HOME "$_ry_home"; set --erase _ry_home
set -g _RY_HOME_DIR "$HOME/ry-install"; set -g LOG_DIR "$_RY_HOME_DIR/logs/$DATE_LABEL"; set -g _RY_BACKUP_DIR "$_RY_HOME_DIR/backups"; set -g LOG_FILE "$LOG_DIR/preflight-$TIMESTAMP.jsonl"
set -l _prev_mkdir_umask 022; set -q umask; and set _prev_mkdir_umask $umask # umask var directly; autoloaded umask(1) leaks to stderr
for _ld_try in 1 2 3 4 5 # all of it again while the log is unclaimed: until then a peer's bail can rmdir the new dirs
    for _ld_path in "$_RY_HOME_DIR" "$_RY_HOME_DIR/logs" "$LOG_DIR" "$_RY_BACKUP_DIR" # ours only: mkdir, chmod, and the backup copies follow a link, so another user's link or directory would steer them; each is closed before the next is looked at, so none is planted behind the look
        test -d "$_ld_path"; or test -L "$_ld_path"; or continue # a link's target can appear later
        set -l _ld_own (command stat -c '%u' -- "$_ld_path" 2>/dev/null) (command stat -L -c '%u' -- "$_ld_path" 2>/dev/null) # the link and its target, as far as they are there: a link can dangle, and a peer's bail can remove the directory meanwhile
        for _ld_uid in $_ld_own; test "$_ld_uid" = "$_MY_UID"; and continue; echo "[ERR] State tree is not yours (owner uid "(string join / -- $_ld_own)"): $_ld_path" >&2; _ry_exit $EXIT_PREFLIGHT; end
        set -l _pre (command stat -L -c '%a' -- "$_ld_path" 2>/dev/null); test -n "$_pre"; and test "$_pre" != 700; and command chmod -- 00700 "$_ld_path" 2>/dev/null; and set -ga _RY_PERM_FIX_NOTICES "STATE_DIR_PERM_FIX: $_ld_path $_pre""→700"
    end
    test -d "$_RY_HOME_DIR"; or set -g _RY_HOME_NEW true # created by this run: ours to rmdir on bail
    test -d "$_RY_HOME_DIR/logs"; or set -g _RY_LOGROOT_NEW true; test -d "$LOG_DIR"; or set -g _RY_LOGDIR_NEW true # likewise each log level
    set -g umask 0077; set -l _ld_made (command mkdir -pv -- "$LOG_DIR" 2>/dev/null); set -g umask $_prev_mkdir_umask # -v: a line per directory made
    set -q _ld_made[1]; and set -g _RY_LOGDIR_NEW true; set -q _ld_made[2]; and set -g _RY_LOGROOT_NEW true; set -q _ld_made[3]; and set -g _RY_HOME_NEW true # those a peer removed after the tests
    command install -m 0600 -- /dev/null "$LOG_FILE" 2>/dev/null; test -f "$LOG_FILE"; and break # claimed: a peer's bail cannot rmdir the dirs now
end
if not test -d "$LOG_DIR"; echo "[ERR] Cannot create log directory: $LOG_DIR" >&2; _ry_exit $EXIT_PREFLIGHT; end
for _ld_path in "$_RY_HOME_DIR" "$_RY_HOME_DIR/logs" "$LOG_DIR" (test -d "$_RY_BACKUP_DIR"; and echo "$_RY_BACKUP_DIR") # backups/: made by the first copy
    set -l _pre (command stat -L -c '%a' -- "$_ld_path" 2>/dev/null) # -L: chmod follows a symlinked dir, so read the mode it set
    command chmod -- 00700 "$_ld_path" 2>/dev/null # 5 digits: GNU chmod keeps a dir's setgid on '700'
    set -l _post (command stat -L -c '%a' -- "$_ld_path" 2>/dev/null)
    if test -n "$_pre"; and test "$_pre" != "$_post"; set -ga _RY_PERM_FIX_NOTICES "STATE_DIR_PERM_FIX: $_ld_path $_pre""→$_post"; end
    if test "$_post" != 700; echo "[ERR] State tree directory mode is $_post (expected 700): $_ld_path" >&2; _ry_exit $EXIT_PREFLIGHT; end
end
set --erase _ld_path _ld_uid _ld_try _prev_mkdir_umask
if not test -w "$LOG_DIR"; echo "[ERR] Cannot write to log directory: $LOG_DIR" >&2; _ry_exit $EXIT_PREFLIGHT; end # a read-only mount: mode 700 alone passes the loop above
set -g INSTALL_HAD_ERRORS false

# ── GLOBAL STATE: BOOT TAINT + TRACKED RESOURCES + AWK FILTERS ──
set -g _RY_BOOT_TAINTED false
set -gu _RY_MKI_HAD_ORIG false; set -gu _RY_MKI_BACKUP_FILE ""; set -gu _RY_MKI_REVERTED false; set -gu _RY_MKI_REVERT_FAILED false # pinned: inherited values never drive a revert
set -g _RY_BOOT_CRITICAL_DSTS "/boot/loader/loader.conf" "/etc/kernel/cmdline" "/etc/sdboot-manage.conf" "/etc/mkinitcpio.conf"
set -g _RY_BACKUP_TARGETS $_RY_BOOT_CRITICAL_DSTS; set -g _RY_BACKUP_SUFFIX .ry.bak
set -g _RY_TMPDIR_GLOBS "ry-tee-err.$fish_pid.*" "ry-run.$fish_pid.*" "ry-fstab-tee-err.$fish_pid.*" "ry-fstab-awk-err.$fish_pid.*" # PID-scoped: never touch a peer run's files
set -g _TRACKED_TMPFILES; set -g --unpath _SYS_TMP_DIRS; set -g --unpath _USR_TMP_DIRS; set -g _RY_PHASE_RESULTS # --unpath: fish 4.10 and later split a *_DIRS variable at each colon, and a HOME can hold one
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
    set -l _v; command -q systemctl; and set _v (command systemctl --version 2>/dev/null | command head -n 1 | string match -rg -- '^systemd (\d+)(?: \(\d+\.(\d+))?')
    if test -n "$_v"
        set -g _RY_SYSTEMD_VER $_v[1]; set -g _RY_SD_SQ 0; set -l _mn (string match -r -- '^\d+' "$_v[2]"; or echo 0)
        switch "$_v[1]"; case 257; test "$_mn" -ge 11; case 258; test "$_mn" -ge 4; case 259; test "$_mn" -ge 1; case '*'; test "$_v[1]" -ge 260; end; and set -g _RY_SD_SQ 1 # systemd-boot drops single quotes, too, from 257.11, 258.4, 259.1, and 260 on
    else
        _log "SYSTEMD_VER_PARSE_FAIL: empty result from systemctl --version"
    end
    set -g _RY_SYSTEMD_VER_TRIED true; return 0
end

# ── JSONL LINE WRITER + FOOTER + TMPFILE CLEANUP ──
function _jsonl_write --description "Append one JSONL line to LOG_FILE, whole or not at all (ry-verify --check tees: fish's own write errors stay off stderr)"
    if test "$MODE" = check
        printf '%s\n' "$argv[1]" | command tee -a -i -- "$LOG_FILE" >/dev/null 2>/dev/null; test "$pipestatus[2]" -eq 0 # -i: a terminal Ctrl-C reaches tee too
    else
        printf '%s\n' "$argv[1]" >>"$LOG_FILE" 2>/dev/null
    end; and return 0
    test (command tail -c 1 -- "$LOG_FILE" 2>/dev/null | command wc -l | string trim -- | string collect --allow-empty) = 0; and command truncate -c -s -(command tail -n 1 -- "$LOG_FILE" 2>/dev/null | command wc -c | string trim --) -- "$LOG_FILE" 2>/dev/null # a full disk cut the line short: drop that part, or the footer lands on it
    return 1
end
function _write_footer --argument-names exit_code extra_key --description "Append JSONL footer to LOG_FILE"
    set -q _FOOTER_WRITTEN; and return 0
    test -n "$LOG_FILE"; and test -f "$LOG_FILE"; or return 0
    if not set -q _RY_HEADER_WRITTEN; and not test -s "$LOG_FILE" # signal between the 0600 create and the header: drop the empty file
        set -g _FOOTER_WRITTEN true; set -g _RY_LOG_SUPPRESS_CREATE true; _ry_rm_log; return 0
    end
    set -l _mode_esc (_json_str "$MODE"); set -l _ts (command env LC_ALL=C date $_RY_TS_FMT); set -l _extra ""
    test -n "$extra_key"; and set _extra ",\""(_json_str "$extra_key")"\":true"; set -l _gen_fail 0; set -q VERIFY_GEN_FAIL; and set _gen_fail $VERIFY_GEN_FAIL
    block --local; set -g _FOOTER_WRITTEN true # after every fork but the write's own: one footer at most; block: a signal waits until it is written
    _jsonl_write (printf '{"ts":"%s","event":"footer","mode":"%s","exit_code":%d,"pass":%d,"fail":%d,"warn":%d,"gen_fail":%d%s}' "$_ts" "$_mode_esc" "$exit_code" "$VERIFY_OK" "$VERIFY_FAIL" "$VERIFY_WARN" "$_gen_fail" "$_extra")
    test "$status" -ne 0; and not set -q _RY_LOG_WRITE_FAIL; and set -g _RY_LOG_WRITE_FAIL true
end
function _cleanup_tmpfiles --description "Sweep any run's leftovers: .ry-install.* tmpfiles in managed destination dirs, unfinished backup copies, and stale locks moved aside; lock holder only; in system dirs another run's only once unchanged 10+ min"
    _lock_owned; or return 0 # shared dest dirs: only the lock holder sweeps; the lock is per ~/ry-install, so a system-dir tmpfile without this PID changed in the last 10 min may be a live run's under another HOME or user (-cmin: cp -p backdates mtime, and ctime only on the VFAT ESP)
    not set -q _FOOTER_WRITTEN; and _log "CLEANUP_TMPFILES: sweep starting"; set -l _has_sudo false; command -q sudo; and sudo -n true 2>/dev/null; and set _has_sudo true
    for dir in $_SYS_TMP_DIRS # find -H: a managed directory can be a symlink, and the write follows it
        if test "$_has_sudo" = true
            sudo -n find -H "$dir" -maxdepth 1 -type f \( -name ".ry-install.$fish_pid.*" -o -name '.ry-install.*' -cmin +10 \) -delete 2>/dev/null
        else
            command find -H "$dir" -maxdepth 1 -type f \( -name ".ry-install.$fish_pid.*" -o -name '.ry-install.*' -cmin +10 \) -delete 2>/dev/null
        end
    end
    for dir in $_USR_TMP_DIRS; command find -H "$dir" -maxdepth 1 -name '.ry-install.*' -type f -delete 2>/dev/null; end
    command find -H "$_RY_BACKUP_DIR" -maxdepth 1 -name '*.ry.*.part' -type f -delete 2>/dev/null # a killed run's: root's files, but in this user's directory
    for dir in "$LOCK_DIR".reap.*; command rm -rf --preserve-root -- "$dir" 2>/dev/null; end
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
    for _try in 1 2 3 4 5 # a signal-killed cat is redone: its empty answer would leave the lock behind
        set -l _lp (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --); test $pipestatus[1] -lt 128; or continue
        test "$_lp" = "$_RY_LOCK_REC"; return
    end
    return 1
end
function _lock_unclaim --description "Drop this run's reclaim claim (only while the claim still names this run)"
    set -q _RY_LOCK_CLAIM; or return 0
    set -l _cl; for _try in 1 2 3 4 5; set _cl (command readlink -- "$_RY_LOCK_CLAIM" 2>/dev/null); test $status -lt 128; and break; end # a signal-killed readlink or rm is redone
    test "$_cl" = "$_RY_LOCK_REC"; and for _try in 1 2 3 4 5; command rm -f -- "$_RY_LOCK_CLAIM" 2>/dev/null; test $status -lt 128; and break; end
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
        _log "LOCK_MKDIR_FAIL: $LOCK_DIR rc=$_mk_rc"; _msg_print --force ERR "Cannot create lock directory: $LOCK_DIR (mkdir rc=$_mk_rc)"; return 3
    end
    command chmod -- 00700 "$LOCK_DIR" 2>/dev/null # 5 digits: GNU chmod keeps a dir's setgid on '700'
    set -l _pid_tmp (_mktemp_try false -p "$LOCK_DIR" .pid.XXXXXX); set -l _why (string replace -r -- '^ \((.*)\)\z' '$1' "$_RY_SUDO_ERR")
    if test -z "$_pid_tmp"; or not set _why (printf '%s\n' "$_RY_LOCK_REC" | command tee -- "$_pid_tmp" 2>&1 >/dev/null) # tee, as in _pending_apply_write; its error line gives the reason
        test -n "$_pid_tmp"; and command rm -f -- "$_pid_tmp" 2>/dev/null; command rmdir -- "$LOCK_DIR" 2>/dev/null; set --erase _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK
        set _why (string replace -r -- '^.*: (.+)$' ' ($1)' "$_why[1]"); _log "LOCK_PIDFILE_WRITE_FAIL: $LOCK_FILE$_why"; _msg_print --force ERR "Failed to write lock pidfile: $LOCK_FILE$_why"; return 3
    end
    if not command ln -T -- "$_pid_tmp" "$LOCK_FILE" 2>/dev/null # link(2) never replaces: only one of two writers installs a pidfile
        command rm -f -- "$_pid_tmp" 2>/dev/null; command rmdir -- "$LOCK_DIR" 2>/dev/null; set --erase _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK
        _log "LOCK_PIDFILE_INSTALL_FAIL: $LOCK_FILE"; _msg_print --force ERR "Failed to install lock pidfile: $LOCK_FILE"; return 3
    end
    command rm -f -- "$_pid_tmp" 2>/dev/null; command chmod -- 600 "$LOCK_FILE" 2>/dev/null
    set -l _own_pid (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # read-back belt
    if test "$_own_pid" != "$_RY_LOCK_REC"
        set --erase _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK; _log "LOCK_OWNERSHIP_LOST: expected='$_RY_LOCK_REC' found='$_own_pid' — backing off"
        _msg_print --force ERR "Lock ownership lost after pidfile install (found: '$_own_pid') — another instance interfered: $LOCK_DIR"; return 1
    end
    set -g _RY_HOLDS_LOCK true; _log "LOCK_ACQUIRED: pid=$fish_pid dir=$LOCK_DIR"; return 0
end
function _al_reclaimable --argument-names rec attempt what --description "_acquire_lock sub: True when a pidfile or claim record names a dead or reused PID (live or no PID: refuse); what=claim logs nothing"
    set -l _stale_pid (string match -rg '^([1-9]\d*)(?: \S+)?$' -- "$rec"); set -l _id (string match -rg '^\d+ (\S+)$' -- "$rec") # no _id: bare-PID pidfile (<= 7.232.0)
    if test -z "$_stale_pid" # fail-closed: unreadable pidfile may be a live peer mid-install
        test "$what" = claim; or _log "LOCK_PIDFILE_UNREADABLE: '$rec' not a PID after settle — refusing to reclaim (fail-closed)"
        _msg_print --force ERR "Lock pidfile holds no PID — refusing to reclaim: $LOCK_DIR (if no instance is running: rm -rf --preserve-root -- "(string escape -- "$LOCK_DIR")")"; return 1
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
        test "$what" = claim; or _log "LOCK_HELD: pid=$_stale_pid dir=$LOCK_DIR (live instance)"; _msg_print --force ERR "Another instance is running (pid=$_stale_pid) — lock: $LOCK_DIR"; return 1
    else if test -d /proc/"$_stale_pid" # kill -0 EPERM: /proc presence wins
        test "$what" = claim; or _log "LOCK_PEER_UNSIGNALABLE: pid=$_stale_pid alive in /proc — not reclaiming"
        _msg_print --force ERR "Another instance appears alive (pid=$_stale_pid, unsignalable) — lock: $LOCK_DIR"; return 1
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
        if test -L "$LOCK_DIR"; _log "LOCK_RECLAIM_REFUSED: $LOCK_DIR is a symlink"; _msg_print --force ERR "Lock directory is a symlink — refusing to reclaim: $LOCK_DIR (no run makes one: rm -f -- "(string escape -- "$LOCK_DIR")")"; return 3; end # before the pidfile is judged; no run makes a symlink here, so no peer holds it: exit 3; the hint has no -r, so a lock dir made since survives it
        _al_reclaimable "$_rec" $_reclaim_attempt; or return 1
        set -l _recheck (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # re-read right before the claim
        if test -z "$_recheck"; and not test -e "$LOCK_DIR"; and not test -L "$LOCK_DIR"; _acquire_lock_fresh; set -l _g_rc $status; test "$_g_rc" -eq 0; and return 0; test "$_g_rc" -eq 2; and continue; return $_g_rc; end # holder released mid-pass: retry the mkdir
        if test "$_recheck" != "$_rec"; _log "LOCK_RECLAIM_ABORT: pidfile changed mid-pass ('$_rec' → '$_recheck') — another instance active"; _msg_print --force ERR "Lock pidfile changed mid-reclaim — another instance active: $LOCK_DIR"; return 1; end
        set -l _grave "$LOCK_DIR.reap.$fish_pid"; command rm -rf --preserve-root -- "$_grave" 2>/dev/null # private name the claimed dir is renamed to
        set -l _cn "$LOCK_DIR/.claim"; set -g _RY_LOCK_CLAIM "$_cn" # before ln: a signal right after it still drops the claim
        set -l _hops 0; set -l _lnerr; set -l _claim abort; set -l _cl # here, not in the if: the abort below names the claimant
        while true
            set _lnerr (command env LC_ALL=C ln -sT -- "$_RY_LOCK_REC" "$_cn" 2>&1); and begin; set _claim ok; break; end # symlink(2) is exclusive: one reclaimer per claim name
            if string match -q -- '*File exists*' $_lnerr # a claimant killed mid-reclaim: supersede it under a name only one peer can take
                set _cl (command readlink -- "$_cn" 2>/dev/null)
                if test -n "$_cl"; and test "$_hops" -lt 8; and _al_reclaimable "$_cl" $_reclaim_attempt claim 2>/dev/null
                    set _hops (math $_hops + 1); set _cn "$LOCK_DIR/.claim.over."(string replace -ra -- '[^0-9a-z:-]' _ "$_cl"); set -g _RY_LOCK_CLAIM "$_cn"; _log "LOCK_CLAIM_SUPERSEDE: stale claimant '$_cl' → $_cn"; continue # named after the dead claimant: peers converge on it, and it never grows
                end
            else if string match -q -- '*No such file or directory*' $_lnerr
                set _claim gone # a peer finished the reclaim and moved the dir away
            else
                set _claim fail # disk full, inodes, quota, read-only, or permissions: no peer holds the claim
            end
            break
        end
        switch $_claim
            case gone
                set --erase _RY_LOCK_CLAIM; _log "LOCK_RECLAIM_RETRY: $LOCK_DIR gone mid-claim (a peer reclaimed it)"; continue
            case fail
                set --erase _RY_LOCK_CLAIM; set -l _why (string replace -r -- '^.*: ' '' $_lnerr[-1])
                _log "LOCK_CLAIM_CREATE_FAIL: $_cn ($_why)"; _msg_print --force ERR "Cannot create the lock claim: $_cn ($_why)"; return 3
            case abort
                set --erase _RY_LOCK_CLAIM
                _log "LOCK_RECLAIM_ABORT: $_cn held by '$_cl' — another instance is reclaiming"; _msg_print --force ERR "Another instance is reclaiming the lock: $LOCK_DIR (if none is running: rm -rf --preserve-root -- "(string escape -- "$LOCK_DIR")")"; return 1
        end
        set -l _crec (command cat -- "$LOCK_FILE" 2>/dev/null | string trim --) # the claim may have landed in a peer's fresh dir
        if test "$_crec" != "$_rec"; _lock_unclaim; _log "LOCK_RECLAIM_ABORT: pidfile changed mid-pass ('$_rec' → '$_crec') — another instance active"; _msg_print --force ERR "Lock pidfile changed mid-reclaim — another instance active: $LOCK_DIR"; return 1; end
        if not command mv -T -- "$LOCK_DIR" "$_grave" 2>/dev/null; _lock_unclaim; _log "LOCK_RECLAIM_ABORT: cannot move claimed $LOCK_DIR aside"; _msg_print --force ERR "Cannot move the stale lock aside: $LOCK_DIR"; return 1; end
        set --erase _RY_LOCK_CLAIM; command rm -rf --preserve-root -- "$_grave" 2>/dev/null # one rename takes .claim and pid away together
        _acquire_lock_fresh; set -l _re_rc $status; test "$_re_rc" -eq 0; and return 0
        test "$_re_rc" -eq 2; or return $_re_rc
    end
    _log "LOCK_RECLAIM_EXHAUSTED: dir=$LOCK_DIR attempts=3"; _msg_print --force ERR "Cannot acquire lock after 3 reclaim attempts: $LOCK_DIR"; return 1
end

# ── CLEANUP ORCHESTRATION: CHILDREN → REVERT → TMPFILES → FS SWEEP → LOCK → GLOBALS ──
function _mki_snapshot_gone --description "_dc_mki_revert and _ip_snapshot_settle sub: Echo what else restores mkinitcpio.conf once its /run snapshot is gone; rc 1 while it exists or sudo cannot tell"
    command -q sudo; or return 1
    sudo -n test ! -f "$_RY_MKI_BACKUP_FILE" 2>/dev/null; or return 1 # only a test that ran says that it is missing: a refused or killed sudo never does
    set -l _bak (_ry_bak_path /etc/mkinitcpio.conf)
    if test "$_RY_BACKUP_LAST" = "$_bak" # an older run's .ry.bak can hold ry-install's own content
        echo "restore this run's backup before any mkinitcpio -P: sudo cp -- "(string escape -- "$_bak")" /etc/mkinitcpio.conf"
    else
        echo "this run wrote no backup either: put the original back by hand before any mkinitcpio -P"
    end
end
function _dc_mki_revert --description "_dc_settle sub: Signal-time mkinitcpio.conf revert"
    set -q _RY_MKI_HAD_ORIG; and test "$_RY_MKI_HAD_ORIG" = true; or return 0
    set -q _RY_MKI_BACKUP_FILE; and test -n "$_RY_MKI_BACKUP_FILE"; or return 0
    set -l _rv_rc 1; set -l _rv_tried false
    if command -q sudo; and begin; sudo -n test -f "$_RY_MKI_BACKUP_FILE" 2>/dev/null; test $status -ne 1; end # as _awf_make_backup: a killed probe leaves it to the revert
        set _rv_tried true; not set -q _FOOTER_WRITTEN; and _log "MKINITCPIO_REVERT_SIGNAL: cleanup-time revert triggered (backup=$_RY_MKI_BACKUP_FILE)"
        _mkinitcpio_revert "$_RY_MKI_BACKUP_FILE" 2>/dev/null; set _rv_rc $status
    else
        set -l _why "backup unavailable"; command -q sudo; or set _why "sudo missing"; command -q sudo; and not sudo -n true 2>/dev/null; and set _why (_sudo_why)
        not set -q _FOOTER_WRITTEN; and _log "MKINITCPIO_REVERT_SIGNAL_SKIP: $_why (backup=$_RY_MKI_BACKUP_FILE)"
    end
    if test "$_rv_tried" = true; and test "$_rv_rc" -eq 0
        command -q sudo; and _rm_tmp "$_RY_MKI_BACKUP_FILE" true
        command -q sudo; and sudo -n rmdir /run/ry-install 2>/dev/null # reclaim empty snapshot dir
    else # keep /run snapshot for manual restore
        set -l _key MKINITCPIO_SNAPSHOT_PRESERVED; set -l _snap "  mkinitcpio.conf not reverted — snapshot (until reboot): $_RY_MKI_BACKUP_FILE; restore it before any mkinitcpio -P: sudo cp -- $_RY_MKI_BACKUP_FILE /etc/mkinitcpio.conf"
        set -l _else (_mki_snapshot_gone); and begin; set _key MKINITCPIO_SNAPSHOT_GONE; set _snap "  mkinitcpio.conf not reverted — its snapshot is gone: $_RY_MKI_BACKUP_FILE; $_else"; end
        _untrack_tmpfile "$_RY_MKI_BACKUP_FILE"; not set -q _FOOTER_WRITTEN; and _log "$_key: $_RY_MKI_BACKUP_FILE (signal-time revert failed or skipped)"
        if set -q _FOOTER_WRITTEN; _msg_print --force WARN "$_snap"; else if test "$_rv_tried" = true; _warn_loud_cont "$_snap"; else; _warn_loud "$_snap"; end # a skip counts its WARN; a failed revert counted its ERR
    end
    set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false # reset, not erased: no universal surfaces
end
function _dc_sweep_tmpfiles --description "_dc_settle sub: Remove tracked tmpfiles/dirs and the .ry.absent marker of a file that never landed"
    _cleanup_tmpfiles; set -l _stuck_tmpfiles; set -l _rc
    for _tf in $_TRACKED_TMPFILES
        if test -d "$_tf"; or test -f "$_tf"
            for _try in 1 2 3 4 5; command rm -rf --preserve-root -- "$_tf" 2>/dev/null; set _rc $status; test "$_rc" -lt 128; and break; end # a signal-killed rm is redone
            test "$_rc" -eq 0; or set -a _stuck_tmpfiles "$_tf"
        else if not test -e "$_tf"; and not test -x (path dirname -- "$_tf") # unseen: a root-only parent hides it from the user
            set -a _stuck_tmpfiles "$_tf"
        end
    end
    set -l _has_sudo false; test (count $_stuck_tmpfiles) -gt 0; and command -q sudo; and begin; sudo -n true 2>/dev/null; test $status -ne 1; end; and set _has_sudo true # a killed probe is no lapse
    set -l _stuck_why "outside escalation paths"; test "$_has_sudo" = true; or begin; set _stuck_why "no sudo"; command -q sudo; and set _stuck_why "sudo cache lapsed"; end
    set -l _esc_roots /run/ry-install # escalation roots = dest parents + /run/ry-install
    for _d in $SYSTEM_DESTINATIONS; set -a _esc_roots (path dirname -- "$_d"); end # a builtin: no process to kill
    set -l _run_esc false
    for _tf in $_stuck_tmpfiles
        if test "$_has_sudo" = true; and contains -- (path dirname -- "$_tf") $_esc_roots
            string match -q '/run/ry-install/*' -- "$_tf"; and set _run_esc true
            for _try in 1 2 3 4 5; sudo -n rm -rf --preserve-root -- "$_tf" 2>/dev/null; set _rc $status; test "$_rc" -lt 128; and break; end # no probe first: a killed one would say that there is nothing to remove
            test "$_rc" -eq 0; or begin; not set -q _FOOTER_WRITTEN; and _log "TMPFILE_STUCK: $_tf (sudo rm -rf failed)"; end
        else
            not set -q _FOOTER_WRITTEN; and _log "TMPFILE_STUCK: $_tf ($_stuck_why)"
        end
    end
    test "$_run_esc" = true; and sudo -n rmdir /run/ry-install 2>/dev/null # reclaim empty snapshot dir
    if set -q _RY_MKI_SNAP_TRY; and command -q sudo # untracked snapshot (signal before _track_tmpfile) is empty
        sudo -n find /run/ry-install -maxdepth 1 -name "ry-install.mki-snap.$fish_pid.*" -type f -empty -delete 2>/dev/null; sudo -n rmdir /run/ry-install 2>/dev/null
    end
    set -g _TRACKED_TMPFILES # reset, not erased: no universal surfaces
    set -q _RY_ABSENT_NEW[1]; and _awf_unmark_absent # a signal cut that write off
end
function _dc_sweep_filesystem --description "_do_cleanup sub: Sweep tmp root for this run's leftover ry-* tmpfiles"
    set -q -g _RY_TMPDIR_OURS; or return 0 # set beside _tmp_dir: no autoload probe
    set -l _tmpdir (_tmp_dir); set -l _tmp_globs $_RY_TMPDIR_GLOBS; test (count $_tmp_globs) -gt 0; or return 0
    set -l _find_name_args
    for _g in $_tmp_globs; test -n "$_find_name_args"; and set -a _find_name_args -o; set -a _find_name_args -name "$_g"; end
    command find -H "$_tmpdir" -xdev -maxdepth 1 \( $_find_name_args \) -type f -uid "$_MY_UID" -delete 2>/dev/null
    for _rd in "$_tmpdir"/ry-run.$fish_pid.* # recursive: a file landing after a file-only sweep left the dir
        test -d "$_rd"; and test -O "$_rd"; and command rm -rf --preserve-root -- "$_rd" 2>/dev/null
    end
end
function _dc_erase_globals --description "_do_cleanup sub: Erase cached globals"
    set --erase _RY_ESP_PATH _RY_BOOT_PATH _RY_SELF_PATH; set --erase _RY_ESP_TRIED _RY_BOOT_TRIED; set --erase _RY_SYSTEMD_VER _RY_SYSTEMD_VER_TRIED _RY_SD_SQ
    set --erase _RY_BOOT_COUNT _RY_BOOT_ENUM_OK; set --erase _SYS_TMP_DIRS _USR_TMP_DIRS
    set --erase _RY_PROFILE_USES_WIFI_BACKEND _RY_ESP_FALLBACK _RY_ESP_VIA _RY_BOOT_VIA _RY_ESP_LAYOUT _RY_BOOT_LAPSE_NAMED _RY_BOOT_ENTRY_KERNELS _RY_BOOT_ENTRY_ROOTED
    set --erase _RY_MKI_REVERT_FAILED _RY_MKI_REVERTED _RY_ADD_EXPLICIT_OK _RY_ADD_EXPLICIT_WARNED _RY_ADD_EXPLICIT_WHY _RY_PACTREE_MISSING_WARNED _RY_REALPATH_ABSENT_WARNED _RY_MKI_SNAP_TRY
    set --erase _RY_RUN_TIMEOUT_WARNED _RY_RUN_TIMEOUT_CLAMPED _PROG_CLOCK _PROG_NOW_LAST _RY_HOLDS_LOCK _RY_LOCK_DIR_OWNED _RY_LOCK_MKDIR_OK _RY_LOCK_REC _RY_LOCK_CLAIM
    set --erase _RY_PKG_REMOVE_SKIPS _RY_BOOT_TAINTED _RY_PKGS_REMOVED_COUNT _RY_PKG_REMOVE_DBLOCK _RY_PKG_REMOVE_LAPSE _RY_PKG_REMOVE_HELD _RY_ENABLE_START_FAILS _RY_PKG_REMOVE_HOOK_ERR
    set --erase _RY_ENABLE_FAILS _RY_ENABLE_KEPT _RY_ENABLE_MISSING _RY_MASK_STOP_FAILS _RY_MASK_FAILS _RY_NFT_FIRST_ENABLED
    set --erase _RY_PHASE_RESULTS _RY_FILE_WARNED _RY_DEPLOY_CHANGED_COUNT _RY_DEPLOY_IDEMPOTENT_COUNT _RY_DEPLOY_CHANGED_DSTS _RY_BOOT_CRIT_HIT _RY_DEPLOY_TAG _RY_BOOT_REFUSED _RY_BOOT_INFLIGHT _RY_BOOT_CRIT_PENDING _RY_PKG_INFLIGHT _RY_PKG_PAST_PREPARE _RY_PKG_OWED
    set --erase _RY_PKG_FAIL_EV _RY_PKG_SWAP_EV _RY_PKG_HOOK_ERR _RY_PKG_SWAP_HOOK_ERR _RY_PKG_SWAP_ADD _RY_PKG_SWAP_BY _RY_RUN_ERR_CAP _RY_RUN_OUT_CAP _RY_SUDO_ERR _RY_PKG_ALL _RY_PKG_HELD _RY_PKG_DEP_HELD _RY_PKG_UNWRITTEN _RY_PKG_REINSTALLED
    set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES _RY_FSTAB_NO_JOURNAL _RY_FSTAB_UNREAD _RY_SYSCTL_BAD_ENTRIES _RY_ENVD_BAD_ENTRIES _RY_FSTAB_EVIDENCE _RY_FSTAB_RESULT
    set --erase _RY_REGDOM_RESULT _RY_REGDOM_EVIDENCE _RY_SDBOOT_REFUSE_FS _RY_NET_FAIL_EVIDENCE _RY_RUN_NOCAP _RY_ENABLE_NORUN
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
    set -l _ks; for _try in 1 2 3 4 5; set _ks (command pgrep -P "$fish_pid" 2>/dev/null); test $status -lt 128; and break; end # a signal-killed pgrep is redone: its empty answer would leave the sudo keepalive
    for _k in $_ks; contains -- $_k $_RY_STARTUP_KIDS; or printf '%s\n' $_k; end
end
function _dc_kill_children --description "_dc_settle sub: Reap child PIDs (TERM → bounded grace → KILL)"
    command -q pgrep; and command -q kill; or return 0 # only pgrep tells this run's children from startup-file jobs
    set -l _kids (_dc_own_kids); set -q _kids[1]; or return 0 # no children → skip TERM/grace/KILL
    command kill -TERM -- $_kids 2>/dev/null
    set -l _grace 5 # 0.1 s polls
    test -f /var/lib/pacman/db.lck; and set _grace 100 # 10 s while pacman's lock exists: defensive, as no handler runs before the package step has ended; -P matches direct children only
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
    set -q _RY_PKG_INFLIGHT; and _ip_note_replaced # for the banner's command, before the sweep takes the output of the pass that the signal cut
    _dc_mki_revert >/dev/null; _dc_sweep_tmpfiles >/dev/null # no result goes to stdout: their sudo calls also run after the dispatch and in the signal and exit handlers, which write to the script's own stdout
    set -g _RY_SETTLE_DONE true # last: a signal mid-settle redoes them all (each re-entry safe)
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
            _dc_settle # reap, revert, and tmpfile records precede the footer
            set -q _RY_PKG_INFLIGHT; and _idf_boot_crit_banner pacman >/dev/null # cut short mid-transaction: its hooks may not have run; >/dev/null: as in _dc_settle
            set -q _RY_BOOT_INFLIGHT; and _idf_boot_crit_banner interrupted >/dev/null # cut short mid-rebuild: initramfs or entries may be partial
            set -q _RY_BOOT_CRIT_PENDING; and _idf_boot_crit_banner signal >/dev/null # a failure the signal beat its banner to
            _write_footer "$_code" interrupted; _do_cleanup
        case exit
            _dc_settle # its records precede the footer
            _write_footer "$_code" ""; _do_cleanup
        case '*'
            _err "BUG: _teardown called with unknown mode '$mode'"; return 1
    end
end
function _cleanup --on-signal INT --on-signal TERM $_RY_ON_HUP --on-signal ABRT --description "Signal handler for INT/TERM/HUP/ABRT" # 128+N per signal; no QUIT: fish keeps SIGQUIT at SIG_IGN, but a child that dies of one ends it (131) unless a function observes it, as _quit_observed does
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
    string match -qr '^[A-Z]+$' -- "$_sig_name"; and exec /bin/sh -c "kill -$_sig_name \$\$; exit $_sig_exit" 2>/dev/null # fish swallows handler exit status: sh re-raises 128+N; 2>/dev/null: bash also warns of an LC_ALL locale that is not installed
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

# ── EMBEDDED DATA: BOOT LOADER KEYS + KERNEL_PARAMS + MKINITCPIO ──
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
set -g NM_WIFI_BACKEND wpa_supplicant; set -g NM_WIFI_POWERSAVE 2; set -g NM_LOG_LEVEL WARN # Wi-Fi PS off: MT7925/mt76 PS causes latency spikes
set -g CPUPOWER_GOVERNOR powersave # CPPC floor at the lowest nonlinear level; EPP performance steers the firmware
set -g BT_AUTO_ENABLE true; set -g BT_FAST_CONNECTABLE true; set -g BT_RECONNECT_ATTEMPTS 3 # adapter auto-power-on; paired-sink reconnect retries
set -g WP_BLUEZ_ROLES a2dp_sink a2dp_source bap_sink bap_source # WirePlumber bluez5.roles; no hfp_*/hsp_*: no headset profile
set -g _RY_BLUEZ_ROLES hsp_hs hsp_ag hfp_hf hfp_ag a2dp_sink a2dp_source bap_sink bap_source bap_bcast_sink bap_bcast_source asha_sink # role names PipeWire parses
set -g GPU_DPM_LEVEL high # gfx1151 DPM; high pins clocks, gating stays active
set -g _RY_DPM_LEVELS auto low high manual profile_standard profile_min_sclk profile_min_mclk profile_peak # power_dpm_force_performance_level levels; amdgpu's write parser also takes profile_exit, which only leaves a profile_* level, and perf_determinism, which this APU's driver refuses: excluded
set -g EPP_PREFERENCE performance; set -g _RY_EPP_LEVELS default performance balance_performance balance_power power # accepted set; udev-pinned per CPU; the global dynamic_epp of 7.1, 7.2, and 6.18 LTS from 6.18.52 blocks it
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
function _ir_resolve_root_uuid --description "_init_runtime sub: Cache root UUID into _ROOT_UUID"
    set -g _ROOT_UUID; set -l _fm_rc 127 # probe first: fish prints its own not-found error past 2>/dev/null
    command -q findmnt; and begin; set -g _ROOT_UUID (command findmnt -f -no UUID / 2>/dev/null); set _fm_rc $status; end; test "$_fm_rc" -eq 0; or set -g _ROOT_UUID # what a failed call prints is no answer
    set -l _reason "findmnt failed (rc=$_fm_rc)"; test "$_fm_rc" -eq 0; and set _reason "findmnt returned no UUID"; test "$_fm_rc" -eq 127; and set _reason "findmnt absent"
    if test -n "$_ROOT_UUID"; and not string match -qr '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\z' -- "$_ROOT_UUID"
        set _reason "invalid UUID shape (got: $_ROOT_UUID)"
        set -g _ROOT_UUID # reset, not erased: no universal surfaces
    end
    test -n "$_ROOT_UUID"; and begin; _log "ROOT_UUID_OK: uuid=$_ROOT_UUID"; return 0; end
    switch "$MODE"
        case install
            _err_loud "Cannot detect root UUID ($_reason) — /etc/kernel/cmdline cannot be generated; refusing to deploy"
            _log "ROOT_UUID_UNAVAILABLE: $_reason — fatal: mode=$MODE renders /etc/kernel/cmdline"; _pre_dispatch_exit $EXIT_PREFLIGHT
        case install-file # only cmdline embeds root=UUID
            if test "$INSTALL_FILE_TARGET" = /etc/kernel/cmdline
                _err_loud "Cannot detect root UUID ($_reason) — /etc/kernel/cmdline cannot be generated; refusing to deploy"
                _log "ROOT_UUID_UNAVAILABLE: $_reason — fatal: mode=$MODE renders /etc/kernel/cmdline"; _pre_dispatch_exit $EXIT_PREFLIGHT
            end
            _warn "Cannot detect root UUID ($_reason) — only /etc/kernel/cmdline embeds it; continuing for --install-file $INSTALL_FILE_TARGET"
            _log "ROOT_UUID_UNAVAILABLE: $_reason — install-file target=$INSTALL_FILE_TARGET does not embed root=UUID; continuing"
        case '*'
            _log "ROOT_UUID_UNAVAILABLE: mode=$MODE reason=$_reason — non-fatal for this mode"
    end
end
function _ir_check_root_layout --description "_init_runtime sub: Refuse a root the shipped cmdline and HOOKS cannot mount on their own: btrfs subvolume, ZFS, device-mapper, md RAID"
    set -l _cm false; set -l _mk false # this run renders /etc/kernel/cmdline, /etc/mkinitcpio.conf
    switch "$MODE"
        case install
            set _cm true; set _mk true
        case install-file
            test "$INSTALL_FILE_TARGET" = /etc/kernel/cmdline; and set _cm true
            test "$INSTALL_FILE_TARGET" = /etc/mkinitcpio.conf; and set _mk true
    end
    test "$_cm" = true; or test "$_mk" = true; or return 0
    command -q findmnt; or return 0 # absent: the root UUID gate and the dependency check refuse
    set -l _fst (command findmnt -f -no FSTYPE / 2>/dev/null); set -l _fsr (command findmnt -f -no FSROOT / 2>/dev/null)
    if test "$_cm" = true; and contains -- "$_fst" btrfs ''; and test -n "$_fst$_fsr" -a "$_fsr" != / # findmnt can fail for one of the two: only a root of / settles it
        set -l _sv "$_fsr"; test -n "$_sv"; or set _sv "(name unread)"
        _err_loud "Root is btrfs subvolume $_sv — ry-install supports no btrfs subvolume root; the /etc/kernel/cmdline it ships carries no rootflags=subvol= — refusing to deploy"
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
    if not string match -qr -- '^/dev/[^/]+\z' "$_dev"; or test "$_cm" = true -a -z "$_fst$_fsr" # no source, one outside /dev, an unresolved LVM link, or neither type nor root: nothing is ruled out
        _err_loud "Cannot tell the layout of the root filesystem (findmnt: type '$_fst', root '$_fsr', source '$_src') — refusing to deploy"
        _log "ROOT_LAYOUT_UNREAD: fstype=$_fst fsroot=$_fsr source=$_src"; _pre_dispatch_exit $EXIT_PREFLIGHT
    end
end
function _ir_precompute_caches --description "_init_runtime sub: Precompute tmpdir / Wi-Fi-backend caches"
    set -g --unpath _SYS_TMP_DIRS
    for _d in $SYSTEM_DESTINATIONS; set -l _dir (command dirname -- "$_d"); contains -- "$_dir" $_SYS_TMP_DIRS; or set -ga _SYS_TMP_DIRS "$_dir"; end
    set -g --unpath _USR_TMP_DIRS
    for _d in $USER_DESTINATIONS; set -l _dir (command dirname -- "$_d"); contains -- "$_dir" $_USR_TMP_DIRS; or set -ga _USR_TMP_DIRS "$_dir"; end
    set -g _RY_PROFILE_USES_WIFI_BACKEND false
    for _d in $SYSTEM_DESTINATIONS
        if string match -q '*nm.conf' -- "$_d"; set -g _RY_PROFILE_USES_WIFI_BACKEND true; break; end
    end
end

# ── RUNTIME INIT: INVARIANT VALIDATION ──
function _ir_validate_counts --description "_init_runtime sub: Refuse to deploy when array counts drift from expected"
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
function _ir_validate_keys --description "_init_runtime sub: Refuse to deploy on out-of-domain embedded keys and tokens; warn on dual-stack"
    for _k in BT_AUTO_ENABLE BT_FAST_CONNECTABLE BLACKLIST_AMDXDNA
        if not contains -- "$$_k" true false; _err_loud "$_k must be true|false (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in SDBOOT_OVERWRITE SDBOOT_REMOVE_EXISTING SDBOOT_REMOVE_OBSOLETE RESOLVED_MDNS RESOLVED_LLMNR
        if not contains -- "$$_k" yes no; _err_loud "$_k must be yes|no (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in LOADER_TIMEOUT BT_RECONNECT_ATTEMPTS
        if not string match -qr '^\d+\z' -- "$$_k"; _err_loud "$_k must be a non-negative integer (got: "(string escape -- "$$_k")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    if not string match -qr '^[1-3]\z' -- "$NM_WIFI_POWERSAVE"; _err_loud "NM_WIFI_POWERSAVE must be 1|2|3 (got: "(string escape -- "$NM_WIFI_POWERSAVE")") — refusing to deploy (NetworkManager.conf accepts no other wifi.powersave value)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if not string match -qr '^[A-Z][A-Z]\z' -- "$COUNTRY"; _err_loud "COUNTRY must be an ISO-3166-1 alpha-2 code (got: "(string escape -- "$COUNTRY")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if string match -qr '^(AA|Q[M-Z]|X[A-Z]|ZZ)\z' -- "$COUNTRY"; _err_loud "COUNTRY '$COUNTRY' is in the ISO-3166-1 user-assigned/reserved range (AA, QM-QZ, XA-XZ, ZZ) — not a real country code; would silently fall back to world regdomain; refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if not contains -- "$GPU_DPM_LEVEL" $_RY_DPM_LEVELS; _err_loud "GPU_DPM_LEVEL must be one of "(string join '|' -- $_RY_DPM_LEVELS)" (got: "(string escape -- "$GPU_DPM_LEVEL")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end # value is interpolated unescaped into udev ATTR
    if not contains -- "$EPP_PREFERENCE" $_RY_EPP_LEVELS; _err_loud "EPP_PREFERENCE must be one of "(string join '|' -- $_RY_EPP_LEVELS)" (got: "(string escape -- "$EPP_PREFERENCE")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end # value is interpolated unescaped into udev ATTR
    for _r in $WP_BLUEZ_ROLES # spliced unquoted into SPA-JSON
        if not contains -- "$_r" $_RY_BLUEZ_ROLES; _err_loud "WP_BLUEZ_ROLES entries must be among "(string join '|' -- $_RY_BLUEZ_ROLES)" (got: "(string escape -- "$_r")") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    if not string match -qr '^[a-z][a-z0-9_-]*\z' -- "$CPUPOWER_GOVERNOR"; _err_loud "CPUPOWER_GOVERNOR must match ^[a-z][a-z0-9_-]*\\z (got: "(string escape -- "$CPUPOWER_GOVERNOR")") — refusing to deploy (the domain _grep_cpupower_entry accepts)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    if contains -- /etc/nftables.conf $SYSTEM_DESTINATIONS; and not contains -- ipv6.disable=1 $KERNEL_PARAMS # base ICMPv6 is accepted; a service needs its own rule
        _warn_loud "Dual-stack (KERNEL_PARAMS lacks ipv6.disable=1): the shipped ruleset accepts only the ICMPv6 base set over IPv6 — add any service-specific IPv6 rules to _content__etc_nftables.conf in both scripts, then deploy that one file with $_RY_SELF --install-file /etc/nftables.conf (a hand edit to it is overwritten); this reminder repeats while the token is absent" # loud: install pins QUIET
    end
    if test "$BLACKLIST_AMDXDNA" = false; and begin; contains -- amd_iommu=off $KERNEL_PARAMS; or contains -- iommu=off $KERNEL_PARAMS; end # amdxdna needs the IOMMU; iommu=off disables AMD-Vi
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
    for _k in SYSCTL_VALUES ENV_VARS # each entry is one drop-in line and a ry-verify row label: the generators refuse a control character, and a label would show it as ?
        for _e in $$_k; string match -qr -- '[\x00-\x1f\x7f]' "$_e"; or continue; _err_loud "$_k entries must hold no control character (got: "(string escape -- "$_e" | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?')") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _ev in $ENV_VARS # environment.d drops an empty value, and one with a byte that is not UTF-8 or a noncharacter such as U+FFFE (before systemd 263 every variable with it), and trims, unquotes, unescapes, and expands a value: ry-verify compares it as written
        if string match -qr -- '^[^=]*=(\s|\z)|["\x27\\\\$]|\s\z|\p{NChar}|[\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' "$_ev"; _err_loud "ENV_VARS entries need a value with no quote, backslash, \$, leading or trailing blank, noncharacter, non-UTF-8 byte, or private-use character that fish reads as such (got: "(string escape -- "$_ev" | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?')") — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    set -l _scalar_metachar_re '[\s"`$;\\\\&|<>(){}*?\x27~!#]' # shell metachar class for scalars written to boot configs
    for _k in MKINITCPIO_COMPRESSION SDBOOT_DEFAULT_ENTRY LOADER_DEFAULT LOADER_CONSOLE_MODE LOADER_EDITOR
        if string match -qr -- "$_scalar_metachar_re" "$$_k"; _err_loud "$_k contains whitespace, quote, or shell metacharacter: "(string escape -- "$$_k")" — refusing to deploy (would corrupt a shell-sourced or parser-read boot config)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _co in $MKINITCPIO_COMPRESSION_OPTIONS # spliced into a shell array literal; flag charset only
        if not string match -qr -- '^-?[A-Za-z0-9]+\z' "$_co"; _err_loud "MKINITCPIO_COMPRESSION_OPTIONS token invalid: "(string escape -- "$_co")" — refusing to deploy (spliced into a shell-sourced array literal)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _kp in $KERNEL_PARAMS # spliced into boot configs; charset excludes shell metachars, and a lone -- would hand every later token to init
        if not string match -qr -- '^(?!--\z)[A-Za-z0-9._,=:/@+%-]+\z' "$_kp"; _err_loud "KERNEL_PARAMS token invalid: "(string escape -- "$_kp")" — refusing to deploy (spliced into a shell-sourced boot config and the kernel cmdline)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _mt in $MKINITCPIO_MODULES $MKINITCPIO_HOOKS # plain names (no ? marker): presence checks take them literally
        if not string match -qr -- '^[A-Za-z0-9_-]+\z' "$_mt"; _err_loud "MKINITCPIO_MODULES/HOOKS token invalid: "(string escape -- "$_mt")" — refusing to deploy (plain names only; spliced into a shell-sourced array literal)"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end
function _ir_validate_sets --description "_init_runtime sub: Refuse to deploy when add and remove sets contradict each other"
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
function _ir_validate_change_keys --description "_init_runtime sub: Refuse to deploy when a change-key or boot-critical literal is not a managed destination" # restarts, PowerDevil, .ry.bak, boot taint
    for _k in /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf /etc/NetworkManager/conf.d/99-cachyos-nm.conf "$HOME/.config/environment.d/10-environment.conf" "$HOME/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf"
        if not contains -- "$_k" $SYSTEM_DESTINATIONS $USER_DESTINATIONS; _err_loud "'$_k' keys a phase restart but is not a managed destination — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
    for _k in $_RY_BOOT_CRITICAL_DSTS # backup, post-write verify, and boot taint key on these
        if not contains -- "$_k" $SYSTEM_DESTINATIONS; _err_loud "'$_k' is boot-critical but not a managed system destination — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    end
end

# ── RUNTIME INIT: RUN IDENTITY + ORCHESTRATOR (_init_runtime) ──
function _ir_run_identity --description "_init_runtime sub: Log what this run looked at, to pair it with other logs: boot ID, running kernel, this script's SHA-256, root device, and booted entry"
    set -l _b (command cat -- /proc/sys/kernel/random/boot_id 2>/dev/null | string match -r -- '^[[:xdigit:]-]{36}$'); set -l _k (command cat -- /proc/sys/kernel/osrelease 2>/dev/null | string match -r -- '^\S+')
    set -l _s (command sha256sum -- "$_RY_SELF_PATH" 2>/dev/null | string match -rg -- '^\\\\?([[:xdigit:]]{64})'); set -l _r (command findmnt -f -n -v -o SOURCE / 2>/dev/null)
    set -l _ev /sys/firmware/efi/efivars/LoaderEntrySelected-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f; set -l _e; test -r $_ev; and set _e (command tail -c +5 -- $_ev 2>/dev/null | command tr -d '\\0' | string collect) # systemd-boot's own variable: 4 attribute bytes, then UTF-16
    for _x in _b _k _s _r _e; test -n "$$_x"; or set $_x unknown; end
    _log "RUN_IDENTITY: boot_id=$_b kernel=$_k script_sha256=$_s root_dev=$_r entry=$_e" # the entry last: its file name can hold a blank
end
function _ir_hw_risk --description "_init_runtime sub: What a wrong-CPU deploy of this run would set"
    test "$MODE" = install-file; or begin; echo "an incorrect kernel cmdline and initramfs MODULES"; return 0; end
    for _kv in "/etc/kernel/cmdline|an incorrect kernel cmdline" "/etc/sdboot-manage.conf|an incorrect kernel cmdline" "/etc/mkinitcpio.conf|incorrect initramfs MODULES"
        set -l _p (string split -m1 '|' -- $_kv); test "$INSTALL_FILE_TARGET" = "$_p[1]"; and echo $_p[2]; and return 0
    end
    echo "only $INSTALL_FILE_TARGET, no kernel cmdline or initramfs MODULES"
end
function _init_runtime --description "Cache root UUID + root-layout and CPU-model gates + validate config + precompute caches"
    _log "KERNEL_RELEASE: "(command cat -- /proc/sys/kernel/osrelease 2>/dev/null | string match -rg -- '^(\S+)'; or echo unknown); _ir_run_identity
    _ir_resolve_root_uuid; _ir_check_root_layout
    if set -q EXPECTED_CPU_MATCH; and test -n "$EXPECTED_CPU_MATCH"
        set -l _rerun $_RY_SELF; test "$MODE" = install-file; and set _rerun "$_rerun --install-file "(string escape -- "$INSTALL_FILE_TARGET") # this run's mode, as invoked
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
                _err_loud "Hardware mismatch: profile $PROFILE_NAME expects $EXPECTED_CPU_MATCH, detected: $_cpu_model — refusing to deploy"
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
            "# blacklist amdxdna: the XDNA NPU needs the IOMMU, which amd_iommu=off turns off" \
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
        "# cpu_temp intentionally disabled — up to MangoHud 0.8.4 it shows 0 °C on this APU" \
        "# cpu_custom_temp_sensor is inert up to MangoHud 0.8.4, which takes apu_cpu_temp from gpu_metrics before any hwmon lookup" \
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

# ── SUDO CREDENTIAL CACHE + KEEPALIVE + COMMAND ESCALATION + WHY THE LAST _run GAVE NO RESULT ──
function _ensure_sudo_cached --description "Cache sudo credential once before repeated sudo -n calls"
    _log "SUDO_CACHE_START"
    if not command -q sudo; _err "sudo credential cache failed: sudo not found"; _log "SUDO_CACHE_FAIL: sudo not found"; return 1; end
    if sudo -n true 2>/dev/null; _log "SUDO_CACHE_OK"; return 0; end # as every later call runs: -v asks for a password unless all of the user's sudoers entries are NOPASSWD (verifypw=all)
    set -l _sudo_err (sudo -n -v 2>&1 >/dev/null) # stderr kept in memory, no tmpfile; set keeps the cmdsub status
    set -l _rc $status; set -l _asked false; set -l _refusal '^sudo: (?!.*/etc/sudo(?:ers)?\.).*' # sudo's own refusal: the lecture or a line about sudo.conf or an included sudoers file can come before it
    if test "$_rc" -ne 0
        if test -t 0; and test -t 2
            set _sudo_err (sudo -v 2>&1 >/dev/null) # replaces stale stderr; the prompt goes to /dev/tty
            set _rc $status; set _asked true
        else
            set -l _nt "stdin/stderr is not a TTY — pre-cache via 'sudo -v' before running"; set _sudo_err (string match -r -- $_refusal $_sudo_err) $_sudo_err; test -n "$_sudo_err[1]"; and set _nt "$_nt ($_sudo_err[1])"; set _sudo_err $_nt # the one ERR below names it, with sudo's own refusal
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
        set -l _reason (string match -r -- $_refusal $_sudo_err) $_sudo_err; set _reason $_reason[1]; _log "SUDO_CACHE_FAIL: $_reason"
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
    if not command timeout --foreground --kill-after=1 30 sudo -n true </dev/null 2>/dev/null # _run's shape: sudo under timeout(1)
        _log "SUDO_CACHE_PER_PARENT: sudo -n under timeout(1) refused"; _err "sudo credential cache failed: ticket is tied to the parent process — commands under timeout(1) cannot reuse it (likely timestamp_type=ppid)"; return 1
    end
    command sh -c 'trap "kill \$s 2>/dev/null; exit 0" TERM INT HUP; n=0; while kill -0 "$1" 2>/dev/null; do sleep 30 & s=$!; wait "$s" || continue; kill -0 "$1" 2>/dev/null || exit 0; if sudo -n true 2>/dev/null; then n=0; elif [ $((n += 1)) -ge 10 ]; then exit 0; fi; done' ry-sudo-keepalive $fish_pid </dev/null >/dev/null 2>&1 & # a refusal may be momentary, as while pacman replaces a library sudo needs; ten in a row, each after a full nap (sleep fails too while glibc is replaced), outlast sudo's default 5-minute ticket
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
function _sudo_said --description "Echo the stderr lines of a sudo call (argv); behind sudo's complaint about a sudoers file or sudo.conf the last alone: its refusal, or the command's own error"; string match -qr -- '^(?:/\S+:\d+:\d+: |sudo: .*/etc/sudo(?:ers)?\.)' "$argv[1]"; and set argv $argv[-1]; printf '%s\n' $argv; end
function _sudo_try --description "Run sudo -n, stdout dropped; its first stderr line lands in _RY_SUDO_ERR as ' (line)'"; set -g _RY_SUDO_ERR (sudo -n -- $argv 2>&1 >/dev/null); set -l _rc $status; set -q _RY_SUDO_ERR[1]; and set -g _RY_SUDO_ERR " ("(_sudo_said $_RY_SUDO_ERR)[1]")"; return $_rc; end
function _pac_read --description "Run a pacman or pacman-conf query as the user, or as root when only root can read pacman.conf or a file it includes"
    set -l _pg env; set -q _RY_ON_HUP[1]; or set _pg timeout 0 env # SIGHUP ignored: a process group of its own, as in _run
    command $_pg LC_ALL=C COLUMNS=0 $argv; set -l _rc $status # COLUMNS=0: no wrapped list lines
    test "$_rc" -eq 0; or command pacman-conf DBPath >/dev/null 2>&1; and return $_rc # the user can read them: the answer stands
    command $_pg sudo -n env LC_ALL=C COLUMNS=0 $argv </dev/null
end
function _sudo_refused --description "True when sudo refused the last _run (try: the last _sudo_try or _mktemp_try) and the ticket is gone"; set -l _l (_sudo_said $_RY_RUN_ERR_CAP)[1]; test "$argv[1]" = try; and set _l (string sub -s 3 -- "$_RY_SUDO_ERR"); string match -q -- 'sudo: *' "$_l"; and not sudo -n true 2>/dev/null; end
function _sudo_why --description "Why sudo -n fails now, for a message: the ticket is gone, or an interrupted upgrade took a library that sudo needs"; sudo -n true 2>&1 >/dev/null | string match -q -- '*cannot open shared object file*'; and echo "sudo does not start"; or echo "sudo cache lapsed"; end
function _run_norun --description "Why the last _run never ran its command: reason, log-key suffix, short reason for a row cell (rc 1: it ran)"; set -q _RY_RUN_NOCAP[1]; and printf '%s\n' "no capture directory" NORUN "no capture"; and return 0; _sudo_refused; and printf '%s\n' (_sudo_why) LAPSE sudo; end
function _run_capped --description "How the RY_RUN_TIMEOUT cap left the systemctl job of the last _run: for a message, for a row cell (rc 1: no cap ended it)"; set -q _RY_RUN_TIMED_OUT[1]; and printf '%s\n' "did not finish within $_RY_RUN_TIMED_OUT s — systemd goes on with it" "not finished in $_RY_RUN_TIMED_OUT s; systemd goes on with it"; end # timeout(1) ends the client alone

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
function _mktemp_try --argument-names use_sudo --description "Run mktemp with argv[2..], ending in DIR TEMPLATE; echo the path, or land the reason in _RY_SUDO_ERR as ' (line)'"
    set -l _o (_as $use_sudo mktemp $argv[2..] 2>&1); set -g _RY_SUDO_ERR # sudo can warn and still succeed: only the line under DIR is the path
    string match -r -- '^'(string escape --style=regex -- "$argv[-2]/"(string replace -r 'X+$' '' -- "$argv[-1]"))'[^/]+$' $_o; and return 0
    set -l _e (string match -- 'mktemp: *' $_o) $_o; set -q _e[1]; and set -g _RY_SUDO_ERR " ("(_sudo_said $_e | string trim --)[1]")"; return 1 # mktemp's own line before a sudo warning
end
function _mktemp_or_null --description "Run mktemp; echo the path, or the /dev/null sentinel on failure"
    set -l _tf (_mktemp_try false $argv)
    if test -z "$_tf"; echo /dev/null; _log "MKTEMP_OR_NULL_FAIL: args='$argv'$_RY_SUDO_ERR — falling back to /dev/null sentinel"; return 0; end
    echo "$_tf"; return 0
end
function _tmp_dir --description "Tmp root (pinned /tmp)"; printf '%s' /tmp; end
set -g _RY_TMPDIR_OURS true # _dc_sweep_filesystem sweeps only once _tmp_dir is this one

# ── FILESYSTEM PROBES (SYMLINK, SYSTEM-DST, BYTE READ, BYTE COUNT) ──
function _is_symlink --argument-names path use_sudo --description "Sudo-aware test -L (rc 0/1/2 = symlink/not/sudo lapse)"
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
    test -n "$_sz"; and test "$_sz" = (string escape --style=url -- "$bytes" | string replace -ra -- '%..' x | string length --) # url style: one character or one %XX per byte; not wc, which a small stack limit kills: no count would read as another size
end

# ── JSON ESCAPE ──
function _json_str --description "Escape a string for safe JSON embedding (RFC 8259 mandatory + DEL; a raw byte becomes U+FFFD)"
    set -l s $argv[1]; set -l _u8 (string length -- —) # 1 where fish reads UTF-8: always from 4.2 on, before it by the locale
    if test "$_u8" -eq 1; or string match -qr -- '^[\x00-\x7f]*\z' "$s"; and not string match -qr -- '[\x00-\x1f"\x5c\x7f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' "$s"; printf '%s' "$s"; return 0; end # fast path: no escape needed (\x5c = backslash)
    set s "$s"x # sentinel: string collect would drop trailing newlines
    if test "$_u8" -ne 1; set s (string escape --style=url -- "$s"); set -fx LC_ALL C.UTF-8; set s (string unescape --style=url -- "$s" | string collect); end # the same bytes read as UTF-8, which this script's own text is
    set s (string replace -ar -- '\x5c' '\x5c\x5c' "$s" | string collect) # backslash first; \x5c literals avoid grammar desync
    set s (string replace -ar -- '"' '\\\\"' "$s" | string collect); set s (string replace -ar -- '\n' '\\\\n' "$s" | string collect)
    set s (string replace -ar -- '\r' '\\\\r' "$s" | string collect); set s (string replace -ar -- '\t' '\\\\t' "$s" | string collect)
    set s (string replace -ar -- '\x08' '\\\\b' "$s" | string collect); set s (string replace -ar -- '\f' '\\\\f' "$s" | string collect)
    for _hex in 01 02 03 04 05 06 07 0b 0e 0f 10 11 12 13 14 15 16 17 18 19 1a 1b 1c 1d 1e 1f 7f; set s (string replace -ar -- '\x'$_hex '\\\\u00'$_hex "$s" | string collect); end # NUL omitted: set ends a value at its first NUL
    set s (string replace -ar -- '[\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' \uFFFD "$s" | string collect) # a raw non-UTF-8 byte, or fish 3's code point past U+10FFFF: U+FFFD keeps the line UTF-8
    printf '%s' (string replace -r -- 'x$' '' "$s") # drop the sentinel
    return 0
end

# ── LOGGING + MESSAGING EMITTERS (JSONL + LEVELED STDERR) ──
function _log_section --argument-names name --description "Emit a section boundary marker line via _log"; _log "=== $name ==="; end
function _log --description "Append a timestamped JSONL line to LOG_FILE"
    set -q _RY_LOG_WRITE_FAIL; and test "$_RY_LOG_WRITE_FAIL" = true; and return 0
    test -n "$LOG_FILE"; or return 0 # skip when LOG_FILE unset
    set -q _RY_LOG_SUPPRESS_CREATE; and test "$_RY_LOG_SUPPRESS_CREATE" = true; and not test -f "$LOG_FILE"; and return 0 # no lazy create before the header or after cleanup
    if not test -f "$LOG_FILE"
        set -l _prev_umask 022; set -q umask; and set _prev_umask $umask; set -g umask 0177; command install -m 0600 -- /dev/null "$LOG_FILE" 2>/dev/null
        set -l _create_rc $status; set -g umask $_prev_umask
        if test "$_create_rc" -ne 0; not set -q _RY_LOG_WRITE_FAIL; and set -g _RY_LOG_WRITE_FAIL true; return 0; end
    end
    set -l _ts (command env LC_ALL=C date $_RY_TS_FMT); set -l raw "$argv"; set -l data (_json_str "$raw") # quoted: keeps embedded and trailing \n for _json_str
    _jsonl_write (printf '{"ts":"%s","event":"log","data":"%s"}' "$_ts" "$data"); set -l _write_rc $status
    test "$_write_rc" -eq 0; and not set -q _RY_LOG_WRITTEN; and set -g _RY_LOG_WRITTEN true
    if test "$_write_rc" -ne 0; and not set -q _RY_LOG_WRITE_FAIL; set -g _RY_LOG_WRITE_FAIL true; end
end
function _output_broken --description "Mark stderr gone after a failed write; log it once"
    set -q _RY_OUTPUT_BROKEN; and return 0; set -g _RY_OUTPUT_BROKEN true
    set -q _RY_HEADER_WRITTEN; or set -ga _RY_PERM_FIX_NOTICES "STDERR_WRITE_FAIL: stderr consumer gone; continuing with JSONL log only" # logged behind the header
    set -q _RY_HEADER_WRITTEN; and not set -q _FOOTER_WRITTEN; and _log "STDERR_WRITE_FAIL: stderr consumer gone; continuing with JSONL log only"; return 0
end
function _tty_str --description "_msg_print and _echo sub: Join a message's words; a control byte in a name or value prints as ?"
    set -l _re '[\x00-\x08\x0a-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' # a tab stays: the fstab rows quote a line
    string match -qr -- $_re —; and set _re '[\x00-\x08\x0a-\x1f\x7f]' # a locale that is not UTF-8, before fish 4.2: this script's own dashes are raw bytes too
    string replace -ra -- $_re '?' "$argv" # quoted, not piped: a pipe splits at a newline before the pattern sees it
end
function _msg_print --argument-names level --description "Internal: leveled message to stderr"
    set -l _force false
    set -l _msg_start 2 # _msg_start indexes msg in argv
    if test "$level" = --force; set _force true; set level $argv[2]; set _msg_start 3; end
    set -l msg (_tty_str $argv[$_msg_start..]); test -z "$msg"; and return 0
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
    set -l _e (string replace -ra '[\n\r]|│' ' ' -- "$evidence"); set -l _c (string replace -ra '[\n\r]|│' ' ' -- "$check"); set -l _r (string replace -ra '[\n\r]|│' ' ' -- "$result")
    set -ga _RY_PHASE_RESULTS "$_c"│"$_r"│"$_e"; _log "PHASE_RESULT: check='$_c' result=$_r evidence='$_e'"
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
function _err_loud --description "Loud err: log, bump VERIFY_FAIL, print to stderr regardless of QUIET"; set -l msg (string join -- " " $argv); test -n "$msg"; or return 0; _log "ERR: $msg"; set -q VERIFY_FAIL; and set -g VERIFY_FAIL (math $VERIFY_FAIL + 1); _msg_print --force ERR $argv; end
function _err_loud_cont --description "Continuation for _err_loud: same routing, no VERIFY_FAIL bump"; set -l msg (string join -- " " $argv); test -n "$msg"; or return 0; _log "ERR: $msg"; _msg_print --force ERR $argv; end
function _warn_loud --description "Loud warn: log, bump VERIFY_WARN, print to stderr regardless of QUIET" # mirrors _err_loud
    set -l msg (string join -- " " $argv); test -n "$msg"; or return 0 # as _msg: an empty message neither logs nor counts
    _log "WARN: $msg"; set -q VERIFY_WARN; and set -g VERIFY_WARN (math $VERIFY_WARN + 1); _msg_print --force WARN $argv
end
function _warn_loud_cont --description "Continuation for _warn_loud: same routing, no VERIFY_WARN bump"; set -l msg (string join -- " " $argv); test -n "$msg"; or return 0; _log "WARN: $msg"; _msg_print --force WARN $argv; end
function _echo --description "Print a plain message without level prefix"
    set -q argv[1]; and _log "ECHO: $argv"
    if test "$QUIET" = false; and not set -q _RY_OUTPUT_BROKEN; printf '%s\n' (_tty_str $argv) >&2; or _output_broken; end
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
    set -l rows (command tput lines <&2 2>/dev/null) # stdin from the fd-2 tty: tput sizes via stdin/stderr
    string match -qr '^\d+$' -- "$rows"; or return 0
    test "$rows" -ge 10; or return 0
    set -l _cols (command tput cols <&2 2>/dev/null); string match -qr '^\d+$' -- "$_cols"; or return 0
    test "$_cols" -ge 64; or return 0 # min 64 cols; narrower corrupts scroll region
    set -g _PROG_ROWS $rows; set -g _PROG_PINNED true; set -l _scroll_bot (math $_PROG_ROWS - 1); printf '\n\e[1A\e7\e[1;%dr\e8' $_scroll_bot >&2 # make room, keep the cursor's row (DECSTBM homes it): no output overwrites the last printed line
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
    printf '\e7\e[%d;1H\e[K[%s] %3d%% %s\e8' $_PROG_ROWS "$bar" $pct "$name" >&2 # \e7 and \e8: mosh has no CSI s or CSI u, and sets no variable of its own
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
        printf '\e[%d;1H\e[K[%s] %3d%% Aborted %s\n' $_PROG_ROWS "$bar" $pct (_rdi_elapsed) >&2
    else
        printf '\e[%d;1H\e[K[%s] 100%% Done %s\n' $_PROG_ROWS (string repeat -n $_PROG_BAR_WIDTH -- '█') (_rdi_elapsed) >&2
    end
end
function _progress_teardown --description "Clear pinned progress bar and reset scroll region (signal, abort, or a window too small for it)"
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
    printf '\e[J' >&2 # the cursor stands below the last message: a taller window leaves the old bar somewhere under it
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
function _run_cap_lines --description "_run_emit_stream sub: Echo argv, a line past 2,000 characters cut and marked; rc 1 when one was"
    set -l _rc 0
    for _l in $argv
        set -l _n (string length -- "$_l"); test "$_n" -gt 2000; and begin; set _l (string sub -l 2000 -- "$_l")" [+"(math $_n - 2000)" chars]"; set _rc 1; end
        printf '%s\n' "$_l"
    end
    return $_rc
end
function _run_show_last --description "_run_emit_stream sub: Print the last 5 of argv to stderr, headed by how many came before them"
    set -l _more (math (count $argv) - 5); test "$_more" -gt 0; and printf '[... %d more in the log ...]\n' $_more >&2
    printf '%s\n' $argv[-5..-1] >&2; or _output_broken
end
function _run_emit_stream --argument-names label_tag tmpfile ret cap --description "_run sub: Capture stream, log, emit per QUIET/rc"
    test -s "$tmpfile"; or return 0
    set -l _total (command wc -l -- "$tmpfile" 2>/dev/null | string match -rg -- '^\s*(\d+)'); set -l _last_byte (command tail -c1 -- "$tmpfile" 2>/dev/null)
    test -n "$_last_byte"; and string match -qr '^\d+$' -- "$_total"; and set _total (math $_total + 1)
    string match -qr '^\d+$' -- "$_total"; or _log "$label_tag""_LINE_COUNT_UNREAD: wc gave no count — at most $cap lines logged"
    set -l _cut false; set -l _elided; set -l _tail_cap (math "min(100, floor($cap / 2))"); set -l _head_cap (math "max(1, $cap - $_tail_cap)"); set -l _need_tail false # head+tail<=cap, elided>=0 for cap>=1
    string match -qr '^\d+$' -- "$_total"; and test "$_total" -gt "$cap"; and set _need_tail true
    set -l _head_n $cap; test "$_need_tail" = true; and set _head_n $_head_cap
    set -l _captured (_run_cap_lines (command head -n $_head_n -- "$tmpfile")); or set _cut true # 2000-char/line cap for JSONL
    if test "$_need_tail" = true
        set -a _captured "[... "(math $_total - $_head_cap - $_tail_cap)" lines elided ...]"
        set -a _captured (_run_cap_lines (command tail -n $_tail_cap -- "$tmpfile")); or set _cut true
    end
    _log "$label_tag: "(string join -- " | " $_captured)
    test "$_need_tail" = true; and _log "$label_tag""_TRUNCATED: total_lines=$_total head_cap=$_head_cap tail_cap=$_tail_cap"
    if test "$_need_tail" = true # overflow: analysis inlined into JSONL; only reader lines kept
        set -l _bytes (command stat -c '%s' -- "$tmpfile" 2>/dev/null); string match -qr '^\d+$' -- "$_bytes"; or set _bytes 0
        set -l _sha (command sha256sum -- "$tmpfile" 2>/dev/null | string match -rg -- '^(\S+)'); test -n "$_sha"; or set _sha ERR
        set -l _mid_s (math $_head_cap + 1); set -l _mid_e (math $_total - $_tail_cap) # scan elided region only (head/tail already in JSONL)
        set _elided (command awk -v s=$_mid_s -v e=$_mid_e 'NR>e{exit} NR>=s && /^(error: |==> ERROR: |(Interrupt|Hangup) signal received|:: (Processing package changes|Running (pre|post)-transaction hooks|.* (are in conflict|required by )))/ {print}' "$tmpfile" 2>/dev/null); set _elided (_run_cap_lines $_elided); or set _cut true # reader lines from the elided middle
        set -l _hits (command awk -v s=$_mid_s -v e=$_mid_e 'NR>e{exit} NR>=s && tolower($0) ~ /error|fatal|fail|warning|cannot|denied|conflict|corrupt|missing|unable/ {if (++c <= 10) print NR": "$0} END {print c + 0}' "$tmpfile" 2>/dev/null); set -l _hit_n $_hits[-1] # the first ten, then the count of them all
        set -q _hits[1]; and set --erase _hits[-1]; set _hits (_run_cap_lines $_hits); or set _cut true
        _log "$label_tag""_OVERFLOW_ANALYSIS: lines=$_total bytes=$_bytes sha256=$_sha elided="(math $_total - $_head_cap - $_tail_cap)" mid_diag_hits=$_hit_n kept="(count $_elided)
        test (count $_hits) -gt 0; and _log "$label_tag""_OVERFLOW_DIAG: "(string join -- ' | ' $_hits)
        set -l _kl $_elided; test (count $_elided) -gt 15; and set _kl $_elided[1..10] "[... "(math (count $_elided) - 15)" kept lines elided ...]" $_elided[-5..-1] # first 10, last 5: the QUIET summary reads from the end
        set -q _elided[1]; and _log "$label_tag""_OVERFLOW_KEPT: "(string join -- ' | ' $_kl)
    end
    set -l _cap_all $_captured; set -q _elided[1]; and set _cap_all $_captured[1..(math $_head_cap + 1)] $_elided $_captured[(math $_head_cap + 2)..-1] # file order: kept lines follow the marker
    test "$_cut" = true; and _log "$label_tag""_LINES_CUT: cap=2000 characters; each cut line ends with [+N chars]"
    test "$label_tag" = STDERR; and set -g _RY_RUN_ERR_CAP $_cap_all # callers read it: an rc-0 pacman can still log errors
    test "$label_tag" = STDOUT; and set -g _RY_RUN_OUT_CAP $_cap_all
    if not set -q _RY_OUTPUT_BROKEN
        if test "$QUIET" = false
            printf '%s\n' $_cap_all >&2; or _output_broken
        else if test "$label_tag" = STDERR; and test "$ret" -ne 0
            set -l _show (string match -rie -- '^:: |\b(?:error|fatal|failed|cannot|denied|conflict)|\bexists in\b' $_cap_all)
            test (count $_show) -gt 0; or set _show $_cap_all # error lines come last: pacman --needed opens with warnings
            _run_show_last $_show
        else if test "$ret" -ne 0 # stdout: pacman names the packages behind a refused transaction there
            set -l _show (string match -r -- '^:: (?:\S+ and \S+ are in conflict(?: \(.*\))?|.+ required by \S+|package \S+ does not have a valid architecture)$' $_cap_all)
            set -q _show[1]; and _run_show_last $_show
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
    set _effective_cmd (string replace -r -- '.*/' '' "$_effective_cmd") # by name, should a caller give its path
    set -g _RY_RUN_TIMEOUT_SIG TERM 10; test "$_effective_cmd" = pacman; and set -g _RY_RUN_TIMEOUT_SIG INT 600 # signal, then seconds to SIGKILL: on INT pacman ends the package or hooks in progress and unlocks db.lck, but during a download with DownloadUser set it ignores INT and then completes the transaction; in a terminal session sudo signals its whole process group, so the download, hook, or scriptlet running then dies; TERM kills it holding the lock
    if contains -- "$_effective_cmd" pacman mkinitcpio sdboot-manage bootctl paccache updatedb pkgfile
        if test "$_t" -eq 0 2>/dev/null; echo 0; return 0; end # RY_RUN_TIMEOUT=0 opt-out: honor it, emit 0
        if test "$_t" -lt "$_RY_LONGOP_FLOOR" 2>/dev/null # raise a shorter timeout to the long-op floor (0 opt-out kept above)
            _log "TIMEOUT_LONGOP_FLOOR: cmd=$_effective_cmd raising $_t s → $_RY_LONGOP_FLOOR s (long-running pkg/boot/db op; short SIGKILL would bypass rollback)"
            set _t $_RY_LONGOP_FLOOR
        end
    end
    echo "$_t"
end

# ── COMMAND RUNNER: _run ENTRY (CAPTURE + TIMEOUT DISPATCH; RC PASSTHROUGH) ──
function _run --description "Execute a command with logging, stdout/stderr capture, and timeout enforcement"
    set -g _RY_RUN_ERR_CAP; set -g _RY_RUN_OUT_CAP; set -g _RY_RUN_TIMED_OUT; set -g _RY_RUN_NOCAP # per call, before any early return: no reader sees a stale capture
    if test (count $argv) -eq 0; _log "BUG: _run called with no arguments"; return $EXIT_RUN_MISUSE; end
    if string match -q -- '-*' "$argv[1]"; _log "BUG: _run called with dash-prefixed argv[1]='$argv[1]' — refusing to run it"; return $EXIT_RUN_MISUSE; end
    set -l log_cmd (_run_redact_cmd $argv); _log "RUN: $log_cmd"; set -l _run_dir (_mktemp_try false -d -p (_tmp_dir) "ry-run.$fish_pid.XXXXXX")
    _track_tmpfile "$_run_dir"
    if test -z "$_run_dir"; or not test -d "$_run_dir"; or not begin; set -l _te (echo | command tee -- "$_run_dir/stderr" "$_run_dir/stdout" 2>&1 >/dev/null); or begin; set -q _te[1]; and set -g _RY_SUDO_ERR " ($_te[1])"; false; end; end # both files made here, a byte in each: a full /tmp still makes empty ones, and a redirect that cannot create its file skips the command with rc 1, as if it had failed
        _log "RUN_ABORT: mktemp -d or tee failed$_RY_SUDO_ERR for cmd=$log_cmd — refusing to execute without stderr capture"
        _err_cont "Command not run — cannot allocate a capture directory for stdout/stderr$_RY_SUDO_ERR" # each caller counts the failed command
        set -g _RY_RUN_NOCAP true; _rm_tmp "$_run_dir" false; return $EXIT_RUN_TMPFAIL
    end
    set -l stderr_tmp "$_run_dir/stderr"; set -l stdout_tmp "$_run_dir/stdout"; set -l _run_timeout (_run_effective_timeout $argv); set -l _t0 (_progress_now)
    set -l _cmd $argv; test "$_run_timeout" -gt 0 2>/dev/null; and set -p _cmd timeout --foreground --signal=$_RY_RUN_TIMEOUT_SIG[1] --kill-after=$_RY_RUN_TIMEOUT_SIG[2] "$_run_timeout" # SIGKILL after the grace
    set -q _RY_ON_HUP[1]; or set -p _cmd timeout 0 # SIGHUP ignored: a process group of its own, for a closing shell sends SIGHUP to this run's, and sudo and pacman catch even an ignored one
    command $_cmd </dev/null >"$stdout_tmp" 2>"$stderr_tmp"
    set -l ret $status; set -l _t1 (_progress_now); set -l _lost (echo | command tee -- "$_run_dir/full" 2>&1 >/dev/null); and set _lost; set -l _cap 500; _run_emit_stream STDERR "$stderr_tmp" $ret $_cap; _run_emit_stream STDOUT "$stdout_tmp" $ret $_cap
    if set -q _lost[1]; _warn_loud "/tmp takes no more data — output of the last step may be lost ($_lost[1])"; set -ga _RY_RUN_ERR_CAP "error: output may be lost ($_lost[1])"; end # it filled up meanwhile: counted here, as rc 0 tells no caller; and an error for the readers of the capture, whose silence proves nothing
    _rm_tmp "$_run_dir" false
    if test "$_run_timeout" -gt 0 2>/dev/null; and test -n "$_t0"; and test -n "$_t1"; and test (math $_t1 - $_t0) -ge "$_run_timeout" # monotonic; rc alone misreads a child's own 124 or 137
        if test "$ret" -eq 124
            _log "TIMEOUT_TERM: timeout="$_run_timeout"s sig=$_RY_RUN_TIMEOUT_SIG[1] cmd=$log_cmd"; set -g _RY_RUN_TIMED_OUT $_run_timeout
        else if test "$ret" -eq 137
            _log "TIMEOUT_KILL: timeout="$_run_timeout"s cmd=$log_cmd (SIGKILL after $_RY_RUN_TIMEOUT_SIG[2] s grace)"; set -g _RY_RUN_TIMED_OUT $_run_timeout
        end
    end
    _log "EXIT: $ret cmd=$log_cmd"; return $ret
end

# ── PREFLIGHT GATES: DEPS + SYSTEMD FLOOR + NETWORK + TIME SYNC + DISK ──
function _ry_check_deps --description "Verify required commands, GNU df --output, and the systemd 250 floor"
    _log "DEPS_CHECK_START"; set -l missing
    for cmd in pacman pacman-conf systemctl mkinitcpio sdboot-manage bootctl findmnt sha256sum timeout mktemp awk grep curl getent id sudo head df mv sync tee stat find cp chmod chown install cat rm date wc tail truncate basename dirname mkdir rmdir touch env sleep cmp ln readlink uname sort
        command -q $cmd; or set -a missing $cmd
    end
    if test (count $missing) -gt 0; _err "Missing required commands: $missing"; _log "DEPS_CHECK_FAIL: missing=$missing"; return 1; end
    if not command env LC_ALL=C df --output=avail / >/dev/null 2>&1; _err "df(1) lacks --output flag — GNU coreutils required (busybox/uutils not supported)"; _log "DEPS_CHECK_FAIL: df lacks --output"; return 1; end
    set -l _dbp (_pac_read pacman-conf DBPath 2>/dev/null | string trim -r -c / --); if test -n "$_dbp"; and test "$_dbp" != /var/lib/pacman; _err "pacman's DBPath is $_dbp — not supported: the lock and package-record checks read /var/lib/pacman"; _log "DEPS_CHECK_FAIL: DBPath=$_dbp"; return 1; end
    _resolve_systemd_ver
    if test -z "$_RY_SYSTEMD_VER"; _err "Cannot determine systemd version (systemctl --version unparsable) — refusing to install (systemd ≥ 250 is a hard requirement)"; _log "DEPS_CHECK_FAIL: systemd version unparsable"; return 1; end
    if test "$_RY_SYSTEMD_VER" -lt 250; _err "systemd $_RY_SYSTEMD_VER < 250 — refusing to install (upgrade systemd first)"; _log "DEPS_CHECK_FAIL: systemd $_RY_SYSTEMD_VER < 250"; return 1; end
    set -l _opt_missing
    for cmd in modinfo pgrep tput ping realpath ip kill; command -q $cmd; or set -a _opt_missing $cmd; end
    test (count $_opt_missing) -gt 0; and _warn_loud "Expected tools not found (from base packages): $_opt_missing"; _log "DEPS_CHECK_OK"; return 0
end
function _ry_check_network --description "Verify network connectivity"
    _log "NET_CHECK_START"; set -l _idx 0; set -l _crc 0; set -l _crcs
    for _host in archlinux.org cloudflare.com
        set _idx (math $_idx + 1)
        _run sudo -n curl -q -s -o /dev/null --connect-timeout 3 --max-time 5 "https://$_host"; set _crc $status # as root, as pacman runs: sudo drops the caller's proxy and CA variables; -q first: no ~/.curlrc options steer the rc checks below; no -f: a host that answers with an HTTP error status is reached, and pacman's mirrors are other hosts
        if test "$_crc" -eq 0
            if test "$_idx" -eq 1
                _ok "Network connectivity: OK"
            else
                _ok "Network connectivity: OK (fallback host)"
            end
            _log "NET_CHECK_OK: $_host"; return 0
        end
        if set -l _nr (_run_norun) # curl never ran: no verdict
            _err "Network connectivity: not checked ($_nr[1])"
            set -g _RY_NET_FAIL_EVIDENCE "not checked ($_nr[1])"; _log "NET_CHECK_$_nr[2]: host=$_host"; return 1
        end
        _log "NET_CHECK_HOST_FAIL: host=$_host curl_rc=$_crc"; set -a _crcs $_crc
    end
    set _crc (string match -r -- '^(?:58|77|35|51|60|83|90|91)\z' $_crcs)[1] # either host's certificate or TLS failure explains more than the other's timeout
    if contains -- "$_crc" 58 77 # curl could not load its certificates: no handshake tried
        _err "Network connectivity: curl cannot load its certificates (curl rc=$_crc) — check SSL_CERT_FILE and CURL_CA_BUNDLE in root's environment (sudo env), or reinstall ca-certificates"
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
    set -l _disp "$_v $unit"; test "$_v" -eq 0; and test "$_b" -gt 0; and set _disp "<1 $unit"
    if test "$_v" -lt "$crit"
        _err "Insufficient disk space on $path: $_disp available, need $crit $unit minimum"; return 1
    else if test "$_v" -lt "$warn"
        _warn_loud "Low disk space on $path: $_disp available" # loud: install pins QUIET, and preflight records this gate as WARN
    else
        _ok "Disk space on $path: $_disp available"
    end
    return 0
end
function _packages_need --description "_packages_fit sub: Bytes that the missing PKGS_ADD and EXPECTED_VULKAN_PKGS members and what they pull take, downloaded and installed; nothing when none is missing; rc 1 when pacman has no figures"
    set -l _have (_pac_read pacman -Qq 2>/dev/null); or return 1
    set -l _miss (for _p in $PKGS_ADD $EXPECTED_VULKAN_PKGS; contains -- "$_p" $_have; or echo $_p; end); set -q _miss[1]; or return 0
    set -l _get (_pac_read pacman -Sp --needed --print-format '%s %r/%n' -- $_miss 2>/dev/null); and set -q _get[1]; or return 1 # %s: the download, 0 when it is cached
    printf '%s\n' $_get | command awk '{ s += $1 } END { printf "%.0f\n", s }'
    _pac_read pacman -Si -- (string replace -r -- '^\S+ ' '' $_get) 2>/dev/null | command awk '/^Installed Size/ { s += $4 * ($5 == "GiB" ? 2 ^ 30 : $5 == "MiB" ? 2 ^ 20 : $5 == "KiB" ? 2 ^ 10 : 1) } END { printf "%.0f\n", s }'
end
function _packages_fit --description "_ry_check_disk_space sub: Refuse when the filesystem of /usr has no room for the files of the packages to add, or the one of pacman's cache none for their downloads"
    set -l _need (_packages_need); or _log "DISK_CHECK_PACKAGES_SKIP: pacman has no figures for the packages to add — the thresholds alone decide"
    set -q _need[2]; or return 0 # the thresholds alone
    set -l _at /usr (_pac_read pacman-conf CacheDir 2>/dev/null)[1]; set -l _dev (command stat -L -c '%d' -- / $_at 2>/dev/null); set -l _root $_dev[1]; set --erase _dev[1]; set -l _sum $_need[2] $_need[1]
    test "$_dev[1]" = "$_dev[2]"; and set _at /usr; and set _sum (math "$_need[1] + $_need[2]") # one filesystem for both: the downloads stay in the cache
    for _i in (command seq (count $_at))
        test (command stat -f -c '%T' -- $_at[$_i] 2>/dev/null; or echo unread) = btrfs; and continue # its compression can make them fit
        set -l _free (command stat -f -c '%a*%S' -- $_at[$_i] 2>/dev/null); string match -qr '^\d+\*\d+$' -- "$_free"; or begin; _log "DISK_CHECK_PACKAGES_SKIP: at=$_at[$_i] free space unread"; continue; end; set _free (math "$_free") # %a: pacman's CheckSpace leaves out the blocks reserved for root, as df does
        _log "DISK_CHECK_PACKAGES: at=$_at[$_i] download=$_need[1] installed=$_need[2] needed=$_sum[$_i] free=$_free"
        test "$_free" -ge "$_sum[$_i]"; and continue
        set -l _on $_at[$_i]; test "$_dev[$_i]" = "$_root"; and set _on /
        set -l _what "the packages to add"; test "$_i" = 2; and set _what "the downloads of the packages to add"
        _err "Insufficient disk space on $_on: $_what need "(math "ceil($_sum[$_i] / 1048576)")" MiB, "(math "floor($_free / 1048576)")" MiB are free"; return 1 # rounded apart: the first is always the larger
    end
    return 0
end
function _ry_check_disk_space --description "Verify sufficient free disk space for installation"
    _log "DISK_CHECK_START"
    if not _check_avail / 1073741824 GiB $ROOT_AVAIL_CRIT $ROOT_AVAIL_WARN; _log "DISK_CHECK_FAIL: /"; return 1; end
    if test "$MODE" = install; and not _packages_fit; _log "DISK_CHECK_FAIL: packages to add"; return 1; end # --install-file adds none
    set -l _boot_mnt (command findmnt -no TARGET -T /boot 2>/dev/null | string trim --)[-1] # mount holding /boot: a link resolves
    if test "$_boot_mnt" != /; and test -e /boot # no answer from findmnt is no proof that /boot is on /: check it as well
        test -n "$_boot_mnt"; or _log "DISK_CHECK_BOOT_MOUNT_UNREAD: findmnt named no mount holding /boot — checking the space at /boot itself"
        if not _check_avail /boot 1048576 MiB $BOOT_SPACE_CRIT $BOOT_SPACE_WARN; _log "DISK_CHECK_FAIL: /boot"; return 1; end
    else
        _info "  /boot is not a separate mount — its free space is covered by the / check"
        _log "DISK_CHECK_BOOT_NOT_SEPARATE: mount holding /boot='$_boot_mnt'; skipping dedicated /boot gate"
    end
    _log "DISK_CHECK_OK"; return 0
end

# ── MKINITCPIO HOOK + MODULE VALIDATORS (ORDERING INVARIANTS) + KERNEL REPAIR HINTS + PACMAN LOCK ──
function _mkinitcpio_hook_exists --argument-names hook --description "Find a HOOKS entry's build script in an initcpio install dir (0 found, 1 absent, 2 sudo lapsed)"
    test -z "$hook"; and return 1
    for _d in /etc/initcpio/install /usr/lib/initcpio/install; test -f "$_d/$hook"; and return 0; end # this user first: no sudo exec per hook
    for _d in /etc/initcpio/install /usr/lib/initcpio/install; sudo -n test -f "$_d/$hook" 2>/dev/null; and return 0; end # mkinitcpio reads them as root
    sudo -n true 2>/dev/null; or return 2 # lapsed: no verdict either way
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
function _db_rec_cut --argument-names rec --description "_kernel_hooks_owed and _ip_unwritten sub: True when pacman left this record of a package incomplete"
    not test -s "$rec/desc"; or begin; not test -s "$rec/files"; and command grep -q -- '^%SIZE%$' "$rec/desc"; end # a full disk leaves both empty, a killed pacman neither; a package without files has no size
end
function _kimg_same --argument-names pkg img --description "True when a kernel image in \$BOOT is its package's, byte for byte or signed for Secure Boot"
    set -l _sz (sudo -n stat -L -c '%s' -- "$pkg" "$img" 2>/dev/null); set -q _sz[2]; and test "$_sz[1]" -gt 512; and test "$_sz[2]" -ge "$_sz[1]"; or return 1
    sudo -n cmp -s -i 512 -n (math $_sz[1] - 512) -- "$pkg" "$img" 2>/dev/null; or return 1
    set -l _hd (sudo -n cmp -l -n 512 -- "$pkg" "$img" 2>/dev/null | count); contains -- "$pipestatus[1]" 0 1; or return 1
    if test "$_sz[2]" -eq "$_sz[1]"; test "$_hd" -eq 0; return $status; end
    test "$_hd" -ge 1; and test "$_hd" -le 12 # a signature (sbctl) is appended, its place written to the PE header in the first 512 bytes: 8 bytes, and 4 of a checksum
end
function _kernel_hooks_owed --description "_ry_validate_mkinitcpio_modules, _db_locked_err, _pbs_check_kernels, and _idf_boot_crit_banner sub: Packages of the installed kernels whose pacman hooks left no modules.dep.bin, preset, or current image in \$BOOT (rc 2: a sudo lapse left an image uncompared; 3: all but linux-cachyos-eac are built as UKIs alone); _RY_KERNELS: all installed ones; _RY_KERNEL_CUT: their incomplete pacman entries, whatever the hooks left"
    set -l _boot (_resolve_boot_path); test -n "$_boot"; or set _boot /boot
    set -l _db /var/lib/pacman/local/*-*-*; set -l _iq (string match -rg -- '/([^/]+)-[^-/]+-[^-/]+\z' $_db); set -l _owed; set -l _whole; set -l _uki; set -l _rc 0; set -g _RY_KERNEL_CUT
    for _pb in /usr/lib/modules/*/pkgbase # only reinstalling the package runs its hooks again: mkinitcpio -P makes none of the three
        test -f "$_pb" -a -r "$_pb"; and read -l _kn <"$_pb"; and test -n "$_kn"; or continue # a regular file only: fish waits on a FIFO for a writer; a builtin: a repeated Ctrl-C kills children
        set -q _iq[1]; and not contains -- "$_kn" $_iq; and continue # kernel-modules-hook keeps the running kernel's tree when another kernel replaces it, by default for good
        contains -- "$_kn" $_owed; or set -a _owed "$_kn"
        set -l _kd (path dirname -- "$_pb"); set -l _own
        for _fl in (string match -r -- '^.*/'(string escape --style=regex -- "$_kn")'-[^-/]+-[^-/]+\z' $_db)/files; test -f "$_fl" -a -r "$_fl"; and set -a _own (string match -rg -- '^usr/lib/modules/([^/]+)/vmlinuz$' <"$_fl"); end # in every record: pacman tolerates an older one beside the current, left by an old copy of its database
        set -q _own[1]; and not contains -- (path basename -- "$_kd") $_own; and continue # the package's file list names another tree: kernel-modules-hook kept this one from the version before, and its image is not the installed kernel's
        command grep -qas '[[:graph:]]' -- "$_kd/modules.dep.bin"; or continue # the index that kmod reads: a power cut can leave it empty, or of NUL bytes, and a full disk only a part of modules.dep, which depmod writes first
        set -l _pf "/etc/mkinitcpio.d/$_kn.preset"; test -f "$_pf"; or sudo -n test -f "$_pf" 2>/dev/null; or not sudo -n true 2>/dev/null; or continue # this user may not see it; lapsed: the comparison below gives no verdict either
        set -l _su false; test -r "$_pf"; or set _su true; set -l _pl (_as $_su grep -E '^[[:space:]]*[[:alnum:]_]+_(uki|image|kver)=' -- "$_pf" 2>/dev/null)
        if string match -qr -- '_(uki|efi_image)=["\']?[^"\'\s#]' $_pl
            string match -qr -- 'ALL_kver=["\']?/usr/lib/modules/' $_pl; and set -a _whole "$_kn"; and set -a _uki "$_kn"; and continue # as sdboot-manage does with USE_UKI=yes: the hooks then copy no image to $BOOT
            string match -qr -- '(?<!_efi)_image=["\']?[^"\']' $_pl; or set -a _uki "$_kn" # as in mkinitcpio's template with its UKI line in force instead: no initramfs, so sdboot-manage writes no entry
        end
        test -s "$_kd/vmlinuz"; or continue
        _kimg_same "$_kd/vmlinuz" "$_boot/vmlinuz-$_kn"; or begin; not sudo -n true 2>/dev/null; and set _rc 2; end; and set -a _whole "$_kn" # lapsed: no verdict on the image
    end
    set -l _np /usr/lib/modules/*/pkgbase; set -q _np[1]; and set _np (command grep -D skip -sl '[[:graph:]]' $_np) # those that name a kernel: a power cut leaves one empty, a full disk one of NUL bytes; -D skip: no wait on a FIFO
    set -l _bare (for _kd in /usr/lib/modules/*-*; contains -- "$_kd/pkgbase" $_np; or path basename -- "$_kd"; end | string replace -a -- - .)
    set _whole (for _kn in $_whole; _preset_void "$_kn" >/dev/null; or echo "$_kn"; end) # no preset, no new initramfs
    for _pe in $_db
        _db_rec_cut "$_pe"; or continue # pacman died unpacking the package, or _syu_cmd's touch made the record; a kernel's tree, named by its version, may have no pkgbase yet
        set -l _nv (string match -rg -- '/([^/]+)(?<!-headers)-([^-/]+-[^-/]+)\z' "$_pe"); or continue # the headers of a kernel have its version, too
        set -l _kr (string replace -r -- '^(\d+\.\d+)(?=-|\.\D)' '$1.0' "$_nv[2]")'*'(string replace -r -- '^linux\d*' '' "$_nv[1]") # the name of its tree: linux-cachyos-rc 7.4.rc5-2 has 7.4.0-rc5-2-cachyos-rc, and cpupower 7.4-1 none
        string match -q -- (string replace -a -- - . "$_kr") $_bare; and not contains -- "$_nv[1]" $_owed; and set -a _owed "$_nv[1]"
        contains -- "$_nv[1]" $_owed; and set -ga _RY_KERNEL_CUT "$_pe"
    end
    set -l _fl; test -r /usr/lib/modules -a -x /usr/lib/modules; or test ! -e /usr/lib/modules; and set _fl /var/lib/pacman/local/linux*-*-*/files # hidden from this user: no verdict
    set -q _fl[1]; and for _l in (command grep -D skip -asxHE 'usr/lib/modules/[^/]+/pkgbase' $_fl) # a whole entry: pacman died removing the release before, or the tree was deleted; -a: a NUL byte, as a power cut can leave, hides no line
        set -l _m (string match -rg -- '^(.*/([^/]+)-[^-/]+-[^-/]+)/files:usr/lib/modules/(.+)/pkgbase$' "$_l"); test -s "$_m[1]/desc"; and not contains -- "/usr/lib/modules/$_m[3]/pkgbase" $_np; and not contains -- "$_m[2]" $_owed; and set -a _owed "$_m[2]"
    end
    for _kn in $_owed; contains -- "$_kn" $_whole; or echo "$_kn"; end # by name: a kept copy of a replaced kernel's tree shares it
    for _kn in $_owed; contains -- "$_kn" $_uki linux-cachyos-eac; or set _uki; end; set -q _uki[1]; and test "$_rc" -eq 0; and set _rc 3 # sdboot-manage writes no entry for linux-cachyos-eac
    set -g _RY_KERNELS $_owed; return $_rc
end
function _preset_void --argument-names kn --description "_kernel_hooks_owed and _syu_cmd sub: Print a kernel's mkinitcpio preset if it counts as none: an empty one left by a full disk or a power cut, or one whose PRESETS name no image. mkinitcpio -P skips it and exits 0, and the pacman hooks write a preset only where there is none"
    set -l _pf "/etc/mkinitcpio.d/$kn.preset"; set -l _su false; test -r "$_pf"; or set _su true # one this user cannot read or see: read it as root
    _as $_su test -f "$_pf" 2>/dev/null; and _as $_su awk '/^[^#]*PRESETS=/ { p = 1 } /^[^#]*(_(image|uki)=|(\.|source)[[:space:]])/ { i = 1 } END { exit NR && (!p || i) }' "$_pf" 2>/dev/null; and echo "$_pf" # one that sources a file can have either from there: no verdict, nor on one without PRESETS
end
function _db_lck_held --description "_syu_cmd, _db_locked_err, _ip_warn_unfinished, _mki_lock_refused, and _idf_boot_crit_banner sub: True when a program holds pacman's db.lck open, or when a killed or refused find leaves that unknown"
    test -f /var/lib/pacman/db.lck; or return 1
    set -l _fd (sudo -n find /proc -mindepth 2 -maxdepth 3 ! -path '*/fd*' -prune -o -lname '*/db.lck' -print 2>/dev/null) # libalpm keeps it open until it unlocks, in pacman, Shelly, and PackageKit alike; root searches /proc itself: hidepid= hides its processes from this user's globs
    test $status -gt 1; or set -q _fd[1]; or not sudo -n true 2>/dev/null
end
function _hand_sudo --description "The sudo to type before pacman or sdboot-manage gen: with LC_ALL=C.UTF-8 in a multibyte locale that is not UTF-8, which grep -P refuses; there sdboot-manage gen, and autogen in a kernel's pacman hooks, delete the boot entries, find no kernel, and write none"
    command grep -qP x </dev/null 2>/dev/null; test $status -eq 2; and echo "sudo LC_ALL=C.UTF-8"; or echo sudo
end
function _syu_cmd --description "_ry_validate_mkinitcpio_modules, _db_locked_err, and _idf_boot_crit_banner sub: The pacman -Syu to type, naming the packages of argv, _kernel_hooks_owed's and _ip_note_replaced's, and the -U for those no repository has; what a killed pacman left in its way and a preset that builds nothing are cleared first, by steps that can be typed again if pacman then fails, and a package manager still at work is waited for; _RY_GEN_MKD installs a lost boot loader or makes a lost \$BOOT/loader/entries first, _RY_GEN_LDR writes a lost loader.conf after the named packages"
    set -g _RY_GEN_MKD; set -g _RY_GEN_LDR; set -l _pre; set -l _post
    if test "$_RY_ESP_FALLBACK" != true # ESP fallback: its mount comes first
        set -l _bb (_resolve_boot_path); test -n "$_bb"; or set _bb /boot
        sudo -n test -d "$_bb/loader/entries" 2>/dev/null; or not sudo -n true 2>/dev/null; or set -g _RY_GEN_MKD "sudo mkdir -p "(string escape -- "$_bb/loader/entries") # sdboot-manage gen, and autogen in a kernel's pacman hooks, stop without it
        sudo -n test -f "$_bb/loader/loader.conf" 2>/dev/null; or not sudo -n true 2>/dev/null; or set -g _RY_GEN_LDR "$_RY_SELF --install-file /boot/loader/loader.conf" # and without loader.conf: this writes it, then rebuilds the entries
    end
    test "$_RY_ESP_FALLBACK" != true; and _boot_loader_gone; and set -g _RY_GEN_MKD "sudo bootctl install" # makes that directory, too
    set -q _RY_GEN_MKD[1]; and set _pre $_RY_GEN_MKD '&&'; set -q argv[1]; and set -q _RY_GEN_LDR[1]; and set _post '&&' $_RY_GEN_LDR # no package named: the full re-run writes loader.conf
    set -l _rm (for _kn in $argv; _preset_void "$_kn"; end); set -l _left; set -l _ow; set -l _held "(once no package manager holds /var/lib/pacman/db.lck)"
    if not _db_lck_held
        set _held; test -f /var/lib/pacman/db.lck; and set -p _rm /var/lib/pacman/db.lck # SIGTERM or SIGKILL: no unlock
        set -q argv[1]; and set -q _RY_KERNEL_CUT[1]; and set _left sudo touch (string escape -- $_RY_KERNEL_CUT)"/{desc,files}" '&&'; and set _ow --overwrite "'/usr/lib/modules/*'" # pacman takes it for installed, but refuses an entry without these two, and with empty ones knows none of its files; an entry that is there names the kernel in the next run, too
    end
    set -q _rm[1]; and set -p _left sudo rm -f (string escape -- $_rm) '&&'
    set -l _qm; set -q argv[1]; and command -q pacman; and set _qm (_pac_read pacman -Qmq -- $argv 2>&1) (for _db in /var/lib/pacman/sync/*.db; test -s "$_db"; or echo "$_db: empty"; end); string match -q -- '*: *' $_qm; and set _qm # the names no repository has: for one of them -Syu refuses all; with a warning or error, as for a database not downloaded, or an empty database, as a full disk leaves it, the list proves nothing
    set -l _syu; set -l _u; for _kn in $argv; contains -- "$_kn" $_qm; and set -a _u (string escape -- "$_kn"); or set -a _syu (string escape -- "$_kn"); end
    set -l _do; if set -q _syu[1]; or not set -q _u[1]; set _do (string join ' ' -- (_hand_sudo) pacman -Syu $_ow $_syu); end
    if set -q _u[1]; set -a _do (string join ' ' -- (_hand_sudo) pacman -U $_ow "with the package file of" (string join ' and ' -- $_u))", which no repository has" $_post[2..]; set _post; end # the rebuild that loader.conf brings comes after the last kernel
    string join ' ' -- $_pre $_left (string join ', then ' -- $_do) $_post $_held
end
function _db_locked_err --description "_install_preflight and _ry_do_install_file sub: ERR for pacman's lock; a pacman that died holding it can have left a kernel that does not boot"
    _err "pacman database is locked (/var/lib/pacman/db.lck) — another pacman may be running, or it is a stale lock from a crashed run"
    set -l _ko; _db_lck_held; or test (_pbs_check_kernels (_resolve_boot_path)) = 0; or set _ko (_kernel_hooks_owed)
    if set -q _ko[1]; _err_cont "  Before any reboot, reinstall the kernel, so that its pacman hooks run: "(_syu_cmd $_ko)" — then run the same command again"; else; _err_cont "  Remove the lock file manually if no package manager is running"; end
    set --erase -g _RY_BOOT_CRIT_PENDING # _pbs_check_kernels set it: with the advice out, exit 3 owes no banner
end
function _trees_unowned --description "_ry_validate_mkinitcpio_modules sub: The module trees of argv that no package owns and that name an installed kernel or none: of a half-written kernel, whose file list is empty, or left behind by its upgrade"
    for _kv in $argv
        set -l _pb "/usr/lib/modules/$_kv/pkgbase"; set -l _kn; test -s "$_pb" -a -r "$_pb"; and read -l _kn <"$_pb"
        test -n "$_kn"; and not contains -- "$_kn" $_RY_KERNELS; and continue # of a kernel that is gone
        command -q pacman; and string match -q -- 'error: No package owns *' (_pac_read pacman -Qo -- "$_pb" 2>&1); and echo "$_kv"
    end
end
function _ry_validate_mkinitcpio_modules --description "Validate mkinitcpio MODULES entries against every installed kernel"
    if not command -q modinfo; _warn_loud_cont "  mkinitcpio MODULES: modinfo not found — module presence not verified"; _log "MKINITCPIO_MODULES_SKIP: modinfo absent"; return 0; end # the dependency gate counted it
    set -l _kvers; set -l _iq /var/lib/pacman/local/*-*-*; set _iq (string match -rg -- '/([^/]+)-[^-/]+-[^-/]+\z' $_iq) # mkinitcpio -P builds the installed kernels, not the running one
    for _pb in /usr/lib/modules/*/pkgbase
        test -f "$_pb" -a -r "$_pb"; and read -l _kn <"$_pb"; and set -q _iq[1]; and not contains -- "$_kn" $_iq; and sudo -n test ! -e "/etc/mkinitcpio.d/$_kn.preset" 2>/dev/null; and continue # nor a tree that a kernel left behind: no package, and no preset to build it from; this user may not see the preset, and a lapse is no verdict
        set -a _kvers (command basename -- (command dirname -- "$_pb"))
    end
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
            set -l _ko (_kernel_hooks_owed); set -l _left; set -q _kvers[1]; or set -q _RY_KERNEL_CUT[1]; and set _left (_trees_unowned $_miss) # with no tree to judge, only a half-written kernel excuses the running one
            for _pe in $_RY_KERNEL_CUT # pacman knows no file of this kernel: a tree without an owner can be its own, which mkinitcpio -P builds from
                set -l _kn (string replace -r -- '^.*/(.+)-[^-]+-[^-]+$' '$1' "$_pe"); contains -- "$_kn" $_ko; or set -a _ko "$_kn"
                test "$MODE" = install; and test -e "$_pe/desc" -a -e "$_pe/files"; or set _left # only a full run installs it again, and pacman refuses to while either file is missing
            end
            set -l _cmd; set -q _ko[1]; and set _cmd (_syu_cmd $_ko); string match -q -- '* pacman -U *' "$_cmd"; and set _left # nor does it install one again that no repository has
            if set -q _left[1]; and begin; not set -q _ko[1]; or test "$MODE" = install -a -n "$_RY_KERNEL_CUT"; end # the boot check judges what the Packages phase made of a half-written kernel; any other unfinished one it would refuse
                set -l _why "nothing is built from it"; set -q _ko[1]; and set _why "the Packages phase installs a half-written kernel again"; _warn_loud "Module amdgpu not found for $_left: no package owns this module tree — $_why"
                set _miss (for _kv in $_miss; contains -- "$_kv" $_left; or echo "$_kv"; end); set -q _miss[1]; or continue
            end
            _err "Required module not found: amdgpu for $_miss (gfx1151 KMS depends on it) — refusing to deploy"; set _errors (math $_errors + 1)
            set -q _ko[1]; and _err_cont "  Before any reboot, reinstall the kernel, so that its pacman hooks run: $_cmd — then run the same command again" # without modules.dep.bin modinfo finds no module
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
    string match -qr '^COUNTRY=[A-Z][A-Z][[:space:]]*$' -- $argv[2..-1]; or begin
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
function _rvc_dispatch --argument-names dst --description "_ry_validate_configs and _ry_do_install_file sub: Validate single embedded content by format family"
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

# ── ATOMIC FILE INSTALL: RENDER → SYMLINK CHECK → CHMOD → MV -T; BYTES + MODE/OWNER REPAIR ──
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
                    _err "Content generator assertion failed (output count mismatch): $dst — malformed entries: "(string escape -- $_RY_SYSCTL_BAD_ENTRIES | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' | string join -- ', ')
                else
                    _err "Content generator assertion failed (output count mismatch): $dst"
                end
            case $EXIT_GEN_ENVD
                if set -q _RY_ENVD_BAD_ENTRIES; and test (count $_RY_ENVD_BAD_ENTRIES) -gt 0
                    _err "Content generator assertion failed (output count mismatch): $dst — malformed entries: "(string escape -- $_RY_ENVD_BAD_ENTRIES | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' | string join -- ', ')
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
        set -l _tee_msg ""; test -n "$_tee_err"; and test -s "$_tee_err"; and set _tee_msg " tee_err="(_sudo_said (command cat -- "$_tee_err") | string trim --)[1]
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
function _ry_mode_drift --argument-names dst use_sudo perms --description "Emit the current mode when it differs from the managed contract, else nothing (rc 2: unread)"
    test "$use_sudo" = true; and string match -q '/boot/*' -- "$dst"; and return 1 # vfat synthesizes modes from mount options; a user file is not on the ESP
    _is_symlink "$dst" $use_sudo; set -l _ln $status; test "$_ln" -eq 0; and return 1; test "$_ln" -eq 1; or return 2 # a link: its own mode is moot; a lapsed probe: no verdict
    set -l _cur (_as $use_sudo stat -c '%a' -- "$dst" 2>/dev/null | string trim --); test -z "$_cur"; and return 2
    test "$_cur" = (string replace -r '^0+(?=.)' '' -- "$perms"); and return 1
    printf '%s' (string pad -w 4 -c 0 -- "$_cur") # 0644 form, as the contract
end
function _ry_owner_drift --argument-names dst --description "Emit a system dst's owner when it is not root:root, else nothing (rc 2: unread)"
    string match -q '/boot/*' -- "$dst"; and return 1 # vfat synthesizes owners from mount options
    _is_symlink "$dst" true; set -l _ln $status; test "$_ln" -eq 0; and return 1; test "$_ln" -eq 1; or return 2 # a link: its owner is moot; a lapsed probe: no verdict
    set -l _ow (sudo -n stat -c '%U:%G' -- "$dst" 2>/dev/null | string trim --); test -n "$_ow"; or return 2; test "$_ow" != root:root; or return 1
    printf '%s' "$_ow"
end
function _ry_mode_repair --argument-names dst use_sudo perms --description "_ry_install_file sub: Restore the managed mode and root owner after content-unchanged drift"
    set -l cur (_ry_mode_drift "$dst" "$use_sudo" "$perms"); set -l _mr $status # read before any chown: it clears setuid/setgid
    set -l _ow; set -l _or 1; if test "$use_sudo" = true; set _ow (_ry_owner_drift "$dst"); set _or $status; end
    if contains -- 2 $_mr $_or # an unchanged --install-file may run no later sudo step that names the lapse
        set -l _un "mode or owner"; test "$_mr" -eq 2; or set _un owner; test "$_or" -eq 2; or set _un mode
        set -l _why "stat failed"; set -l _lw "stat failed"; test "$use_sudo" = true; and not sudo -n true 2>/dev/null; and set _why "sudo cache lapsed"; and set _lw "sudo lapse"
        _warn "  $dst: $_un not checked ($_why)"; _log "MODE_DRIFT_UNPROBED: dst=$dst ($_lw: $_un unread)"
    end
    if test -n "$_ow"
        if _run sudo -n chown -h root:root -- "$dst"
            _warn "  $dst: owner $_ow repaired to root:root (content unchanged)"; _log "OWNER_DRIFT_REPAIRED: dst=$dst from=$_ow"
        else
            set -l _why "chown failed"; set -l _key OWNER_DRIFT_REPAIR_FAIL
            set -l _nr (_run_norun); and begin; set _why "chown not run ($_nr[1])"; set _key OWNER_DRIFT_REPAIR_$_nr[2]; end
            set -g _RY_FILE_WARNED true; _warn_loud "  $dst: owner $_ow is not root:root and $_why — repair by hand"; _log "$_key: dst=$dst from=$_ow"
        end
    end
    test -z "$cur"; and return 0
    set -l _owed_pre (_pending_apply_load); string match -q '*/resolved.conf.d/*' -- "$dst"; and string match -qr -- '[0-3]$' "$cur"; and _pending_apply_save "$dst" # systemd-resolved does not run as root: it could not read the file, so its restart is owed, before the chmod: a signal after it keeps it
    set -l _sp; test "$use_sudo" = true; and set _sp sudo -n
    if _run $_sp chmod -- $perms "$dst"
        _warn "  $dst: mode $cur repaired to $perms (content unchanged)"; _log "MODE_DRIFT_REPAIRED: dst=$dst from=$cur to=$perms"
    else
        set -l _why "chmod failed"; set -l _key MODE_DRIFT_REPAIR_FAIL
        set -l _nr (_run_norun); and begin; set _why "chmod not run ($_nr[1])"; set _key MODE_DRIFT_REPAIR_$_nr[2]; end
        set -g _RY_FILE_WARNED true; _warn_loud "  $dst: mode $cur differs from $perms and $_why — repair by hand"; _log "$_key: dst=$dst from=$cur to=$perms"
        contains -- "$dst" $_owed_pre; or _pending_apply_drop "$dst" # still unreadable: a restart would not help
    end
end
function _awf_finalize_mv --argument-names dst tmpfile use_sudo perms --description "_atomic_write_file sub: Run chmod + sudo cache check + flush + atomic mv + directory flush"
    set -l _sp; test "$use_sudo" = true; and set _sp sudo -n
    if not _run $_sp chmod -- $perms "$tmpfile"
        set -l _why ""; set -l _nr (_run_norun); and set _why " — $_nr[1]" # it never ran
        _fail "→ $dst (chmod failed$_why)"; return 1
    end
    if test "$use_sudo" = true; and not sudo -n true 2>/dev/null; _fail "→ $dst (sudo cache lapsed before the atomic move — aborting)"; return 1; end
    if not _run $_sp sync -- "$tmpfile" # the bytes on disk before the rename names them: vfat ($BOOT) keeps no journal
        set -l _why ""; set -l _nr (_run_norun); and set _why " — $_nr[1]" # it never ran
        _fail "→ $dst (flush before the atomic move failed$_why)"; return 1
    end
    if not _run $_sp mv -T -- "$tmpfile" "$dst"
        set -l _why ""; set -l _nr (_run_norun); and set _why " — $_nr[1]" # it never ran
        _fail "→ $dst (atomic move failed$_why)"; return 1
    end
    set -g _RY_ABSENT_NEW # landed: its .ry.absent marker stands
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
function _awf_probe --argument-names use_sudo op path --description "_awf_make_backup, _awf_mark_absent, and _awf_postwrite_verify_restore sub: test(1) argv[2..] on a backup copy (rc 0 yes, 1 no, 2 no verdict)"
    if test -x (path dirname -- "$path"); test $argv[2..]; return $status; end # fish's own test where this user can search the directory, as always in backups/: no sudo to be refused, and no process to kill
    _as $use_sudo test ! \( $argv[2..] \) 2>/dev/null; and return 1 # only a test that ran says no: a refused sudo exits 1, too
    _as $use_sudo test $argv[2..] 2>/dev/null; and return 0; return 2 # refused or killed
end
function _awf_mark_absent --argument-names dst use_sudo --description "_awf_make_backup sub: Record once that dst did not exist before ry-install first wrote it"
    set -l _bak (_ry_bak_path "$dst"); set -l _base (string replace -r -- (string escape --style=regex -- "$_RY_BACKUP_SUFFIX")'$' '' "$_bak"); set -l _un
    test -d "$_RY_BACKUP_DIR"; or command mkdir -m 0700 -- "$_RY_BACKUP_DIR" 2>/dev/null; or _log "BACKUP_DIR_MKDIR_FAIL: $_RY_BACKUP_DIR"
    for _c in "$_bak" "$_base.ry.orig" "$_base.ry.absent" "$dst$_RY_BACKUP_SUFFIX" "$dst.ry.orig" # a copy: the file existed before; the marker: recorded already
        _awf_probe $use_sudo -e "$_c"; set -l _p $status; test "$_p" -eq 0; and return 0; test "$_p" -eq 2; and set _un "$_c"
    end
    set -l _how failed; set -l _if ""; set -q _un[1]; and set _how "not made (the probe of $_un gave no answer)"; and set _if "unless that copy exists, "
    if not set -q _un[1]; and set -g _RY_ABSENT_NEW "$dst"; and command touch -- "$_base.ry.absent" 2>/dev/null
        _run sync -- "$_base.ry.absent" "$_RY_BACKUP_DIR"; or _log "FSYNC_DIR_FAIL: $_base.ry.absent" # on disk before the file it marks: once that is there, no later run marks it
        _log "BACKUP_ABSENT_MARKED: $dst did not exist before ry-install → $_base.ry.absent"
    else
        set -g _RY_FILE_WARNED true; _warn_loud "  $dst: .ry.absent marker $_how — $_if""a later rewrite's .ry.orig holds ry-install's own content, so treat $dst as marked on uninstall"; _log "BACKUP_ABSENT_FAIL: $_base.ry.absent" # loud: install pins QUIET
    end
end
function _awf_unmark_absent --description "_atomic_write_file and _dc_sweep_tmpfiles sub: Remove the .ry.absent marker made for a write that never landed: a file the user makes there later is an original"
    for _d in $_RY_ABSENT_NEW
        test -f "$_d"; and continue # there after all: a signal can end sudo or the run right behind the move
        test -x (path dirname -- "$_d"); or begin; sudo -n test -f "$_d" 2>/dev/null; and continue; end # only root can look there; no answer: a file that landed has left the list
        for _try in 1 2 3 4 5; command rm -f -- (string replace -r -- (string escape --style=regex -- "$_RY_BACKUP_SUFFIX")'$' .ry.absent (_ry_bak_path "$_d")) 2>/dev/null; test $status -lt 128; and break; end # a signal-killed rm is redone
    end
    set -g _RY_ABSENT_NEW
end
function _awf_older_copy --argument-names dst use_sudo --description "_awf_make_backup sub: Echo a usable older copy of dst, or its .ry.absent marker (rc 1: none confirmed)"
    set -l _base (string replace -r -- (string escape --style=regex -- "$_RY_BACKUP_SUFFIX")'$' '' (_ry_bak_path "$dst"))
    for _c in "$_base$_RY_BACKUP_SUFFIX" "$_base.ry.orig" "$dst$_RY_BACKUP_SUFFIX" "$dst.ry.orig"; _awf_probe $use_sudo -f "$_c" -a -s "$_c" -a ! -L "$_c"; and echo "$_c"; and return 0; end
    _awf_probe $use_sudo -f "$_base.ry.absent" -a ! -L "$_base.ry.absent"; and echo "$_base.ry.absent"
end
function _awf_make_backup --argument-names dst use_sudo --description "_atomic_write_file and _fstab_atomic_replace sub: Create the .ry.bak copy before overwrite, and the write-once .ry.orig copy or .ry.absent marker (rc 1: no copy made or confirmed — keep dst)"
    set -l _bak (_ry_bak_path "$dst"); set -g _RY_BACKUP_LAST "" # the .ry.bak this call wrote: restore trusts only that one
    if test "$use_sudo" = true
        sudo -n test ! -f "$dst" 2>/dev/null; and begin; _awf_mark_absent "$dst" $use_sudo; return 0; end # absent: nothing to back up, but the uninstall must know; a refused or killed sudo never says so: it leaves it to the copy, which says why it failed
    else
        test -f "$dst"; or begin; _awf_mark_absent "$dst" $use_sudo; return 0; end
    end
    if _is_symlink "$_bak" $use_sudo # a symlink at the backup path is no copy: drop it, or it passes for one when the copy fails
        _as $use_sudo rm -f -- "$_bak" 2>/dev/null; and _log "BACKUP_SYMLINK_REMOVED: $_bak"
    end
    test -d "$_RY_BACKUP_DIR"; or command mkdir -m 0700 -- "$_RY_BACKUP_DIR" 2>/dev/null; or _log "BACKUP_DIR_MKDIR_FAIL: $_RY_BACKUP_DIR" # made on first use: no early exit has one to remove
    set -l _orig (string replace -r -- (string escape --style=regex -- "$_RY_BACKUP_SUFFIX")'$' .ry.orig "$_bak"); set -l _keep_bak false; set -l _seed failed # write-once: the oldest copy there is, the one the uninstall restores
    set -l _had false; set -l _un # _un: a copy with no verdict
    for _c in "$_orig" (string replace -r -- '\.ry\.orig$' .ry.absent "$_orig"); _awf_probe $use_sudo -e "$_c"; set -l _p $status; test "$_p" -eq 0; and set _had true; test "$_p" -eq 2; and set _un "$_c"; end # a marked file had no original
    if test "$_had" = false
        set -l _from "$dst"
        for _c in "$_bak" "$dst$_RY_BACKUP_SUFFIX" "$dst.ry.orig" # newest to oldest, the oldest wins: .ry.bak, and the copies beside the file from before 7.174.0 and 7.176.0
            _awf_probe $use_sudo -f "$_c" -a -s "$_c" -a ! -L "$_c"; set -l _p $status; test "$_p" -eq 0; and set _from "$_c"; test "$_p" -eq 2; and set _un "$_c" # an empty copy never seeds it
        end
        if set -q _un[1] # it may be the oldest copy
            set _seed "not made (the probe of $_un gave no answer)"; _log "BACKUP_ORIG_UNPROBED: $_un (the next rewrite retries)"
            contains -- "$_from" "$dst" "$_bak"; and _awf_probe $use_sudo -f "$_bak" -a -s "$_bak" -a ! -L "$_bak"; and set _keep_bak true # no older copy found: .ry.bak, if it can seed it, is the retry's source
        else if _awf_copy_whole $use_sudo "$_from" "$_orig"
            _log "BACKUP_ORIG_CREATED: $_from → $_orig"
        else
            set -l _key BACKUP_ORIG_FAIL; set -l _nr (_run_norun); and begin; set _seed "not run ($_nr[1])"; set _key BACKUP_ORIG_$_nr[2]; end
            _log "$_key: $_from → $_orig (the next rewrite retries)"
            test "$_from" = "$_bak"; and set _keep_bak true # the retry's source: rewriting that .ry.bak now would lose the oldest copy
        end
    end
    if test "$_keep_bak" = true
        set -g _RY_FILE_WARNED true; _warn_loud "  $dst: .ry.orig copy from $_bak $_seed — that .ry.bak, the oldest copy found, is kept for the retry, so this rewrite has no .ry.bak of the current file"; _log "BACKUP_KEPT: $_bak (.ry.orig seed $_seed; the next rewrite retries)" # loud: install pins QUIET
    else if _awf_copy_whole $use_sudo "$dst" "$_bak"
        _log "BACKUP_CREATED: $dst → $_bak"; set -g _RY_BACKUP_LAST "$_bak"
    else
        set -l _why failed; set -l _key BACKUP_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key BACKUP_$_nr[2]; end
        set -l _old (_awf_older_copy "$dst" $use_sudo); or begin # dst is the only copy of its content: keep it
            _err_loud "  $dst: not rewritten — backup to $_bak $_why, and no older copy is confirmed"; _log "$_key: $dst → $_bak" # loud: install pins QUIET
            _err_loud_cont "  Clear the cause first, or save the file yourself: sudo cp -p -- "(string join ' ' -- (string escape -- "$dst" "$_bak"))" — then run the same command again"; _log "BACKUP_HELD: $dst (no recovery copy made or confirmed; the file stays as it is)"; return 1
        end
        set -g _RY_FILE_WARNED true; _warn_loud "  $dst: backup to $_bak $_why — proceeding, as an earlier copy or marker stands: $_old"; _log "$_key: $dst → $_bak (stands: $_old)" # loud: install pins QUIET
    end
    return 0
end
function _awf_postwrite_verify_restore --argument-names dst use_sudo --description "_atomic_write_file sub: Re-read installed bytes vs expected; restore .ry.bak on mismatch"
    set -l _bak (_ry_bak_path "$dst"); set -l _expected (_ry_content_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _gen_ps $pipestatus
    if test "$_gen_ps[1]" -ne 0; set -g _RY_FILE_WARNED true; _warn_loud "  $dst: post-write verify skipped (content generator re-run rc=$_gen_ps[1])"; _log "POSTWRITE_VERIFY_SKIP: dst=$dst reason=gen_rerun rc=$_gen_ps[1]"; return 0; end
    set -l _actual (_installed_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _ib_ps $pipestatus
    if test "$_ib_ps[1]" -eq 2; set -g _RY_FILE_WARNED true; _warn_loud "  $dst: post-write verify skipped (sudo cache lapsed during the read-back)"; _log "POSTWRITE_VERIFY_SKIP: dst=$dst reason=read_lapse rc=2"; return 0; end # rc 1, unreadable with sudo valid: fails below
    test "$_expected" = "$_actual"; and _installed_size_is "$dst" "$_expected"; and return 0 # size: fish strings stop at NUL
    if test "$_expected" = "$_actual"; and test "$use_sudo" = true; and not sudo -n true 2>/dev/null # text equal, size unprobed: no verdict
        set -g _RY_FILE_WARNED true; _warn_loud "  $dst: post-write verify skipped (sudo cache lapsed during the size probe)"; _log "POSTWRITE_VERIFY_SKIP: dst=$dst reason=size_lapse"; return 0
    end
    test "$MODE" = install; and begin; set -g _RY_BOOT_TAINTED true; _boot_refuse_mark; end # pending before any [FAIL]: each one forks
    set -l _why content; set -l _szk ""; set -l _fm "mismatch — installed bytes differ from expected"; test "$_ib_ps[1]" -eq 1; and set _why unreadable; and set _fm "failed — the installed file cannot be read back"
    _fail "→ $dst (post-write verification $_fm)"; test "$MODE" = install-file; and _err_cont "  Do not reboot or upgrade the kernel until you have read $dst back as intended" # no banner follows: a full run ends in one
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
        _awf_probe true -f "$_bak"; and set _has_bak true; sudo -n true 2>/dev/null; test $status -eq 1; and set _has_bak lapsed # seen without sudo, but not put back without it
    else
        test -f "$_bak"; and set _has_bak true
    end
    if test "$_has_bak" = lapsed; _err_cont "  $dst: restore not run (sudo cache lapsed) — restore by hand: sudo cp -- "(string join ' ' -- (string escape -- "$_bak" "$dst")); _log "POSTWRITE_RESTORE_LAPSE: dst=$dst bak=$_bak"; return 1; end # the mismatch FAIL counted
    if test "$_has_bak" = false; _err_cont "  $dst: no backup from this run ($_bak) to restore"; _log "POSTWRITE_RESTORE_NOBAK: dst=$dst"; return 1; end # the mismatch FAIL counted
    set -l _spr; test "$use_sudo" = true; and set _spr sudo -n
    set -l _rt (_mktemp_try $use_sudo -p (command dirname -- "$dst") .ry-install.$fish_pid.XXXXXX); _track_tmpfile "$_rt" # dst's dir: the mv is a rename
    if test -n "$_rt"; and _run $_spr cp -p -T --remove-destination -- "$_bak" "$_rt"; and _run $_spr sync -- "$_rt"; and _run $_spr mv -T -- "$_rt" "$dst"
        _untrack_tmpfile "$_rt"; _run $_spr sync -- (command dirname -- "$dst"); or _log "FSYNC_DIR_FAIL: $dst"; _warn "  $dst: restored from $_bak after verification failure"; _log "POSTWRITE_RESTORE_OK: dst=$dst"
    else
        set -l _how FAILED; set -l _key POSTWRITE_RESTORE_FAIL; set -l _mk ""; set -l _nr
        if test -n "$_rt"; set _nr (_run_norun); else; set _mk "$_RY_SUDO_ERR"; _sudo_refused try; and set _nr "sudo cache lapsed" LAPSE; end # the cp, the sync, or the mv, else the mktemp
        set -q _nr[1]; and begin; set _how "not run ($_nr[1])"; set _key POSTWRITE_RESTORE_$_nr[2]; set _mk ""; end
        _rm_tmp "$_rt" $use_sudo; _err_cont "  $dst: restore from $_bak $_how$_mk — file may be inconsistent"; _log "$_key: dst=$dst$_mk" # the mismatch FAIL counted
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
                _fail "  $dst: nft -c not run (no capture directory) — refusing to deploy (live ruleset and installed file unchanged)"
                _log "NFT_PREVALIDATE_NORUN: $dst rc=$_nc_rc"; return 1
            end
            if contains -- "$_nc_rc" 124 137 # timeout(1) or a kill: no verdict on the ruleset
                _fail "  $dst: nft -c timed out or was killed (rc=$_nc_rc) — refusing to deploy (live ruleset and installed file unchanged)"
                _log "NFT_PREVALIDATE_TIMEOUT: $dst rc=$_nc_rc"; return 1
            end
            if test "$_nc_rc" -ne 0
                if test "$use_sudo" = true; and _sudo_refused # sudo refused nft -c: no verdict
                    _fail "  $dst: nft -c not run (sudo cache lapsed) — refusing to deploy (live ruleset and installed file unchanged)"
                    _log "NFT_PREVALIDATE_LAPSE: $dst rc=$_nc_rc"; return 1
                end
                set -l _gk (_nft_kmods_gone)
                if test -n "$_gk" # environment, not the ruleset: still fail-closed
                    _fail "  $dst: nft -c failed — running kernel $_gk has no module tree (/usr/lib/modules/$_gk/kernel gone: upgraded since boot), so netfilter modules cannot load; refusing to deploy (live ruleset and installed file unchanged)"
                    test "$MODE" = install-file; and _info "  Next: reboot into the new kernel, then re-run $_RY_SELF --install-file /etc/nftables.conf" # full install: the summary hint
                    _log "NFT_PREVALIDATE_ENV_FAIL: $dst kernel=$_gk modules=absent"; set -g _RY_NFT_KMODS_GONE "$_gk"; return 1
                end
                _fail "  $dst: rendered ruleset failed nft -c — refusing to deploy (live ruleset and installed file unchanged)"; _log "NFT_PREVALIDATE_FAIL: $dst"; return 1
            end
            _log "NFT_PREVALIDATE_OK: $dst"
    end
    return 0
end

# ── ATOMIC FILE INSTALL: PUBLIC ENTRY (_ry_install_file → MKDIR 0755 → _atomic_write_file) ──
function _atomic_write_file --argument-names dst perms use_sudo --description "Atomic file write; rc 0 ok, rc 1 any failure"
    set -l dst_dir (command dirname -- "$dst"); set -l _is_bt false; contains -- "$dst" $_RY_BACKUP_TARGETS; and set _is_bt true
    set -l tmpfile (_mktemp_try $use_sudo -p "$dst_dir" .ry-install.$fish_pid.XXXXXX) # PID-scoped: the exit sweep finds an untracked one
    if test -z "$tmpfile"
        set -l _why ""; set -l _mk "$_RY_SUDO_ERR"; _sudo_refused try; and begin; set _why " — sudo cache lapsed"; set _mk ""; end; _fail "→ $dst (mktemp failed$_why)$_mk"; return 1 # sudo refused it
    end
    _track_tmpfile "$tmpfile"
    if not _awf_render_to_tmp "$dst" "$tmpfile" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end
    if not _awf_symlink_check "$dst" "$tmpfile" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end
    if not _awf_content_prevalidate "$dst" "$tmpfile" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end
    if test "$_is_bt" = true; and not _awf_make_backup "$dst" $use_sudo; _rm_tmp "$tmpfile" $use_sudo; return 1; end # back up after render+symlink-probe; held: dst stays as it is
    set -l _owed_pre (_pending_apply_load); _pending_apply_save "$dst" # owed before the bytes land: a signal after the move keeps it
    _awf_finalize_mv "$dst" "$tmpfile" $use_sudo "$perms"; set -l _fin_rc $status
    if test "$_fin_rc" -ne 0; _rm_tmp "$tmpfile" $use_sudo; _awf_unmark_absent; contains -- "$dst" $_owed_pre $_RY_DEPLOY_CHANGED_DSTS; or _pending_apply_drop "$dst"; return $_fin_rc; end # never landed: owes nothing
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
    if not _ry_mkdir_0755 "$use_sudo" "$dir"; set -l _why ""; set -l _nr (_run_norun); and set _why " ($_nr[1])"; _fail "Cannot create directory: $dir$_why"; return 1; end
    set -l perms 0644; test "$use_sudo" = false; and set perms 0600
    set -l _new_bytes (_ry_content_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _gen_rc $pipestatus[1]
    if test "$_gen_rc" -eq 0
        set -l _cur_bytes (_installed_bytes "$dst" | string collect --no-trim-newlines --allow-empty); set -l _read_rc $pipestatus[1]
        _is_symlink "$dst" $use_sudo; and set _read_rc -1; and _log "SYMLINK_DST: dst=$dst target="(_as $use_sudo readlink -- "$dst" 2>/dev/null | string collect --allow-empty)" — replacing symlink with a regular file" # the target stays; no other record says where the link led
        if test "$_read_rc" -eq 0; and test "$_new_bytes" = "$_cur_bytes"; and _installed_size_is "$dst" "$_new_bytes" # size: fish strings stop at NUL
            set -l _tag ""; set -q _RY_DEPLOY_TAG; and test -n "$_RY_DEPLOY_TAG"; and set _tag " [$_RY_DEPLOY_TAG]"
            set -g _RY_DEPLOY_IDEMPOTENT_COUNT (math $_RY_DEPLOY_IDEMPOTENT_COUNT + 1); _ry_mode_repair "$dst" "$use_sudo" "$perms"
            _ok "→ $dst (unchanged)$_tag"; return 0
        end
        test "$_read_rc" -eq 2; and _log "SKIP_PROBE_LAPSE: dst=$dst — re-deploying"
    end
    _atomic_write_file "$dst" "$perms" "$use_sudo"; set -l _aw_rc $status
    test "$_aw_rc" -eq 0; and set -g _RY_DEPLOY_CHANGED_COUNT (math $_RY_DEPLOY_CHANGED_COUNT + 1); and set -ga _RY_DEPLOY_CHANGED_DSTS "$dst"; return $_aw_rc
end

# ── MISC HELPERS: WI-FI ROUTE + UNITS AT BOOT + USER BUS + USER UNITS ──
function _is_wifi_active_route --description "True when a default route or this SSH session runs, or may run, over Wi-Fi (rc 2: a path went unread)"
    command -q ip; or return 2
    set -l _ifs; set -l _unread false; set -l _afs -4; test -e /proc/net/if_inet6; and set -a _afs -6 # absent under ipv6.disable=1
    for _af in $_afs # each family by itself: a wired IPv4 default must not hide a Wi-Fi one of IPv6
        set -l _rt (command ip -o $_af route show default 2>/dev/null | string match -r -- '^default\b.*\sdev\s.*')
        if not set -q _rt[1] # it may live in a non-main table; this listing holds the main one too, so its exit code is the verdict
            set _rt (command ip -o $_af route show default table all 2>/dev/null | string match -r -- '^default\b.*\sdev\s.*'); test "$pipestatus[1]" -eq 0; or set _unread true
        end
        set -a _ifs (string match -arg -- '\sdev\s+(\S+)' "$_rt[1]") # -o puts a multipath route's nexthops on its line: each names a device
    end
    set -l _ssh (string split -n -- ' ' "$SSH_CONNECTION") # the client's address and port, then this host's
    if set -q _ssh[3] # the way back to the client, and the link that holds the session's own address: neither has to be the default route's
        for _q in "route get $_ssh[1]" "address show to $_ssh[3]"
            set -l _l (string match -rg -- '%(.+)$' "$_q"; or command ip -o (string split -- ' ' "$_q") 2>/dev/null | string match -rg -- '^(?:\d+:\s+|.*?\sdev\s+)(\S+)') # a link-local address names its link
            set -q _l[1]; and set -a _ifs $_l[1]; or set _unread true
        end
    end
    for _if in $_ifs
        test -d "/sys/class/net/$_if/wireless"; and return 0
        test "$_if" = lo; or test -e "/sys/class/net/$_if/device"; and continue # a tunnel's local end, or other hardware
        for _phy in /sys/class/net/*/wireless # a virtual link (VPN, bridge, VLAN): any wireless interface that is up can carry it
            set -l _state (command cat -- (string replace -r -- 'wireless$' operstate "$_phy") 2>/dev/null | string trim --); test "$_state" = up; and return 0
        end
    end
    test "$_unread" = true; and return 2; return 1
end
function _nm_restart_held --description "Emit why a NetworkManager restart waits, then its log reason (rc 1: nothing holds it)"
    _is_wifi_active_route; set -l _rc $status; test "$_rc" -eq 1; and return 1
    if test "$_rc" -eq 0; printf '%s\n' "Wi-Fi is, or may be under, the active route" wifi_active_route; else; printf '%s\n' "the active route could not be read, and it may run over Wi-Fi" route_unread; end; return 0
end
function _again --description "Words for a retry: after --install-file never the bare command, which is the full install"; test "$MODE" = install-file; and echo "re-run the same --install-file"; or echo re-run; end
function _applies_at_boot --argument-names unit --description "Emit 'applies at next boot' for the config of an enabled unit, with an 'if' when systemctl gives no state or only a --runtime mask; for any other, say that it is not applied at boot and why (rc 1)"
    set -l _en; command -q systemctl; and set _en (command systemctl is-enabled -- "$unit" 2>/dev/null | string trim --)
    if test -z "$_en"; echo "applies at next boot if $unit is enabled"; return 0; end # a failed query is no verdict
    if test "$_en" = masked-runtime; echo "applies at next boot if $unit is enabled (masked until then: sudo systemctl unmask --runtime $unit)"; return 0; end # that mask lives in /run and hides the enable state
    if test "$_en" = enabled; echo "applies at next boot"; return 0; end
    set -l _fi ""; test "$MODE" = install-file; and test "$_en" = disabled; and contains -- "$unit" $EXPECTED_SERVICES; and set _fi "; by hand: sudo systemctl enable $unit" # a full run has already tried
    echo "is not applied at boot ($unit is $_en$_fi)"; return 1
end
function _has_user_bus_active --description "True when a user bus socket exists or the user systemd manager answers"
    set -q XDG_RUNTIME_DIR; and test -S "$XDG_RUNTIME_DIR/bus"; and return 0
    test -S "/run/user/$_MY_UID/bus"; and set -gx XDG_RUNTIME_DIR "/run/user/$_MY_UID"; and return 0 # su and env -i leave it unset, or another user's: systemctl --user and pactl find their sockets by it
    set -l _user_state (command timeout --foreground --kill-after=1 5 systemctl --user is-system-running 2>/dev/null | string trim --); test -n "$_user_state"; and test "$_user_state" != offline; and return 0 # a hung manager costs 5 s, not sd-bus's 90 s
    return 1
end
function _has_user_unit --argument-names unit --description "True when the user manager has the unit; rc 1: it has none (try-restart exits 5), 2: it gives no answer, 3: masked (try-restart leaves it as it is, yet can exit 0)"
    switch (command timeout --foreground --kill-after=1 5 systemctl --user show --value --property=LoadState -- "$unit" 2>/dev/null | string trim -- | string collect --allow-empty)[1] # list-unit-files prints nothing for both an absent unit and no answer; a hung manager costs 5 s, not sd-bus's 90 s
        case not-found; return 1
        case ''; return 2
        case masked; return 3
    end
    return 0
end
function _has_powerdevil --description "_has_user_unit for plasma-powerdevil.service"; _has_user_unit plasma-powerdevil.service; end
function _has_wireplumber --description "_has_user_unit for wireplumber.service"; _has_user_unit wireplumber.service; end

# ── INSTALL PHASE 1: PREFLIGHT ──
function _ip_bail_prep --description "_install_preflight sub: Bail prep: clear _RY_LOUD_ERR, mark progress skip"; set --erase _RY_LOUD_ERR; set -g _PROG_FINALIZED_SKIP true; end
function _install_preflight --description "Run all preflight checks before installation"
    _progress Preflight
    set -g _RY_LOUD_ERR true; set -l _chks _sudo_ready _ry_check_deps _ry_check_disk_space; set -l _chk_labels "Preflight: sudo credential cache" "Preflight: dependency check" "Preflight: disk space"; set -l _i 1
    if test (count $_chk_labels) -ne (count $_chks); _err_loud "BUG: _chk_labels size drift (got "(count $_chk_labels)" expected "(count $_chks)")"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    for _chk in $_chks
        set -l _w0 $VERIFY_WARN # a gate that warns and passes records WARN
        if $_chk; set -l _r PASS; set -l _e ok; test "$VERIFY_WARN" -gt "$_w0"; and begin; set _r WARN; set _e "see [WARN] above"; end; _phase_record $_chk_labels[$_i] $_r "$_e"; set _i (math $_i + 1); continue; end # _i advances past a passed gate only
        _phase_record $_chk_labels[$_i] FAIL "see [ERR] above"; _ip_bail_prep; return $EXIT_PREFLIGHT
    end
    set -l _bp (_resolve_boot_path) # ESP gates before -Syu or Configuration writes under /boot
    if test -z "$_bp"; _phase_record "Preflight: ESP" FAIL "cannot resolve \$BOOT"; _err "Cannot resolve \$BOOT path — refusing to install"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    _esp_layout_ok "$_bp"; set -l _lo $status; if test "$_lo" -ne 0; set -l _c "$_RY_ESP_LAYOUT (need /boot)"; test "$_lo" -eq 2; and set _c "not checked (sudo cache lapsed)"; _phase_record "Preflight: ESP" FAIL "$_c"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    if not _sdboot_fallback_vfat_ok; _phase_record "Preflight: ESP" FAIL "fallback /boot not vfat (fstype=$_RY_SDBOOT_REFUSE_FS)"; _ip_bail_prep; return $EXIT_PREFLIGHT; end
    _phase_record "Preflight: ESP" PASS "$_bp"; set -g _RY_BOOT_CONFS (_boot_confs "$_bp") # before -Syu: a kernel's pacman hook deletes them too
    if test -f /var/lib/pacman/db.lck # a locked db fails -Syu anyway; stop before anything is deployed
        _phase_record "Preflight: pacman lock" FAIL "/var/lib/pacman/db.lck present"
        _db_locked_err; _ip_warn_unfinished $PKGS_ADD $EXPECTED_VULKAN_PKGS; _ip_bail_prep; return $EXIT_PREFLIGHT # now: reinstalling the kernel, as advised, completes a transaction, and no later run would name them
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
    if not _ry_validate_configs; _phase_record "Preflight: config validation" FAIL "see [ERR] above, JSONL log"; _err_cont "Configuration validation failed — aborting"; _ip_warn_unfinished $PKGS_ADD $EXPECTED_VULKAN_PKGS; _ip_bail_prep; return $EXIT_PREFLIGHT; end # the same advice, once the lock is gone; the reason of a wrong format is in the log alone
    set -l _r PASS; set -l _e ""; test "$VERIFY_WARN" -gt "$_w0"; and set _r WARN; and set _e "; see [WARN] above"
    _phase_record "Preflight: config validation" $_r "$_RY_MANAGED_FILE_COUNT/$_RY_MANAGED_FILE_COUNT destinations$_e"; set --erase _RY_LOUD_ERR; return 0
end

# ── MKINITCPIO.CONF: SNAPSHOT + REVERT (CP + CMP BYTE-EXACT) ──
function _mr_fail --argument-names step what --description "_mkinitcpio_revert, _mr_copy_cmp_verify, and _mr_chmod_chown_mv sub: ERR + log a failed or sudo-refused revert step"
    set -l _how "failed at $step"; set -l _key MKINITCPIO_REVERT_FAIL; set -l _f " failed"
    _sudo_refused try; and begin; set _how "not run at $step ("(_sudo_why)")"; set _key MKINITCPIO_REVERT_LAPSE; set _f ""; end # sudo refused it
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
    if not _sudo_try mv -T -- "$_mki_tmp" /etc/mkinitcpio.conf; _mr_fail "atomic move" mv; return 1; end
    _sudo_try sync -- /etc; or _log "FSYNC_DIR_FAIL: /etc/mkinitcpio.conf" # the rename itself on disk
    return 0
end
function _mkinitcpio_revert --argument-names backup_file --description "Restore /etc/mkinitcpio.conf from backup path (pacman -Syu rollback)"
    if test -z "$backup_file"; _err "  /etc/mkinitcpio.conf revert: empty backup_file path"; _log "MKINITCPIO_REVERT_FAIL: empty path"; return 1; end
    if sudo -n test ! -f "$backup_file" 2>/dev/null # as _awf_make_backup: only a test that ran says so; a refused or killed sudo leaves it to the copy
        _err "  /etc/mkinitcpio.conf revert failed at probe — backup file missing: $backup_file"; _log "MKINITCPIO_REVERT_FAIL: backup file missing $backup_file"; return 1
    end
    if command -q cmp; and sudo -n cmp -s -- "$backup_file" /etc/mkinitcpio.conf 2>/dev/null; _log "MKINITCPIO_REVERT_NOOP: /etc/mkinitcpio.conf already matches $backup_file"; return 0; end # the seed never landed: no rewrite, no restored WARN
    set -l _mki_tmp (_mktemp_try true -p /etc .ry-install.$fish_pid.mki.XXXXXX) # tmpfile in dst parent: same-FS mv -T atomic
    _track_tmpfile "$_mki_tmp"
    if test -z "$_mki_tmp"; _mr_fail mktemp mktemp; return 1; end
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
    if sudo -n test ! -f /etc/mkinitcpio.conf 2>/dev/null # as _awf_make_backup: only a test that ran says so; a refused or killed sudo leaves it to the copy
        _log "MKINITCPIO_SNAPSHOT_SKIP: /etc/mkinitcpio.conf absent (no rollback copy; a failed -Syu keeps the seeded conf)"; return 0
    end
    set -g _RY_MKI_SNAP_TRY true # a signal from here may strand an untracked snapshot: swept
    sudo -n install -d -m 0700 -o root -g root /run/ry-install 2>/dev/null
    set -l _snap (_mktemp_try true -p /run/ry-install ry-install.mki-snap.$fish_pid.XXXXXX) # PID-scoped: the exit sweep finds an untracked one
    if test -z "$_snap"
        set -l _why "mktemp failed"; set -l _key MKINITCPIO_SNAPSHOT_FAIL
        _sudo_refused try; and begin; set _why "sudo cache lapsed"; set _key MKINITCPIO_SNAPSHOT_LAPSE; end # sudo refused it
        _warn_loud "  mkinitcpio.conf snapshot skipped: $_why (rollback will be unavailable: a failed -Syu keeps the new file)"; _log "$_key: mktemp$_RY_SUDO_ERR"; return 0
    end
    _track_tmpfile "$_snap"
    if not _sudo_try cp -- /etc/mkinitcpio.conf "$_snap"
        set -l _why "cp failed"; set -l _key MKINITCPIO_SNAPSHOT_FAIL
        _sudo_refused try; and begin; set _why "sudo cache lapsed"; set _key MKINITCPIO_SNAPSHOT_LAPSE; end # sudo refused it
        _rm_tmp "$_snap" true; _warn_loud "  mkinitcpio.conf snapshot skipped: $_why (rollback will be unavailable: a failed -Syu keeps the new file)"; _log "$_key: cp$_RY_SUDO_ERR"; return 0
    end
    set -g _RY_MKI_BACKUP_FILE "$_snap"; set -g _RY_MKI_HAD_ORIG true # revert chmods --reference=destination
    _log "MKINITCPIO_SNAPSHOT_OK: $_snap"
end
function _ip_snapshot_settle --description "_install_packages sub: Keep the mkinitcpio.conf snapshot after a failed revert, else drop it"
    if test -n "$_RY_MKI_BACKUP_FILE"; and test "$_RY_MKI_REVERT_FAILED" = true # failed revert: keep snapshot (tmpfs, lost on reboot)
        _untrack_tmpfile "$_RY_MKI_BACKUP_FILE"
        set -l _key MKINITCPIO_SNAPSHOT_PRESERVED; set -l _snap "  mkinitcpio.conf snapshot preserved (until reboot): $_RY_MKI_BACKUP_FILE — restore it before any mkinitcpio -P: sudo cp -- $_RY_MKI_BACKUP_FILE /etc/mkinitcpio.conf"
        set -l _else (_mki_snapshot_gone); and begin; set _key MKINITCPIO_SNAPSHOT_GONE; set _snap "  mkinitcpio.conf snapshot is gone: $_RY_MKI_BACKUP_FILE — $_else"; end
        _warn_loud_cont "$_snap"; _log "$_key: $_RY_MKI_BACKUP_FILE (revert failed)" # loud: install pins QUIET; the revert ERR counted
    else if test -n "$_RY_MKI_BACKUP_FILE"
        set -l _snap "$_RY_MKI_BACKUP_FILE"; set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false # reset before the rm: no stale restore hint
        _rm_tmp "$_snap" true
    end
    set -g _RY_MKI_BACKUP_FILE ""; set -g _RY_MKI_HAD_ORIG false # reset, not erased: no universal surfaces
    sudo -n rmdir /run/ry-install 2>/dev/null # reclaim empty snapshot dir
end

# ── INSTALL PHASE 2: PACKAGES (CONFLICT HOLDS + SWAP + REPAIR + RESULT PREDICATES + SEED REVERT) ──
function _ip_conflict_held --description "_ip_pacman_invoke and _ip_note_replaced sub: Members missing by name that conflict either way with installed packages"
    set -l _have (_pac_read pacman -Qq 2>/dev/null); or return # names: pacman -Q NAME falls back to a provider; unread, an installed member would pass for a missing one
    set -l _theirs (_pac_read pacman -Qi 2>/dev/null | string match -rg -- '^Conflicts With\s*:\s*(.*\S)' | string split -n -- ' ' | string replace -r -- '[<>=].*$' '' | string match -v -- None)
    for _p in $argv
        contains -- "$_p" $_have; and continue # by name: -Syu upgrades it in place
        set -l _si (_pac_read pacman -Si -- "$_p" 2>/dev/null); set -l _hit false
        for _n in $_p (string match -rg -- '^Provides\s*:\s*(.*\S)' $_si | string split -n -- ' ' | string replace -r -- '[<>=].*$' '')
            contains -- "$_n" $_theirs; and set _hit true # an installed package declares it: a -git or -bin build
        end
        for _c in (string match -rg -- '^Conflicts With\s*:\s*(.*\S)' $_si | string split -n -- ' ' | string match -v -- None)
            test "$_hit" = true; and break
            _pac_read pacman -T -- "$_c" >/dev/null 2>&1; and set _hit true # rc 0: an installed package is or provides it
        end
        test "$_hit" = true; and printf '%s\n' "$_p"
    end
end
function _ip_conflict_dep_held --description "_ip_syu_pass sub: Missing members pulling a package that -Syu reported in conflict"
    set -l _in (string match -rg -- '^:: (\S+) and (\S+) are in conflict' $_RY_RUN_OUT_CAP $_RY_RUN_ERR_CAP) # name, or name-ver-rel: an incoming package leads, of two incoming ones the one that declares the conflict
    set -q _in[1]; or return 0
    set -l _have (_pac_read pacman -Qq 2>/dev/null); set -l _held false
    for _n in $_in[1..2] # the second name only when no member pulls the first: members of both sides would take the conflict into the swap
        for _p in $argv
            contains -- "$_p" $_have; and continue # by name: -Syu upgrades it in place
            for _t in (_pac_read pacman -Sp --needed --print-format '%n' -- "$_p" 2>/dev/null) # print-only: no lock, no conflict check
                string match -qr -- '^'(string escape --style=regex -- "$_t")'(-[^-]+-[^-]+)?$' "$_n"; or continue
                _log "PKG_CONFLICT_DEP_HELD: $_p (its transaction pulls $_t, which -Syu reported in conflict)"; printf '%s\n' "$_p"; set _held true; break
            end
        end
        test "$_held" = true; and return 0
    end
end
function _ip_conflict_lost --description "_ip_conflict_swap sub: Repository packages a refused swap would leave a dependency without (argv: targets and installed names)"
    set -l _seen $argv
    for _d in (string match -rg -- "^:: (?:removing \S+ breaks|unable to satisfy) dependency '([^'<>=]+)[^']*' required by " $_RY_RUN_OUT_CAP)
        contains -- "$_d" $_seen; and continue; set -a _seen "$_d" # named already, or the very package the swap removes
        _pac_read pacman -Si -- "$_d" >/dev/null 2>&1; and printf '%s\n' "$_d" # by that name: a virtual one names no package
    end
end
function _ip_conflict_swap --description "_ip_pacman_invoke sub: Install held packages alone; pacman removes what they conflict with"
    set -l _pre (_pac_read pacman -Qq 2>/dev/null) # the swap's removals: names gone afterwards
    set -g _RY_PKG_SWAP_ADD; set -g _RY_PKG_SWAP_BY; set -l _all $argv; set -l _sr 1; set -g _RY_PKG_INFLIGHT true # an interrupted transaction skips its hooks: banner on teardown
    for _n in 1 2 3 4 5 # every re-pass names one more package, or finishes a pass a signal cut short: bounded
        _run sudo -n LC_ALL=C.UTF-8 pacman -S --needed --noconfirm --ask=4 -- $_all; set _sr $status # --ask=4 answers yes to 'Remove X?'; --noconfirm alone says N; _ip_warn_unfinished knows the command in pacman's log
        if _pacman_cut_short $_sr
            set _sr 1; set -g _RY_BOOT_CRIT_PENDING true; set -g _RY_PKG_SWAP_HOOK_ERR "pacman interrupted" # its hooks: owed until Boot's rebuild
            _warn_loud "pacman was interrupted during the conflict swap — re-running it"; continue
        end
        test "$_sr" -eq 0; and break
        set -l _add (_ip_conflict_lost $_all $_pre); set -q _add[1]; or break
        set -ga _RY_PKG_SWAP_ADD $_add; set -a _all $_add
        _warn_loud "pacman refused the conflict swap: other packages need $_add, which the replaced one provides — re-running with $_add named too" # loud: the refused pass's errors are on screen
    end
    if test "$_sr" -eq 0
        _pacman_hook_errors "the conflict swap" _RY_PKG_SWAP_HOOK_ERR PKG_HOOK_ERROR # pending first: no gap
    else
        _taint; _ip_note_unwritten; _ip_note_replaced # pending before any [ERR]: each one forks
    end
    set --erase -g _RY_PKG_INFLIGHT; set -l _post (_pac_read pacman -Qq 2>/dev/null); set -l _gone (for _p in $_pre; contains -- "$_p" $_post; or echo $_p; end)
    set -l _rm "removed "(string join -- ', ' $_gone); set -q _gone[1]; or set _rm "nothing removed"
    set -q _pre[1]; and set -q _post[1]; or set _rm "removals unknown (pacman -Qq failed)" # an empty list must not read as all removed
    if test "$_sr" -eq 0; _ok "Conflict swap: $_all installed; $_rm"; _log "PKG_CONFLICT_SWAP_OK: $_all ($_rm)"; set -g _RY_PKG_SWAP_EV "$_rm"; return 0; end
    set -l _how failed; set -l _key PKG_CONFLICT_SWAP_FAIL; set -l _ev failed; set -l _nr (_run_norun); and begin; set _how "not run ($_nr[1])"; set _ev "not run ($_nr[3])"; set _key PKG_CONFLICT_SWAP_$_nr[2]; end
    set -l _w "$_all"; test "$_rm" = "nothing removed"; or begin; set _w "$_all ($_rm)"; set -g _RY_PKG_SWAP_EV "$_ev; $_rm"; end # its commit can fail past the removal
    set -l _by (string match -rg -- "^:: removing \S+ breaks dependency '.*' required by (\S+)" $_RY_RUN_OUT_CAP | command sort -u); set -q _by[1]; and set -g _RY_PKG_SWAP_BY "remove or replace what needs the replaced package ($_by), then " # until then pacman refuses the command as well
    _err "Conflict swap $_how: $_w — by hand: $_RY_PKG_SWAP_BY"(_hand_sudo)" pacman -Syu $_all, answering y to the removal"; _log "$_key: $_w"; set -ga _RY_PKG_FAIL_EV "conflict swap $_ev"; return 1 # QUIET hides the ERR: the -Syu row names it
end
function _ip_note_unwritten --description "_ip_syu_pass and _ip_conflict_swap sub: Note the packages whose files the failed pass could not all write; pacman records them as installed all the same"
    for _p in (string match -rg -- '^error: problem occurred while \S+ (\S+)$' $_RY_RUN_ERR_CAP); contains -- "$_p" $_RY_PKG_UNWRITTEN; or set -ga _RY_PKG_UNWRITTEN "$_p"; end
end
function _ip_notice --description "_ip_syu_pass and _ip_note_replaced sub: Show the update notice in the output of CachyOS's pacman (argv), which prints it once and asks whether to go on: --noconfirm has said yes"
    for _l in (string match -rg -- '(?s)(?:^|\n)(Update notice: .*?)\n:: ' (string join \n -- $argv | string collect --allow-empty)); _warn_loud_cont "$_l"; end
end
function _ip_note_replaced --description "_ip_syu_pass, _ip_conflict_swap, and _dc_settle sub: Note what a pass cut short or failed left out and no list names, for the next pass and the command to type: pacman removes a replaced package first, and a later -Syu no longer knows its successor"
    set -l _read (for _f in (_tmp_dir)/ry-run.$fish_pid.*/std*; test -f "$_f" -a -O "$_f"; and string match -- '*' <"$_f"; end); _ip_notice $_read; set -l _o $_RY_RUN_OUT_CAP $_RY_RUN_ERR_CAP $_read # the files: of a pass that a signal ended together with this run, before _run read them
    set -l _ask (string match -- ':: Replace *' $_o); set -q _ask[1]; or set -q _RY_PKG_SWAP_ADD[1]; or return 0
    set -l _have (_pac_read pacman -Qq 2>/dev/null); set -l _drop (string match -rg -- "^warning: removing '(\S+)-[^-]+-[^-]+' from target list " $_o) # of two successors in conflict pacman takes one
    for _l in $_ask
        set -l _r (string match -rg -- '^:: Replace (\S+) with [^/\s]+/(\S+)\? ' "$_l"); or continue # the old name, the new one
        contains -- "$_r[1]" $_have; or contains -- "$_r[2]" $_have $_drop $_RY_PKG_ALL $_RY_PKG_OWED; and continue # not removed yet: the next pass asks again
        _log "PKG_OWED: $_r[2] (left out by a pass that was cut short or failed, after it had removed $_r[1])"; set -ga _RY_PKG_OWED "$_r[2]"
    end
    for _p in $_RY_PKG_SWAP_ADD; contains -- "$_p" $_have $_RY_PKG_OWED; or _ip_conflict_held "$_p" | string match -q -- "$_p"; or set -ga _RY_PKG_OWED "$_p"; end # a swap's addition, once the package that it conflicts with is gone
end
function _ip_warn_unfinished --description "_install_preflight and _ip_pacman_invoke sub: Name what is missing since a power cut, a kill, or a failure ended a pacman transaction: packages it had removed, with the replacements that -Syu no longer knows, and those that a conflict swap had named (argv: this run's targets)"
    _db_lck_held; and return 0 # a package manager is at work: its transaction goes on
    set -l _lf (_pac_read pacman-conf LogFile 2>/dev/null); set -l _old (begin; command cat -- "$_lf" 2>/dev/null; or sudo -n cat -- "$_lf" 2>/dev/null; end | command awk 'sub(/^\[[^]]*\] \[PACMAN\] Running /, "") { u = sub(/^.pacman -S --needed --noconfirm --ask=4 -- /, "") ? $0 : / (-[a-z]*R|--remove)/ }
sub(/^\[[^]]*\] \[ALPM\] /, "") { if (/^transaction started/) { o = u; u = 0 } else if (/^transaction completed/) split("", r); else if (/^removed /) { if (!o) r[$2] = substr($3, 2, length($3) - 2); n = split(o, q, /[ \']/); for (i = 1; i < n; i++) r[q[i]] } } END { for (p in r) print p "=" r[p] }' | command sort) # since the last one that completed, whoever ran it; pacman -R removes what is meant to go, and so does _ip_conflict_swap, whose targets can be missing instead
    set -q _old[1]; or return 0; set -l _have (_pac_read pacman -Qq 2>/dev/null); or return 0
    set _old (for _p in $_old; contains -- (string replace -r -- '=.*' '' "$_p") $_have; or echo $_p; end); set -q _old[1]; or return 0; set -l _gone; set -l _new
    for _l in (_pac_read pacman -Si 2>/dev/null | command awk -v o="$_old" 'function fits(v, b, m, c, x) { m = b; gsub(/[^<>=]/, "", m); sub(/^[<>=]+/, "", b); c = v " " b; if (m == "") return 1; if (c ~ /^ |[^[:alnum:] :.+_~^-]/) return 0; c = "vercmp " c; c | getline x; close(c); return index(m, x < 0 ? "<" : x > 0 ? ">" : "=") }
BEGIN { c = split(o, q); for (i = 1; i <= c; i++) { split(q[i], w, "="); q[i] = w[1]; O[w[1]] = w[2] } } /^Repository / { d = $3 } /^Name / { n = $3; if (n in O && !(n in D)) { D[n] = d; N[n] = n } }
/^Replaces / { for (i = 3; i <= NF; i++) { p = $i; sub(/[<>=].*/, "", p); if (p in O && (!(p in D) || D[p] == d) && fits(O[p], substr($i, length(p) + 1))) { D[p] = d; N[p] = (N[p] == p ? "" : N[p] " ") n } } } END { for (i = 1; i <= c; i++) print q[i], N[q[i]] }') # as alpm: the first repository that has a replacement for that version, by pacman's vercmp, or the package itself decides, a replacement first
        set -l _w (string split -n -- ' ' "$_l"); set -l _by; for _p in $_w[2..]; contains -- "$_p" $_have $argv $_by; or set -a _by "$_p"; end
        set -q _w[2]; and not set -q _by[1]; and continue # its replacement is there, or comes with this run
        set -l _is; set -q _by[1]; and test "$_by[1]" != "$_w[1]"; and set _is " (replaced by "(string join -- ', ' $_by)")"
        set -a _gone "$_w[1]$_is"; for _p in $_by; contains -- "$_p" $_new; or set -a _new "$_p"; end
    end
    set -q _gone[1]; or return 0
    set -l _do; set -q _new[1]; and set _do "; if you still want them, by hand after this run: "(_hand_sudo)" pacman -Syu --needed $_new"
    _warn_loud "A pacman transaction never completed and left these packages missing: "(string join -- ', ' $_gone)" — an upgrade may not bring them back$_do"
end
function _ip_unwritten --description "_ip_pacman_invoke sub: Installed repository packages that an earlier pacman recorded without writing all their files"
    set -l _lf (_pac_read pacman-conf LogFile 2>/dev/null); set -l _bad (begin; command cat -- "$_lf" 2>/dev/null; or sudo -n cat -- "$_lf" 2>/dev/null; end | command awk 'BEGIN { t = 1 } sub(/^\[[^]]*\] \[ALPM\] /, "") { if (/^transaction started/) t++; else if (/^error: problem occurred while /) b[$NF] = t; else if (/^(installed|reinstalled|upgraded|downgraded|removed) / && b[$2] != t) delete b[$2] } END { for (p in b) print p }') # its log's last word on each: the transaction that logs the error logs the package as installed too
    for _d in /var/lib/pacman/local/*-*-*
        _db_rec_cut "$_d"; or continue
        set -a _bad (string replace -r -- '^.*/(.+)-[^-]+-[^-]+$' '$1' "$_d")
    end
    set -l _have (_pac_read pacman -Qq 2>/dev/null)
    for _p in (printf '%s\n' $_bad | command sort -u); contains -- "$_p" $_have; and _pac_read pacman -Si -- "$_p" >/dev/null 2>&1; and printf '%s\n' "$_p"; end # no repository has a foreign one
end
function _ip_reinstall_src --argument-names nv --description "_ip_reinstall and _ip_run_and_verify sub: pacman operation and target that install 'name version' again, from the repository or pacman's cache (rc 1: neither has that version)"
    set -l _n (string split -- ' ' "$nv"); set -l _hit
    set -l _rv (_pac_read pacman -Si -- "$_n[1]" 2>/dev/null | string match -rg -- '^Version\s*:\s*(\S+)'); set -q _rv[1]; and test "$_rv[1]" = "$_n[2]"; and printf '%s\n' -S "$_n[1]"; and return 0 # another version: a partial upgrade, a downgrade, or against an IgnorePkg hold
    for _c in (_pac_read pacman-conf CacheDir 2>/dev/null | string trim -r -c / --)
        for _f in $_c/$_n[1]-*.pkg.tar*; string match -qr -- '/'(string escape --style=regex -- "$_n[1]-$_n[2]")'-[^-]+\.pkg\.tar(?:\.(?!sig$)[^.]+)?$' "$_f"; and set _hit "$_f"; end
    end
    set -q _hit[1]; and printf '%s\n' -U "$_hit"
end
function _ip_reinstall --description "_ip_pacman_invoke sub: Install the packages of _RY_PKG_UNWRITTEN again, each alone; those that fail stay in it"
    set -l _left; set -l _have (_pac_read pacman -Qq 2>/dev/null); or set _have $_RY_PKG_UNWRITTEN
    for _p in $_RY_PKG_UNWRITTEN
        if not contains -- "$_p" $_have; _log "PKG_REINSTALL_SKIP: $_p (no longer installed)"; continue; end # replaced since, as by the swap; by name: pacman -Q NAME falls back to a provider
        set -l _nv (_pac_read pacman -Q -- "$_p" 2>/dev/null)
        set -l _src (_ip_reinstall_src "$_nv"); or begin; _log "PKG_REINSTALL_SKIP: $_nv (neither the repositories nor pacman's cache have this version)"; set -a _left "$_p"; continue; end
        set -g _RY_PKG_INFLIGHT true # an interrupted transaction skips its hooks: banner on teardown
        _run sudo -n LC_ALL=C.UTF-8 pacman $_src[1] --noconfirm --overwrite '*' -- $_src[2]; set -l _rc $status # --needed would skip it; its database entry may lack the files that are there
        if test "$_rc" -eq 0; and not _pacman_cut_short $_rc
            _ok "Reinstalled: $_nv"; _log "PKG_REINSTALL_OK: $_nv"; set -ga _RY_PKG_REINSTALLED "$_p"; _pacman_hook_errors "the reinstall of $_p" _RY_PKG_HOOK_ERR PKG_HOOK_ERROR
        else
            _pacman_nocommit $_rc; or set -g _RY_BOOT_CRIT_PENDING true # cut short past prepare: hooks owed until Boot's rebuild
            set -l _key PKG_REINSTALL_FAIL; set -l _nr (_run_norun); and set _key PKG_REINSTALL_$_nr[2]; _log "$_key: $_nv"; set -a _left "$_p"
        end
    end
    set -g _RY_PKG_UNWRITTEN $_left; set --erase -g _RY_PKG_INFLIGHT
end
function _pacman_hook_errors --argument-names what flag key --description "Flag an rc-0 pacman run that logged errors: WARN, JSONL key, and in flag the row's words (pacman hook error, or pacman error when no hook or scriptlet logged one)"
    set -l _hits (string match -r -- '^error: .*|^==> ERROR: .*' $_RY_RUN_ERR_CAP $_RY_RUN_OUT_CAP | string match -rv -- '^error: failed retrieving file ') # alpm: a failed hook is an error line, rc 0; mirror fallback is not
    set -q _hits[1]; or return 0
    set -l _fail 'command (?:failed|terminated) |call to waitpid failed |unable to (?:run hook|write to pipe|read from pipe) |could not (?:create pipe|fork a new process) ' # alpm on a hook, a scriptlet, or ldconfig that failed or never started
    set -l _skip 'could not (?:create temp directory|copy tempfile to |extract \.INSTALL )|could not stat file .*\.hook: |error while reading hook |hook .* line \d+: |Missing .* in hook: ' # and on a scriptlet or hook file it could not read or set up
    set -l _hook (string match -r -- "^(?:==> ERROR: |error: (?:$_fail|$_skip)).*" $_RY_RUN_ERR_CAP) (string match -r -- '^error: .*|^==> ERROR: .*' $_RY_RUN_OUT_CAP) # stdout carries what hooks and scriptlets print, never pacman's own errors
    set -l _w "pacman hook error"; set -l _k "hook or scriptlet errors"
    set -q _hook[1]; or begin; set _hook $_hits; set _w "pacman error"; set _k errors; set key (string replace -- _HOOK '' $key); end # PKG_ERROR, PKG_REMOVE_ERROR
    test "$_w" = "pacman error"; and test -n "$$flag"; or set -g $flag $_w # a skipped or failed hook leads: it can leave the initramfs incomplete
    set -l _lost (string match -- 'error: output may be lost (*' $_hits) # _run's own line: counted there, and what it lost can be a hook's error
    test "$_w" = "pacman hook error"; or set -q _lost[1]; and set -g _RY_BOOT_CRIT_PENDING true # it may be the initramfs's: owed until Boot's rebuild
    test (count $_hits) -gt (count $_lost); and _warn "pacman reported $_k during $what: $_hook[1]"; _log "$key: $what: "(string join -- ' | ' $_hits)
end
function _pacman_cut_short --argument-names rc --description "True when a signal to pacman alone cut its transaction short: it exits 0, its later packages and post-transaction hooks skipped"
    test "$rc" -eq 0; and string match -qr -- '^(?:Interrupt|Hangup) signal received$' $_RY_RUN_ERR_CAP; or return 1
    string match -q -- ':: Running post-transaction hooks*' $_RY_RUN_OUT_CAP; and return 1 # it came while they ran: nothing was skipped
    _log "PKG_INTERRUPTED: pacman exited 0 after a signal cut its transaction short (later packages and post-transaction hooks skipped)"; return 0
end
function _pacman_nocommit --argument-names rc --description "True when a failed pacman run committed nothing: it never ran, or no package changed"
    test "$rc" -eq "$EXIT_RUN_TMPFAIL"; and return 0 # _run made no capture dir: pacman never ran
    set -q _RY_RUN_ERR_CAP[1]; or return 1 # silent: a timeout or kill may have cut a commit short
    if not string match -qrv -- '^sudo: ' (_sudo_said $_RY_RUN_ERR_CAP); and not set -q _RY_RUN_OUT_CAP[1]; return 0; end # sudo's lines alone: it refused, pacman never ran
    if string match -qr -- '^(?:Interrupt|Hangup) signal received$' $_RY_RUN_ERR_CAP; and not string match -qr -- '^:: (?:Running pre-transaction hooks|Processing package changes)' $_RY_RUN_OUT_CAP; return 0; end # a signal ended it at once, as while it downloads: no hook ran, no package changed
    set -l _pre 'failed to (init|prepare) transaction|failed to synchronize all databases|target not found: |required key missing from keyring|\'/.*\': ' # before alpm commits; the last: a package file -U cannot load
    set -l _chk 'failed to retrieve some files|download library error|invalid url for server|error invoking external downloader|failed to initialize download|no servers configured for repository|package missing required signature|invalid or corrupted package|could not find or read package|cannot open package file|permission denied|libarchive error|conflicting files|not enough free disk space|failed to run transaction hooks' # each stops alpm before it changes a package: a failed download (curl error, DNS, XferCommand) ends before the first one
    string match -qr -- "^error: ($_pre|failed to commit transaction \\(($_chk))" $_RY_RUN_ERR_CAP
end
function _ip_seed_revert --description "_ip_pacman_invoke and _install_packages sub: Restore the pre-seed mkinitcpio.conf"
    test "$_RY_MKI_HAD_ORIG" = true; and test -n "$_RY_MKI_BACKUP_FILE"; or return 0
    if not _mkinitcpio_revert "$_RY_MKI_BACKUP_FILE"; set -g _RY_MKI_REVERT_FAILED true; _boot_refuse_mark; _err_cont "mkinitcpio.conf revert failed — boot state may be inconsistent; aborting"; else; set -g _RY_MKI_REVERTED true; end # reverted: phase 3 must not re-deploy over the rollback
end

# ── INSTALL PHASE 2: PACKAGES (PACMAN -Syu PASSES + -Syyu RETRY) ──
function _ip_syu_pass --description "_ip_pacman_invoke sub: Run -Syu; again while a failure names a conflict a missing member pulls, or a signal cut the pass short"
    for _n in (command seq (math (count $_RY_PKG_ALL) + 5)) # every re-pass holds at least one more member, or finishes a pass a signal cut short: bounded
        set -l _tx (for _p in $_RY_PKG_ALL; contains -- "$_p" $_RY_PKG_HELD; or echo $_p; end) # this pass's members
        set -g _RY_PKG_INFLIGHT true # an interrupted transaction skips its hooks: banner on teardown
        _run sudo -n LC_ALL=C.UTF-8 pacman $argv -- $_tx $_RY_PKG_OWED; set -l _pr $status # C.UTF-8: English for the echo filter, UTF-8 paths still extract
        _ip_notice $_RY_RUN_OUT_CAP
        if _pacman_cut_short $_pr # its rc 0 is no pass: later packages may be left out
            set -g _RY_PKG_PAST_PREPARE true; _ip_note_replaced; _warn_loud "pacman was interrupted during $argv[1] — re-running it" # loud: install pins QUIET
            set argv (string replace -- -Syyu -Syu $argv); continue # a re-pass need not re-download the dbs
        end
        if test "$_pr" -eq 0
            set -q _RY_PKG_PAST_PREPARE; and set -g _RY_BOOT_CRIT_PENDING true # a failed pass's skipped hooks: owed until Boot's rebuild passes
            _pacman_hook_errors "pacman -Syu" _RY_PKG_HOOK_ERR PKG_HOOK_ERROR; set --erase -g _RY_PKG_INFLIGHT; return 0 # pending first: no gap
        end
        if _pacman_nocommit $_pr # alpm committed nothing
            set -q _RY_PKG_PAST_PREPARE; or set --erase -g _RY_PKG_INFLIGHT # an earlier pass past prepare keeps the mark
        else
            set -g _RY_PKG_PAST_PREPARE true; _ip_note_unwritten; _ip_note_replaced # failed past prepare: its hooks may not have run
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
        _err_cont "  Skipping package install — remove the lock file manually if no package manager is running"
        set -ga _RY_PKG_FAIL_EV "pacman database locked"; _ip_seed_revert; return 1 # nothing installed: the seed must not outlive it
    end
    _ip_warn_unfinished $argv # first: a transaction of this run that completes would hide it
    _info "System upgrade proceeding unattended — review archlinux.org/news and cachyos.org/blog post-install"
    set -g _RY_PKG_REINSTALLED; set -g _RY_PKG_UNWRITTEN (_ip_unwritten)
    if set -q _RY_PKG_UNWRITTEN[1]; _log "PKG_UNWRITTEN: $_RY_PKG_UNWRITTEN (installed without all their files, by pacman's log or database)"; _ip_reinstall; end # before -Syu, which finds the files of an empty entry in its way
    set -l _have (_pac_read pacman -Qq 2>/dev/null); or begin; _taint; _err "pacman -Qq failed — -Syu not run, as the installed packages are unknown"; set -ga _RY_PKG_FAIL_EV "-Syu not run (pacman -Qq failed)"; _ip_seed_revert; return 1; end # unread: every member would pass for a missing one
    set -g _RY_PKG_ALL (for _p in $argv; contains -- "$_p" $_have; or echo $_p; end) # targets: missing by name only: naming an installed one overrides IgnorePkg and downgrades a newer local build
    set -g _RY_PKG_OWED; set -g _RY_PKG_DEP_HELD; set -g _RY_PKG_HELD (_ip_conflict_held $argv) # held: --noconfirm answers N to 'Remove X?', aborting all of -Syu
    set -q _RY_PKG_HELD[1]; and _log "PKG_CONFLICT_HELD: $_RY_PKG_HELD (an installed package conflicts; installed after -Syu)"
    set -l _q_pre (_pac_read pacman -Q 2>/dev/null | command sha256sum 2>/dev/null | string match -rg -- '^(\S+)'); test "$pipestatus[1]" -eq 0; or set _q_pre "" # name+version fingerprint; empty pre/post = fail-open true
    if not _ip_syu_pass $_pacman_first
        if _sudo_refused # sudo refused the pass: a retry would be refused too
            _taint; set --erase -g _RY_PKG_INFLIGHT; _err "Package installation not run ("(_sudo_why)") — no -Syyu retry"; set -ga _RY_PKG_FAIL_EV "-Syu not run (sudo)"
            _ip_seed_revert; return 1
        end
        set -l _first failed; set -q _RY_RUN_NOCAP[1]; and not set -q _RY_PKG_PAST_PREPARE; and not set -q _RY_PKG_DEP_HELD[1]; and set _first "not run" # _run made no capture dir, and no earlier pass ran
        if test -f /var/lib/pacman/db.lck # a pass killed, or running on past its grace, keeps the lock: the retry could not take it
            set -l _how "$_first, and /var/lib/pacman/db.lck is held"; set -l _ev $_first
            set -q _RY_RUN_TIMED_OUT[1]; and set _how "hit its $_RY_RUN_TIMED_OUT s limit (RY_RUN_TIMEOUT) and still holds /var/lib/pacman/db.lck"; and set _ev "timed out"
            _taint; set --erase -g _RY_PKG_INFLIGHT; _err "pacman -Syu $_how — another pacman may be running, or the pass died holding it"
            _err_cont "  Skipping the -Syyu retry — remove the lock file manually if no package manager is running"
            set -ga _RY_PKG_FAIL_EV "-Syu $_ev (db locked)"; _ip_seed_revert; return 1
        end
        set -l _failed failed; set -q _RY_RUN_TIMED_OUT[1]; and set _failed "timed out at its $_RY_RUN_TIMED_OUT s limit (RY_RUN_TIMEOUT)"; test "$_first" = failed; or set _failed "not run (no capture directory)"
        _warn_loud_cont "Package installation $_failed — retrying with forced database re-sync (handles transient mirror staleness; will not resolve a conflict no missing member pulls — see JSONL log for the failed pass's output)..." # loud: install pins QUIET; the retry's outcome counts it once
        set -g _RY_PKG_HELD (_ip_conflict_held $argv); for _p in $_RY_PKG_DEP_HELD; contains -- "$_p" $_RY_PKG_HELD; or set -ga _RY_PKG_HELD "$_p"; end # -y refreshed the sync db: re-hold
        set -q _RY_PKG_HELD[1]; and _log "PKG_CONFLICT_HELD: $_RY_PKG_HELD (re-read for the -Syyu retry)"
        if not _ip_syu_pass $_pacman_retry
            _taint; set --erase -g _RY_PKG_INFLIGHT # pending before any [ERR]: each one forks
            if test -f /var/lib/pacman/db.lck
                set -l _how "became locked during install — aborting"; set -q _RY_RUN_TIMED_OUT[1]; and set _how "is still locked: the -Syyu retry hit its $_RY_RUN_TIMED_OUT s limit (RY_RUN_TIMEOUT) — remove the lock file manually if no package manager is running"
                _err "pacman database $_how"; set -ga _RY_PKG_FAIL_EV "pacman database locked mid-run"
            else if set -l _nr (_run_norun) # pacman never ran
                _err "Package installation $_first — -Syyu retry not run ($_nr[1])"; set -ga _RY_PKG_FAIL_EV "-Syu $_first; -Syyu not run ($_nr[3])"
            else
                set -l _how "failed after retry"; set -q _RY_RUN_TIMED_OUT[1]; and set _how "failed after retry — the -Syyu retry hit its $_RY_RUN_TIMED_OUT s limit (RY_RUN_TIMEOUT)"
                set -l _ev "-Syu and -Syyu retry failed"; test "$_first" = failed; or set _ev "-Syu $_first; -Syyu retry failed"
                _err "Package installation $_how"; set -ga _RY_PKG_FAIL_EV "$_ev"
            end
            _ip_seed_revert; return 1
        end
        _warn "Package installation passed on the -Syyu retry — first pass $_first (see JSONL log)" # the failed pass's one count
    end
    set -g _RY_MKI_HAD_ORIG false # -Syu passed: its hooks built from the seed, which stays
    set -g SYSTEM_UPGRADED true
    set -g _RY_PKG_OWED # nothing is left out any more; the swap may remove one again, for a member
    set -l _sw 0; if set -q _RY_PKG_HELD[1]; _ip_conflict_swap $_RY_PKG_HELD; and set -g _RY_PKG_SWAP_ADD; set _sw $status; end # same db as -Syu: no partial upgrade; once it has passed, what it added is not owed
    for _p in (_ip_unwritten); contains -- "$_p" $_RY_PKG_UNWRITTEN $_RY_PKG_REINSTALLED; or set -ga _RY_PKG_UNWRITTEN "$_p"; end # asked again with the fresh databases: a full disk leaves them unreadable, too, and then every package looks foreign
    set -q _RY_PKG_UNWRITTEN[1]; and _ip_reinstall
    set -l _q_post (_pac_read pacman -Q 2>/dev/null | command sha256sum 2>/dev/null | string match -rg -- '^(\S+)'); test "$pipestatus[1]" -eq 0; or set _q_post "" # a failed -Q still hashes: the digest of nothing
    if test -n "$_q_pre"; and test -n "$_q_post"; and test "$_q_pre" = "$_q_post"
        set -g SYSTEM_UPGRADED false; _log "PKG_STATE_UNCHANGED: pacman -Q fingerprint identical pre/post -Syu (no-op upgrade)"
    end
    return $_sw # a swap that failed late leaves no member missing
end

# ── INSTALL PHASE 2: PACKAGES (MARK EXPLICIT + VERIFY + ORCHESTRATOR) ──
function _mark_pkgs_add_explicit --description "Re-mark installed PKGS_ADD explicit so -Rns cannot orphan them"
    test "$_RY_ADD_EXPLICIT_OK" = true; and return 0 # -D idempotent: one success per run
    if test -f /var/lib/pacman/db.lck; set -g _RY_ADD_EXPLICIT_WHY "PKGS_ADD not confirmed explicit (db locked)"; _log "PKG_ASEXPLICIT_SKIP: pacman db locked"; return 1; end
    set -l _have (_pac_read pacman -Qq 2>/dev/null); or begin; set -g _RY_ADD_EXPLICIT_WHY "PKGS_ADD not confirmed explicit (-Qq failed)"; _log "PKG_ASEXPLICIT_SKIP: pacman -Qq failed"; return 1; end
    set -l _add_present (for _p in $PKGS_ADD; contains -- "$_p" $_have; and echo $_p; end) # by name: pacman -Q NAME falls back to a provider
    if not set -q _add_present[1]; _log "PKG_ASEXPLICIT_SKIP: no PKGS_ADD package found by pacman -Qq"; return 0; end
    if not _run sudo -n LC_ALL=C.UTF-8 pacman -D --asexplicit -- $_add_present
        set -g _RY_ADD_EXPLICIT_WHY "PKGS_ADD not confirmed explicit (-D failed)"
        set -l _why ""; set -l _key PKG_ASEXPLICIT_FAIL; set -l _wm "  Could not mark PKGS_ADD packages explicit"; set -l _nr (_run_norun); and begin; set _why " ($_nr[1])"; set -g _RY_ADD_EXPLICIT_WHY "PKGS_ADD re-mark not run ($_nr[1])"; set _key PKG_ASEXPLICIT_$_nr[2]; set _wm "  PKGS_ADD explicit re-mark not run ($_nr[1])"; end
        set _wm "$_wm — orphan-removal exemption not guaranteed for any member pre-installed as a dependency"
        if set -q _RY_ADD_EXPLICIT_WARNED; _msg_nocount WARN "$_wm"; else; set -g _RY_ADD_EXPLICIT_WARNED true; _warn "$_wm"; end # a retry from Services failing again counts once
        _log "$_key: pacman -D --asexplicit returned non-zero$_why for: $_add_present"; return 1
    end
    set -g _RY_ADD_EXPLICIT_OK true; _log "PKG_ASEXPLICIT_OK: marked explicit ("(count $_add_present)"): $_add_present"; return 0
end
function _ip_run_and_verify --description "_install_packages sub: Run pacman -Syu + verify + revalidate hooks"
    set -l _f0 $VERIFY_FAIL # a failure counted from here: the missing-package recap adds none
    set -l pkgs_to_install $argv; set -l _fn_err false; set -g _RY_PKG_FAIL_EV; set -g _RY_PKG_SWAP_EV; set -g _RY_PKG_HOOK_ERR ""; set -g _RY_PKG_SWAP_HOOK_ERR "" # row evidence for _install_packages
    if not _ip_pacman_invoke $pkgs_to_install; _taint; set _fn_err true; end
    _mark_pkgs_add_explicit # whatever the -Syu result: -D only changes install reason
    _info "Verifying package installation..."
    if not command -q pacman; _taint; _err "pacman binary unavailable after install — cannot verify package state"; set -ga _RY_PKG_FAIL_EV "pacman gone"; return 1; end # vanished pacman must not read as all-present
    set -l _have (_pac_read pacman -Qq 2>/dev/null); set -l _pq_rc $status
    set -l missing_pkgs (for _p in $pkgs_to_install $_RY_PKG_OWED; contains -- "$_p" $_have; or printf '%s\n' "$_p"; end) # by name, as ry-verify: -T counts a provider; the second list holds a name only after a failed -Syu or swap
    test "$_pq_rc" -eq 0; and set -g _RY_PKG_UNWRITTEN (for _p in $_RY_PKG_UNWRITTEN; contains -- "$_p" $_have; and echo $_p; end) # one replaced since is gone
    if test "$_pq_rc" -ne 0
        set -l _why (_pac_read pacman -Qq 2>&1 >/dev/null | string match -r -- '^(?:error|sudo): .*' | string join -- '; '); test -n "$_why"; and set _why ": $_why" # pacman's or sudo's own words
        _taint; _err_loud "pacman -Qq failed (rc=$_pq_rc) — cannot verify install state$_why"; set _fn_err true; set -ga _RY_PKG_FAIL_EV "pacman -Qq rc=$_pq_rc"
    else if test (count $missing_pkgs) -gt 0
        _taint; _err_recap $_f0 "Missing packages: $missing_pkgs"
        set -l _with; for _p in $_RY_PKG_SWAP_ADD; contains -- "$_p" $_have $missing_pkgs; or set -a _with "$_p"; end
        _warn_loud_cont "  Install manually: $_RY_PKG_SWAP_BY"(_hand_sudo)" pacman -Syu --needed "(string join ' ' -- $missing_pkgs $_with) # -Syu: the failed run already synced the db; loud: a re-run brings only what a list names
        set _fn_err true; set -ga _RY_PKG_FAIL_EV (count $missing_pkgs)" missing"
    else if not set -q _RY_PKG_UNWRITTEN[1]
        _ok "All packages verified installed"
    end
    if set -q _RY_PKG_UNWRITTEN[1] # installed by name alone
        _taint; _err_recap $_f0 "Packages installed without all their files: $_RY_PKG_UNWRITTEN"; set _fn_err true; set -ga _RY_PKG_FAIL_EV "incomplete: $_RY_PKG_UNWRITTEN"
        for _p in $_RY_PKG_UNWRITTEN
            set -l _nv (_pac_read pacman -Q -- "$_p" 2>/dev/null); set -l _d /var/lib/pacman/local/(string replace -- ' ' - "$_nv"); set -l _how "a re-run tries it again; by hand:"; set -l _do (_hand_sudo)" pacman"
            if test -n "$_nv"; and test -d "$_d"; and not test -e "$_d/desc" -a -e "$_d/files"; set _how "install it again by hand:"; set _do "sudo touch "(string escape -- "$_d")"/{desc,files} && $_do"; end # pacman refuses an entry that lacks either file, not one whose files are empty
            if set -l _src (_ip_reinstall_src "$_nv"); _warn_loud_cont "  $_nv: $_how $_do $_src[1] --overwrite '*' "(string escape -- "$_src[2]"); continue; end
            _warn_loud_cont "  $_nv: neither the repositories nor pacman's cache have this version, so a re-run cannot install it again; by hand: $_do -U --overwrite '*' with its package file, or, for the repository's version, $_do -Syu --overwrite '*' $_p"
        end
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
    set -l _have (_pac_read pacman -Qq 2>/dev/null); or set _have $EXPECTED_VULKAN_PKGS; for _v in $EXPECTED_VULKAN_PKGS; contains -- "$_v" $_have; or set -a pkgs_to_install "$_v"; end # absent only, none if unread: an installed one overrides IgnorePkg
    _ip_run_and_verify $pkgs_to_install; or set _fn_err true # with nothing to add too: every full run upgrades
    _ip_snapshot_settle
    set -l _pk_ev (string join -- ', ' $_RY_PKG_FAIL_EV); set -l _swap_ev "$_RY_PKG_SWAP_EV"; set -l _hook_err "$_RY_PKG_HOOK_ERR"; set -l _swap_hook "$_RY_PKG_SWAP_HOOK_ERR"; set --erase _RY_PKG_FAIL_EV _RY_PKG_SWAP_EV _RY_PKG_HOOK_ERR _RY_PKG_SWAP_HOOK_ERR
    if test "$_fn_err" = true
        test -n "$_pk_ev"; or set _pk_ev "see JSONL log"; _phase_record "Packages: pacman -Syu" FAIL "$_pk_ev"
    else
        set -l _syu_ev "system upgraded (full -Syu)"; set -l _syu_r PASS; test "$SYSTEM_UPGRADED" = true; or set _syu_ev "no package changes (-Syu no-op)"
        set -q _RY_PKG_PAST_PREPARE; and set _syu_r WARN; and set _syu_ev "a pass failed mid-transaction" # its hooks may not have run
        set -q _RY_PKG_REINSTALLED[1]; and set _syu_ev (string replace -- "no package changes (-Syu no-op)" "no version changes" "$_syu_ev")", reinstalled $_RY_PKG_REINSTALLED"
        test -n "$_hook_err"; and set _syu_r WARN; and set _syu_ev "$_syu_ev, $_hook_err" # as the PKGS_DEL row
        _phase_record "Packages: pacman -Syu" $_syu_r "$_syu_ev"
    end
    if test -n "$_swap_ev"
        set -l _swap_r PASS; test -n "$_swap_hook"; and set _swap_r WARN; and set _swap_ev "$_swap_hook; $_swap_ev"
        string match -q -- '*conflict swap *' "$_pk_ev"; and set _swap_r FAIL
        _phase_record "Packages: conflict swap" $_swap_r "$_swap_ev" # names what the swap removed
    end
    test "$_fn_err" = false
end

# ── INSTALL PHASE 3: CONFIGURATION (SYSTEM + USER CONFIG FILES, ATOMIC WRITES) ──
function _isf_deploy_set --argument-names use_sudo phase --description "_install_system_files sub: Deploy all destinations from argv[3..]"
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
function _ext4_no_journal --argument-names line --description "True when this ext4 fstab row mounts without a journal, where the kernel refuses commit= (rc 2: unread, sudo cache lapsed; rc 3: not readable now, and no sign of a journal in the row)"
    set -l _f (printf '%s\n' "$line" | command awk '{ print $1; print $4 }'); string match -qr -- '(^|,)(noload|norecovery)(,|$)' "$_f[2]"; and return 0
    set -l _dev (printf '%b' (string replace -ra -- '\\\\(?![0-7]{3})' '\\\\\\\\' "$_f[1]" | string replace -ra -- '\\\\([0-7]{3})' '\\\\0$1') | string collect) # fstab writes LABEL=a b as LABEL=a\040b
    set -l _ft; command -q tune2fs; and set _ft (sudo -n timeout --foreground --kill-after=1 30 env BLKID_FILE=/dev/null tune2fs -l -- "$_dev" 2>/dev/null | string match -r -- '^Filesystem features:.*') # BLKID_FILE: libblkid, run by root, would write /run/blkid/blkid.tab; it reads every disk for a tag, and one may not answer
    if test -z "$_ft"; sudo -n true 2>/dev/null; or return 2; string match -qr -- '(^|,)commit=(?!5(,|$))[1-9][0-9]*(,|$)(?!(.*,)?commit=)' "$_f[2]"; and return 1; return 3; end # no such device now, no answer in time, or no tune2fs: a row whose last commit= is not the default (5, or 0 for it) counts as one with a journal, though releases before 7.313.0 wrote commit=10 without looking; any other may have none, and commit=10 would keep it from mounting
    not string match -qr -- '\shas_journal(\s|$)' "$_ft"
end
function _fstab_needs_change --description "Scan ext4 entries for missing noatime/lazytime/commit=10, or commit= without a journal (rc 1: sudo cache lapsed)"
    set -g _RY_FSTAB_NEEDS_CHANGE false; set -g _RY_FSTAB_COMMIT_OVERRIDES; set -g _RY_FSTAB_MALFORMED; set -g _RY_FSTAB_NO_JOURNAL; set -g _RY_FSTAB_UNREAD; set -l _malformed_warned false
    for line in $argv
        set -l opts_field (printf '%s\n' "$line" | command awk '{ print $4 }')
        if string match -qr '^[0-9]+$' -- "$opts_field"
            _log "FSTAB_SKIP_MALFORMED: digits-only opts field (likely absent options column): $line"; set -ga _RY_FSTAB_MALFORMED "$line"
            if test "$_malformed_warned" = false
                _warn "  /etc/fstab: ext4 entry with a digits-only options field (options column missing) — left untouched; review manually: $line"; set _malformed_warned true
            end
            continue
        end
        set -l _n 1; _ext4_no_journal "$line"; set -l _nj $status; test "$_nj" -eq 2; and return 1 # _n = commit= tokens it gets
        if test "$_nj" -eq 0; set _n 0; set -ga _RY_FSTAB_NO_JOURNAL "$line"; _log "FSTAB_NO_JOURNAL: no commit= for: $line"; end
        if test "$_nj" -eq 3; set _n 0; set -ga _RY_FSTAB_UNREAD "$line"; _info "  /etc/fstab: ext4 entry whose filesystem is not readable now (disk not attached?) — commit=10 not added: $line"; end
        if not string match -qr '(^|,)noatime(,|$)' -- "$opts_field"; or not string match -qr '(^|,)lazytime(,|$)' -- "$opts_field"
            or test (count (string match -ra -- '(?:^|,)commit=10(?=,|$)' "$opts_field")) -ne "$_n"
            or test (count (string match -ra -- '(?:^|,)commit=' "$opts_field")) -ne "$_n" # ext4 applies the last commit=: keep exactly one, none without a journal
            or string match -qr '(^|,)(defaults|relatime|atime|strictatime|nolazytime)(,|$)' -- "$opts_field" # tokens ry-verify rejects must force rewrite
            set -g _RY_FSTAB_NEEDS_CHANGE true
            for _c in (string match -rag -- '(?:^|,)commit=([0-9]+)(?=,|$)' "$opts_field"); test "$_c" != 10; and test "$_n" -eq 1; and set -ga _RY_FSTAB_COMMIT_OVERRIDES "$_c"; end
        end
    end
    return 0
end
function _far_build_awk_script --description "_far_awk_rewrite sub: Emit awk script for ext4 mount-opt rewrite (operands after the file: the rows that get no commit=)"
    string join -- \n \
        'BEGIN { for (i = 2; i < ARGC; i++) { nojournal[ARGV[i]]; delete ARGV[i] } }' \
        '/^[ \t]*#/ || NF < 4 { print; next }' \
        '$3 != "ext4" { print; next }' \
        '$4 ~ /^[0-9]+$/ { print; next }' \
        '{ c = !($0 in nojournal) }' \
        '$4 ~ /(^|,)noatime(,|$)/ && $4 ~ /(^|,)lazytime(,|$)/ && ($4 ~ /(^|,)commit=10(,|$)/) == c && $4 !~ /(^|,)(defaults|relatime|atime|strictatime|nolazytime)(,|$)/ && (t = $4) != "" && gsub(/(^|,)commit=/, "", t) == c { print; next }' \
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
        '    if (c) out = (out == "" ? "commit=10" : out ",commit=10")' \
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
    sudo -n LC_ALL=C awk "$_awk_script" /etc/fstab $_RY_FSTAB_NO_JOURNAL $_RY_FSTAB_UNREAD 2>"$_awk_err" | sudo -n tee -- "$tmpfstab" >/dev/null 2>"$_tee_err" # awk runs as root; LC_ALL=C: in a UTF-8 locale gawk rewrites a byte that is not UTF-8
    set -l _ps $pipestatus
    if test "$_ps[1]" -ne 0; or test "$_ps[2]" -ne 0
        set -l _ps_str (string join , -- $_ps); test -z "$_ps_str"; and set _ps_str "(empty)"
        set -l _awk_msg ""; test -n "$_awk_err"; and test -s "$_awk_err"; and set _awk_msg " awk_err="(_sudo_said (command cat -- "$_awk_err") | string trim --)[1]
        set -l _tee_msg ""; test -n "$_tee_err"; and test -s "$_tee_err"; and set _tee_msg " tee_err="(_sudo_said (command cat -- "$_tee_err") | string trim --)[1]
        set -l _how "failed (pipestatus=$_ps_str)$_awk_msg$_tee_msg"; string match -qr -- ' (awk|tee)_err=sudo: ' "$_awk_msg$_tee_msg"; and not sudo -n true 2>/dev/null; and set _how "not run (sudo cache lapsed)" # sudo refused awk or tee
        _rm_tmp "$_awk_err" false; _rm_tmp "$_tee_err" false; _fail "  /etc/fstab: awk/tee rewrite $_how"; return 1
    end
    _rm_tmp "$_awk_err" false; _rm_tmp "$_tee_err" false
    set -l _src_lines (sudo -n awk 'END{print NR}' /etc/fstab 2>/dev/null); set -l _tmp_lines (sudo -n awk 'END{print NR}' "$tmpfstab" 2>/dev/null) # awk is 1-in-1-out: counts must match
    if string match -qr '^[0-9]+$' -- "$_src_lines"; and string match -qr '^[0-9]+$' -- "$_tmp_lines"
        if test "$_src_lines" -ne "$_tmp_lines"
            _fail "  /etc/fstab: rewrite changed line count ($_src_lines → $_tmp_lines) — refusing to rewrite (awk is 1-in-1-out)"
            _log "FSTAB_LINECOUNT_MISMATCH: src=$_src_lines tmp=$_tmp_lines"; return 1
        end
    else
        _log "FSTAB_LINECOUNT_PROBE_SKIP: src='$_src_lines' tmp='$_tmp_lines' (non-numeric; falling back to size gate + findmnt)"
    end
    set -l _tmp_size (sudo -n stat -c '%s' -- "$tmpfstab" 2>/dev/null); set -l _src_size (command stat -c '%s' -- /etc/fstab 2>/dev/null); set -l _min_size 20
    if string match -qr '^[0-9]+$' -- "$_src_size"; and test "$_src_size" -gt 80
        set _min_size (math "floor($_src_size / 4)")
    end
    if test -z "$_tmp_size"; and not sudo -n true 2>/dev/null; _fail "  /etc/fstab: rewrite size probe not run (sudo cache lapsed) — refusing to rewrite"; return 1; end # a lapse is not a short file
    if not string match -qr '^[0-9]+$' -- "$_tmp_size"; or test "$_tmp_size" -lt "$_min_size"
        _fail "  /etc/fstab: rewrite produced a suspiciously small temp file ($_tmp_size bytes < $_min_size) — refusing to rewrite"; return 1
    end
    return 0
end

# ── INSTALL PHASE 4: FSTAB ATOMIC REPLACE (FINDMNT GATE) + _install_fstab_opts ──
function _far_ref_fail --argument-names op tmpfstab --description "_fstab_atomic_replace sub: FAIL a failed or refused cp --preserve=mode or chown --reference"; set -l _w "failed$_RY_SUDO_ERR"; _sudo_refused try; and set _w "not run (sudo cache lapsed)"; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: $op $_w"; end
function _far_no_verdict --argument-names tmpfstab limit rc --description "_fstab_atomic_replace sub: FAIL a findmnt --verify that timed out, was killed, or that sudo refused; rc 1 when it gave a verdict"
    if contains -- "$rc" 124 137; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: findmnt --verify timed out or was killed (rc=$rc) — refusing to rewrite (fstab unchanged)"; _log "FSTAB_VERIFY_TIMEOUT: rc=$rc timeout=$limit"; return 0; end
    if test "$rc" -ne 0; and string match -q -- 'sudo: *' (_sudo_said $argv[4..])[1]; and not sudo -n true 2>/dev/null; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: findmnt --verify not run (sudo cache lapsed) — refusing to rewrite (fstab unchanged)"; return 0; end
    if test "$rc" -gt 1; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: findmnt --verify ended without a verdict (rc=$rc) — refusing to rewrite (fstab unchanged)"; _log "FSTAB_VERIFY_ABORT: rc=$rc"; return 0; end # findmnt exits 0 or 1: a crash can leave part of its output
    return 1
end
function _far_verify_errs --description "_fstab_atomic_replace sub: Emit each findmnt --verify error with its target or line (rc 1: not as many as findmnt counted)"
    set -l _t; set -l _n 0; set -l _c (string match -rg -- '^(\d+) parse errors?, (\d+) errors?, \d+ warnings?$' $argv)
    for _l in $argv
        if set -l _m (string match -rg -- '^\s*\[E\] (.*)$' "$_l")
            printf '%s\n' "$_t: $_m"; set _n (math $_n + 1)
        else if set -l _m (string match -rg -- ': (parse error at line \d+) -- ignored$' "$_l")
            printf '%s\n' "$_m"; set _n (math $_n + 1)
        else if string match -qr -- '^\S' "$_l"
            set _t "$_l" # a target heads its own messages
        end
    end
    set -q _c[2]; and test "$_n" -eq (math $_c[1] + $_c[2])
end
function _fstab_atomic_replace --description "Atomic /etc/fstab rewrite (mktemp + awk + verify + mv)"
    set -l tmpfstab (_mktemp_try true -p /etc .ry-install.$fish_pid.fstab.XXXXXX) # tmpfile in dst parent: same-FS mv -T atomic
    if test -z "$tmpfstab"; set -l _why "$_RY_SUDO_ERR"; _sudo_refused try; and set _why " (sudo cache lapsed)"; _fail "  /etc/fstab: mktemp failed$_why"; return 1; end # sudo refused it
    _track_tmpfile "$tmpfstab"
    if sudo -n test -L "$tmpfstab" 2>/dev/null; _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: temp file is a symlink — aborting"; return 1; end
    set -l _was (command stat -c '%i %s %.Y' -- /etc/fstab 2>/dev/null) # before the read: the move must not undo an edit made after it
    if not _far_awk_rewrite "$tmpfstab"; _rm_tmp "$tmpfstab" true; return 1; end
    if not _sudo_try cp --attributes-only --preserve=mode -- /etc/fstab "$tmpfstab"; _far_ref_fail "cp --preserve=mode" "$tmpfstab"; return 1; end # GNU cp copies the mode bits with any POSIX ACL; chmod --reference copies the bits alone
    if not _sudo_try chown --reference=/etc/fstab -- "$tmpfstab"; _far_ref_fail "chown --reference" "$tmpfstab"; return 1; end
    if command -q findmnt
        set -l _vt (_run_resolve_timeout); set -l _vto timeout --foreground --kill-after=10 $_vt # it stats every target; timeout(1) reads 0 as no limit
        set -l _verify_out (command $_vto sudo -n LC_ALL=C.UTF-8 findmnt --verify --tab-file "$tmpfstab" 2>&1); set -l _vrc $status; set -l _new_e # C.UTF-8: the parse-error match reads untranslated lines
        _far_no_verdict "$tmpfstab" $_vt $_vrc $_verify_out; and return 1
        set -l _tmp_e (_far_verify_errs $_verify_out); set -l _all $status # an [E] or parse error the original carries is not ours; nonzero: some of them may be missing here
        if test "$_vrc" -ne 0; and test "$_all" -eq 0; and set -q _tmp_e[1]
            set -l _old_out (command $_vto sudo -n LC_ALL=C.UTF-8 findmnt --verify --tab-file /etc/fstab 2>&1); _far_no_verdict "$tmpfstab" $_vt $status $_old_out; and return 1
            set -l _old_e (_far_verify_errs $_old_out)
            for _l in $_tmp_e; set -l _i (contains -i -- "$_l" $_old_e); and set --erase _old_e[$_i]; or set -a _new_e "$_l"; end # each error of the original excuses one: same target, same text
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
    if not _awf_make_backup /etc/fstab true; _rm_tmp "$tmpfstab" true; return 1; end # fstab gate is findmnt --verify; held: fstab stays as it is
    if not _run sudo -n sync -- "$tmpfstab" # the bytes on disk before the rename names them
        set -l _why ""; set -l _nr (_run_norun); and set _why " ($_nr[1])" # it never ran
        _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: flush before the atomic move failed$_why"; return 1
    end
    if test "$_was" != (command stat -c '%i %s %.Y' -- /etc/fstab 2>/dev/null | string collect --allow-empty); _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: changed by another program during the rewrite — left as it is; run the same command again"; _log "FSTAB_CHANGED: /etc/fstab was edited between the read and the move"; return 1; end
    if not _run sudo -n mv -T -- "$tmpfstab" /etc/fstab
        set -l _why ""; set -l _nr (_run_norun); and set _why " ($_nr[1])" # it never ran
        _rm_tmp "$tmpfstab" true; _fail "  /etc/fstab: atomic move failed$_why"; return 1
    end
    _untrack_tmpfile "$tmpfstab"; _run sudo -n sync -- /etc; or _log "FSYNC_DIR_FAIL: /etc/fstab" # the rename itself on disk
    return 0
end
function _install_fstab_opts --description "Add noatime,lazytime,commit=10 to ext4 fstab entries, no commit= without a journal"
    set -g _RY_FSTAB_EVIDENCE "noatime,lazytime,commit=10"; set -g _RY_FSTAB_RESULT PASS # PASS=applied/conformant WARN=malformed row or failed backup copy SKIP=no fstab --=no ext4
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
    if not _fstab_needs_change $ext4_lines; set --erase _RY_FSTAB_MALFORMED; _fail "  /etc/fstab: journal probe of an ext4 entry not run (sudo cache lapsed) — not rewritten"; return 1; end
    set -l _wf_n (math (count $ext4_lines) - (count $_RY_FSTAB_MALFORMED)); set -l _mal_n (math (count $_RY_FSTAB_MALFORMED) + (count $_short)); set --erase _RY_FSTAB_MALFORMED # left untouched; ry-verify WARNs them: the row must not read PASS
    set -l _ev_ok "already conformant"; set -l _ev_new "applied noatime,lazytime,commit=10"; set -l _ev "noatime,lazytime,commit=10"; set -l _note ""
    if set -q _RY_FSTAB_NO_JOURNAL[1]; set _ev "no commit= without a journal"; set _ev_new "applied; $_ev"; set _note ", no commit= on a mount without a journal"; end
    if set -q _RY_FSTAB_UNREAD[1]; set _ev "commit= of "(count $_RY_FSTAB_UNREAD)" row(s) unverified"; set _ev_ok "conformant; $_ev"; set _ev_new "applied; $_ev"; set _note "$_note, no commit= where the filesystem is not readable now"; end
    if test "$_mal_n" -gt 0; set -g _RY_FSTAB_RESULT WARN; set _ev_ok "conformant; $_mal_n malformed ext4 row(s) untouched"; set _ev_new "applied; $_mal_n malformed ext4 row(s) untouched"; end # fits the 50-column cell
    if test "$_wf_n" -eq 0; set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; _log "FSTAB_OPTS_NOOP: no well-formed ext4 row"; set -g _RY_FSTAB_EVIDENCE "no well-formed ext4 rows; $_mal_n malformed untouched"; return 0; end # nothing tuned: not conformant
    if test "$_RY_FSTAB_NEEDS_CHANGE" = false
        set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; _ok "  /etc/fstab: ext4 entries already have noatime,lazytime,commit=10$_note"
        _log "FSTAB_OPTS_NOOP: ext4 entries already conformant$_note"; set -g _RY_FSTAB_EVIDENCE "$_ev_ok"; return 0
    end
    if test -L /etc/fstab; set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; _fail "  /etc/fstab is a symlink — refusing to rewrite (resolve the symlink first)"; return 1; end # mv -T would replace the link: one that needs no rewrite reads as the file it names
    test (count $_RY_FSTAB_COMMIT_OVERRIDES) -gt 0; and _warn "  /etc/fstab: replacing existing commit= value(s) with commit=10: $_RY_FSTAB_COMMIT_OVERRIDES"
    set --erase _RY_FSTAB_NEEDS_CHANGE _RY_FSTAB_COMMIT_OVERRIDES; not _fstab_atomic_replace; and return 1
    if set -q _RY_FILE_WARNED; set --erase _RY_FILE_WARNED; set -g _RY_FSTAB_RESULT WARN; test "$_mal_n" -eq 0; and set _ev_new "$_ev; see [WARN] above"; end # a backup copy failed
    _ok "  /etc/fstab: noatime,lazytime,commit=10 applied to ext4 entries$_note"; _log "FSTAB_OPTS: noatime,lazytime,commit=10 applied$_note"; set -g _RY_FSTAB_EVIDENCE "$_ev_new"
    return 0
end

# ── INSTALL PHASE 4: RESOLVED RESTART (CONF.D DROP-IN CHANGED OR STILL OWED) ──
function _resolved_confd_closed --description "_configure_services_resolved_restart and _post_resolved sub: True, with a WARN, when systemd-resolved, which does not run as root, cannot read its drop-in directory: the restart did not apply the drop-in"
    set -l _m (command stat -L -c '%a' -- /etc/systemd/resolved.conf.d 2>/dev/null); string match -qr -- '[57]$' "$_m"; and return 1 # r and x for others: it lists the directory, then opens each file
    _warn "systemd-resolved restarted, but cannot read /etc/systemd/resolved.conf.d — drop-in not applied (non-fatal); by hand: sudo chmod 0755 /etc/systemd/resolved.conf.d && sudo systemctl restart systemd-resolved.service"; _log "RESOLVED_CONFD_CLOSED: mode=$_m"; return 0
end
function _configure_services_resolved_restart --description "Restart systemd-resolved when its conf.d drop-in changed this run or is still owed"
    if not test -f /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf; and not sudo -n test -f /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf 2>/dev/null # a 0700 conf.d hides it from this user
        set -l _why "drop-in absent"; set -l _owe "drop-in absent"; set -l _r SKIP; test -x /etc/systemd/resolved.conf.d; or not test -e /etc/systemd/resolved.conf.d; or sudo -n true 2>/dev/null; or begin; set _why "drop-in unreadable (sudo cache lapsed)"; set _owe "sudo lapsed"; end
        contains -- /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf $_RY_DEPLOY_CHANGED_DSTS (_pending_apply_load); and begin; _warn "systemd-resolved restart owed but not run — $_why"; set _r WARN; set -l _ab "applies next boot"; _applies_at_boot systemd-resolved.service >/dev/null; or set _ab "unit not enabled"; set _why "$_owe; restart owed ($_ab)"; end # the cell fits 50 columns
        _phase_record "Services: resolved restart" $_r "$_why"; return 0
    end
    if not contains -- /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf $_RY_DEPLOY_CHANGED_DSTS (_pending_apply_load) # unchanged and none owed: no DNS blip
        _log "RESOLVED_RESTART_SKIP_UNCHANGED: drop-in not changed this run, no restart owed"
        _phase_record "Services: resolved restart" SKIP "drop-in unchanged (no restart pending)"; return 0
    end
    if _run sudo -n systemctl restart -- systemd-resolved.service
        if _resolved_confd_closed; _phase_record "Services: resolved restart" WARN "restarted, but cannot read resolved.conf.d"; else; _phase_record "Services: resolved restart" PASS "systemd-resolved restarted"; end
        _pending_apply_drop /etc/systemd/resolved.conf.d/99-cachyos-resolved.conf # restarted: a re-run owes nothing
    else if set -l _cap (_run_capped)
        _warn "systemd-resolved restart $_cap[1] (non-fatal)"; _log "RESOLVED_RESTART_TIMEOUT: context=services"; _phase_record "Services: resolved restart" WARN "$_cap[2]"
    else
        set -l _why "restart failed"; set -l _cell "restart failed (applies next boot)"; set -l _key RESOLVED_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "restart not run ($_nr[1])"; set _cell "not run ($_nr[1]); applies next boot"; set _key RESOLVED_RESTART_$_nr[2]; end
        set -l _ab (_applies_at_boot systemd-resolved.service); or set _cell (string replace "applies next boot" "unit not enabled" -- "$_cell")
        _warn "systemd-resolved $_why — drop-in $_ab (non-fatal)"; _log "$_key: context=services"
        _phase_record "Services: resolved restart" WARN "$_cell"
    end
    return 0
end

# ── INSTALL PHASE 4: PKGS_DEL REMOVAL (RDEP-AWARE VIA PACTREE) ──
function _csp_filter_rdeps --argument-names pkg --description "_configure_services_pkg_remove sub: Emit \$pkg when no external installed rdeps, else nothing (blocked)"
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
    set -l _rc $status; _pacman_cut_short $_rc; and begin; set _rc 1; set -g _RY_PKG_REMOVE_HOOK_ERR "pacman interrupted"; _warn_loud "pacman was interrupted during the PKGS_DEL removal"; end # loud: install pins QUIET; the caller counts what is gone
    test "$_rc" -ne 0; and not _pacman_nocommit $_rc; and set -g _RY_BOOT_CRIT_PENDING true # cut short past prepare: hooks owed until Boot's rebuild
    test "$_rc" -eq 0; and _pacman_hook_errors "PKGS_DEL removal" _RY_PKG_REMOVE_HOOK_ERR PKG_REMOVE_HOOK_ERROR
    set --erase -g _RY_PKG_INFLIGHT; return $_rc # pending first: no gap
end
function _csp_lock_abort --description "_csp_remove_pkgs sub: True when a failed removal left db.lck held: ERR, and count the packages of argv that are gone"
    test -f /var/lib/pacman/db.lck; or return 1
    _err "pacman database became locked during removal — aborting"; set -g INSTALL_HAD_ERRORS true; set -g _RY_PKG_REMOVE_DBLOCK true; _log "PKG_REMOVE_BATCH_DBLOCK_FAIL: $argv"
    set -l _left (_pac_read pacman -Qq 2>/dev/null); or begin; set -g _RY_PKG_REMOVE_DBLOCK unread; return 0; end # -Q takes no db.lck
    for pkg in $argv; contains -- "$pkg" $_left; or begin; _log "PKG_REMOVE_BATCH_GONE: $pkg (absent after the failed removal)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); end; end
    return 0
end
function _csp_remove_pkgs --description "_configure_services_pkg_remove sub: Remove pkgs via pacman -Rns, per-pkg retry on batch failure"
    if test -f /var/lib/pacman/db.lck
        _err "pacman database is locked (/var/lib/pacman/db.lck) — another pacman may be running, or it is a stale lock from a crashed run"
        _err_cont "  Skipping package removal — remove the lock file manually if no package manager is running"; set -g INSTALL_HAD_ERRORS true
        set -g _RY_PKG_REMOVE_DBLOCK true; return 0
    end
    set -l _rm_op -Rns # -s cascade only once PKGS_ADD reads explicit
    if not _mark_pkgs_add_explicit # it warned of a -D that failed or never ran, not of a skipped one
        if string match -q -- '*re-mark not run*' "$_RY_ADD_EXPLICIT_WHY"; and set -l _nr (_run_norun); _warn "PKGS_DEL removal not run ($_nr[1])"; set -g _RY_PKG_REMOVE_LAPSE "$_nr[1]"; _log "PKG_REMOVE_BATCH_$_nr[2]: $argv"; return 0; end # the re-mark -Rns waits for never ran
        set -l _hw "  $_RY_ADD_EXPLICIT_WHY — PKGS_DEL removal held; a re-run removes them with -Rns"; if set -q _RY_ADD_EXPLICIT_WARNED; _msg_nocount WARN "$_hw"; else; _warn "$_hw"; end
        _log "PKG_REMOVE_HELD_EXPLICIT: $argv (-Rn would orphan their dependencies, which no re-run removes)"; set -g _RY_PKG_REMOVE_HELD true; return 0
    end
    if _csp_pacman_rm $_rm_op --noconfirm -- $argv
        _ok "Removed: $argv"; _log "PKG_REMOVE_BATCH_OK: $argv"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + (count $argv)); return 0
    end
    _csp_lock_abort $argv; and return 0
    if set -l _nr (_run_norun); _warn "PKGS_DEL removal not run ($_nr[1]) — no per-package retry"; set -g _RY_PKG_REMOVE_LAPSE "$_nr[1]"; _log "PKG_REMOVE_BATCH_$_nr[2]: $argv"; return 0; end # the batch never ran: no package to single out
    _warn_loud_cont "Batch removal failed — retrying individually to identify failures" # loud: the failed batch's errors are on screen; each package the retry fails counts
    _log "PKG_REMOVE_BATCH_FAIL: $argv"; set -l _retry_installed (_pac_read pacman -Qq 2>/dev/null)
    if test "$status" -ne 0; _warn_loud "pacman -Qq failed during retry — aborting per-package removal"; _log "PKG_REMOVE_RETRY_QQ_FAIL: pacman -Qq returned non-zero"; return 0; end # loud: the retry it calls off was announced on screen
    set -l _retry_failed; set -l _now $_retry_installed
    for pkg in $argv
        contains -- "$pkg" $_retry_installed; or begin; _log "PKG_REMOVE_BATCH_GONE: $pkg (absent after the failed batch)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); continue; end # the failed batch took it
        if not contains -- "$pkg" $_now # gone since the snapshot: an earlier member's cascade took it
            _log "PKG_REMOVE_CASCADE_OK: $pkg (an earlier member's $_rm_op removed it)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); continue
        end
        if not _csp_pacman_rm $_rm_op --noconfirm -- "$pkg"
            _csp_lock_abort $_retry_failed $argv[(contains -i -- "$pkg" $argv)..-1]; and return 0
            set -a _retry_failed "$pkg" # judged after the loop: a later member's cascade can still take it
        else
            _log "PKG_REMOVE_OK: $pkg"
            set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1)
        end
        set -l _q (_pac_read pacman -Qq 2>/dev/null); and set _now $_q # its -s cascade can take a later member
    end
    test (count $_retry_failed) -gt 0; or return 0
    for pkg in $_retry_failed
        set -l _left (_pac_read pacman -Qq 2>/dev/null); set -l _left_rc $status
        if test "$_left_rc" -eq 0; and contains -- "$pkg" $_left; and not _run_norun >/dev/null # its dependents went after it: a retry can succeed, unless the last try never ran
            _warn_loud_cont "Retrying the removal of $pkg once more — its dependents may be gone now" # loud: the failed retry's errors are on screen; a package that stays counts below
            if _csp_pacman_rm $_rm_op --noconfirm -- "$pkg"
                _log "PKG_REMOVE_OK: $pkg (retried after the later members)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1); continue
            end
            _csp_lock_abort $_retry_failed[(contains -i -- "$pkg" $_retry_failed)..-1]; and return 0
            set _left (_pac_read pacman -Qq 2>/dev/null); set _left_rc $status # cut short, it can have removed it
        end
        if test "$_left_rc" -eq 0; and not contains -- "$pkg" $_left
            _log "PKG_REMOVE_CASCADE_OK: $pkg (own $_rm_op failed or was cut short; it or a later member's $_rm_op removed it)"; set -g _RY_PKGS_REMOVED_COUNT (math $_RY_PKGS_REMOVED_COUNT + 1)
        else
            set -l _why ""; set -l _key PKG_REMOVE_FAIL
            set -l _nr (_run_norun); and begin; set _why " ($_nr[1])"; set _key PKG_REMOVE_$_nr[2]; end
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
    set -g _RY_PKG_REMOVE_SKIPS; set -g _RY_PKGS_REMOVED_COUNT 0; set -g _RY_PKG_REMOVE_DBLOCK false; set -g _RY_PKG_REMOVE_LAPSE false; set -g _RY_PKG_REMOVE_HELD false; set -g _RY_PKG_REMOVE_HOOK_ERR ""; set -l to_del
    set -l _del_installed (_pac_read pacman -Qq 2>/dev/null)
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
    set -l _skw "still needed"; test "$_pf" -gt 0; and set _skw skipped; and test "$_pf" -eq "$_skip_count"; and set _skw probe-failed # the row names the skip kind
    if test "$_skip_count" -gt 0
        if string match -qv -- '*:probe-failed' $_RY_PKG_REMOVE_SKIPS; set -l _sk "required by other installed packages"; test "$_pf" -gt 0; and set _sk "$_sk, or pactree probe failed"; _warn "  Skipped ($_sk): $_RY_PKG_REMOVE_SKIPS"; else; _msg_nocount WARN "  Skipped (pactree probe failed): $_RY_PKG_REMOVE_SKIPS"; end # rdep skips print INFO only; each probe failure warned
        _log "PKG_REMOVE_SKIPS: $_RY_PKG_REMOVE_SKIPS"
    end
    set -l _unmarked ""
    if test "$_del_count" -gt 0; _log "PKG_REMOVE_REQUESTED: $to_del"; _csp_remove_pkgs $to_del
    else if not _mark_pkgs_add_explicit # nothing to remove, but the Packages phase may have left it unconfirmed
        set _unmarked "$_RY_ADD_EXPLICIT_WHY"; set -q _RY_ADD_EXPLICIT_WARNED; or _warn "  $_unmarked — orphan-removal exemption not guaranteed for any member pre-installed as a dependency" # a failed -D warned
    end
    if test "$_RY_PKG_REMOVE_DBLOCK" != false
        set -l _lk "$_RY_PKGS_REMOVED_COUNT of $_del_count removed"; test "$_RY_PKG_REMOVE_DBLOCK" = unread; and set _lk "removals unknown"
        _phase_record "Services: PKGS_DEL removal" FAIL "pacman database locked — $_lk"
    else if test "$_RY_PKG_REMOVE_HELD" = true
        _phase_record "Services: PKGS_DEL removal" WARN "held: $_RY_ADD_EXPLICIT_WHY" # the cell fits 50 columns
    else if test "$_RY_PKG_REMOVE_LAPSE" != false # why pacman never ran
        set -l _lw "not run ($_RY_PKG_REMOVE_LAPSE)"; test "$_skip_count" -gt 0; and set _lw "$_lw, $_skip_count $_skw"; _phase_record "Services: PKGS_DEL removal" WARN "$_lw"
    else if test -n "$_unmarked"
        test "$_skip_count" -gt 0; and set _unmarked "$_skip_count $_skw, $_unmarked"; _phase_record "Services: PKGS_DEL removal" WARN "$_unmarked"
    else if test "$_del_count" -eq 0; and test "$_skip_count" -eq 0
        _phase_record "Services: PKGS_DEL removal" "--" "no PKGS_DEL members installed"
    else if test "$_del_count" -eq 0
        _phase_record "Services: PKGS_DEL removal" WARN "$_skip_count $_skw"
    else if test -n "$_RY_PKG_REMOVE_HOOK_ERR"
        set -l _hk "removed $_RY_PKGS_REMOVED_COUNT of $_del_count, $_RY_PKG_REMOVE_HOOK_ERR"; test "$_skip_count" -gt 0; and set _hk "$_hk, $_skip_count $_skw"
        _phase_record "Services: PKGS_DEL removal" WARN "$_hk"
    else if test "$_RY_PKGS_REMOVED_COUNT" -lt "$_del_count"
        set -l _rm_ev "removed $_RY_PKGS_REMOVED_COUNT of $_del_count"; if set -q _RY_RUN_NOCAP[1]; set _rm_ev "$_rm_ev (no capture directory)"; else if not sudo -n true 2>/dev/null; set _rm_ev "$_rm_ev (sudo cache lapsed)"; end
        test "$_skip_count" -gt 0; and set _rm_ev "$_rm_ev, $_skip_count $_skw"; _phase_record "Services: PKGS_DEL removal" WARN "$_rm_ev"
    else if test "$_skip_count" -gt 0
        _phase_record "Services: PKGS_DEL removal" WARN "removed $_RY_PKGS_REMOVED_COUNT, $_skip_count $_skw"
    else
        set -l _dep ""; set -l _left (_pac_read pacman -Qq 2>/dev/null); and set -l _dn (math (count $_del_installed) - (count $_left) - $_RY_PKGS_REMOVED_COUNT); and test "$_dn" -gt 0; and set _dep " and $_dn of their dependencies" # -s took those that nothing else needs
        _phase_record "Services: PKGS_DEL removal" PASS "removed $_RY_PKGS_REMOVED_COUNT package(s)$_dep"
    end
    return 0
end

# ── INSTALL PHASE 4: MASK + FIREWALL HANDOFF (NFTABLES LIVE BEFORE UFW FLUSH) ──
function _csm_filter_units --description "_configure_services_mask sub: Pre-filter unit list"
    for _unit in $argv # per-unit avoids batched positional drift
        set -l _state (command systemctl is-enabled -- $_unit 2>/dev/null | string trim --)
        if test "$_state" = masked
            set -l _act (command systemctl show --value --property=ActiveState -- $_unit 2>/dev/null); contains -- "$_act" active activating reloading refreshing ""; or begin; _log "MASK_ALREADY: $_unit"; continue; end # as ry-verify: a start job in flight runs too; no answer is not stopped
            _log "MASK_ACTIVE_RETRY: $_unit (masked, ActiveState='$_act': mask --now stops what still runs)"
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
            set -l _state (command systemctl is-enabled -- $_unit 2>/dev/null | string trim --); test -n "$_state"; or set _state unknown
            if set -l _nr (_run_norun) # the mask never ran: no stop failure
                _err "Failed to mask: $_unit ($_nr[1]; is-enabled=$_state)"; _log "MASK_$_nr[2]: unit=$_unit is-enabled=$_state"
                set -ga _RY_MASK_FAILS $_unit; set _ret 1
            else if test "$_state" = masked # --now stops only after a successful mask: the stop failed
                if set -q _RY_RUN_TIMED_OUT[1]; _warn_loud "Masked but not stopped within $_RY_RUN_TIMED_OUT s: $_unit (systemd goes on with it)"; _log "MASK_OK_STOP_TIMEOUT: unit=$_unit"; set -ga _RY_MASK_STOP_FAILS $_unit; continue; end # the cap ended the client alone
                _warn_loud "Masked but failed to stop: $_unit (stays inactive from next boot)" # loud: install pins QUIET
                _log "MASK_OK_STOP_FAIL: unit=$_unit"; set -ga _RY_MASK_STOP_FAILS $_unit
            else
                _err "Failed to mask: $_unit (is-enabled=$_state)"; _log "MASK_FAIL: unit=$_unit is-enabled=$_state"; set -ga _RY_MASK_FAILS $_unit; set _ret 1
            end
        end
    end
    return $_ret
end
function _nft_input_drop_live --description "True when live inet/filter/input chain has policy drop and its table is not dormant (rc 2: unprobed, sudo cache lapsed)"
    command -q nft; or return 1; sudo -n true 2>/dev/null; or return 2
    set -l _in_chain (_as true env LC_ALL=C nft list chain inet filter input 2>/dev/null); or set _in_chain # what a failed list printed proves nothing
    if string match -qr -- '^\s*type filter hook input\b.*\spolicy drop;' $_in_chain # hook line only: a rule comment naming "policy drop" must not pass
        set -l _table (_as true env LC_ALL=C nft -t list table inet filter 2>/dev/null); and not string match -qr -- '^\s*flags .*\bdormant\b' $_table; and return 0 # a dormant table filters nothing, and only its own listing shows the flag
    end
    sudo -n true 2>/dev/null; or return 2; return 1 # a lapse at either read is no verdict
end
function _csm_enable_nftables_first --description "_configure_services_mask sub: Activate nftables before the ufw flush + mask (rc 1 not live, 2 live but not enabled)"
    contains -- ufw.service $MASK; or return 0
    contains -- nftables.service $EXPECTED_SERVICES; or begin; _warn "nftables.service is not in EXPECTED_SERVICES — the default-deny cannot be confirmed live before the ufw flush"; _log "NFT_PRE_ENABLE_UNMANAGED: nftables.service not in EXPECTED_SERVICES"; return 1; end # the ufw lines that follow restate it
    set -l _en (command systemctl is-enabled -- nftables.service 2>/dev/null | string trim --)
    if test "$_en" = enabled; and _nft_input_drop_live; _log "NFT_PRE_ENABLE_SKIP: ruleset already live"; return 0; end # the ufw disable and mask outlast a reboot, a ruleset loaded without its unit enabled does not
    test "$_en" = enabled; or set -g _RY_NFT_FIRST_ENABLED true # the enable row counts it as this run's
    _run sudo -n systemctl enable --now -- nftables.service; _nft_input_drop_live; set -l _nl $status; set _en (command systemctl is-enabled -- nftables.service 2>/dev/null | string trim --); test -n "$_en"; or set _en unknown
    if test "$_nl" -eq 0; and test "$_en" != enabled
        _warn "nftables default-deny ruleset live, but nftables.service NOT confirmed enabled (is-enabled=$_en) before the ufw flush"; _log "NFT_PRE_ENABLE_NOT_ENABLED: ruleset live, nftables.service is-enabled=$_en"; return 2
    end
    if test "$_nl" -eq 0
        _ok "nftables.service enabled — default-deny ruleset confirmed live before the ufw flush (oneshot: unit state reads inactive)"; _log "NFT_PRE_ENABLE_OK"; return 0
    end
    set -l _why "NOT confirmed live"; set -l _key "NFT_PRE_ENABLE_FAIL: live ruleset unconfirmed"; test "$_nl" -eq 2; and begin; set _why "not probed (sudo cache lapsed)"; set _key "NFT_PRE_ENABLE_LAPSE: live ruleset unprobed"; end
    _warn "nftables default-deny ruleset $_why before the ufw flush"; _log "$_key"; return 1
end
function _csm_ufw_inactive --description "_csm_prepare_ufw_masking sub: True when ufw filters nothing: ufw status says inactive, or gives no verdict with ENABLED=no or, when it ran and failed, its unit stopped"
    set -l _st (command timeout --foreground --kill-after=1 30 sudo -n env LC_ALL=C ufw status 2>/dev/null)[1]; set -l _st_rc $status # a ufw prompt in another terminal holds the lock this waits for
    test "$_st" = "Status: inactive"; and return 0 # is-active cannot tell: ufw disable leaves the unit active, ufw enable leaves it inactive
    test -z "$_st"; or return 1
    command cat -- /etc/ufw/ufw.conf 2>/dev/null | string match -qir -- '^ENABLED="?no\b'; and return 0 # no verdict: sudo refused it, it timed out, or netfilter is unreachable
    contains -- "$_st_rc" 124 137; or not sudo -n true 2>/dev/null; and return 1
    set -l _act (command systemctl is-active -- ufw.service 2>/dev/null | string trim --); contains -- "$_act" inactive failed # unreachable: rules an earlier ufw enable loaded would keep netfilter loaded, and ufw status would tell
end
function _csm_prepare_ufw_masking --argument-names nft_live --description "_configure_services_mask sub: Flush ufw before its mask (nft_live: true, false, or unenabled: live until reboot only; rc 1 mask withheld or ufw not disabled, 2 firewall unconfirmed)"
    if test "$nft_live" = unenabled # what counts is whether ufw loads at the next boot, not whether it filters now
        set -l _nen (command systemctl is-enabled -- nftables.service 2>/dev/null | string trim --); set -l _fix "sudo systemctl enable nftables.service"
        test "$_nen" = masked; and set _fix "sudo systemctl unmask nftables.service && $_fix" # systemd refuses to enable a masked unit
        test "$_nen" = masked-runtime; and set _fix "sudo systemctl unmask --runtime nftables.service && $_fix"
        test "$_nen" = not-found; and set _fix (_hand_sudo)" pacman -Syu nftables && $_fix" # its unit file is gone: only a reinstall brings it back
        set -l _ufs (command systemctl is-enabled -- ufw.service 2>/dev/null | string trim --); set -l _off
        if test "$_ufs" = masked; set _off "ufw.service is masked"
        else if not command -q ufw; set _off "ufw is not installed"
        else if test -z "$_ufs"; set _off "ufw.service gives no enable state"
        else if not begin; test "$_ufs" = enabled; and command cat -- /etc/ufw/ufw.conf 2>/dev/null | string match -qir -- '^ENABLED="?yes\b'; end; set _off "ufw does not load at boot"; end
        if test -n "$_off"
            _warn_loud_cont "SECURITY: host firewall live until reboot only — $_off and nftables.service is not confirmed enabled; by hand: $_fix" # loud; nftables-first counted it
            _log "UFW_MASK_DEFERRED: nft_live=$nft_live ($_off: no default-deny at the next boot)"; return 2
        end
        _msg_nocount WARN "ufw.service mask withheld this run — nftables.service not confirmed enabled; the ufw disable and mask outlast a reboot, so the next boot would come up unfirewalled; re-run after $_fix" # nftables-first counted it
        _log "UFW_MASK_DEFERRED: nft_live=$nft_live (ufw.service left unmasked: the next boot loads its rules)"; return 1
    end
    if test "$nft_live" != true
        set -l _ufs (command systemctl is-enabled -- ufw.service 2>/dev/null | string trim --); set -l _off; set -l _was
        if test "$_ufs" = masked; set _off "ufw.service is masked"; set _was "ufw.service already masked" # masked earlier (ufw binary or not)
        else if not command -q ufw; set _off "ufw is not installed"; set _was "ufw not installed"
        else if _csm_ufw_inactive; set _off "ufw is inactive"; set _was "ufw inactive, ufw.service left unmasked"; end
        if test -n "$_off" # nothing filters until nft is up, except what a ufw enable by hand has loaded: a masked unit does not show that
            if not sudo -n true 2>/dev/null # the nft probe needs sudo: unprobed is not down
                _warn_loud_cont "SECURITY: host firewall unverified — $_off and the nftables ruleset could not be probed (sudo cache lapsed)" # loud; nftables-first counted it
                _log "UFW_MASK_DEFERRED: nft_live=$nft_live ($_was; nftables unprobed: sudo cache lapsed)"; return 2
            end
            _warn_loud_cont "SECURITY: no host firewall confirmed live — $_off and the nftables default-deny is not confirmed; diagnose: systemctl status nftables.service; sudo nft -c -f /etc/nftables.conf" # loud; nftables-first counted it
            _log "UFW_MASK_DEFERRED: nft_live=$nft_live ($_was: no default-deny confirmed live)"; return 2
        end
        _msg_nocount WARN "ufw.service mask withheld this run — nftables default-deny not confirmed live; the ufw disable and mask would leave the host unfirewalled; re-run after nftables.service starts" # nftables-first counted it
        _log "UFW_MASK_DEFERRED: nft_live=$nft_live (ufw.service left unmasked to avoid an unfirewalled window)"; return 1
    end
    command -q ufw; or return 0 # binary absent: nothing to flush
    set -l _state (command systemctl is-active -- ufw.service 2>/dev/null | string trim --)
    if test "$_state" = active; or command cat -- /etc/ufw/ufw.conf 2>/dev/null | string match -qir -- '^ENABLED="?yes\b' # ufw enable writes that, loads the rules, and leaves the unit stopped
        if _run sudo -n ufw --force disable
            _ok "ufw disabled — netfilter rules flushed (nftables default-deny live)"; _log "UFW_RULE_FLUSH_OK"
        else
            set -l _why failed; set -l _key UFW_RULE_FLUSH_FAIL
            set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key UFW_RULE_FLUSH_$_nr[2]; end
            _warn "ufw --force disable $_why — ufw's rules may still be loaded, and this run leaves ufw.service as it is; re-run" # as it is: masked already, if ufw was enabled by hand after an install
            _log "$_key: ufw.service left as is"; return 1
        end
    else
        _log "UFW_RULE_FLUSH_SKIP: ufw.service is-active=$_state, no ENABLED=yes in ufw.conf"
    end
    set -l _ufs (command systemctl is-enabled -- ufw.service 2>/dev/null | string trim --); set -l _say _warn; set -l _mk "masked next"
    test "$_ufs" = masked; and set _say _info; and set _mk "already masked" # steady-state posture note
    $_say "SECURITY: ufw rules inert (flushed or already inactive) — ufw.service $_mk by profile; nftables default-deny-inbound is the active host firewall"
    _log "SECURITY_POSTURE: ufw rules inert, ufw.service is-enabled=$_ufs ($_mk); nftables default-deny-inbound active (/etc/nftables.conf)"; return 0
end
function _configure_services_mask --description "Apply MASK list; batch-mask with per-unit retry"
    set -l safe_mask $MASK; set -l _res PASS; set -l _held ""
    if contains -- ufw.service $safe_mask # nftables-first: the ufw disable flushes its rules, and masked it loads none at boot
        set -l _nft_live false; _csm_enable_nftables_first; set -l _nf_rc $status; test "$_nf_rc" -eq 0; and set _nft_live true; test "$_nf_rc" -eq 2; and set _nft_live unenabled; _csm_prepare_ufw_masking $_nft_live; set -l _pu_rc $status
        if test "$_pu_rc" -ne 0
            set safe_mask (string match -v -- ufw.service $safe_mask); set _res WARN; set _held "; ufw.service withheld, re-run"
            test "$_pu_rc" -eq 1; and test "$_nft_live" = true; and set _held "; ufw not disabled, re-run" # its unit can be masked already
            test "$_pu_rc" -eq 2; and set _held "; no firewall: nftables down"; and not sudo -n true 2>/dev/null; and set _held "; firewall unprobed (sudo)" # ufw masked, inactive, or absent: nft down or unprobed
            test "$_pu_rc" -eq 2; and test "$_nft_live" = unenabled; and set _held "; nftables not enabled, re-run"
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
    if set -l _nr (_run_norun) # the batch never ran: no unit to single out
        _err "Unit mask not run ($_nr[1]) — no per-unit retry"; _log "MASK_BATCH_$_nr[2]: $_to_mask"
        _phase_record "Services: mask units" FAIL "not run ($_nr[1])$_held; units: $_to_mask"; return 1
    end
    _warn_loud_cont "Batch mask failed — retrying individually to identify failures" # loud: the failed batch's errors are on screen; each unit the retry fails counts
    _log "MASK_BATCH_FAIL: $_to_mask"; _csm_retry_individual $_to_mask; set -l _rc $status
    if test "$_rc" -eq 0; and test (count $_RY_MASK_STOP_FAILS) -gt 0
        _phase_record "Services: mask units" WARN "masked$_held; not stopped: $_RY_MASK_STOP_FAILS" # the note leads: 50-column cell
    else if test "$_rc" -eq 0
        _phase_record "Services: mask units" $_res "$_mask_count masked (retry)$_held"
    else
        set -l _mw failed; sudo -n true 2>/dev/null; or set _mw "failed (sudo cache lapsed)"; set -q _RY_RUN_NOCAP[1]; and set _mw "failed (no capture directory)"
        set -l _sf ""; test (count $_RY_MASK_STOP_FAILS) -gt 0; and set _sf "; "(count $_RY_MASK_STOP_FAILS)" unstopped"; _phase_record "Services: mask units" FAIL "$_mw$_held$_sf; units: $_RY_MASK_FAILS"
    end
    return $_rc
end

# ── INSTALL PHASE 4: ENABLE UNITS + REGDOM + ORCHESTRATOR (_install_configure_services) ──
function _cse_collect_units --description "_configure_services_enable sub: Collect system units to enable"
    set -l _enable; set -g _RY_ENABLE_KEPT; set -g _RY_ENABLE_MISSING # absent units: the enable row WARNs, as ry-verify does for all but nftables.service
    for _exp in $EXPECTED_SERVICES
        set -l _st (command systemctl is-enabled -- "$_exp" 2>/dev/null | string trim --)
        if test -z "$_st"; and test "$_RY_SYSTEMD_VER" -ge 253 2>/dev/null # 253+ answers not-found for a missing unit: empty is a failed query
            _log "ENABLE_PROBE_EMPTY: unit=$_exp (is-enabled printed nothing; enabling it anyway)"; set -a _enable "$_exp"
        else if test -z "$_st"; or test "$_st" = not-found # an enable would fail: skip it
            _warn "$_exp: not installed — skipping enable"; _log "ENABLE_NOT_INSTALLED: unit=$_exp"; set -ga _RY_ENABLE_MISSING "$_exp"
        else if test "$_st" = enabled; and contains -- "$_exp" $_RY_PKG_MANAGED_SERVICES # enabled already (the CachyOS installer enables NetworkManager; no systemd preset does): left as is
            _ok "$_exp: already enabled (left as is)"; _log "ENABLE_ALREADY: unit=$_exp (left as is)"; set -ga _RY_ENABLE_KEPT "$_exp"
        else
            set -a _enable "$_exp"
        end
    end
    test (count $_enable) -gt 0; and printf '%s\n' $_enable
end
function _cse_left_off --argument-names unit --description "_cse_batch_enable sub: True, and counted, when an enable that exited 0 left the unit off"
    set -l _es (command systemctl is-enabled -- $unit 2>/dev/null | string trim --); test "$_es" = enabled; and return 1
    if test -z "$_es"; _log "ENABLE_PROBE_EMPTY: unit=$unit (is-enabled printed nothing after the enable)"; return 1; end # no answer: ry-verify looks again after the reboot
    _err "Not enabled: $unit (is-enabled=$_es)"; _log "ENABLE_FAIL: unit=$unit is-enabled=$_es"; set -g INSTALL_HAD_ERRORS true; set -ga _RY_ENABLE_FAILS $unit; return 0
end
function _cse_batch_enable --description "_configure_services_enable sub: Batch enable system units (rc 2: never ran, _RY_ENABLE_NORUN says why)"
    set -g _RY_ENABLE_START_FAILS; set -g _RY_ENABLE_FAILS # the enable row names them: start fails WARN, enable fails FAIL
    test (count $argv) -eq 0; and return 0
    if _run sudo -n systemctl enable --now -- $argv # exit 0 also for a unit with no [Install] section, which no boot starts
        set -l _ret 0; for _unit in $argv; _cse_left_off $_unit; and set _ret 1; end
        return $_ret
    end
    if set -g _RY_ENABLE_NORUN (_run_norun) # the batch never ran: no unit to single out
        _err "Unit enable not run ($_RY_ENABLE_NORUN[1]) — no per-unit retry"; _log "ENABLE_BATCH_$_RY_ENABLE_NORUN[2]: $argv"
        set -g INSTALL_HAD_ERRORS true; set -ga _RY_ENABLE_FAILS $argv; return 2
    end
    _warn_loud_cont "Batch enable failed — retrying individually to identify failures" # loud: the failed batch's errors are on screen; each unit the retry fails counts
    _log "ENABLE_BATCH_FAIL: $argv"; set -l _ret 0
    for _unit in $argv
        if _run sudo -n systemctl enable --now -- $_unit
            if _cse_left_off $_unit; set _ret 1; else; _ok "Enabled: $_unit"; end # as in the batch: exit 0 is no proof
        else
            set -l _enabled_state (command systemctl is-enabled -- $_unit 2>/dev/null | string trim --); test -n "$_enabled_state"; or set _enabled_state unknown
            if set -l _nr (_run_norun) # the enable never ran: no start failure
                _err "Failed to enable: $_unit ($_nr[1]; is-enabled=$_enabled_state)"; _log "ENABLE_$_nr[2]: unit=$_unit is-enabled=$_enabled_state"
                set -g INSTALL_HAD_ERRORS true; set -ga _RY_ENABLE_FAILS $_unit; set _ret 1
            else if test "$_enabled_state" = enabled # as ry-verify asks for it
                if set -q _RY_RUN_TIMED_OUT[1]; _warn_loud "Enabled but not started within $_RY_RUN_TIMED_OUT s: $_unit (systemd goes on with it)"; _log "ENABLE_OK_START_TIMEOUT: unit=$_unit is-enabled=$_enabled_state"; set -ga _RY_ENABLE_START_FAILS $_unit; continue; end # the cap ended the client alone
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
        set -l _act (command systemctl show --value --property=ActiveState -- "$_u" 2>/dev/null); contains -- "$_act" active activating reloading refreshing; and continue; test -n "$_act"; or set _act unknown
        set -l _h; test "$_u" = NetworkManager.service; and set _h (_nm_restart_held) # stopped, with a route all the same: another manager holds the link, and a start would take it over
        if test "$batch_rc" != 2; and not set -q _h[1]; and _run sudo -n systemctl start -- "$_u" # start only: it is enabled already
            _ok "Started: $_u (already enabled; was $_act)"; _log "PRESET_START_OK: unit=$_u was=$_act"
        else
            set -l _why "failed to start"; set -l _hint "will activate at next boot if config is fixed"; set -l _key PRESET_START_FAIL
            set -l _nr (_run_norun); test "$batch_rc" = 2; and set _nr $_RY_ENABLE_NORUN
            set -q _nr[1]; and begin; set _why "not started ($_nr[1])"; set _hint "starts at next boot"; set _key PRESET_START_$_nr[2]; end # it, or the batch (rc 2), never ran
            set -q _RY_RUN_TIMED_OUT[1]; and begin; set _why "not started within $_RY_RUN_TIMED_OUT s"; set _hint "systemd goes on with it"; set _key PRESET_START_TIMEOUT; end
            set -q _h[1]; and begin; set _why "not started ($_h[1])"; set _hint "starts at next boot"; set _key PRESET_START_DEFERRED; end # last: no _run of this unit to ask about
            _warn_loud "Enabled but $_why: $_u ($_hint)" # loud: install pins QUIET
            test "$_key" = PRESET_START_FAIL; and _warn_loud_cont "  Diagnose: systemctl status $_u; journalctl -u $_u -b"; _log "$_key: unit=$_u was=$_act"; set -ga _RY_ENABLE_START_FAILS "$_u"
        end
    end
end
function _configure_services_enable --description "Batch-enable system units (per-unit retry on batch failure)"
    set -l _ret 0; set -l _units (_cse_collect_units); set -l _enable_count (count $_units $_RY_ENABLE_KEPT); set -l _pre_en (count $_RY_ENABLE_KEPT) # already enabled, a unit left as is included: enable --now only re-asserts the rest — except the oneshot nftables.service: --now re-runs nft -f (flush ruleset), the step that applies a changed nftables.conf in a full run
    for _u in $_units; test "$_u" = nftables.service; and set -q _RY_NFT_FIRST_ENABLED; and continue; command systemctl is-enabled --quiet -- $_u 2>/dev/null; and set _pre_en (math $_pre_en + 1); end # nftables-first enabled it this run
    test "$_enable_count" -gt 0; and _log "ENABLE_PRE_ENABLED: $_pre_en/$_enable_count already enabled"
    _cse_batch_enable $_units; set -l _be $status; contains -- nftables.service $_units; and not contains -- nftables.service $_RY_ENABLE_FAILS $_RY_ENABLE_START_FAILS; and _pending_apply_drop /etc/nftables.conf # loaded: a re-run owes nothing
    _cse_start_preset $_be $_units # after the batch: it resets the lists the row reads
    if test "$_be" -ne 0
        set -l _ew "enable failed"; test "$_be" -eq 2; and set _ew "not run ($_RY_ENABLE_NORUN[1])" # rc 2: the batch never ran
        test "$_be" -ne 2; and not sudo -n true 2>/dev/null; and set _ew "$_ew (sudo cache lapsed)"
        test "$_be" -ne 2; and set -q _RY_RUN_NOCAP[1]; and set _ew "enable failed (no capture directory)"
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
        set -g _RY_REGDOM_RESULT PASS; set -g _RY_REGDOM_EVIDENCE "country $COUNTRY requested"; _pending_apply_drop /etc/iw-regdomain; return 0 # requested: a re-run owes nothing; a kernel or card that ignores the request, rc 0 all the same, ignores a repeat too
    end
    set -l _ev "iw reg set failed"; _sudo_refused; and set _ev "sudo cache lapsed" # refused: iw never ran
    set -g _RY_REGDOM_EVIDENCE "$_ev — applies via /etc/iw-regdomain"
    set -q _RY_RUN_NOCAP[1]; and begin; set _ev "iw reg set not run (no capture directory)"; set -g _RY_REGDOM_EVIDENCE "not run (no capture directory); applies next boot"; end # the cell fits 50 columns
    _warn "$_ev ($COUNTRY) — applies via /etc/iw-regdomain (cachyos-iw-set-regdomain)"; return 0
end
function _install_configure_services --description "Phase 4: fstab opts, resolved restart, package removal, mask, enable, regdom"
    _progress Services; _info "Configuring services..."; set -l _ret 0
    if _install_fstab_opts
        _phase_record "Services: fstab options" "$_RY_FSTAB_RESULT" "$_RY_FSTAB_EVIDENCE"
    else
        set -l _fe "see JSONL log"; sudo -n true 2>/dev/null; or set _fe "sudo cache lapsed — see JSONL log"; _phase_record "Services: fstab options" FAIL "$_fe"; set _ret 1
    end
    _configure_services_resolved_restart; _configure_services_pkg_remove; _configure_services_mask; or set _ret 1; _configure_services_enable; or set _ret 1
    _apply_wireless_regdom; _phase_record "Services: regulatory domain" "$_RY_REGDOM_RESULT" "$_RY_REGDOM_EVIDENCE"; return $_ret
end

# ── BOOT PATH RESOLUTION (ESP + $BOOT VIA BOOTCTL / FINDMNT) + VFAT FALLBACK GUARD + LAYOUT GATE ──
function _bootctl_dir --argument-names flag logtag fallnote --description "Probe bootctl path (user then sudo); empty on failure"
    command -q bootctl; or return 0
    set -l _p (command env -u SYSTEMD_ESP_PATH -u SYSTEMD_XBOOTLDR_PATH -u SYSTEMD_RELAX_ESP_CHECKS -u SYSTEMD_RELAX_XBOOTLDR_CHECKS bootctl $flag 2>/dev/null | string trim -- | string trim -r -c / --); test "$pipestatus[1]" -eq 0; or set _p # root's view: sudo's env_reset and sdboot-manage's pacman hooks never see these; a path printed on the way to an error is no answer
    if test -z "$_p"
        set _p (sudo -n bootctl $flag 2>/dev/null | string trim -- | string trim -r -c / --); set -l _bc_ps $pipestatus
        test "$_bc_ps[1]" -ne 0; and set _p; and _log "$logtag: bootctl $flag rc=$_bc_ps[1] (sudo lapse or bootctl error); $fallnote"
    end
    printf '%s' "$_p"
end
function _resolve_esp --description "Resolve EFI system partition path (cached; empty result also cached)"
    if set -q -g _RY_ESP_TRIED; printf '%s' "$_RY_ESP_PATH"; return 0; end
    set -l _p (_bootctl_dir -p ESP_BOOTCTL_PIPE_FAIL "falling through to findmnt"); set -g _RY_ESP_VIA bootctl # the ESP layout check reads how
    if test -z "$_p"; or begin; not test -d "$_p"; and not sudo -n test -d "$_p" 2>/dev/null; end
        set -g _RY_ESP_VIA findmnt
        for _candidate in /efi /boot/efi /boot/EFI /boot # only independently mounted vfat (plain dir: findmnt empty)
            set -l _fs (command findmnt -no FSTYPE -- "$_candidate" 2>/dev/null | string trim -- | string match -v -- autofs)[-1] # topmost real entry (an automounted ESP prints autofs, then vfat)
            if test "$_fs" = vfat; set _p "$_candidate"; command -q realpath; and set -l _rp (command realpath -- "$_candidate" 2>/dev/null); and set _p "$_rp"; break; end # resolved, as bootctl prints it: /boot may link to the ESP
        end
    end
    if test -z "$_p"; or begin; not test -d "$_p"; and not sudo -n test -d "$_p" 2>/dev/null; end
        if test -d /boot; or sudo -n test -d /boot 2>/dev/null
            set _p /boot; command -q realpath; and set -l _rp (command realpath -- /boot 2>/dev/null); and set _p "$_rp" # resolved, as above
            set -g _RY_ESP_FALLBACK true; set -g _RY_ESP_VIA fallback; _warn "  ESP autodetect failed — defaulting to /boot; verify the systemd-boot mount: findmnt /boot"
            _log "ESP_RESOLVE_FALLBACK: bootctl/findmnt failed, defaulting to /boot"
        else
            _info "  ESP autodetect failed AND /boot is not a directory — cannot resolve boot path" # a caller grades an empty $BOOT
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
    _err_cont "  No vfat ESP found (bootctl failed; /boot fstype=$_boot_fs) — mount the ESP, then "(_again)
    _log "SDBOOT_APPLY_REFUSED: esp_fallback=true boot_fstype=$_boot_fs"; return 1
end
function _esp_layout_ok --argument-names bp --description "_install_preflight and _ry_do_install_file sub: ESP mounted at /boot or /boot linked to it, \$BOOT on it (no XBOOTLDR)"
    set -l _esp (_resolve_esp); set -l _rb; command -q realpath; and set _rb (command realpath -- /boot 2>/dev/null); test -n "$_rb"; or set _rb /boot # /boot linked to the ESP: loader.conf still lands there
    set -l _xb false; test "$_RY_BOOT_VIA" = bootctl; and test "$_RY_ESP_VIA" != bootctl; and set _xb true # bootctl -x found $BOOT, -p no ESP
    if test "$_xb" = true; and not sudo -n true 2>/dev/null # -p may have failed for the lapse alone
        _err "Cannot resolve the ESP (sudo cache lapsed) — "(_again); _log "ESP_LAYOUT_LAPSE: boot=$bp"; return 2 # 2: sudo lapse
    end
    test "$_xb" = false; and test "$bp" = "$_esp"; and test "$_esp" = "$_rb"; and return 0
    set -g _RY_ESP_LAYOUT "ESP=$_esp, \$BOOT=$bp"; test "$_xb" = true; and set -g _RY_ESP_LAYOUT "XBOOTLDR \$BOOT=$bp, no ESP found"; and test "$_RY_ESP_VIA" = findmnt; and test "$_esp" != "$bp"; and set -g _RY_ESP_LAYOUT "XBOOTLDR \$BOOT=$bp, ESP=$_esp" # findmnt's vfat: one bootctl -p rejected or never searched
    _err "The ESP must be mounted at /boot, or /boot link to it, with no XBOOTLDR ($_RY_ESP_LAYOUT) — systemd-boot reads loader.conf only from the ESP"
    _log "ESP_LAYOUT_REFUSED: esp=$_esp boot=$bp boot_dir=$_rb esp_via=$_RY_ESP_VIA boot_via=$_RY_BOOT_VIA"; return 1
end

# ── BOOT SANITY: ENTRIES + KERNEL/INITRAMFS PROBES + SIZE SCAN + INSTALLED KERNELS + BOOT LOADER + PACMAN GUARDS ──
function _enum_boot_entries --argument-names boot --description "Enumerate \$boot/loader/entries/*.conf"
    set -g _RY_BOOT_ENUM_OK true
    set -l _basenames (sudo -n find -H "$boot/loader/entries" -maxdepth 1 -type f -iname '*.conf' ! -name '.*' ! -iname 'auto-*' -printf '%f\0' 2>/dev/null | string split0); set -l _ps $pipestatus # as systemd-boot lists them (auto- in any letter case from 257 on)
    if test "$_ps[1]" -ne 0; set -g _RY_BOOT_ENUM_OK false; set -g _RY_BOOT_COUNT 0; _log "BOOT_ENUM_FAIL: boot=$boot pipestatus=$_ps (sudo lapse or read error)"; return 0; end
    set -g _RY_BOOT_COUNT (count $_basenames)
end
function _boot_confs --argument-names boot --description "_install_preflight, _ry_do_install_file, and _irb_verify_entries sub: The *.conf files that sdboot-manage gen deletes, those in subdirectories included (rc 1: unread)"
    sudo -n find -H "$boot/loader/entries" -type f -name '*.conf' ! -name cachyos-eac.conf -printf '%P\0' 2>/dev/null | string split0; test $pipestatus[1] -eq 0 # _eac_hint has the step for that one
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
            sudo -n grep -qas '[[:graph:]]' -- "$f" 2>/dev/null; and continue # empty, or NUL bytes alone, as a power cut on vfat can leave it
            set -g _RY_BOOT_CRIT_PENDING true; set errors (math $errors + 1)
            sudo -n true 2>/dev/null; or begin; set -g _RY_BOOT_LAPSE_NAMED true; _err "Cannot probe $label images in $boot/ (sudo cache lapsed)"; break; end # one lapse, one ERR
            set -l _zk Zero-byte; sudo -n test -s "$f" 2>/dev/null; and set _zk NUL-filled; _err "$_zk $label image: $f"
        end
    end
    echo $errors
end
function _pbs_entry_path_ok --argument-names boot conf path --description "_pbs_entry_valid sub: A BLS path resolves inside \$BOOT to a non-empty regular file"
    set -l rel (string replace -r '^/+' '' -- "$path")
    if string match -q '*/../*' -- "/$rel/"; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  Boot entry uses parent-directory traversal: $conf ($path)"; return 1; end
    set -l canon
    if command -q realpath
        set canon (sudo -n realpath -m -- "$boot/$rel" 2>/dev/null) # as root: a 0700 $BOOT hides its symlinks from this user
    else
        if not set -q _RY_REALPATH_ABSENT_WARNED # warn once per run
            set -g _RY_REALPATH_ABSENT_WARNED true
            _msg_nocount WARN "  realpath(1) absent — boot-entry canonicalization downgraded to textual join (symlink escapes undetectable)" # the dependency gate counted it
            _log "REALPATH_ABSENT_FALLBACK: boot-entry canonicalization textual-only (traversal still rejected)"
        end
        set canon (string replace -ra '/+' '/' -- "$boot/$rel") # realpath absent: normalized join
    end
    if test -z "$canon"; sudo -n true 2>/dev/null; or return 3; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  Boot entry path could not be canonicalized: $conf ($path)"; return 1; end
    set -l _boot_re (string escape --style=regex -- "$boot")
    if not string match -qr -- "^"$_boot_re"(/|\$)" "$canon"; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  Boot entry escapes \$BOOT boundary: $conf → $canon"; return 1; end
    sudo -n test -f "$canon" 2>/dev/null; and sudo -n grep -qas '[[:graph:]]' -- "$canon" 2>/dev/null; and return 0 # one of NUL bytes alone is as lost as an empty one
    sudo -n true 2>/dev/null; or return 3; return 1 # 3: sudo lapsed, the caller names it once
end
function _pbs_entry_read --argument-names e --description "_pbs_entry_valid and _boot_leftovers sub: An entry as systemd-boot parses it: one line per linux, initrd, and options key, then its type"
    _resolve_systemd_ver; set -l _sq 0; test "$_RY_SD_SQ" = 1; and set _sq 1 # single quotes
    set -l _nb 0; test "$_RY_SYSTEMD_VER" -ge 263 2>/dev/null; and set _nb 1 # efi-next-boot: a kind of its own from 263 on, an unknown key before
    _as true env LC_ALL=C awk -v Q=$_sq -v N=$_nb 'BEGIN { RS = "\0"; t = "none" }
NR == 1 { n = split($0, L, /[\r\n]/); for (i = 1; i <= n; i++) { s = L[i]; gsub(/^[ \t]+|[ \t]+$/, "", s); if (s ~ /^#/ || !match(s, /[ \t]+/)) continue
k = substr(s, 1, RSTART - 1); v = substr(s, RSTART + RLENGTH); c = substr(v, 1, 1); if ((c == "\"" || Q && c == "\047") && c == substr(v, length(v))) v = substr(v, 2, length(v) - 2)
if (k == "architecture" && tolower(v) != "x64") { t = "foreign"; break }
if (k ~ /^(linux|uki|uki-url|efi)$/ || N && k == "efi-next-boot") { if (t != "none" && t != k) { t = "mixed"; break }; t = k }
if (k != "options") gsub(/\\\\/, "/", v); if (k ~ /^(linux|initrd|options)$/) print k, v } }
END { print t }' "$e" 2>/dev/null # the text ends at the first NUL, a CR ends a line too, a key with no value is no key, and \ in a path reads as /; LC_ALL=C: in a UTF-8 locale gawk rewrites a byte that is not UTF-8
end
function _pbs_entry_valid --argument-names boot conf --description "_pbs_check_entries sub: Probe one entry (rc 0 ok, 1 broken, 2 not linux, 3 sudo lapse)"
    set -l _ls (_pbs_entry_read "$conf"); set -l _rrc $status
    if test "$_rrc" -ne 0
        sudo -n true 2>/dev/null; or return 3
        set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: unreadable (read error)"; return 1 # as ry-verify
    end
    set -l _why; test "$_ls[-1]" = none; and set _why "no linux, uki, uki-url, efi, or, from systemd-boot 263 on, efi-next-boot line with a value (systemd-boot drops the entry)"; test "$_ls[-1]" = mixed; and set _why "more than one of linux, uki, uki-url, efi, and efi-next-boot (systemd-boot 258 and later drops the entry)"
    if set -q _why[1]; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: $_why"; return 1; end
    test "$_ls[-1]" = linux; or return 2 # an efi, efi-next-boot, or uki entry, or one for another architecture: no kernel to probe
    set -l _kl (string replace -rf -- '^linux ' '' $_ls)[-1]; set -ga _RY_BOOT_ENTRY_KERNELS (path basename -- "$_kl") # systemd-boot keeps the last linux line
    set -l _opts (string replace -rf -- '^options ' '' $_ls | string join -- ' '); set -l _rt (string match -ar -- '(?<!\S)root=\S*' "$_opts")[-1] # the last one counts; no root=, or another form of it, can still find the root
    test -n "$_ROOT_UUID"; and string match -q -- 'root=UUID=*' "$_rt"; and test "$_rt" != "root=UUID=$_ROOT_UUID"; or set -ga _RY_BOOT_ENTRY_ROOTED (path basename -- "$_kl")
    _pbs_entry_path_ok "$boot" "$conf" "$_kl"; set -l _po $status; test "$_po" -eq 3; and return 3
    test "$_po" -eq 0; or begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: kernel path rejected, or not a non-empty file: $_kl"; return 1; end
    set -l _irs (string replace -rf -- '^initrd ' '' $_ls); set -q _irs[1]; or begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: no initrd line (the kernel would boot without an initramfs)"; return 1; end
    for _ir in $_irs # BLS: one path per initrd line; every one must load
        _pbs_entry_path_ok "$boot" "$conf" "$_ir"; set -l _pi $status; test "$_pi" -eq 3; and return 3
        test "$_pi" -eq 0; or begin; set -g _RY_BOOT_CRIT_PENDING true; _msg_nocount WARN "  $conf: initrd path rejected, or not a non-empty file: $_ir"; return 1; end
    end
    return 0
end
function _pbs_check_entries --argument-names boot --description "_boot_sanity sub: Every entry in \$BOOT/loader/entries is well-formed for systemd-boot, and every linux one has its kernel + initrds"
    set -l errors 0; set -l confs (sudo -n find -H "$boot/loader/entries" -maxdepth 1 -iname '*.conf' ! -name '.*' ! -iname 'auto-*' -type f -print0 2>/dev/null | string split0); set -l _cf_ps $pipestatus # as systemd-boot lists them (auto- in any letter case from 257 on)
    test (count $confs) -gt 1; and set confs (path sort -- $confs)
    if test "$_cf_ps[1]" -ne 0
        set -g _RY_BOOT_CRIT_PENDING true # a failed listing fails the check: mark before the probes
        if not sudo -n true 2>/dev/null
            set -g _RY_BOOT_LAPSE_NAMED true; _err "Cannot enumerate $boot/loader/entries (sudo cache lapsed)"
        else if not sudo -n test -d "$boot/loader/entries" 2>/dev/null
            _err "Boot entries directory missing: $boot/loader/entries"
        else
            _err "Cannot enumerate $boot/loader/entries (read error)"
        end
        echo 1; return 0
    end
    if test (count $confs) -eq 0; set -g _RY_BOOT_CRIT_PENDING true; _err "No boot entries in $boot/loader/entries/"; echo 1; return 0; end
    set -l _linux 0; set -l _lapsed false
    for conf in $confs
        _pbs_entry_valid "$boot" "$conf"; set -l _ev $status; test "$_ev" -eq 2; and continue
        if test "$_ev" -eq 3; set -g _RY_BOOT_CRIT_PENDING true; set -g _RY_BOOT_LAPSE_NAMED true; _err "Boot entry $conf and later ones unverified (sudo cache lapsed)"; set errors (math $errors + 1); set _lapsed true; break; end # one lapse, one ERR
        set _linux (math $_linux + 1)
        test "$_ev" -eq 0; or begin; set -g _RY_BOOT_CRIT_PENDING true; _err "Boot entry broken (unreadable, dropped by systemd-boot, or kernel or initrd missing or invalid): $conf"; set errors (math $errors + 1); end
    end
    if test "$_linux" -eq 0; and test "$_lapsed" = false; set -g _RY_BOOT_CRIT_PENDING true; _err "No boot entry in $boot/loader/entries/ has a linux line naming a kernel"; set errors (math $errors + 1); end
    echo $errors
end
function _pbs_check_kernels --argument-names boot --description "_boot_sanity and _db_locked_err sub: Every installed kernel has what its pacman hooks make, and a linux entry"
    set -l errors 0; set -l _ko (_kernel_hooks_owed); set -l _krc $status
    for _kn in $_RY_KERNELS
        set -l _pf "/etc/mkinitcpio.d/$_kn.preset"; set -l _su false; test -r "$_pf"; or test -x /etc/mkinitcpio.d -a ! -e "$_pf"; or set _su true # one this user cannot read or see: read it as root
        _as $_su test -f "$_pf" 2>/dev/null; and _as $_su grep -qE '^[[:space:]]*[[:alnum:]_]+_(uki|efi_image)=["\']?[^"\'[:space:]#]' -- "$_pf" 2>/dev/null; and continue # systemd-boot lists a UKI without an entry file; *_efi_image= is the deprecated name of *_uki=
        test "$_su" = true; and not sudo -n true 2>/dev/null; and set _krc 2; and continue # a lapse is no verdict
        if contains -- "$_kn" $_ko
            set -g _RY_BOOT_CRIT_PENDING true; _err "Installed kernel $_kn: no modules.dep.bin, no mkinitcpio preset that builds an image, or no current image in $boot/ (its pacman hooks did not finish)"; set errors (math $errors + 1)
        else if set -q _RY_BOOT_ENTRY_KERNELS[1]; and test "$_kn" != linux-cachyos-eac; and not contains -- "vmlinuz-$_kn" $_RY_BOOT_ENTRY_KERNELS # no linux entry at all: _pbs_check_entries named it; sdboot-manage writes none for linux-cachyos-eac
            set -g _RY_BOOT_CRIT_PENDING true; _err "Installed kernel $_kn: no entry in $boot/loader/entries/ has a linux line naming vmlinuz-$_kn"; set errors (math $errors + 1)
        else if set -q _RY_BOOT_ENTRY_KERNELS[1]; and test "$_kn" != linux-cachyos-eac; and not contains -- "vmlinuz-$_kn" $_RY_BOOT_ENTRY_ROOTED # an entry of the user's own may name another root, but not every one of this kernel
            set -g _RY_BOOT_CRIT_PENDING true; _err "Installed kernel $_kn: every entry in $boot/loader/entries/ names another root than the mounted one (root=UUID=$_ROOT_UUID) — check root= in /etc/kernel/cmdline and in LINUX_OPTIONS of /etc/sdboot-manage.conf and its drop-ins"; set errors (math $errors + 1)
        end
    end
    if test "$_krc" -eq 2; set -g _RY_BOOT_CRIT_PENDING true; set -g _RY_BOOT_LAPSE_NAMED true; _err "Cannot compare the kernel images in $boot/ with their packages (sudo cache lapsed)"; set errors (math $errors + 1); end
    echo $errors
end
function _boot_loader_gone --description "_boot_sanity and _syu_cmd sub: True when \$BOOT/EFI holds systemd-boot neither in its own place nor as the fallback loader, which can be another's, such as Windows's (rc 2: sudo lapsed): bootctl --graceful update installs none then, and exits 0"
    set -l _b (_resolve_boot_path); test -n "$_b"; or set _b /boot
    for _f in systemd/systemd-bootx64.efi BOOT/BOOTX64.EFI; sudo -n grep -aqF -- '#### LoaderInfo: systemd-boot ' "$_b/EFI/$_f" 2>/dev/null; and return 1; end # by this mark sdboot-manage and bootctl know it; the firmware falls back to the second
    sudo -n true 2>/dev/null; or return 2
end
function _db_stamp --description "_mki_lock_refused and _boot_sanity sub: Time of the last change to pacman's local database, which a transaction changes before its post-transaction hooks run"; command stat -c '%.Y' -- /var/lib/pacman/local 2>/dev/null; end
function _mki_lock_refused --description "_install_rebuild_boot and _pb_rebuild_cascade sub: True, with an ERR, when a package manager is at work and this run's mkinitcpio -P must not start: two builds of an image at once can leave it corrupt, whatever its size"
    set -g _RY_DB_STAMP (_db_stamp) # before the look at the lock: a transaction that takes it later changes this
    set -q _RY_DB_STAMP[1]; or _log "DB_STAMP_UNREAD: /var/lib/pacman/local — a package manager at work beside this rebuild would go unseen"
    _db_lck_held; and sudo -n true 2>/dev/null; or return 1 # a lapse: sudo refuses the mkinitcpio -P next, and that is named
    _err "Refusing to rebuild the initramfs — a package manager holds /var/lib/pacman/db.lck, and its hooks can build the same images"; _err_cont "  Let it finish, then "(_again)" (idempotent)"; return 0
end
function _boot_sanity --description "Verify boot artifacts are viable after rebuild"
    set -l _boot (_resolve_boot_path)
    test -n "$_boot"; or begin; set -g _RY_BOOT_CRIT_PENDING true; _err "BUG: boot sanity reached with \$BOOT unresolved — the ESP gates refuse that"; return 1; end
    if set -q _RY_DB_STAMP[1]; and test "$_RY_DB_STAMP" != (_db_stamp | string collect --allow-empty) # set where this run built images: a package manager was at work beside it
        set -g _RY_BOOT_CRIT_PENDING true; _err "Boot sanity: another package manager ran during the rebuild, and its hooks can build the same images — "(_again)" once it has finished"; return 1
    end
    set -l _f0 $VERIFY_FAIL # each failed probe counts its own line
    set -g _RY_BOOT_LAPSE_NAMED false; set -g _RY_BOOT_ENTRY_KERNELS; set -g _RY_BOOT_ENTRY_ROOTED; set -l _k (_pbs_check_boot_files "$_boot" 'vmlinuz-*' kernel); set -l _i 0; set -l _e 0; set -l _n 0; set -l _l 0 # one lapse, one ERR
    if sudo -n true 2>/dev/null; set _i (_pbs_check_boot_files "$_boot" 'initramfs-*.img' initramfs); else; set _l 1; end
    if test "$_l" -eq 0; and sudo -n true 2>/dev/null; set _e (_pbs_check_entries "$_boot"); else; set _l 1; end
    if test "$_l" -eq 0; and sudo -n true 2>/dev/null; set _n (_pbs_check_kernels "$_boot"); else; set _l 1; end
    set -l _b 0; set -l _bg 1; if test "$_l" -eq 0; _boot_loader_gone; set _bg $status; end; test "$_bg" -eq 2; and set _l 1
    if test "$_bg" -eq 0; set _b 1; set -g _RY_BOOT_CRIT_PENDING true; _err "No systemd-boot in $_boot/EFI/ (neither systemd/systemd-bootx64.efi nor BOOT/BOOTX64.EFI holds it)"; end
    test "$_RY_BOOT_LAPSE_NAMED" = true; and set _l 0 # the probe that met the lapse named and counted it
    test "$_l" -eq 1; and begin; set -g _RY_BOOT_CRIT_PENDING true; _err "Boot sanity: later probes not run (sudo cache lapsed)"; end # unverified fails
    for _v in _k _i _e _n; string match -qr '^\d+$' -- "$$_v"; or set $_v 1; end
    set -l errors (math $_k + $_i + $_e + $_n + $_b + $_l)
    if test "$errors" -gt 0
        set -g _RY_BOOT_CRIT_PENDING true; _err_recap $_f0 "Boot sanity check failed ($errors error(s))" # the DO NOT REBOOT banner that follows carries the steps
        return 1
    end
    set --erase -g _RY_BOOT_CRIT_PENDING # passed: every earlier mark is void (the entries count's, and the hooks a cut-short pacman or a failed hook owed until this rebuild)
    _ok "Boot sanity: boot loader and vmlinuz present, initramfs non-zero, entries valid, installed kernels complete"
    test "$MODE" = install-file; and begin; _eac_hint; _lost_hint; end; return 0 # a full run: with its other manual steps
end
function _lost_hint --description "_boot_sanity and _rdi_summary sub: Manual step for the boot entries that the rebuild deleted and did not write again"
    set -q _RY_BOOT_CONFS_LOST[1]; and _rdi_hint "Manual step: restore any of these boot entries you still need from your own copy — sdboot-manage deleted them and wrote none in their place: $_RY_BOOT_CONFS_LOST"
end
function _ssh_hint --description "_rdi_summary and _post_nft sub: Manual step for a run over SSH whose port the ruleset does not accept"
    set -l _port (string split -n -- ' ' "$SSH_CONNECTION")[4]; string match -qr -- '^\d+\z' "$_port"; or return 0
    _content__etc_nftables.conf | string replace -r -- '#.*$' '' | string match -qr -- "\bdport\b.*\b(ssh|$_port)\b.*\baccept\b"; and return 0
    _rdi_hint "Manual step: this run came in over SSH, and /etc/nftables.conf has no accept rule for port $_port — keep this session open until a second one gets in, or have a console at hand for the reboot (README: SSH connections time out)"
end
function _eac_hint --description "_boot_sanity and _rdi_summary sub: Manual step for the boot entry of linux-cachyos-eac"
    contains -- linux-cachyos-eac $_RY_KERNELS; and not contains -- vmlinuz-linux-cachyos-eac $_RY_BOOT_ENTRY_KERNELS; and _rdi_hint "Manual step: sudo eac-setup (after the reboot) — sdboot-manage deletes the boot entry of linux-cachyos-eac and writes none"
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
    _run sudo -n LC_ALL=C.UTF-8 sdboot-manage gen; set -l _rc $status # C.UTF-8: its grep -P refuses a multibyte locale that is not UTF-8
    if test "$_rc" -ne 0
        set -l _cell (_run_rc_cell $_rc); _irb_step_err "sdboot-manage gen" "$_cell"; _err_cont "CRITICAL: Boot entry rebuild failed — aborting remaining steps"
        _phase_record "Boot: sdboot-manage gen" FAIL "$_cell"
        _phase_record "Boot: bootctl update" SKIP "aborted"; return $EXIT_BOOT_CRIT
    end
    _phase_record "Boot: sdboot-manage gen" PASS "rc=0"
    _run sudo -n bootctl --graceful update; set _rc $status # not sdboot-manage update: through 21 it exits 0 whatever bootctl returns; 22 to 25 exit 1 when the loader is current (set -e, no --graceful); from 26 it then skips bootctl, and an old EFI/BOOT/BOOTX64.EFI stays
    if test "$_rc" -ne 0
        set -l _cell (_run_rc_cell $_rc); _irb_step_err "bootctl update" "$_cell" " (EFI binary refresh)"
        _err_cont "CRITICAL: Boot loader update failed — aborting remaining steps"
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
        set -g _RY_BOOT_CONFS_LOST; set -l _now (_boot_confs "$boot"); and for _c in $_RY_BOOT_CONFS; contains -- "$_c" $_now; or set -ga _RY_BOOT_CONFS_LOST "$_c"; end
        set -q _RY_BOOT_CONFS_LOST[1]; and _log "BOOT_ENTRIES_LOST: $_RY_BOOT_CONFS_LOST"
        if test "$entry_count" -gt 0
            _ok "Boot entries: $entry_count found in $boot/loader/entries/"
        else
            set -g _RY_BOOT_CRIT_PENDING true; set -g INSTALL_HAD_ERRORS true # the sanity check after names and counts it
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
        _err_cont "  Resolve the cause manually, then "(_again)" (idempotent)"; return 2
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
function _install_rebuild_boot --description "Regenerate initramfs and boot entries"
    _progress Boot; _irb_taint_gate; set -l _tg_rc $status; test "$_tg_rc" -ne 0; and return $_tg_rc
    set -g _RY_BOOT_INFLIGHT true # a signal from here leaves a partial rebuild: banner on teardown
    set -q SYSTEM_UPGRADED; and test "$SYSTEM_UPGRADED" = true; and _ok "System upgraded during package installation"
    if _mki_lock_refused; _phase_record "Boot: mkinitcpio -P" FAIL "not run (pacman database locked)"; _irb_skip_post_mki; return $EXIT_BOOT_CRIT; end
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
    _phase_record "Boot: post-rebuild sanity" PASS "loader+vmlinuz+initramfs+entries ok"; return 0
end

# ── INSTALL PHASE 6: FINALIZE (PACCACHE TRIM + PENDING-APPLY LEDGER) ──
function _if_trim_pacman_cache --description "_install_finalize sub: Trim pacman cache: paccache -rk2 then -ruk0, else pacman -Sc"
    set -l _upgraded false; set -l _removed_n 0; set -q SYSTEM_UPGRADED; and test "$SYSTEM_UPGRADED" = true; and set _upgraded true
    set -q _RY_PKGS_REMOVED_COUNT; and set _removed_n $_RY_PKGS_REMOVED_COUNT
    if test "$_upgraded" = false; and test "$_removed_n" -eq 0
        _log "PACMAN_CACHE_TRIM_SKIP: no upgrade and no removals this run"; _phase_record "Finalize: pacman cache trim" SKIP "no upgrade or removals this run"; return 0
    end
    set -l _reason "upgrade"; test "$_upgraded" = false; and set _reason "removals=$_removed_n"
    if command -q paccache
        set -l _pc_ok true; set -l _pl false # -k last-wins, -u blacklists installed: separate invocations
        set -l _nr; _run sudo -n paccache -rk2; or begin; set _pc_ok false; set _nr (_run_norun); and set _pl true; end # true: nothing ran
        test "$_pl" = true; or _run sudo -n paccache -ruk0; or begin; set _nr (_run_norun); and test "$_pc_ok" = true; and set _pl half; set _pc_ok false; end # half: -rk2 ran, -ruk0 never did
        if test "$_pc_ok" = true
            _phase_record "Finalize: pacman cache trim" PASS "paccache -rk2 + -ruk0 ($_reason)"
        else
            set -l _w "failed (paccache)"; set -l _c "paccache failed"; set -l _k PACMAN_CACHE_TRIM_FAIL
            test "$_pl" = true; and begin; set _w "not run ($_nr[1])"; set _c "paccache not run ($_nr[1])"; set _k PACMAN_CACHE_TRIM_$_nr[2]; end
            test "$_pl" = half; and begin; set _w "cut short: paccache -ruk0 not run ($_nr[1])"; set _c "paccache -ruk0 not run ($_nr[1])"; set _k PACMAN_CACHE_TRIM_$_nr[2]; end
            _warn "pacman cache trim $_w"; _log "$_k: tool=paccache"; _phase_record "Finalize: pacman cache trim" WARN "$_c"
        end
    else
        if _run sudo -n LC_ALL=C.UTF-8 pacman -Sc --noconfirm
            _phase_record "Finalize: pacman cache trim" PASS "pacman -Sc ($_reason)"
        else
            set -l _w "failed (pacman -Sc)"; set -l _c "pacman -Sc failed"; set -l _k PACMAN_CACHE_TRIM_FAIL
            set -l _nr (_run_norun); and begin; set _w "not run ($_nr[1])"; set _c "pacman -Sc not run ($_nr[1])"; set _k PACMAN_CACHE_TRIM_$_nr[2]; end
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
    set -l _b (command cat -- /proc/sys/kernel/random/boot_id 2>/dev/null | string trim --) # boot-stamped: a boot reads the files again
    printf '%s\n' "boot $_b" $argv | command tee -- "$_RY_HOME_DIR/pending-apply" >/dev/null 2>/dev/null # tee: fish prints its own redirection errors past 2>/dev/null
    test "$pipestatus[2]" -eq 0
end
function _pending_apply_save --description "Persist owed applies past a run that stops before making them (Finalize settles them)"
    set -l _ad; for _d in $SYSTEM_DESTINATIONS $USER_DESTINATIONS; contains -- (_post_hook_for_target "$_d") resolved nmdispatch nm regdom bluetooth nft cpupower sysctl udev envd wireplumber; and set -a _ad "$_d"; end # the files whose post-hook applies them live
    set -q argv[1]; and not contains -- "$argv[1]" $_ad; and return 0 # argv: a file about to land, or to get back the mode its daemon needs; others owe no apply
    set -l _prev (_pending_apply_load); set -l _owed
    for _d in $_ad
        contains -- "$_d" $_RY_DEPLOY_CHANGED_DSTS $_prev $argv; and set -a _owed "$_d"
    end
    test (count $_owed) -gt 0; or return 0
    test "$_owed" = "$_prev"; and return 0 # already on file for this boot: no rewrite, no log line per deploy
    if _pending_apply_write $_owed; _log "PENDING_APPLY_SAVED: $_owed"; else; _log "PENDING_APPLY_SAVE_FAIL: $_RY_HOME_DIR/pending-apply"; end
    return 0
end
function _pending_apply_drop --argument-names dst --description "Strike an entry from the owed list: applied (a step of the full run, a post-hook) or never landed"
    set -l _all (_pending_apply_load); contains -- "$dst" $_all; or return 0 # not owed this boot: leave the file alone
    set -l _left; for _e in $_all; test "$_e" = "$dst"; or set -a _left "$_e"; end
    if set -q _left[1]
        if _pending_apply_write $_left; _log "PENDING_APPLY_DROPPED: $dst"; else; _log "PENDING_APPLY_SAVE_FAIL: $_RY_HOME_DIR/pending-apply"; end
        return 0
    end
    command rm -f -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null; and _log "PENDING_APPLY_DROPPED: $dst (nothing left owed)"; or _log "PENDING_APPLY_CLEAR_FAIL: $_RY_HOME_DIR/pending-apply"; return 0
end

# ── INSTALL PHASE 6: FINALIZE (NM + WIREPLUMBER RESTARTS + ORCHESTRATOR) ──
function _if_nm_restart --description "_install_finalize sub: Restart NetworkManager so the deployed wifi.backend/powersave drop-in applies (rc 1: still owed)"
    if test "$_RY_PROFILE_USES_WIFI_BACKEND" = false; _info "NetworkManager not managed — skipping the restart"; _phase_record "Finalize: NetworkManager restart" SKIP "NetworkManager backend not active"; return 0; end
    if not contains -- /etc/NetworkManager/conf.d/99-cachyos-nm.conf $argv # unchanged bytes, none owed: no reconnect blip on idempotent re-runs
        _log "NM_RESTART_SKIP_UNCHANGED: drop-in not changed this run, no restart owed"
        _phase_record "Finalize: NetworkManager restart" SKIP "drop-in unchanged (no restart pending)"; return 0
    end
    if not command -q NetworkManager
        _warn "NetworkManager config deployed but NetworkManager not installed — restart skipped; install networkmanager, then a re-run enables NetworkManager.service, which reads the drop-in"
        _log "NM_RESTART_SKIP_NO_NM: context=finalize"; _phase_record "Finalize: NetworkManager restart" WARN "NetworkManager not installed"; return 0
    end
    if set -l _h (_nm_restart_held)
        set -l _how "over Wi-Fi"; set -l _or "after switching to ethernet"; test "$_h[2]" = route_unread; and begin; set _how "with the route unread"; set _or "at this machine's own console"; end
        set -l _r DEFER; set -l _cell "$_how — applies next boot"; set -l _ab (_applies_at_boot NetworkManager.service); or begin; set _r WARN; set _cell "deferred $_how — unit not enabled"; end # no DEFER: that result means applies at next boot
        _warn "NetworkManager restart deferred — $_h[1]; drop-in $_ab"
        _info "  Or, $_or: sudo systemctl restart NetworkManager"; _log "NM_RESTART_DEFERRED: reason=$_h[2] context=finalize"
        _phase_record "Finalize: NetworkManager restart" $_r "$_cell"; return 1
    end
    _info "NetworkManager will restart (D-Bus disconnect expected)"
    if not _run sudo -n systemctl restart -- NetworkManager.service
        if set -l _cap (_run_capped); _warn "NetworkManager restart $_cap[1] (non-fatal)"; _log "NM_RESTART_TIMEOUT: context=finalize"; _phase_record "Finalize: NetworkManager restart" WARN "$_cap[2]"; return 1; end
        set -l _why "restart failed"; set -l _cell "restart failed (applies next boot)"; set -l _key NM_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "restart not run ($_nr[1])"; set _cell "not run ($_nr[1]); applies next boot"; set _key NM_RESTART_$_nr[2]; end
        set -l _ab (_applies_at_boot NetworkManager.service); or set _cell (string replace "applies next boot" "unit not enabled" -- "$_cell")
        _warn "NetworkManager $_why — drop-in $_ab (non-fatal)"; _log "$_key: context=finalize"; _phase_record "Finalize: NetworkManager restart" WARN "$_cell"; return 1 # failed or not run: nothing to settle
    else
        _phase_record "Finalize: NetworkManager restart" PASS "restarted"
    end
    set -l _nm_delay $NM_RESTART_DELAY; string match -qr '^\d+\z' -- "$_nm_delay"; or set _nm_delay 3 # guard non-integer override
    command sleep $_nm_delay </dev/null 2>/dev/null; or _warn "Sleep interrupted during the NetworkManager restart settle window"; return 0
end
function _if_wireplumber_restart --description "_install_finalize sub: Try-restart WirePlumber so a changed or owed bluez5.roles drop-in applies (rc 1: still owed)"
    if not contains -- "$HOME/.config/wireplumber/wireplumber.conf.d/51-ry-bluez-roles.conf" $argv # unchanged bytes, none owed: no audio blip
        _log "WIREPLUMBER_RESTART_SKIP_UNCHANGED: drop-in not changed this run, no restart owed"
        _phase_record "Finalize: WirePlumber restart" SKIP "bluez5.roles unchanged (no restart pending)"; return 0
    end
    if not _has_user_bus_active
        _info "Skipping WirePlumber restart (no active user bus) — bluez5.roles applies at next graphical login"; _log "WIREPLUMBER_RESTART_SKIP: no active user bus"
        _phase_record "Finalize: WirePlumber restart" SKIP "no active user bus (applies at next login)"; return 0
    end
    _has_wireplumber; set -l _hu $status
    if test "$_hu" -eq 2
        _warn "wireplumber.service not restarted (user manager query failed) — bluez5.roles applies at next boot or login (non-fatal)"; _log "WIREPLUMBER_RESTART_NORUN: context=finalize"
        _phase_record "Finalize: WirePlumber restart" WARN "user manager query failed (applies next boot)"; return 1
    end
    if test "$_hu" -ne 0
        set -l _w "not installed"; test "$_hu" -eq 3; and set _w "masked, not restarted"
        _log "WIREPLUMBER_RESTART_SKIP: wireplumber.service $_w"; _phase_record "Finalize: WirePlumber restart" SKIP "wireplumber.service $_w"
        return 0
    end
    if _run systemctl --user try-restart -- wireplumber.service # try-restart: never starts it outside a session
        _phase_record "Finalize: WirePlumber restart" PASS "bluez5.roles changed or owed; restarts if running"; return 0
    else if set -l _cap (_run_capped)
        _warn "wireplumber.service restart $_cap[1] (non-fatal)"; _log "WIREPLUMBER_RESTART_TIMEOUT: context=finalize"; _phase_record "Finalize: WirePlumber restart" WARN "$_cap[2]"
    else
        set -l _why "restart failed"; set -l _cell "restart failed (non-fatal)"; set -l _key WIREPLUMBER_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "restart not run ($_nr[1])"; set _cell "not run ($_nr[1]); applies next boot"; set _key WIREPLUMBER_RESTART_$_nr[2]; end
        _warn "wireplumber.service $_why — bluez5.roles applies at next boot or login (non-fatal)"; _log "$_key: context=finalize"
        _phase_record "Finalize: WirePlumber restart" WARN "$_cell"
    end
    return 1
end
function _if_settle_pending --argument-names nm_rc wp_rc pd_res --description "_install_finalize sub: Keep failed and deferred applies on the pending list; strike the rest"
    set -l _owed $argv[4..]; set -l _still; set -l _gone
    for _d in $SYSTEM_DESTINATIONS $USER_DESTINATIONS
        switch (_post_hook_for_target "$_d")
            case resolved nft regdom; contains -- "$_d" $_owed; and set -a _still "$_d" # its step strikes it once applied: still listed, it failed
            case nm; test "$nm_rc" -ne 0; and set -a _still "$_d"
            case envd; test "$pd_res" = WARN; and set -a _still "$_d"
            case wireplumber; test "$wp_rc" -ne 0; and set -a _still "$_d"
        end
    end
    for _d in $_owed; contains -- "$_d" $_still; or set -a _gone "$_d"; end # applied, or left to the reboot or login
    if not set -q _still[1]
        if command rm -f -- "$_RY_HOME_DIR/pending-apply" 2>/dev/null; set -q _gone[1]; and _log "PENDING_APPLY_DROPPED: $_gone (Finalize ran)"; else; _log "PENDING_APPLY_CLEAR_FAIL: $_RY_HOME_DIR/pending-apply (a re-run this boot re-applies)"; end
    else if test "$_owed" = "$_still" # on file already: no rewrite, no second SAVED row
    else if _pending_apply_write $_still
        _log "PENDING_APPLY_SAVED: $_still"; set -q _gone[1]; and _log "PENDING_APPLY_DROPPED: $_gone (Finalize ran)"
    else
        _log "PENDING_APPLY_SAVE_FAIL: $_RY_HOME_DIR/pending-apply"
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
                _has_powerdevil; set -l _hu $status
                if test "$_hu" -eq 2
                    _warn "plasma-powerdevil.service not restarted (user manager query failed) — POWERDEVIL_NO_DDCUTIL applies at next boot or login (non-fatal)"; _log "POWERDEVIL_RESTART_NORUN: context=finalize"
                    set _pd_res WARN; set _pd_ev "user manager query failed (applies next boot)"
                else if test "$_hu" -eq 1
                    set _pd_ev "plasma-powerdevil.service not installed"
                else if test "$_hu" -eq 3
                    set _pd_ev "plasma-powerdevil.service masked, not restarted"
                else if _run systemctl --user try-restart -- plasma-powerdevil.service # try-restart: never starts it outside a session
                    set _pd_res PASS; set _pd_ev "environment.d changed or owed"
                else if set -l _cap (_run_capped)
                    _warn "plasma-powerdevil.service restart $_cap[1] (non-fatal)"; _log "POWERDEVIL_RESTART_TIMEOUT: context=finalize"; set _pd_res WARN; set _pd_ev "$_cap[2]"
                else
                    set -l _why "restart failed"; set _pd_ev "restart failed (non-fatal)"; set -l _key POWERDEVIL_RESTART_FAIL
                    set -l _nr (_run_norun); and begin; set _why "restart not run ($_nr[1])"; set _pd_ev "not run ($_nr[1]); applies next boot"; set _key POWERDEVIL_RESTART_$_nr[2]; end
                    _warn "plasma-powerdevil.service $_why — POWERDEVIL_NO_DDCUTIL applies at next boot or login (non-fatal)"; _log "$_key: context=finalize"; set _pd_res WARN
                end
            end
        else if set -l _cap (_run_capped)
            set -l _pd ""; if contains -- "$HOME/.config/environment.d/10-environment.conf" $_apply; set _pd "; plasma-powerdevil.service not restarted, so POWERDEVIL_NO_DDCUTIL applies at next boot or login"; set _pd_res WARN; set _pd_ev "user daemon-reload not finished; applies next boot"; end
            _warn "systemctl --user daemon-reload $_cap[1]$_pd (non-fatal)"; _log "USER_DAEMON_RELOAD_TIMEOUT: context=finalize"
            _phase_record "Finalize: systemctl --user reload" WARN "$_cap[2]"
        else
            set -l _why failed; set -l _cell "daemon-reload failed (non-fatal)"; set -l _key USER_DAEMON_RELOAD_FAIL
            set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _cell "not run ($_nr[1])"; set _key USER_DAEMON_RELOAD_$_nr[2]; end
            _warn "systemctl --user daemon-reload $_why — re-login refreshes the user session (non-fatal)"; _log "$_key: context=finalize"
            _phase_record "Finalize: systemctl --user reload" WARN "$_cell"
            if contains -- "$HOME/.config/environment.d/10-environment.conf" $_apply; set _pd_res WARN; set _pd_ev "user daemon-reload failed; applies next boot"; set -q _nr[1]; and set _pd_ev "reload not run ($_nr[3]); applies next boot"; end
        end
    else
        _info "Skipping systemctl --user daemon-reload (no active user bus — log in graphically or run loginctl enable-linger)"; _log "USER_DAEMON_RELOAD_SKIP: no active user bus"
        _phase_record "Finalize: systemctl --user reload" SKIP "no active user bus"; contains -- "$HOME/.config/environment.d/10-environment.conf" $_apply; and set _pd_ev "no active user bus (applies at next login)"
    end
    _phase_record "Finalize: PowerDevil env re-apply" $_pd_res "$_pd_ev"; _if_wireplumber_restart $_apply; set -l _wp_rc $status; _if_trim_pacman_cache; _if_nm_restart $_apply; set -l _nm_rc $status
    _if_settle_pending $_nm_rc $_wp_rc $_pd_res $_owed
    return 0
end

# ── PHASE DISPATCH (_rdi_run_phases + OPTIONAL INDEXERS) ──
function _rrp_optional_indexer --argument-names cmd label --description "_rdi_run_phases sub: Run an optional indexer (updatedb / pkgfile) and record phase"
    set -l flag $argv[3..-1]
    if not command -q $cmd; _phase_record "Packages: $label" "--" "not installed"; return 0; end
    if _run sudo -n $cmd $flag
        _phase_record "Packages: $label" PASS "ok"
    else
        set -l _why "failed (non-fatal)"; set -l _key INDEXER_FAIL; set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key INDEXER_$_nr[2]; end
        _warn "$label $_why"; _log "$_key: cmd=$cmd ($_why)"; _phase_record "Packages: $label" WARN "$_why"
    end
end
function _rdi_run_phases --description "_ry_do_install sub: Run pkgs/sys/services phases"
    not _install_packages; and set -g INSTALL_HAD_ERRORS true
    set --erase -g _RY_SYSTEMD_VER_TRIED; _resolve_systemd_ver # -Syu may have upgraded systemd: unit states and boot entries go by the new version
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
        if test "$_RY_MKI_REVERTED" = true; set _cfg_res WARN; set _cfg_ev "$_cfg_ev, mkinitcpio.conf held" # seed rollback stands: -Syu failed or was skipped
        else if set -q _RY_FILE_WARNED; set _cfg_res WARN; set _cfg_ev "$_cfg_ev; see [WARN] above"; end # the seed's too: a mode, owner, or backup copy that failed
        _phase_record "Configuration: file deployment" $_cfg_res "$_cfg_ev"
    else
        set -g INSTALL_HAD_ERRORS true; set -l _dw "see JSONL log"; sudo -n true 2>/dev/null; or set _dw "sudo cache lapsed"
        _phase_record "Configuration: file deployment" FAIL "$_RY_DEPLOY_CHANGED_COUNT deployed, $_RY_DEPLOY_IDEMPOTENT_COUNT idempotent, $_dw"
    end
    set --erase _RY_FILE_WARNED # the fstab row reads its own
    _pending_apply_save # owed applies outlive a run that stops before making them
    _install_configure_services; or set -g INSTALL_HAD_ERRORS true; test "$INSTALL_HAD_ERRORS" = true; and return 1
    return 0
end

# ── RUN-SUMMARY MATRIX RENDERER (STDERR-ONLY; JSONL IS THE DURABLE RECORD) ──
function _rdi_elapsed --description "_progress_done and _rdi_render_matrix sub: Format elapsed seconds since _PROG_START as 'Ns' or 'Nm Ms'"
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
    set -l _w_c 34; set -l _w_e 50; set -l _w_l $_w_e; set -l _cols (test -t 2; and command -q tput; and command tput cols <&2 2>/dev/null) # stdin from the fd-2 tty, as in _progress_init
    string match -qr '^\d+$' -- "$_cols"; and test "$_cols" -ge 64; and set _w_l (math "min($_w_e, $_cols - $_w_c - 11)") # below 95 columns the evidence goes on in the next line, broken at a blank
    set -l _rule (string repeat -n (math "$_w_c + $_w_l + 11") -- '─')
    set -l _mtx_pass 0; set -l _mtx_warn 0; set -l _mtx_fail 0; set -l _mtx_defer 0; set -l _mtx_skip 0; set -l _mtx_na 0; set -l _swap
    set -q _RY_OUTPUT_BROKEN; or printf '%s\n' "" "ry-install v$VERSION — RUN SUMMARY" $_rule >&2; or _output_broken # stderr gone: tally and log only
    for _row in $_RY_PHASE_RESULTS
        set -l _p (string split '│' -- $_row)
        test (string length -- $_p[1]) -gt "$_w_c"; and _log "MATRIX_TRUNCATED: check "(string length -- $_p[1])" > $_w_c chars: $_p[1]"
        if test (string length -- $_p[3]) -gt "$_w_e"
            _log "MATRIX_TRUNCATED: evidence "(string length -- $_p[3])" > $_w_e chars: $_p[3]"; test "$_p[1]" = "Packages: conflict swap"; and set _swap (string match -rg -- '(?:^|; )(removed .*)' $_p[3] | string replace -r -- '^' '  Swap   : ') # the cell cuts the list
        end
        set -l _ev (string sub -l $_w_e -- $_p[3]); test "$_w_l" -lt "$_w_e"; and set _ev (string match -ar -- "\S.{0,"(math "$_w_l - 1")"}(?!\S)|\S{$_w_l}" "$_ev")
        set -q _RY_OUTPUT_BROKEN; or printf '  %s  %s  %s\n' (string pad -r -w 5 -- $_p[2]) (string pad -r -w $_w_c -- (string sub -l $_w_c -- $_p[1])) "$_ev[1]" >&2; or _output_broken
        for _el in $_ev[2..-1]; set -q _RY_OUTPUT_BROKEN; or printf '  %s  %s  %s\n' (string pad -w 5 -- '') (string pad -w $_w_c -- '') $_el >&2; or _output_broken; end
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
    contains -- "$_v" FAIL FAIL-BOOT-CRITICAL PREFLIGHT; and set _next "review FAIL/WARN above · re-run ry-install (idempotent)"
    test "$_v" = FAIL; and set -q _RY_NFT_KMODS_GONE; and set _next "review FAIL/WARN above · reboot · re-run ry-install (idempotent)" # nftables modules gone: a re-run before the reboot fails the same row
    set -l _tot "  Totals : $_mtx_pass PASS · $_mtx_warn WARN · $_mtx_fail FAIL · $_mtx_defer DEFER · $_mtx_skip SKIP · $_mtx_na N/A" "  Elapsed: "(_rdi_elapsed)"   ·   Verdict: $_v"
    set -q _RY_OUTPUT_BROKEN; or printf '%s\n' $_rule $_tot $_swap "  Log    : $LOG_FILE" "  Next   : $_next" "" >&2; or _output_broken
    _log "MATRIX_RENDERED: rows="(count $_RY_PHASE_RESULTS)" pass=$_mtx_pass warn=$_mtx_warn fail=$_mtx_fail defer=$_mtx_defer skip=$_mtx_skip na=$_mtx_na verdict=$_v"
end

# ── INSTALL SUMMARY: DO-NOT-REBOOT BANNER + MANUAL STEPS ──
function _boot_leftovers --argument-names boot --description "_idf_boot_crit_banner sub: What a kernel that is no longer installed left in the way of the rebuild or the next check: a mkinitcpio preset for its lost image, an empty image, or a boot entry for a lost one"
    set -q _RY_KERNELS[1]; or return 0 # no kernel known: none is known to be gone
    for _f in (sudo -n find -H /etc/mkinitcpio.d -maxdepth 1 -type f -name '*.preset' ! -name '.*' -print0 2>/dev/null | string split0)
        contains -- (path basename -- "$_f" | string replace -r -- '\.preset$' '') $_RY_KERNELS; and continue
        for _kv in (sudo -n cat -- "$_f" 2>/dev/null | string match -rg -- '^\s*[A-Za-z0-9_]+_kver=["\']?(/[^"\'\s#]+)'); sudo -n test -e "$_kv" 2>/dev/null; or not sudo -n true 2>/dev/null; or begin; echo "$_f"; break; end; end # mkinitcpio -P fails on it; a release number in place of a path is left alone
    end
    for _f in (sudo -n find -H "$boot" -maxdepth 1 -type f -empty '(' -name 'initramfs-*.img' -o -name 'vmlinuz-*' ')' -print0 2>/dev/null | string split0)
        contains -- (path basename -- "$_f" | string replace -r -- '^(initramfs|vmlinuz)-(.*?)(-fallback)?(\.img)?$' '$2') $_RY_KERNELS; or echo "$_f"
    end
    for _f in (sudo -n find -H "$boot/loader/entries" -maxdepth 1 -type f -iname '*.conf' ! -name '.*' ! -iname 'auto-*' -print0 2>/dev/null | string split0) # as systemd-boot lists them (auto- in any letter case from 257 on)
        set -l _ls (_pbs_entry_read "$_f"); test "$_ls[-1]" = linux; or continue
        set -l _kl (string replace -rf -- '^linux ' '' $_ls)[-1]; set -l _kn (path basename -- "$_kl" | string replace -rf -- '^vmlinuz-' ''); test -n "$_kn"; or continue
        contains -- "$_kn" $_RY_KERNELS; or sudo -n test -s "$boot/$_kl" 2>/dev/null; or not sudo -n true 2>/dev/null; or echo "$_f" # sdboot-manage gen drops it only under REMOVE_EXISTING=yes
    end
end
function _idf_boot_crit_banner --argument-names why --description "Forced DO-NOT-REBOOT recovery banner (full install, --install-file, signal teardown)"
    set -q -g _RY_BOOT_TRIED; or _resolve_boot_path >/dev/null; set -q -g _RY_ESP_TRIED; or _resolve_esp >/dev/null # steps read both
    set -l _head "DO NOT REBOOT — boot-critical failure (verdict: FAIL-BOOT-CRITICAL)"
    test "$MODE" = install-file; and set _head "DO NOT REBOOT — boot-critical failure (exit 4)" # --install-file prints no verdict
    test "$why" = interrupted; and set _head "DO NOT REBOOT — interrupted during the boot rebuild (initramfs or entries may be partial)"
    test "$why" = signal; and set _head "DO NOT REBOOT — boot-critical failure, then a signal ended the run" # no verdict or exit 4 follows
    test "$why" = pacman; and set _head "DO NOT REBOOT — interrupted during pacman (its post-transaction hooks, the initramfs among them, may not have run)"
    _log "ERR: $_head"; _msg_print --force ERR "$_head" # force bypasses QUIET
    set -l _bb /boot; test -n "$_RY_BOOT_PATH"; and set _bb "$_RY_BOOT_PATH" # resolved $BOOT; /boot when it stayed unresolved
    set -l _ko; test "$_RY_ESP_FALLBACK" = true; or set _ko (_kernel_hooks_owed); set -l _kr $status # ESP fallback: its mount comes first
    set -l _syu (_syu_cmd $_ko $_RY_PKG_OWED) # -Syu alone skips an up-to-date kernel, and its hooks with it, and no longer knows what a pass cut short left out
    set -l _mkd $_RY_GEN_MKD; set -l _gen $_RY_GEN_LDR; set -q _gen[1]; or set _gen (_hand_sudo)" sdboot-manage gen"
    set -l _pf "Let pacman finish"; string match -q -- '*/db.lck *' "$_syu"; and set _pf "pacman died holding its lock"
    set -l _then "the re-run completes it"; set -q _mkd[1]; and set _then "then $_mkd — $_then"; set -q _RY_PKG_OWED[1]; and set _then "then install what the upgrade left out: $_syu"; set -q _ko[1]; and set _then "then reinstall the kernel: $_syu"
    set -l _rm; set -l _own; test "$_RY_ESP_FALLBACK" = true; or for _f in (_boot_leftovers "$_bb") # a preset or an entry can be the user's own: renamed, not deleted, as mkinitcpio reads *.preset alone, and systemd-boot and sdboot-manage gen *.conf
        if string match -qir -- '\.(preset|conf)$' "$_f"; set -a _rm "sudo mv --backup=t "(string escape -- "$_f" "$_f.off" | string join -- ' '); set _own "     A file renamed to .off names a kernel that is not installed; if it is your own, give it its name back once that kernel's image is in place"
        else; set -a _rm "sudo rm -f "(string escape -- "$_f"); end # an empty image
    end
    set -l _fix "  2. Rebuild: "(string join '; ' -- $_rm (string join ' && ' -- $_mkd "sudo env -C / mkinitcpio -P" "$_gen" "sudo bootctl --graceful update")); _db_lck_held; and set _fix "$_fix (once no package manager holds /var/lib/pacman/db.lck)" # env -C /: typed in a FUSE mount of the user's own, which root may not enter, mkinitcpio fails
    set -q _ko[1]; and set _fix "  2. Reinstall the kernel, so that its pacman hooks run: $_syu"
    test "$_kr" -eq 3; and set _fix "  2. Let a kernel have an image and an entry in $_bb/ again — UKIs alone (USE_UKI=\"yes\" in /etc/sdboot-manage.conf.d/, or presets without an initramfs) are not supported; then "(string replace -- '  2. R' r "$_fix")
    test "$_RY_KERNELS" = linux-cachyos-eac; and set _fix "  2. Install another kernel: "(_syu_cmd $_ko $_RY_PKG_OWED linux-cachyos)" — linux-cachyos-eac alone is not supported, as sdboot-manage writes no entry for it"
    test "$why" = pacman; and set _fix "  2. $_pf: $_syu — the re-run then rebuilds the initramfs and entries"
    test "$_RY_ESP_FALLBACK" = true; and set _fix "  2. Check the ESP mount (findmnt /boot), then "(_again)" — ESP autodetect fell back to /boot: no sdboot-manage gen by hand"
    set -q _RY_BOOT_REFUSED; and set _fix "  2. Resolve the earlier FAIL row — a gate refused the boot rebuild; $_then"
    set -l _lw false; set -q _RY_LOG_WRITE_FAIL; and test "$_RY_LOG_WRITE_FAIL" = true; and set _lw true # _log stops at the first failed write: read after the head's _log
    set -q _RY_OUTPUT_BROKEN; and test -z "$why"; and set why unread # stderr gone: the FAIL row or [ERR] line may have gone with it, so step 2 names the log
    set -q _RY_BOOT_REFUSED; and test -n "$why"; and set _fix "  2. Resolve the failure the JSONL log records — the boot rebuild refuses until it is fixed; $_then" # a signal can precede the matrix
    set -q _RY_BOOT_REFUSED; and test -n "$why"; and test "$_lw" = true; and set _fix "  2. Resolve the earlier failure (JSONL log writes failed, so the log may not hold it) — the boot rebuild refuses until it is fixed; $_then"
    set -q _RY_BOOT_REFUSED; and test "$MODE" = install-file; and test -z "$why"; and set _fix "  2. Resolve the [ERR] above — a gate refused the boot rebuild; $_then" # no matrix
    set -l _rerun "  3. Re-run ry-install (idempotent) — only reboot once the verdict is PASS or PASS-WITH-WARNINGS"
    test "$MODE" = install-file; and set _rerun "  3. Re-run the same --install-file (idempotent) — only reboot once it exits 0; ry-install with no argument is no retry of it: it starts the full unattended install"
    set -l _lg "JSONL log captures the exact failure: $LOG_FILE"; test "$_lw" = true; and set _lg "JSONL log writes failed — the failure may be missing from: $LOG_FILE"
    set -l _steps "Recovery steps:" "  1. Inspect: sudo ls -la "(string escape -- "$_bb")"/; sudo bootctl list" "$_fix" $_own "$_rerun" "$_lg"
    for _bcl in $_steps
        _log "INFO: $_bcl"; _msg_print --force INFO "$_bcl"
    end
    set -q _RY_OUTPUT_BROKEN; and printf '%s\n' "" "[ERR] $_head" "[INFO] "$_steps >/dev/tty # stderr has no reader left, as when the same Ctrl-C ended a tee: this one warning goes to the terminal itself; without a terminal, fish's error line about it goes to that same stderr
    set --erase -g _RY_BOOT_CRIT_PENDING # printed in full: a teardown must not repeat it
end
function _rdi_hint --description "_rdi_summary, _eac_hint, and _lost_hint sub: Forced manual-step line (install pins QUIET, which hides _info)"; _log "INFO: "(string join -- " " $argv); _msg_print --force INFO $argv; end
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
    _log "INFO:   2. $_rb" # on screen: the matrix Next line
    set -l _post_uname (command getent passwd $_MY_UID 2>/dev/null | command head -n 1 | command awk -F: '{print $1}'); set -l _post_q (string escape -- "$_post_uname") # single resolve; quoted for the printed command
    if command -q pacman; and _pac_read pacman -Qq realtime-privileges >/dev/null 2>&1
        set -l _post_grp (command id -Gn -- "$_post_uname" 2>/dev/null | string split -- ' ')
        if test -n "$_post_uname"; and not contains -- realtime $_post_grp; and not begin; contains -- audio $_post_grp; and test -e /etc/security/limits.d/20-audio.conf; end # cachyos-settings gives audio rtprio 99, and the CachyOS installer puts its user in that group
            _rdi_hint "Manual step: sudo usermod -aG realtime $_post_q (then log out and back in) — PipeWire RT scheduling"
        end
    end
    set -q _RY_NFT_KMODS_GONE; and _rdi_hint "Manual step: /etc/nftables.conf NOT deployed — running kernel $_RY_NFT_KMODS_GONE's modules are gone (upgraded since boot), so nft -c could not validate it; reboot, then re-run $_RY_SELF"
    _eac_hint; _lost_hint; _ssh_hint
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
function _ir_validate_post_hooks --description "_init_runtime sub: Refuse to deploy when a _RY_POST_HOOKS tag lacks a handler, contradicts _RY_BOOT_CRITICAL_DSTS, or breaks destination mirror" # mirrors _ir_validate_keys
    set -l _seen_tags; set -l _mirror_dsts $SYSTEM_DESTINATIONS $USER_DESTINATIONS; set -l _mirror_n (count $_mirror_dsts)
    if test (count $_RY_POST_HOOKS) -ne "$_mirror_n"; _err_loud "_RY_POST_HOOKS count "(count $_RY_POST_HOOKS)" does not mirror destination count $_mirror_n — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
    for _i in (command seq $_mirror_n)
        set -l _mparts (string split -m1 '|' -- "$_RY_POST_HOOKS[$_i]"); set -l _mpat $_mparts[1]
        if not string match -q "$_mpat" -- "$_mirror_dsts[$_i]"; _err_loud "_RY_POST_HOOKS mirror break at index $_i: pattern '$_mpat' does not match destination '$_mirror_dsts[$_i]' — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
        contains -- "$_mirror_dsts[$_i]" $_RY_BOOT_CRITICAL_DSTS; set -l _in_list $status; contains -- "$_mparts[2]" loader cmdline boot; set -l _in_tags $status # the list gives a boot file its backup, taint, and gates, the tag its rebuild
        if test "$_in_list" -ne "$_in_tags"; _err_loud "_RY_POST_HOOKS tag '$_mparts[2]' and _RY_BOOT_CRITICAL_DSTS disagree on whether '$_mirror_dsts[$_i]' is a boot file — refusing to deploy"; _pre_dispatch_exit $EXIT_PREFLIGHT; end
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
function _idf_named_dsts --argument-names arg --description "Managed files an --install-file argument names: the one with that path, however its directory is spelled, else each that resolves to the same file"
    set -l _all $SYSTEM_DESTINATIONS $USER_DESTINATIONS; if contains -- "$arg" $_all; echo "$arg"; return 0; end
    command -q realpath; or return 1
    set -l _own (command realpath -m -- (path dirname -- "$arg") 2>/dev/null | string collect --allow-empty)/(path basename -- "$arg") # links in the directory resolved, one at the path itself not followed: it may lead to /dev/null, as others do
    for _d in $_all; test "$_own" = (command realpath -m -- (path dirname -- "$_d") 2>/dev/null | string collect --allow-empty)/(path basename -- "$_d"); and echo "$_d"; and return 0; end
    set -l _canon (command realpath -m -- "$arg" 2>/dev/null | string collect); test -n "$_canon"; or return 1
    if contains -- "$_canon" $_all; echo "$_canon"; return 0; end
    for _d in $_all; test "$_canon" = (command realpath -m -- "$_d" 2>/dev/null | string collect --allow-empty); and echo "$_d"; end
end
function _idf_dispatch_hook --argument-names target tag --description "_ry_do_install_file sub: Dispatch a post-hook tag to its _post_<tag> handler"
    if test -z "$tag"; or not functions -q "_post_$tag"; _err "BUG: unknown post-hook tag '$tag' (target=$target)"; return 1; end
    _post_$tag "$target"
end
function _ry_do_install_file --argument-names _mdst --description "Install a single managed file (the caller settled its managed path)"
    _log_section "INSTALL-FILE START"; set -l _use_sudo true; contains -- "$_mdst" $USER_DESTINATIONS; and set _use_sudo false
    _echo "── ry-install v$VERSION — Install Single File ──"
    set -l _if_content (_ry_get_file_content "$_mdst" 2>/dev/null) # format-validate before write (preflight parity)
    if test "$status" -ne 0; _err "Content generator failed for $_mdst — refusing to deploy"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    set -l _f0 $VERIFY_FAIL; if not _rvc_dispatch "$_mdst" $_if_content; _err_recap $_f0 "Embedded content failed format validation for $_mdst — refusing to deploy"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    set -l _if_tag (_post_hook_for_target "$_mdst") # 'boot' = mkinitcpio.conf, the one file whose change always needs mkinitcpio -P (a UKI holds /etc/kernel/cmdline too: _post_cmdline says so; modconf copies 60-ry-modules.conf too; no image holds amdxdna)
    if test "$_use_sudo" = true; and not _sudo_ready; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
    if contains -- "$_mdst" $_RY_BOOT_CRITICAL_DSTS; and not _ry_check_deps; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end # the boot cascade needs the install deps
    if contains -- "$_mdst" $_RY_BOOT_CRITICAL_DSTS # the cascade's ESP and pacman lock gates, before the write
        set -l _bp (_resolve_boot_path)
        if test -z "$_bp"; _err "Cannot resolve \$BOOT path — refusing to deploy $_mdst"; _log "INSTALL_FILE_BOOT_UNRESOLVED: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
        _esp_layout_ok "$_bp"; set -l _lo $status; if test "$_lo" -ne 0; set -l _k INSTALL_FILE_ESP_LAYOUT_REFUSED; test "$_lo" -eq 2; and set _k INSTALL_FILE_ESP_LAYOUT_LAPSE; _log "$_k: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
        if not _sdboot_fallback_vfat_ok; _log "INSTALL_FILE_SDBOOT_REFUSED: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end
        if test -f /var/lib/pacman/db.lck; _db_locked_err; _log "INSTALL_FILE_PACMAN_LOCKED: target=$_mdst"; _log_section "INSTALL-FILE END"; return $EXIT_PREFLIGHT; end # a transaction's hooks can build the same images and entries
        set -g _RY_BOOT_CONFS (_boot_confs "$_bp")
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
    if test "$_apply" = false; and contains -- "$_mdst" (_pending_apply_load) # a failed or deferred live-apply, or a mode that hid the file from its daemon, leaves the bytes current: the ledger still owes it
        set _apply true; _info "  $_mdst unchanged — running its owed live-apply (left unapplied this boot)"; _log "POST_HOOK_OWED_RERUN: target=$_mdst (bytes identical; pending-apply owes it)"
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
        if _mki_lock_refused; _log "POST_BOOT_REBUILD_LOCKED: step=mkinitcpio target=$target"; return $EXIT_BOOT_CRIT; end
        _run sudo -n mkinitcpio -P; set _rc $status
        if test "$_rc" -ne 0; _pb_cascade_fail mkinitcpio "$target" $_rc; return $EXIT_BOOT_CRIT; end
    end
    if not _sdboot_fallback_vfat_ok; _log "POST_BOOT_SDBOOT_REFUSED: target=$target"; return $EXIT_BOOT_CRIT; end
    _run sudo -n LC_ALL=C.UTF-8 sdboot-manage gen; set _rc $status # C.UTF-8: its grep -P refuses a multibyte locale that is not UTF-8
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
function _post_cmdline --argument-names target --description "Post-hook: sdboot-manage gen + bootctl update only (cmdline is no input of an initramfs, only of a UKI: gen rebuilds its own, a hint names the others)"
    set -l _sbm (_pac_read pacman -Q -- systemd-boot-manager 2>/dev/null | string match -rg -- '^\S+ (?:\d+:)?(\d+)') # 22 builds the options line from this file alone; from 23, LINUX_OPTIONS follows it, and an unknown version reads as 23 and later
    set -l _from "from $target, then LINUX_OPTIONS in /etc/sdboot-manage.conf"; test -n "$_sbm"; and test "$_sbm" -lt 22; and set _from "from LINUX_OPTIONS in /etc/sdboot-manage.conf, not $target"
    test -n "$_sbm"; and test "$_sbm" -eq 22; or _info "  sdboot-manage builds the entries' options $_from — for a KERNEL_PARAMS change, --install-file /etc/sdboot-manage.conf too"
    set -l _uk (sudo -n find -L /etc/mkinitcpio.d -maxdepth 1 -name '*.preset' -type f -exec grep -lE '^[[:alnum:]_]+_(uki|efi_image)=["\']?[^"\'[:space:]#]' '{}' + 2>/dev/null | string match -rg -- '([^/]+)\.preset$') # -L: mkinitcpio -P reads a linked preset too; an indented line is from sdboot-manage's own UKI mode: its gen, the next step, rebuilds that UKI, or turns it back into an image once the mode is off
    set -q _uk[1]; and _info "  A kernel built as a UKI ($_uk) keeps the command line of its last build — for a KERNEL_PARAMS change, --install-file /etc/mkinitcpio.conf too, which runs mkinitcpio -P"
    _post_boot_apply "$target" true
end
function _post_loader --argument-names target --description "Post-hook: sdboot-manage gen + bootctl update only (loader.conf, sdboot-manage.conf: not initramfs inputs)"
    if test "$target" = /etc/sdboot-manage.conf
        set -l _sbm (_pac_read pacman -Q -- systemd-boot-manager 2>/dev/null | string match -rg -- '^\S+ (?:\d+:)?(\d+)') # 21 builds the options line from LINUX_OPTIONS alone, 22 from /etc/kernel/cmdline alone; from 23, LINUX_OPTIONS follows it, and an unknown version reads as 23 and later
        set -l _from "from /etc/kernel/cmdline, then LINUX_OPTIONS in $target"; test -n "$_sbm"; and test "$_sbm" -eq 22; and set _from "from /etc/kernel/cmdline, not $target"
        test -n "$_sbm"; and test "$_sbm" -lt 22; or _info "  sdboot-manage builds the entries' options $_from — for a KERNEL_PARAMS change, --install-file /etc/kernel/cmdline too"
    end
    _post_boot_apply "$target" true
end

# ── POST-HOOKS: NON-BOOT LIVE-APPLY (SERVICE/CONFIG; FAILURES NON-FATAL, EXIT 0) ──
function _post_resolved --argument-names target --description "Post-hook: restart systemd-resolved"
    if not _run sudo -n systemctl restart -- systemd-resolved.service
        if set -l _cap (_run_capped); _warn "systemd-resolved restart $_cap[1] (non-fatal; file deployed)"; _log "POST_RESOLVED_RESTART_TIMEOUT: target=$target"; return 0; end
        set -l _why "restart failed"; set -l _key POST_RESOLVED_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "restart not run ($_nr[1])"; set _key POST_RESOLVED_RESTART_$_nr[2]; end
        _warn "systemd-resolved $_why — drop-in "(_applies_at_boot systemd-resolved.service)" (non-fatal; file deployed)"; _log "$_key: target=$target"; return 0
    end
    _resolved_confd_closed; or _ok "systemd-resolved restarted — drop-in applied"
    _pending_apply_drop "$target" # restarted: a later run owes nothing
    return 0
end
function _post_logind --argument-names target --description "Post-hook: report a logind change (applies at next boot or on SIGHUP reload)"; _info "Logind config $target changed — applies at next boot, or now via: sudo systemctl kill -s HUP systemd-logind"; return 0; end
function _post_nmdispatch --argument-names target --description "Post-hook: daemon-reload after NetworkManager-dispatcher logging drop-in change"
    if not _run sudo -n systemctl daemon-reload
        if set -l _cap (_run_capped); _warn "systemctl daemon-reload $_cap[1] (non-fatal; file deployed)"; _log "POST_NMDISPATCH_RELOAD_TIMEOUT: target=$target"; return 0; end
        set -l _why failed; set -l _key POST_NMDISPATCH_RELOAD_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_NMDISPATCH_RELOAD_$_nr[2]; end
        _warn "systemctl daemon-reload $_why — dispatcher LogLevelMax applies at next boot (non-fatal; file deployed)"
        _log "$_key: target=$target"; return 0
    end
    _ok "systemctl daemon-reload done — dispatcher LogLevelMax=$NM_DISPATCHER_LOGLEVELMAX applies at its next activation"
    _pending_apply_drop "$target" # applied: a later run owes nothing
    return 0
end
function _post_nm --argument-names target --description "Post-hook: restart NetworkManager; deferred when Wi-Fi is, or may be under, the active route"
    if not command -q NetworkManager
        _warn "NetworkManager config deployed but NetworkManager not installed — restart skipped; install networkmanager, then enable its unit, which reads the drop-in as it starts: sudo systemctl enable NetworkManager.service"
        _log "POST_NM_SKIP_NO_NM: target=$target"; _pending_apply_drop "$target"; return 0
    end
    if set -l _h (_nm_restart_held)
        _warn "NetworkManager config deployed but restart deferred — $_h[1]"
        set -l _ab (_applies_at_boot NetworkManager.service); and set _ab "will not take effect until next boot or a manual restart"
        _info "  Config change $_ab"; _log "POST_NM_RESTART_DEFERRED: reason=$_h[2] target=$target"
        _pending_apply_save "$target" # filed before the write; rewrites only if that save failed
        return 0
    end
    if _run sudo -n systemctl restart -- NetworkManager.service
        _ok "NetworkManager restarted — drop-in applied"; _pending_apply_drop "$target" # applied: a later run owes nothing
    else if set -l _cap (_run_capped)
        _warn "NetworkManager restart $_cap[1] (non-fatal; file deployed)"; _log "POST_NM_RESTART_TIMEOUT: target=$target"
    else
        set -l _why "restart failed"; set -l _key POST_NM_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "restart not run ($_nr[1])"; set _key POST_NM_RESTART_$_nr[2]; end
        _warn "NetworkManager $_why — drop-in "(_applies_at_boot NetworkManager.service)" (non-fatal; file deployed)"; _log "$_key: target=$target"
    end
    return 0
end
function _post_sysctl --argument-names target --description "Post-hook: apply sysctl tunables"
    if not command -q sysctl
        _warn "sysctl(8) not found — tunables apply at next boot via systemd-sysctl.service"
        _info "  Install procps-ng for immediate apply: "(_hand_sudo)" pacman -Syu procps-ng"; _log "POST_SYSCTL_SKIP_NO_SYSCTL: target=$target"; return 0
    end
    _run sudo -n sysctl -p "$target"; set -l _sc_rc $status # the file alone: --system would set the vendor keys again (udev raised vm.swappiness for zram) and skip an unknown key with rc 0
    test "$_sc_rc" -eq 1; and string match -qr -- '^\s*-' $SYSCTL_VALUES; and begin; _run sudo -n sysctl -r '^[^-]' -p "$target"; set _sc_rc $status; end # sysctl.d's - prefix lets a key fail, but sysctl -p exits 1 all the same if the kernel lacks it: the other lines alone decide
    if test "$_sc_rc" -ne 0
        set -l _why "a key of the drop-in failed; the keys that loaded are live"; set -l _next "  Fix or drop the key sysctl rejected above (SYSCTL_VALUES in both scripts), then re-run $_RY_SELF --install-file $target"
        set -l _w "failed (rc=$_sc_rc)"; set -l _key POST_SYSCTL_APPLY_FAIL
        contains -- "$_sc_rc" 124 137; and begin; set _w "timed out or was killed (rc=$_sc_rc)"; set _key POST_SYSCTL_APPLY_TIMEOUT; set _why "the tunables apply at next boot"; set _next "  Retry: sudo sysctl -p $target"; end # timeout(1) or a kill
        set -l _nr (_run_norun); and begin; set _w "not run ($_nr[1])"; set _key POST_SYSCTL_APPLY_$_nr[2]; set _why "the tunables apply at next boot"; set _next "  Retry: sudo sysctl -p $target"; end
        _warn "sysctl -p $_w — $_why (non-fatal; file deployed)"
        _info "$_next"; _log "$_key: target=$target rc=$_sc_rc"; return 0
    end
    _ok "sysctl tunables applied (sysctl -p)"; _pending_apply_drop "$target"; return 0 # applied: a later run owes nothing
end
function _post_mangohud --argument-names target --description "Post-hook: report a MangoHud.conf change (MangoHud re-reads the file it was started with)"
    _info "MangoHud $target changed — running games and Vulkan apps that use this file read it now, others at their next launch (no service restart needed)"
    _info "  Toggle the HUD in-app with Shift_R+F12 (MangoHud default)"; return 0
end
function _post_envd --argument-names target --description "Post-hook: env-generator re-run + PowerDevil re-apply after environment.d change"
    _info "environment.d $target changed — log out and back in (or restart the user session) to apply session-wide"
    _info "  Active systemd --user services retain the old environment until restarted"
    if not _has_user_bus_active
        _info "  No active user bus — POWERDEVIL_NO_DDCUTIL applies at next graphical login"; _log "POST_ENVD_SKIP: no active user bus target=$target"; return 0
    end
    if not _run systemctl --user daemon-reload # re-runs systemd.environment-generator(7)
        if set -l _cap (_run_capped); _warn "systemctl --user daemon-reload $_cap[1]; plasma-powerdevil.service not restarted (non-fatal; file deployed)"; _log "POST_ENVD_RELOAD_TIMEOUT: target=$target"; return 0; end
        set -l _why failed; set -l _key POST_ENVD_RELOAD_FAIL; set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_ENVD_RELOAD_$_nr[2]; end
        _warn "systemctl --user daemon-reload $_why — environment.d applies at next login (non-fatal; file deployed)"; _log "$_key: target=$target"
        return 0
    end
    _has_powerdevil; set -l _hu $status
    if test "$_hu" -eq 1; _ok "environment.d re-applied — user manager reloaded (no plasma-powerdevil.service)"; _log "POST_ENVD_NO_POWERDEVIL: target=$target"; _pending_apply_drop "$target"; return 0; end
    if test "$_hu" -eq 3; _info "environment.d re-applied — user manager reloaded; plasma-powerdevil.service masked, not restarted"; _log "POST_ENVD_SKIP: plasma-powerdevil.service masked target=$target"; return 0; end
    if test "$_hu" -eq 2
        _warn "plasma-powerdevil.service not restarted (user manager query failed) — POWERDEVIL_NO_DDCUTIL applies at next login (non-fatal; file deployed)"; _log "POST_ENVD_POWERDEVIL_NORUN: target=$target"; return 0
    end
    if not _run systemctl --user try-restart -- plasma-powerdevil.service # try-restart: never starts it outside a session
        if set -l _cap (_run_capped); _warn "plasma-powerdevil.service restart $_cap[1] (non-fatal; file deployed)"; _log "POST_ENVD_POWERDEVIL_TIMEOUT: target=$target"; return 0; end
        set -l _why failed; set -l _key POST_ENVD_POWERDEVIL_FAIL; set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_ENVD_POWERDEVIL_$_nr[2]; end
        _warn "plasma-powerdevil.service restart $_why — POWERDEVIL_NO_DDCUTIL applies at next login (non-fatal; file deployed)"
        _log "$_key: target=$target"; return 0
    end
    _ok "environment.d re-applied — user manager reloaded, plasma-powerdevil.service try-restarted (restarts only if running)"
    _pending_apply_drop "$target" # applied: a later run owes nothing
    return 0
end
function _post_wireplumber --argument-names target --description "Post-hook: try-restart wireplumber.service so the bluez5.roles drop-in applies"
    if not _has_user_bus_active
        _info "No active user bus — bluez5.roles applies at next graphical login"; _log "POST_WIREPLUMBER_SKIP: no active user bus target=$target"; return 0
    end
    _has_wireplumber; set -l _hu $status
    if test "$_hu" -eq 1
        _info "wireplumber.service not installed — bluez5.roles applies once WirePlumber runs"; _log "POST_WIREPLUMBER_SKIP: no wireplumber.service target=$target"
        _pending_apply_drop "$target"; return 0
    end
    if test "$_hu" -eq 3; _info "wireplumber.service masked, not restarted — bluez5.roles applies when WirePlumber next starts"; _log "POST_WIREPLUMBER_SKIP: wireplumber.service masked target=$target"; return 0; end
    if test "$_hu" -eq 2
        _warn "wireplumber.service not restarted (user manager query failed) — bluez5.roles applies at next login (non-fatal; file deployed)"; _log "POST_WIREPLUMBER_RESTART_NORUN: target=$target"; return 0
    end
    if not _run systemctl --user try-restart -- wireplumber.service # try-restart: never starts it outside a session
        if set -l _cap (_run_capped); _warn "wireplumber.service restart $_cap[1] (non-fatal; file deployed)"; _log "POST_WIREPLUMBER_RESTART_TIMEOUT: target=$target"; return 0; end
        set -l _why failed; set -l _key POST_WIREPLUMBER_RESTART_FAIL; set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_WIREPLUMBER_RESTART_$_nr[2]; end
        _warn "wireplumber.service restart $_why — bluez5.roles applies at next login (non-fatal; file deployed)"; _log "$_key: target=$target"
        return 0
    end
    _ok "wireplumber.service try-restarted (restarts only if running) — bluez5.roles applies as it starts"
    _pending_apply_drop "$target" # applied: a later run owes nothing
    return 0
end

# ── POST-HOOKS: HARDWARE + FIREWALL (CPUPOWER, NFT, REGDOM, BT, UDEV, MODPROBE) ──
function _post_cpupower --argument-names target --description "Post-hook: restart cpupower.service after /etc/default/cpupower-service.conf change"
    if not test -e /usr/lib/systemd/system/cpupower.service # the cpupower package ships the unit
        _warn "cpupower-service.conf deployed but cpupower not installed — restart skipped; install cpupower, then start its unit, which applies the governor: sudo systemctl enable --now cpupower.service"
        _log "POST_CPUPOWER_SKIP_NO_UNIT: target=$target"; return 0
    end
    set -l _cen; command -q systemctl; and set _cen (command systemctl is-enabled -- cpupower.service 2>/dev/null | string trim --); test -n "$_cen"; or set _cen unknown # only an enabled unit sets the governor at boot
    set -l _cb "applies at next boot"; test "$_cen" = enabled; or set _cb "is not applied at boot (cpupower.service is $_cen)"
    test "$_cen" = disabled; and set _cb "is not applied at boot (cpupower.service is disabled; by hand: sudo systemctl enable cpupower.service)"
    test "$_cen" = masked; and set _cb "is not applied at boot (cpupower.service is masked)"
    set -l _lv "live until reboot only"; test "$_cen" = unknown; and set _cb "applies at next boot if cpupower.service is enabled"; and set _lv live # a failed query is no verdict
    test "$_cen" = masked-runtime; and set _cb "applies at next boot if cpupower.service is enabled (masked until then: sudo systemctl unmask --runtime cpupower.service)" # that mask lives in /run and hides the enable state
    if not _run sudo -n systemctl restart -- cpupower.service
        if set -l _cap (_run_capped); _warn "cpupower.service restart $_cap[1] (non-fatal; file deployed)"; _log "POST_CPUPOWER_RESTART_TIMEOUT: target=$target is-enabled=$_cen"; return 0; end
        set -l _why failed; set -l _key POST_CPUPOWER_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_CPUPOWER_RESTART_$_nr[2]; end
        _warn "cpupower.service restart $_why — governor change $_cb (non-fatal; file deployed)"
        test "$_cen" = enabled; and _info "  Governor from /etc/default/cpupower-service.conf re-applies at next boot"; _log "$_key: target=$target is-enabled=$_cen"; return 0
    end
    _ok "cpupower.service restarted — governor applied"; _pending_apply_drop "$target" # applied: a later run owes nothing
    test "$_cen" = enabled; or begin; _warn "cpupower governor $_lv — it $_cb"; _log "POST_CPUPOWER_NOT_ENABLED: target=$target is-enabled=$_cen"; end
    return 0
end
function _post_nft --argument-names target --description "Post-hook: validate, then restart nftables.service to reload the ruleset"
    set -l _new false; contains -- "$target" $_RY_DEPLOY_CHANGED_DSTS; and set _new true # written by this run, so prevalidate ran; an owed re-run writes nothing
    if not command -q nft # nothing can load the ruleset yet
        set -l _w "nft(8) not installed — /etc/nftables.conf deployed but not validated or loaded; install nftables, then re-run $_RY_SELF --install-file $target"
        if test "$_new" = true; _msg_nocount WARN "$_w"; else; _warn "$_w"; end # prevalidate counted it
        _log "POST_NFT_SKIP_NO_NFT: target=$target"; return 0
    end
    set -l _nen; command -q systemctl; and set _nen (command systemctl is-enabled -- nftables.service 2>/dev/null | string trim --); test -n "$_nen"; or set _nen unknown # only an enabled unit loads the ruleset at boot
    set -l _nb "applies when the service next starts (at next boot)"; set -l _retry "sudo systemctl restart nftables.service"
    test "$_nen" = enabled; or set _nb "is not loaded at boot (nftables.service is $_nen)"
    test "$_nen" = disabled; and set _nb "is not loaded at boot (nftables.service is disabled; by hand: sudo systemctl enable nftables.service, then sudo ufw disable if ufw is on)"
    test "$_nen" = masked; and set _nb "is not loaded at boot (nftables.service is masked)"; and set _retry "sudo systemctl unmask nftables.service && sudo systemctl enable nftables.service && $_retry" # enable --now leaves an active unit as it is
    set -l _lv "live until reboot only"; test "$_nen" = unknown; and set _nb "applies at next boot if nftables.service is enabled"; and set _lv live # a failed query is no verdict
    test "$_nen" = masked-runtime; and set _nb "applies at next boot if nftables.service is enabled (masked until then)"; and set _retry "sudo systemctl unmask --runtime nftables.service && $_retry" # that mask lives in /run and hides the enable state
    test "$_nen" = not-found; and set _nb "is not loaded at boot (nftables.service is not installed)"; and set _retry (_hand_sudo)" pacman -Syu nftables && sudo systemctl enable nftables.service && $_retry" # its unit file is gone: only a reinstall brings it back
    _run sudo -n nft -c -f /etc/nftables.conf; set -l _nc_rc $status
    if test "$_nc_rc" -eq "$EXIT_RUN_TMPFAIL" # _run made no capture dir: nft never ran
        _warn "nft -c not run (no capture directory) — ruleset not reloaded (non-fatal; file deployed); retry: sudo nft -c -f /etc/nftables.conf && $_retry"
        _log "POST_NFT_VALIDATE_NORUN: target=$target rc=$_nc_rc"; return 0
    end
    if contains -- "$_nc_rc" 124 137 # timeout(1) or a kill: no verdict on the ruleset
        _warn "nft -c timed out or was killed (rc=$_nc_rc) — ruleset not reloaded (non-fatal; file deployed); retry: sudo nft -c -f /etc/nftables.conf && $_retry"
        _log "POST_NFT_VALIDATE_TIMEOUT: target=$target rc=$_nc_rc"; return 0
    end
    if test "$_nc_rc" -ne 0
        set -l _w "failed on the deployed /etc/nftables.conf"; test "$_new" = true; and set _w "$_w (it passed before the write: environment)"; set -l _key POST_NFT_VALIDATE_FAIL; _sudo_refused; and begin; set _w "not run (sudo cache lapsed)"; set _key POST_NFT_VALIDATE_LAPSE; end # sudo refused it
        set -l _rb "reboot, or"; test "$_nen" = enabled; or set _rb "the ruleset $_nb;"
        _warn "nft -c $_w — not reloaded (non-fatal; file deployed); $_rb retry: sudo nft -c -f /etc/nftables.conf && $_retry"
        _log "$_key: target=$target"; return 0
    end
    if _run sudo -n systemctl restart -- nftables.service # oneshot re-runs nft -f (no ExecReload)
        _ok "nftables ruleset applied (systemctl restart — oneshot re-runs nft -f)"; _ssh_hint; _pending_apply_drop "$target" # applied: a later run owes nothing
        test "$_nen" = enabled; or begin; _warn "nftables ruleset $_lv — it $_nb"; _log "POST_NFT_NOT_ENABLED: target=$target is-enabled=$_nen"; end
    else if set -l _cap (_run_capped)
        _warn "nftables restart $_cap[1] (non-fatal; file deployed)"; _log "POST_NFT_RESTART_TIMEOUT: target=$target"
    else
        set -l _why failed; set -l _key POST_NFT_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_NFT_RESTART_$_nr[2]; end
        _warn "nftables restart $_why — validated ruleset $_nb (non-fatal; file deployed); retry: $_retry"
        _log "$_key: target=$target"
    end
    return 0
end
function _post_regdom --argument-names target --description "Post-hook: apply wireless regdom after /etc/iw-regdomain change"
    _apply_wireless_regdom
    switch "$_RY_REGDOM_RESULT"
        case PASS
            _ok "Wireless regulatory domain $COUNTRY requested (iw reg set)"; _log "POST_REGDOM_APPLY_OK: target=$target"
        case WARN
            set -l _key POST_REGDOM_APPLY_FAIL; string match -q -- 'sudo cache lapsed*' "$_RY_REGDOM_EVIDENCE"; and set _key POST_REGDOM_APPLY_LAPSE
            set -q _RY_RUN_NOCAP[1]; and set _key POST_REGDOM_APPLY_NORUN
            string match -q -- 'iw(8) absent*' "$_RY_REGDOM_EVIDENCE"; and set _key POST_REGDOM_SKIP_NO_IW; _log "$_key: target=$target"
    end
    return 0
end
function _post_bluetooth --argument-names target --description "Post-hook: try-restart bluetooth.service (only if running) after /etc/bluetooth/main.conf change"
    if not test -e /usr/lib/systemd/system/bluetooth.service # bluez ships the unit; bluetoothctl comes from bluez-utils
        _warn "bluetooth/main.conf deployed but bluez not installed — restart skipped; install bluez, then start its unit, which reads the keys: sudo systemctl enable --now bluetooth.service"
        _log "POST_BT_SKIP_NO_BLUEZ: target=$target"; return 0
    end
    set -l _ben; command -q systemctl; and set _ben (command systemctl is-enabled -- bluetooth.service 2>/dev/null | string trim --)
    if contains -- "$_ben" masked masked-runtime # try-restart leaves a masked unit as it is, yet can exit 0
        _warn "bluetooth.service not restarted ($_ben) — config "(_applies_at_boot bluetooth.service)" (non-fatal; file deployed)"; _log "POST_BT_RESTART_SKIP: target=$target is-enabled=$_ben"; return 0
    end
    if _run sudo -n systemctl try-restart -- bluetooth.service
        _ok "bluetooth.service try-restarted (restarts only if running)"; _pending_apply_drop "$target" # applied: a later run owes nothing
    else if set -l _cap (_run_capped)
        _warn "bluetooth.service try-restart $_cap[1] (non-fatal; file deployed)"; _log "POST_BT_RESTART_TIMEOUT: target=$target"
    else
        set -l _why failed; set -l _key POST_BT_RESTART_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_BT_RESTART_$_nr[2]; end
        _warn "bluetooth.service try-restart $_why — config "(_applies_at_boot bluetooth.service)" (non-fatal; file deployed)"; _log "$_key: target=$target"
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
        if test "$_uv_rc" -eq "$EXIT_RUN_TMPFAIL"; or contains -- "$_uv_rc" 124 137; or begin; test "$_uv_rc" -ne 0; and _sudo_refused; end # no capture dir, timeout(1), a kill, or a sudo lapse: no verdict
            set -l _w "gave no verdict for $target (rc=$_uv_rc)"; set -l _key POST_UDEV_VERIFY_TIMEOUT; set -l _nr (_run_norun); and begin; set _w "not run for $target ($_nr[1])"; set _key POST_UDEV_VERIFY_$_nr[2]; end
            _warn "udevadm verify $_w — not reloaded or re-triggered, but udevd re-reads changed rules on its next event (non-fatal; file deployed); retry: sudo udevadm verify $target && sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=block --subsystem-match=cpu --action=change"
            _log "$_key: target=$target rc=$_uv_rc"; return 0
        end
        if test "$_uv_rc" -ne 0
            _warn "udevadm verify failed for $target — devices not re-triggered, but udevd re-reads changed rules on its next event (non-fatal; file deployed): fix its generator in both scripts, then re-run $_RY_SELF --install-file $target"
            _log "POST_UDEV_VERIFY_FAIL: target=$target"; return 0
        end
    else
        set -l _sv (set -q _RY_SYSTEMD_VER; and echo "unavailable (systemd $_RY_SYSTEMD_VER < 254)"; or echo "skipped (systemd version unknown)")
        _warn "udevadm verify $_sv — reloading $target unvalidated; check the rule by hand if you edited it"
        _log "POST_UDEV_VERIFY_SKIP: target=$target udevadm verify $_sv; reloading rule unvalidated"
    end
    if not _run sudo -n udevadm control --reload-rules
        set -l _why failed; set -l _key POST_UDEV_RELOAD_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_UDEV_RELOAD_$_nr[2]; end
        _warn "udevadm control --reload-rules $_why — udevd re-reads changed rules on its next event; existing devices update at next boot (non-fatal; file deployed)"
        _info "  Retry: sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=block --subsystem-match=cpu --action=change"
        _log "$_key: target=$target"; return 0
    end
    if _run sudo -n udevadm trigger --subsystem-match=block --subsystem-match=cpu --action=change # drm and input rules take effect on device add (boot, reconnect)
        _ok "udev rules reloaded; block and cpu devices re-triggered"; _pending_apply_drop "$target" # applied: a later run owes nothing
        _info "  Not re-triggered: the GPU level applies at the next boot, the controller rule when the controller reconnects" # drm needs an add event, and a live session keeps an input device as it found it
    else
        set -l _why failed; set -l _key POST_UDEV_TRIGGER_FAIL
        set -l _nr (_run_norun); and begin; set _why "not run ($_nr[1])"; set _key POST_UDEV_TRIGGER_$_nr[2]; end
        _warn "udevadm trigger $_why — scheduler/EPP apply at next boot or device event (non-fatal; file deployed)"; _log "$_key: target=$target"
    end
    return 0
end
function _post_modprobe --argument-names target --description "Post-hook: say that a modprobe.d change needs a reboot, and when the initramfs needs the new copy"
    _info "modprobe.d $target changed — modprobe reads it at module load: reboot, or rmmod/modprobe the affected module"
    if _ry_get_file_content "$target" 2>/dev/null | string match -qrv -- '^\s*(#|\z|blacklist\s+amdxdna\s*\z)' # modconf copies the file into the image, which holds amdgpu but no amdxdna
        _info "  The initramfs keeps the copy of its last build — for a module that loads there, such as amdgpu, --install-file /etc/mkinitcpio.conf too, which runs mkinitcpio -P"
    else; _info "  No initramfs rebuild needed for this file"; end
    return 0
end

# ── PRE-DISPATCH EXIT (ARGPARSE-ERROR + EARLY-BAIL LOG CLEANUP) ──
function _pre_dispatch_log_cleanup --description "_pre_dispatch_exit sub: Suppress lazy JSONL creation; before the header _ry_exit removes the empty log and dirs, after it appends a bail footer"; set -g _RY_LOG_SUPPRESS_CREATE true; end
function _pre_dispatch_exit --argument-names code --description "Pre-dispatch teardown: log/dir cleanup before the header, a bail footer after it; then exit"; _pre_dispatch_log_cleanup; _ry_exit $code; end
function _early_usage_exit --description "Print usage error to stderr, remove pre-dispatch log, exit EXIT_USAGE"; _ry_show_help >&2; _msg_print --force ERR "$argv"; _pre_dispatch_exit $EXIT_USAGE; end

# ── MAIN: ARGPARSE + MODE SELECTION ──
set -g MODE install; set -g INSTALL_FILE_TARGET ""
set -l _ORIG_ARGV $argv; set -g _RY_LOG_SUPPRESS_CREATE true # header not written: a _log must not create the JSONL ahead of it
argparse --name=(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (command basename -- (status filename | string collect) | string collect)) $_RY_ARGPARSE_SPEC -- $argv 2>/dev/null
set -l _argparse_rc $status
if test "$_argparse_rc" -ne 0
    set -l _ap_msg (begin; argparse --name=(string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' (command basename -- (status filename | string collect) | string collect)) $_RY_ARGPARSE_SPEC -- (string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' $_ORIG_ARGV) 2>&1 >/dev/null; end) # re-parse in a cmdsub block for the message: no /tmp file
    set -q _ap_msg[1]; and set _ap_msg (printf '%s\n' $_ap_msg[1..3] | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?' | string join -- '; ' | string trim --)
    test -n "$_ap_msg"; or set _ap_msg "Invalid arguments: "(string join ' ' -- (string escape -- $_ORIG_ARGV | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?'))
    _ry_show_help >&2
    _msg_print --force ERR "$_ap_msg"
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
        _msg_print --force WARN "realpath -m gave no path for "(string escape -- "$_if_val")" (failed or absent) — using literal path; managed-file validation may not match"; set -ga _RY_PERM_FIX_NOTICES "INSTALL_FILE_REALPATH_FAIL: $_if_val (literal path used)"
        set -g INSTALL_FILE_TARGET "$_if_val"
    end
end
test (count $argv) -gt 0; and _early_usage_exit "Unexpected positional argument(s): "(string join ' ' -- (string escape -- $argv | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?'))
if test "$MODE" = install-file # a usage check: settle which managed file is named before the _init_runtime gates
    set -l _if_named (_idf_named_dsts "$_flag_install_file[1]"); set -l _if_shown (string escape -- "$INSTALL_FILE_TARGET" | string replace -ra -- '[\x00-\x1f\x7f-\x9f\x{f680}-\x{f6ff}]|[^\x{0}-\x{10ffff}]' '?')
    if not set -q _if_named[1]; _msg_print --force ERR "Not a managed file: $_if_shown"; _msg_print --force INFO "Managed files:"; printf '  %s\n' $SYSTEM_DESTINATIONS $USER_DESTINATIONS >&2; _pre_dispatch_exit $EXIT_USAGE; end
    if set -q _if_named[2]; _msg_print --force ERR (count $_if_named)" managed files lead to $_if_shown — name one by its own path:"; printf '  %s\n' $_if_named >&2; _pre_dispatch_exit $EXIT_USAGE; end
    set -g INSTALL_FILE_TARGET "$_if_named[1]"
end
test "$MODE" != install; and set -g QUIET false

# ── MAIN: LOG RENAME + 0600 CREATE + JSONL HEADER ──
set -l mode_label $MODE
set -l new_log "$LOG_DIR/$mode_label-$TIMESTAMP.jsonl"; set -l old_log "$LOG_FILE"; set -l _log_rename_ok true
if test -f "$old_log"; and test "$old_log" != "$new_log"
    if not command mv -T -- "$old_log" "$new_log" 2>/dev/null
        if command cp -pT -- "$old_log" "$new_log" 2>/dev/null
            command rm -f -- "$old_log" 2>/dev/null
            _msg_print --force WARN "Log rename via mv failed; recovered via cp+rm: $old_log → $new_log"; set -ga _RY_PERM_FIX_NOTICES "LOG_RENAME_CP_FALLBACK: $old_log → $new_log"
        else
            set _log_rename_ok false # old path stays writable: keep logging there
            _msg_print --force WARN "Log rename failed (mv and cp both): $old_log → $new_log (keeping old path)"; set -ga _RY_PERM_FIX_NOTICES "LOG_RENAME_FAIL: kept $old_log"
        end
    end
end
test "$_log_rename_ok" = true; and set -g LOG_FILE "$new_log"
if test -L "$LOG_FILE"; command rm -f -- "$LOG_FILE" 2>/dev/null; _msg_print --force WARN "The log file was a symlink — removed; will re-create with 0600"; set -ga _RY_PERM_FIX_NOTICES "LOG_SYMLINK_REMOVED: $LOG_FILE"; end
if not test -f "$LOG_FILE"
    set -l _prev_umask 022; set -q umask; and set _prev_umask $umask
    set -g umask 0177
    if not command install -m 0600 -- /dev/null "$LOG_FILE" 2>/dev/null
        if not command touch -- "$LOG_FILE" 2>/dev/null; set -g umask $_prev_umask; _msg_print --force ERR "Failed to create log file: $LOG_FILE"; _ry_exit $EXIT_PREFLIGHT; end
        if not command chmod -- 600 "$LOG_FILE" 2>/dev/null; set -g umask $_prev_umask; command rm -f -- "$LOG_FILE" 2>/dev/null; _msg_print --force ERR "Failed to set 0600 on log file: $LOG_FILE"; _ry_exit $EXIT_PREFLIGHT; end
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
set -l _hdr_ts (command env LC_ALL=C date $_RY_TS_FMT) # quoted below: an empty date must not shift the fields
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
        _log "ERR: BUG: unknown mode '$MODE'"
        _msg_print --force ERR "BUG: unknown mode '$MODE'"
        _set_exit $EXIT_USAGE
end
_dc_settle # reap and tmpfile records precede the footer
_write_footer "$_RY_EXIT_CODE" ""
set -q _RY_LOG_WRITE_FAIL; and test "$_RY_LOG_WRITE_FAIL" = true; and _msg_print --force WARN "Log writes failed during this run — JSONL may be incomplete or removed (check disk space / file permissions under $LOG_DIR)"
not set -q _RY_LOG_WRITE_FAIL; and _msg_print --force INFO "Log file: $LOG_FILE"
exit $_RY_EXIT_CODE
