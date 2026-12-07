#!/bin/sh
set -eu

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$repo_dir/source.env"
. "$repo_dir/compat/docker-official-1.36.1.provenance"

target=${1:-}
case "$target" in
    aarch64)
        busybox_arch=aarch64
        ;;
    armv7|armv6)
        busybox_arch=arm
        ;;
    x86_64)
        busybox_arch=x86_64
        ;;
    x86)
        busybox_arch=i386
        ;;
    riscv64)
        busybox_arch=riscv64
        ;;
    loongarch64)
        busybox_arch=loongarch64
        ;;
    *)
        echo "usage: $0 {aarch64|armv7|armv6|x86_64|x86|riscv64|loongarch64}" >&2
        exit 2
        ;;
esac

build_root="$repo_dir/.build/$target"
source_archive="$build_root/busybox-$BUSYBOX_VERSION.tar.bz2"
docker_recipe="$build_root/docker-official-$BUSYBOX_VERSION.Dockerfile.builder"
dist_dir="$repo_dir/dist"

rm -rf "$build_root"
mkdir -p "$build_root" "$dist_dir"

for stale_artifact in \
    "$dist_dir/busybox-full-$target" \
    "$dist_dir/busybox-full-$target.config" \
    "$dist_dir/busybox-full-$target.applets" \
    "$dist_dir/busybox-docker-compatible-$target" \
    "$dist_dir/busybox-docker-compatible-$target.config" \
    "$dist_dir/busybox-docker-compatible-$target.applets" \
    "$dist_dir/busybox-docker-compatible-$target.not-needed" \
    "$dist_dir/busybox-docker-official-$target.config" \
    "$dist_dir/busybox-$target.build-env"
do
    rm -f "$stale_artifact"
done

if [ -n "${BUSYBOX_SOURCE_ARCHIVE:-}" ]; then
    cp "$BUSYBOX_SOURCE_ARCHIVE" "$source_archive"
else
    curl --fail --location --retry 5 --retry-all-errors \
        --output "$source_archive" "$BUSYBOX_SOURCE_URL"
fi

printf '%s  %s\n' "$BUSYBOX_SHA256" "$source_archive" | sha256sum -c -

curl --fail --location --retry 5 --retry-all-errors \
    --output "$docker_recipe" "$DOCKER_LIBRARY_BUSYBOX_RECIPE_URL"
printf '%s  %s\n' "$DOCKER_LIBRARY_BUSYBOX_RECIPE_SHA256" "$docker_recipe" \
    | sha256sum -c -

set_bool() {
    symbol=$1
    value=$2
    sed -i \
        -e "/^CONFIG_${symbol}=/d" \
        -e "/^# CONFIG_${symbol} is not set$/d" \
        .config
    if [ "$value" = y ]; then
        printf 'CONFIG_%s=y\n' "$symbol" >>.config
    else
        printf '# CONFIG_%s is not set\n' "$symbol" >>.config
    fi
}

set_number() {
    symbol=$1
    value=$2
    sed -i \
        -e "/^CONFIG_${symbol}=/d" \
        -e "/^# CONFIG_${symbol} is not set$/d" \
        .config
    printf 'CONFIG_%s=%s\n' "$symbol" "$value" >>.config
}

set_value() {
    symbol=$1
    value=$2
    sed -i \
        -e "/^CONFIG_${symbol}=/d" \
        -e "/^# CONFIG_${symbol} is not set$/d" \
        .config
    printf 'CONFIG_%s=%s\n' "$symbol" "$value" >>.config
}

prepare_source() {
    profile=$1
    profile_root="$build_root/$profile"
    source_dir="$profile_root/busybox-$BUSYBOX_VERSION"

    mkdir -p "$profile_root"
    tar -xjf "$source_archive" -C "$profile_root"
    cd "$source_dir"

    for patch_file in "$repo_dir"/patches/*.patch; do
        patch -p1 --input="$patch_file"
    done

    export ARCH="$busybox_arch"
    export KCONFIG_NOTIMESTAMP=1
    export SOURCE_DATE_EPOCH
    SOURCE_DATE_EPOCH=$(stat -c '%Y' "$source_dir")
}

configure_docker_official() {
    # Read setConfs and unsetConfs directly from the hash-verified, pinned
    # Docker Official Images musl recipe. Do not maintain a second local copy.
    make defconfig >/dev/null

    set_confs=$(sed -n \
        "/^[[:space:]]*setConfs='/,/^[[:space:]]*';/p" \
        "$docker_recipe" \
        | grep -oE 'CONFIG_[A-Z0-9_]+=[^[:space:]\\]+')
    unset_confs=$(sed -n \
        "/^[[:space:]]*unsetConfs='/,/^[[:space:]]*';/p" \
        "$docker_recipe" \
        | grep -oE 'CONFIG_[A-Z0-9_]+')

    for conf_value in $set_confs; do
        conf=${conf_value%%=*}
        symbol=${conf#CONFIG_}
        value=${conf_value#*=}
        set_value "$symbol" "$value"
    done
    for conf in $unset_confs; do
        set_bool "${conf#CONFIG_}" n
    done
    make oldconfig </dev/null >/dev/null

    # Trust the upstream parser only after checking every extracted directive
    # against the effective BusyBox configuration.
    for conf_value in $set_confs; do
        grep -qx "$conf_value" .config
    done
    for conf in $unset_confs; do
        if grep -q "^$conf=" .config; then
            echo "Docker upstream requested $conf to be disabled" >&2
            exit 1
        fi
    done
}

configure_docker_compatible() {
    configure_docker_official
    docker_base_config="$dist_dir/busybox-docker-official-$target.config"
    cp .config "$docker_base_config"

    # Request the complete internal Unicode tables. A later upstream may
    # already enable some or all of these options.
    set_bool UNICODE_COMBINING_WCHARS y
    set_bool UNICODE_WIDE_WCHARS y
    set_bool UNICODE_BIDI_SUPPORT y
    set_bool UNICODE_NEUTRAL_TABLE y
    make oldconfig </dev/null >/dev/null

    docker_compatible_needed=y
    if cmp -s "$docker_base_config" .config; then
        docker_compatible_needed=n
    fi
}

configure_full() {
    # allyesconfig is a starting point, not a compatibility guarantee. The
    # exclusions below include dependencies, release policy and command semantics;
    # not every n is a static-musl limitation. See docs/profiles/full-options.md.
    make allyesconfig >/dev/null

    set_bool EXTRA_COMPAT n                  # Omit larger GNU corner-case compatibility; a profile tradeoff.
    set_bool PAM n                           # No external static PAM stack; use the password database.
    set_bool FEATURE_UTMP n                  # No libc utmp session accounting in this musl profile.
    set_bool FEATURE_WTMP n                  # Login history depends on the excluded utmp accounting.
    set_bool INSTALL_NO_USR n                # Preserve normal /usr/bin and /usr/sbin applet install paths.
    set_bool SELINUX n                       # No external static libselinux/policy stack in the build.
    set_bool FEATURE_CLEAN_UP n              # Exit-only cleanup is for leak diagnostics; the OS reclaims it.
    set_bool NOMMU n                         # Do not force NOMMU; keep upstream architecture detection.
    set_bool DEBUG n                         # Release binaries do not need development debug information.
    set_bool DEBUG_PESSIMIZE n               # Keep compiler optimization instead of DEBUG's -O0 mode.
    set_bool DEBUG_SANITIZE n                # No sanitizer runtime/instrumentation in release binaries.
    set_bool UNIT_TEST n                     # Do not embed the unit-test applet in the released binary.
    set_bool WERROR n                        # Upstream warning drift must not alone fail cross-toolchain builds.
    set_bool WARN_SIMPLE_MSG n               # BusyBox developer API/style warnings, not a runtime capability.
    set_bool LOCALE_SUPPORT n                # Keep the profile independent of installed locale databases.
    set_bool UNICODE_USING_LOCALE n          # Use enabled internal Unicode tables instead of libc locale data.
    set_bool FEATURE_TAR_SELINUX n           # SELinux label extraction requires the excluded SELinux support.
    set_bool WHO n                          # Depends on FEATURE_UTMP; no current-session accounting source.
    set_bool W n                            # Depends on FEATURE_UTMP; no current-session accounting source.
    set_bool USERS n                        # Depends on FEATURE_UTMP; no current-session accounting source.
    set_bool FEATURE_VI_REGEX_SEARCH n       # vi uses GNU re_compile_pattern/re_search, unavailable in musl.
    set_bool FEATURE_FIND_CONTEXT n          # find -context depends on the excluded SELinux support.
    set_bool LAST n                         # Depends on FEATURE_WTMP; no login-history accounting source.
    set_bool FEATURE_LAST_FANCY n            # Extra last output has no consumer when LAST is disabled.
    set_bool FEATURE_MOUNT_NFS n             # Pre-2.6.23 NFS mount/RPC path only; modern NFS mounts remain.
    set_bool WALL n                         # Depends on FEATURE_UTMP to enumerate logged-in terminals.
    set_bool BBCONFIG n                     # Ship .config as release metadata, not an embedded duplicate.
    set_bool FEATURE_COMPRESS_BBCONFIG n     # No embedded bbconfig data exists to compress.
    set_bool RUNLEVEL n                     # SysV runlevel reads utmp, which this profile does not maintain.
    set_bool FEATURE_INETD_RPC n             # No legacy Sun RPC libc stack for inetd RPC registrations.
    set_bool FEATURE_UPTIME_UTMP_SUPPORT n   # Omit uptime's logged-in-user count; ordinary uptime remains.
    set_bool CHCON n                        # Changes SELinux context; requires the excluded SELinux stack.
    set_bool GETENFORCE n                    # Queries SELinux enforcement; requires the excluded stack.
    set_bool GETSEBOOL n                     # Queries SELinux booleans; requires the excluded stack.
    set_bool LOAD_POLICY n                   # Loads SELinux policy; requires the excluded stack.
    set_bool MATCHPATHCON n                  # Looks up SELinux file contexts; requires the excluded stack.
    set_bool RUNCON n                        # Runs under a SELinux context; requires the excluded stack.
    set_bool SELINUXENABLED n                # Tests SELinux availability; requires the excluded stack.
    set_bool SESTATUS n                      # Reports SELinux status; requires the excluded stack.
    set_bool SETENFORCE n                    # Changes SELinux enforcement; requires the excluded stack.
    set_bool SETFILES n                      # Relabels SELinux files; requires the excluded stack.
    set_bool FEATURE_SETFILES_CHECK_OPTION n # setfiles -c also requires libsepol; SETFILES is disabled.
    set_bool RESTORECON n                    # Restores SELinux labels; requires the excluded stack.
    set_bool SETSEBOOL n                     # Changes SELinux booleans; requires the excluded stack.
    set_bool SH_IS_HUSH n                    # sh selects Ash; Hush remains separately callable as hush.
    set_bool BASH_IS_ASH n                   # Do not expose Ash under the misleading bash command name.
    set_bool BASH_IS_HUSH n                  # Do not expose Hush under the misleading bash command name.
    set_bool ASH_BASH_SOURCE_CURDIR n        # No implicit current-directory fallback after source's PATH search.
    set_bool HUSH_BASH_SOURCE_CURDIR n       # Same source lookup policy for Hush.
    set_bool HUSH_MEMLEAK n                  # Omit Hush's developer-only memleak builtin.
    set_bool FEATURE_PREFER_APPLETS n        # exec/find/xargs must honor independent commands earlier in PATH.
    set_bool FEATURE_ETC_SERVICES n          # Standard ports must work without /etc/services; named ports still look up.
    set_bool FEATURE_USE_BSS_TAIL n          # Avoid layout-dependent buffer sizes and a possible second build pass.
    set_bool TFTP_DEBUG n                    # Omit packet-debug output; normal TFTP tools remain enabled.
    set_bool FEDORA_COMPAT n                 # Do not impose Fedora-specific uname -p/-i results on other systems.
    set_bool DEVFSD n                        # Obsolete devfs daemon; supported Linux systems can use mdev.
    set_bool DEVFSD_MODLOAD n                # devfsd-only module-loading extension; parent daemon is excluded.
    set_bool DEVFSD_FG_NP n                  # devfsd-only foreground/parse switches; parent daemon is excluded.
    set_bool DEVFSD_VERBOSE n                # devfsd-only logging; parent daemon is excluded.
    set_bool FEATURE_DEVFS n                 # Keep modern /dev names rather than obsolete devfs naming.
    set_bool FEATURE_INIT_COREDUMPS n        # No init opt-in to unlimited child core dumps in the release profile.
    set_bool FEATURE_WATCHDOG_OPEN_TWICE n   # Driver-specific workaround, not a general watchdog requirement.
    set_bool FEATURE_SH_NOFORK n             # Avoid direct applet execution bypassing external command lookup.
    set_bool FEATURE_SH_STANDALONE n         # Shell external commands resolve through PATH, not built-in applets.
    set_bool LOGIN_SESSION_AS_CHILD n        # No PAM/utmp session cleanup requiring login to retain a parent.
    set_bool FEATURE_TLS_SHA1 n              # Exclude legacy TLS SHA1 cipher suites; SHA1 checksum tools remain.
    set_bool NUKE n                          # Upstream's accidentally destructive alias for rm -rf.

    set_number LAST_SUPPORTED_WCHAR 0
    for symbol in \
        STATIC \
        UNICODE_SUPPORT \
        UNICODE_COMBINING_WCHARS \
        UNICODE_WIDE_WCHARS \
        UNICODE_BIDI_SUPPORT \
        UNICODE_NEUTRAL_TABLE \
        UNSHARE \
        SH_IS_ASH \
        BASH_IS_NONE \
        SHELL_ASH \
        ASH \
        ASH_OPTIMIZE_FOR_SIZE \
        ASH_INTERNAL_GLOB \
        ASH_BASH_COMPAT \
        ASH_BASH_NOT_FOUND_HOOK \
        ASH_JOB_CONTROL \
        ASH_ALIAS \
        ASH_RANDOM_SUPPORT \
        ASH_EXPAND_PRMT \
        ASH_IDLE_TIMEOUT \
        ASH_MAIL \
        ASH_ECHO \
        ASH_PRINTF \
        ASH_TEST \
        ASH_SLEEP \
        ASH_HELP \
        ASH_GETOPTS \
        ASH_CMDCMD
    do
        set_bool "$symbol" y
    done

    make oldconfig </dev/null >/dev/null
}

build_profile() {
    profile=$1
    prepare_source "$profile"

    case "$profile" in
        full)
            configure_full
            output="$dist_dir/busybox-full-$target"
            ;;
        docker-compatible)
            configure_docker_compatible
            if [ "$docker_compatible_needed" = n ]; then
                marker="$dist_dir/busybox-docker-compatible-$target.not-needed"
                printf '%s\n' \
                    "Docker Official Images BusyBox $BUSYBOX_VERSION musl already enables the complete internal Unicode configuration; no derivative Docker-compatible binary was produced." \
                    >"$marker"
                echo "skipped docker-compatible/$target: Docker upstream already has complete Unicode support"
                return 0
            fi
            output="$dist_dir/busybox-docker-compatible-$target"
            ;;
        *)
            echo "unknown build profile: $profile" >&2
            exit 2
            ;;
    esac

    make -j"$(getconf _NPROCESSORS_ONLN)" busybox
    cp busybox "$output"
    chmod 0755 "$output"
    cp .config "$output.config"

    "$repo_dir/scripts/validate.sh" \
        "$output" \
        "$output.config" \
        "$target" \
        "$profile"
}

build_profile full
build_profile docker-compatible
apk info -v | LC_ALL=C sort >"$dist_dir/busybox-$target.build-env"
