# Shared source patches

Both profiles apply the same two downstream compatibility patches used by the
pinned Docker Official Images BusyBox 1.36.1 recipe:

- [`hackfix-to-disable-HW-acceleration-for-MD5-SHA1-on-x86-1.36.patch`](../patches/hackfix-to-disable-HW-acceleration-for-MD5-SHA1-on-x86-1.36.patch)
  comes from Alpine aports. It keeps the SHA hardware-acceleration path on
  x86-64 but disables that path on 32-bit x86, where musl builds can otherwise
  contain read-only-segment relocations and crash at runtime.
- [`no-cbq.patch`](../patches/no-cbq.patch) comes from the BusyBox bug tracker and
  is also carried by Docker Official Images and Debian. It removes obsolete CBQ
  parsing from the `tc` applet after Linux removed the corresponding UAPI;
  the rest of the `tc` applet remains available.

Each patch file retains its author, original URL, and related issue references.
They are applied to a fresh source tree before either profile is configured, so
Full and Docker-compatible use the same patched source baseline.
