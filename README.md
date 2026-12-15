# Parrot HTB ARM64

Builds the Parrot OS 7 Echo HTB live ISO for AArch64 UEFI virtual machines on
Apple Silicon. It uses Parrot's MATE desktop, HTB theme and greeter, Calamares
installer, and the Echo HTB package selection. See the [build audit](docs/arm64.md)
for changes from the Parrot 6 checkout and AMD64 package differences.

## Build locally

Use an ARM64 Linux machine with Docker, or Apple Silicon with Docker Desktop
using its native ARM64 Linux VM. Allow about 55 GiB of free space for the
chroot, package cache, and image, and give the Docker VM at least 8 GiB of RAM.
The builder uses a privileged container for live-build's chroot and mount
operations.

```sh
scripts/build-arm64.sh 7.5-arm64.1
```

The version controls the output filename and ISO volume label. Use up to 16
ASCII letters, digits, dots and hyphens, starting with a digit. The optional
second argument sets the
output directory, which defaults to `dist/`. The builder verifies the El Torito
UEFI entry, AArch64 EFI executable, GRUB menu and installed-package manifest,
then boots the ISO with AArch64 UEFI in QEMU and checks the guest serial output.
The output includes the ISO, SHA-256 checksum, package manifest and logs.

APT verifies the Parrot archive signatures. `BUILD_MIRROR` can select an
alternate Echo mirror for build-time downloads. The Git revision and build
container are pinned. The Echo archive rolls forward, so package versions and
ISO bytes can differ between builds from the same commit.

## Download and boot on Apple Silicon

Get the assets from [GitHub Releases](https://github.com/rnocx/parrot-htb-arm64/releases).
If the release includes numbered parts, put all parts and checksum files in
one directory. Use the actual version in the filename.

```sh
iso=Parrot-spin-htb-7.5-arm64.1_arm64.iso
shasum -a 256 -c "$iso.parts.sha256"
cat "$iso".part-* > "$iso"
shasum -a 256 -c "$iso.sha256"
```

For a single ISO asset, only the final checksum command is needed. In UTM,
create a Linux VM using **Virtualize**, choose ARM64 and UEFI, and attach
the ISO as optical media. Allocate 4 virtual CPUs, at least 4 GiB RAM, and,
for installation, a 64 GiB virtual disk. Disable Secure Boot for this build.
Select **Try / Install** in GRUB. To install, leave networking enabled so
Calamares can resolve the ARM64 GRUB packages, then eject the ISO before the
first reboot.

## GitHub Actions

Run **Parrot HTB ARM64 ISO** manually to validate a branch. Tags such as
`v7.5-arm64.1` build and publish to GitHub Releases after both validation
steps pass. The workflow uploads build records on manual runs and tag builds.
GitHub has a 2 GiB limit per asset. Larger ISOs are split into 1,900 MiB parts
with checksums for both the parts and the reassembled ISO.

The default runner is `ubuntu-24.04-arm`. If its free space is insufficient,
set the repository variable `HTB_ARM64_RUNNER` to an ARM64 runner label with
more disk space. The native-architecture check also runs inside the builder.
