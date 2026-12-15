#!/usr/bin/env bash
set -euo pipefail

iso=${1:?Pass an ISO to boot}
serial_log=${2:?Pass a path for the serial log}
firmware=/usr/share/qemu-efi-aarch64/QEMU_EFI.fd
: >"$serial_log"
# Boot via the firmware's optical-disc path, with no disk or network attached.
qemu-system-aarch64 -machine virt -cpu max -accel tcg,thread=multi -smp 4 -m 4096 \
    -bios "$firmware" -display none -device virtio-gpu-pci -nic none \
    -device virtio-scsi-pci -drive "if=none,id=cd,file=$iso,format=raw,media=cdrom,readonly=on" \
    -device scsi-cd,drive=cd,bootindex=1 -monitor none -serial "file:$serial_log" -no-reboot &
vm=$!
trap 'kill "$vm" 2>/dev/null || true; wait "$vm" 2>/dev/null || true' EXIT

deadline=$((SECONDS + 600))
while (( SECONDS < deadline )) && kill -0 "$vm" 2>/dev/null; do
    if grep -Eq 'parrot login:|Reached target .*Graphical Interface' "$serial_log"; then
        tail -n 25 "$serial_log"
        echo "ARM64 UEFI boot reached the live system."
        exit 0
    fi
    sleep 5
done
tail -n 100 "$serial_log" >&2
echo "Live system did not reach a login prompt or the graphical target." >&2
exit 1
