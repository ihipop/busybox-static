# Full profile

Full starts from `allyesconfig` and builds 410 listed tools. The BusyBox
frontend remains callable, although it omits itself from the applet list when
standalone shell mode is off. See [disabled options](full-options.md) for what
we leave out and why.

## Command lookup

External commands follow PATH. If an independent `ip` binary appears first,
the shell runs it. BusyBox's version is still available as `busybox ip`.
The same rule applies to `find -exec` and `xargs`.

Ash and Hush retain their shell builtins, including `printf`, `echo`, `test`
and Ash's `sleep`. The build disables `FEATURE_SH_STANDALONE`,
`FEATURE_SH_NOFORK` and `FEATURE_PREFER_APPLETS` to keep external command
lookup consistent.

Both shells keep their configured history saving and Bash-compatible extensions.

## Installation

When installing applet links, keep existing independent tools in place.
BusyBox commands often accept different options from GNU tools or iproute2.

Release binaries have ordinary executable permissions. SUID installation
needs its own policy. Keep `FEATURE_SUID` enabled: disabling it in a SUID
binary would leave every applet running with elevated privileges.

## HTTPS

wget uses an external OpenSSL process for certificate verification. If it
cannot start OpenSSL, it can fall back to BusyBox's internal TLS code, which
does not verify certificates. Deployments that require verified HTTPS need
to check that OpenSSL is installed and working.
