# Build, verification and release

Run build commands from the repository root.

## Architecture environment

The Docker Official `alpine:3.23` image does not include a `linux/loong64`
manifest, although Alpine publishes an official LoongArch64 minirootfs. CI
downloads that rootfs directly from Alpine, verifies its pinned checksum,
constructs the target container from it, and runs it through the pinned
`qemu-loongarch64` user-mode emulator. Alpine package names use
`loongarch64`; the OCI platform identifier uses `linux/loong64` for the same
architecture.

## Verification and assets

Every CI build must pass all of these checks before upload:

- ELF is statically linked and has no program interpreter;
- ELF class and machine match the declared release target;
- Full matches the exact 410-tool audited baseline and its shells prefer
  external `ip`, `tc`, and `brctl` commands according to `PATH`, including
  indirect `xargs` and `find -exec` execution;
- Docker-compatible matches the exact Docker Official applet baseline;
- Docker-compatible differs from the reconstructed upstream config only by
  Unicode symbols from the four-item allowlist;
- both profiles enable internal Unicode tables and preserve UTF-8 filenames
  under `LC_ALL=C`;
- `CONFIG_BBCONFIG` remains disabled;
- all supported architectures produce byte-identical effective configs and
  applet lists; each architecture records its own build-package inventory.

Tagged releases currently contain fourteen architecture binaries plus shared
metadata:

```text
busybox-full-{aarch64,armv7,armv6,x86_64,x86,riscv64,loongarch64}
busybox-docker-compatible-{aarch64,armv7,armv6,x86_64,x86,riscv64,loongarch64}
busybox-full.config
busybox-full.applets
busybox-docker-compatible.config
busybox-docker-compatible.applets
busybox-docker-official.config
busybox-{aarch64,armv7,armv6,x86_64,x86,riscv64,loongarch64}.build-env
SHA256SUMS
```

If Docker Official Images gains the complete Unicode configuration, the seven
Docker-compatible binaries and their two metadata files are automatically
omitted; the Full binaries and upstream configuration record remain.

The BusyBox source version, official download URL, and official SHA256 are
pinned in [`source.env`](../source.env). Source archives come directly from the
BusyBox project and are verified before extraction.

Run the same build locally with:

```sh
docker build --platform linux/arm64 -f Dockerfile.build -t busybox-static-build .
docker run --rm --platform linux/arm64 \
  -v "$PWD:/workspace" -w /workspace \
  busybox-static-build \
  ./scripts/build.sh aarch64
```

Local output is written to `dist/`. Official release assets are produced only
by the tagged GitHub Actions workflow.
