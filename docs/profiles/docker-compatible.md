# Docker-compatible profile

This profile uses the Docker Official Images BusyBox 1.36.1 musl recipe at
[`c7624fc5c725ca94aedd0d570c3978a16fc8da35`](https://github.com/docker-library/busybox/commit/c7624fc5c725ca94aedd0d570c3978a16fc8da35).
The recipe starts from `defconfig` and applies Docker's settings and
[patches](../source-patches.md). The pinned recipe and checksum are recorded in
[`compat/docker-official-1.36.1.provenance`](../../compat/docker-official-1.36.1.provenance).

We enable four internal Unicode tables:

- `CONFIG_UNICODE_COMBINING_WCHARS`
- `CONFIG_UNICODE_WIDE_WCHARS`
- `CONFIG_UNICODE_BIDI_SUPPORT`
- `CONFIG_UNICODE_NEUTRAL_TABLE`

These add combining-character, wide-character, bidi and neutral-character
handling without a locale database. The applet list and all other settings
must match Docker's configuration; the build checks both.

If the upstream recipe already enables some of these tables, we enable only
what is missing. If it enables all four, the build skips the redundant
Docker-compatible binary and its metadata.

For reference, `emby/embyserver:4.9.5.0` uses BusyBox 1.36.1 from this Docker
Official configuration line.
