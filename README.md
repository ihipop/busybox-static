# Static BusyBox

Static BusyBox 1.36.1 builds for common Linux architectures. GitHub Actions
publishes binaries, effective configs, applet lists and build-package versions.

## Choose a profile

- **[Full](docs/profiles/full.md)**: 410-tool baseline with internal Unicode tables;
  external shell commands follow PATH. [Disabled options and reasons](docs/profiles/full-options.md).
- **[Docker-compatible](docs/profiles/docker-compatible.md)**: pinned Docker Official
  musl behavior, with only the missing internal Unicode tables enabled.

Download binaries from [Releases](https://github.com/ihipop/busybox-static/releases).
Release changes and shell lookup policies are recorded in [CHANGELOG.md](CHANGELOG.md).

## Architectures

| Target | Docker platform | Full binary | Docker-compatible binary |
| --- | --- | --- | --- |
| AArch64 / ARM64 | `linux/arm64` | `busybox-full-aarch64` | `busybox-docker-compatible-aarch64` |
| ARMv7 hard-float | `linux/arm/v7` | `busybox-full-armv7` | `busybox-docker-compatible-armv7` |
| ARMv6 hard-float | `linux/arm/v6` | `busybox-full-armv6` | `busybox-docker-compatible-armv6` |
| x86-64 / AMD64 | `linux/amd64` | `busybox-full-x86_64` | `busybox-docker-compatible-x86_64` |
| x86 / i386 | `linux/386` | `busybox-full-x86` | `busybox-docker-compatible-x86` |
| RISC-V 64 | `linux/riscv64` | `busybox-full-riscv64` | `busybox-docker-compatible-riscv64` |
| LoongArch64 | `linux/loong64` | `busybox-full-loongarch64` | `busybox-docker-compatible-loongarch64` |

## Build and reference

- [Local build, CI validation and release assets](docs/build-and-release.md)
- [Shared source patches and provenance](docs/source-patches.md)
- [Pinned source version and checksum](source.env)

## License

BusyBox and these build scripts are GPL-2.0-only. See [LICENSE](LICENSE).
