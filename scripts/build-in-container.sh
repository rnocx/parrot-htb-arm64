#!/usr/bin/env bash
set -euo pipefail

version=${1:?Pass an ISO version}
if [[ $(uname -m) != aarch64 || $(dpkg --print-architecture) != arm64 ]]; then
    echo "The build requires native ARM64 Linux." >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
export BUILD_MIRROR=${BUILD_MIRROR:-https://deb.parrot.sh/direct/parrot}
apt-get -o Acquire::Retries=3 update
apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
    debootstrap dosfstools file grub-efi-arm64-bin live-build mtools rsync \
    squashfs-tools util-linux wget xorriso xz-utils
apt-get clean

cd /build
./build.sh --architecture arm64 --distribution echo --variant spin-htb --version "$version"
iso="/build/iso/$version/Parrot-spin-htb-${version}_arm64.iso"
bash /scripts/verify-iso.sh "$iso"

apt-get -o Acquire::Retries=3 install -y --no-install-recommends qemu-system-arm qemu-efi-aarch64
bash /scripts/boot-test.sh "$iso" /build/serial.log
