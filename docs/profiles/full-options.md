# Disabled Full options

Full starts from `allyesconfig`. These settings in
[`configure_full()`](../../scripts/build.sh) are turned off for the reasons below.

| Options | Why disabled |
| --- | --- |
| `EXTRA_COMPAT` | Saves code by omitting extra GNU compatibility, including some embedded-NUL handling in grep and sed. |
| `PAM` | Requires a separate PAM library and module setup. Authentication uses password files in this build. |
| `SELINUX`; `CHCON`, `GETENFORCE`, `GETSEBOOL`, `LOAD_POLICY`, `MATCHPATHCON`, `RUNCON`, `SELINUXENABLED`, `SESTATUS`, `SETENFORCE`, `SETFILES`, `RESTORECON`, `SETSEBOOL` | Requires libselinux and a policy setup. Those dependencies and the listed SELinux tools are left out of this build. |
| `FEATURE_TAR_SELINUX`, `FEATURE_FIND_CONTEXT`, `FEATURE_SETFILES_CHECK_OPTION` | Depend on SELinux support; setfiles checking also needs libsepol. |
| `FEATURE_UTMP`, `FEATURE_WTMP` | Login accounting is left out of this musl build, so it does not maintain utmp/wtmp records. |
| `WHO`, `W`, `USERS`, `WALL`, `RUNLEVEL`, `LAST`, `FEATURE_LAST_FANCY`, `FEATURE_UPTIME_UTMP_SUPPORT` | Read the utmp/wtmp records excluded above. uptime keeps its elapsed-time display but drops the logged-in user count. |
| `LOGIN_SESSION_AS_CHILD` | The parent process handles PAM/utmp session cleanup. With both disabled, login can run the session directly. |
| `FEATURE_INETD_RPC`, `FEATURE_MOUNT_NFS` | Need legacy Sun RPC interfaces missing from musl. The NFS option covers kernels older than 2.6.23; modern NFS mounting remains available. |
| `FEATURE_VI_REGEX_SEARCH` | Uses the GNU re_compile_pattern/re_search APIs, which musl lacks. vi keeps ordinary text search. |
| `LOCALE_SUPPORT`, `UNICODE_USING_LOCALE` | Use BusyBox's internal Unicode tables so UTF-8 handling works without installed locale data. |
| `INSTALL_NO_USR` | Keep applet installation under the usual /bin, /sbin, /usr/bin and /usr/sbin paths. |
| `NOMMU` | Let BusyBox detect MMU support rather than forcing the no-MMU build paths. |
| `FEATURE_CLEAN_UP`, `HUSH_MEMLEAK` | Developer leak-checking features. The OS reclaims process resources at exit. |
| `DEBUG`, `DEBUG_PESSIMIZE`, `DEBUG_SANITIZE`, `UNIT_TEST`, `TFTP_DEBUG`, `FEATURE_INIT_COREDUMPS` | Release binaries keep optimization enabled and omit debug information, sanitizers, embedded tests, packet debugging and init's unlimited-core-dump switch. |
| `WERROR`, `WARN_SIMPLE_MSG` | Keep compiler warnings visible without making compiler-version changes fatal. WARN_SIMPLE_MSG is for BusyBox developers checking internal logging calls. |
| `BBCONFIG`, `FEATURE_COMPRESS_BBCONFIG` | The release already includes a separate .config file, so embedding and compressing another copy adds unnecessary size. |
| `SH_IS_HUSH`, `BASH_IS_ASH`, `BASH_IS_HUSH` | sh runs Ash; hush remains available separately. Neither shell installs a bash alias. |
| `ASH_BASH_SOURCE_CURDIR`, `HUSH_BASH_SOURCE_CURDIR` | Use the normal PATH search for source and dot commands. Use ./file to load a file from the current directory. |
| `FEATURE_PREFER_APPLETS`, `FEATURE_SH_STANDALONE`, `FEATURE_SH_NOFORK` | Let external commands follow PATH, so installed ip, tc and brctl binaries take precedence over BusyBox applets. |
| `FEATURE_ETC_SERVICES` | Use built-in standard ports so wget works without /etc/services. Explicit service names still need that file. |
| `FEATURE_USE_BSS_TAIL` | Keep buffer sizes independent of the final BSS layout and avoid a possible second build pass. |
| `FEDORA_COMPAT` | Keep the usual BusyBox uname -p/-i behavior instead of Fedora-specific substitutions. |
| `DEVFSD`, `DEVFSD_MODLOAD`, `DEVFSD_FG_NP`, `DEVFSD_VERBOSE`, `FEATURE_DEVFS` | Obsolete devfs support. This build uses modern device names and includes mdev. |
| `FEATURE_WATCHDOG_OPEN_TWICE` | A workaround for specific broken drivers. It opens, magic-closes and reopens the watchdog, and can cause warnings with nowayout. |
| `FEATURE_TLS_SHA1` | Drop legacy TLS cipher suites that use SHA1. SHA1 checksum commands remain available. |
| `NUKE` | An easy-to-mistype alias for rm -rf. Upstream leaves it off for the same reason. |

Upstream sources: [global/build settings](https://git.busybox.net/busybox/tree/Config.in?h=1_36_1),
[shell settings](https://git.busybox.net/busybox/tree/shell/Config.src?h=1_36_1),
[network settings](https://git.busybox.net/busybox/tree/networking/Config.src?h=1_36_1),
[NFS mount path](https://git.busybox.net/busybox/tree/util-linux/mount.c?h=1_36_1),
[vi regex implementation](https://git.busybox.net/busybox/tree/editors/vi.c?h=1_36_1),
and [buffer/locale settings](https://git.busybox.net/busybox/tree/libbb/Config.src?h=1_36_1).
The other applet dependencies are recorded alongside their implementations in
the same pinned source archive referenced by [`source.env`](../../source.env).
