#!/usr/bin/env bash
set -euo pipefail

iso=${1:?Pass an ISO to verify}
manifest=${2:-/build/filesystem.packages}
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

report=$(xorriso -indev "$iso" -report_el_torito plain 2>&1)
echo "$report"
grep -Eq '^El Torito boot img[[:space:]]*:[[:space:]]+[0-9]+[[:space:]]+UEFI[[:space:]]+y' <<<"$report"
if grep -Eq '^El Torito boot img.*BIOS' <<<"$report"; then
    echo "Unexpected BIOS boot entry" >&2
    exit 1
fi
xorriso -osirrox on -indev "$iso" \
    -extract /boot/grub/efi.img "$scratch/efi.img" \
    -extract /boot/grub/grub.cfg "$scratch/grub.cfg" \
    -extract /live/filesystem.packages "$manifest"
mcopy -i "$scratch/efi.img" ::/EFI/BOOT/BOOTAA64.EFI "$scratch/bootaa64.efi"
file "$scratch/bootaa64.efi" | grep -Ei 'PE32\+.*(Aarch64|ARM64)'
grep -Fq 'Try / Install' "$scratch/grub.cfg"

for package in linux-image-arm64 parrot-core-htb parrot-desktop-mate \
    parrot-tools-full calamares firefox-esr; do
    if ! awk -v pkg="$package" '$1 == pkg || $1 == pkg ":arm64" { found = 1 } END { exit !found }' \
        "$manifest"; then
        echo "Required package missing from ISO manifest: $package" >&2
        exit 1
    fi
done
