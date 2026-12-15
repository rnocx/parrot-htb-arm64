# ARM64 build audit and upstream sync

## Upstream baseline

The GitHub repository and [original Parrot ISO builder](https://gitlab.com/parrotsec/build/parrot-iso-build/-/tree/50cb6c7fbf8ac7b5933d93cd127b5bbbd2b914ba)
shared commit `50cb6c7f`. That builder configures live-build via `auto/config`
and overlays `templates/common` and `templates/variant-htb`. It already
selected `grub-efi` for ARM64, but its HTB hook requested packages from
`lory-backports` and its common binary list requested `grub-pc`
unconditionally. The [Lory ARM64 main index](https://deb.parrot.sh/direct/parrot/dists/lory/main/binary-arm64/Packages.gz)
contains six migration packages and cannot supply that build today.

The current entry point takes a pinned checkout of the maintained
[Echo ISO builder](https://gitlab.com/parrotsec/build/echo-iso-build/-/tree/c4ab30b423bb54441cf2f432832265ebc938d398).
Its upstream CI selects AMD64 for `spin-htb`. The shared configuration already
selects ARM64 GRUB, the ARM64 kernel and headers, and ARM64 EFI installer
packages as appropriate. The port uses that configuration and layers on a
small patch for the ARM64 HTB boot menu, serial console and memtest setting.
Live-build uses the shared `bootloaders/grub-pc` template for both BIOS and
EFI, so its directory name does not indicate the ISO's boot architecture.

Echo's HTB spin selects `parrot-tools-full` in place of the old list of tool
metapackages and Lory backports upgrade hook. The MATE desktop,
`parrot-core-htb`, HTB greeter hook, icon and GTK themes, Firefox ESR and
Calamares come from Echo's upstream spin.

## Architecture differences

The following archive comparisons use the Parrot Echo `main`, `contrib`,
`non-free` and `non-free-firmware` AMD64 and ARM64 indices on 2026-12-15.
The first group covers the audited desktop and tool metapackage dependency
and recommendation lists. Echo's ARM64 APT solver resolves the HTB install
list without any additional package exclusions in this port.

| Package absent from baseline ARM64 archive | AMD64 source |
| --- | --- |
| `cmospwd`, `rainbowcrack` | `parrot-tools-password` |
| `edb-debugger` | `parrot-tools-reversing` |
| `eyewitness` | `parrot-tools-reporting` |
| `shellnoob` | `parrot-tools-pwn` |
| `shellter` | `parrot-tools-maintain` |
| `xplico` | `parrot-tools-forensics` |
| `mate-sensors-applet-nvidia` | `parrot-desktop-mate` |

| AMD64 or x86-specific build input | ARM64 treatment |
| --- | --- |
| Legacy `grub-pc`, ISOLINUX, `grub-efi-amd64`, `grub-efi-ia32` | UEFI-only El Torito entry containing `EFI/BOOT/BOOTAA64.EFI` from `grub-efi-arm64-bin`. Calamares selects `grub-efi-arm64` for an AArch64 installation. |
| `linux-image-amd64`, `linux-headers-amd64` | Echo's generic `linux-image-arm64` and `linux-headers-arm64`. |
| `memtest86+` | Disabled in the ARM64 HTB image. |
| `hyperv-daemons`, `virtualbox-guest-x11` | Upstream architecture conditions exclude them. QEMU guest tools, SPICE integration and ARM64 VMware open-vm-tools remain eligible. |
| `firmware-b43-installer`, `firmware-b43legacy-installer` | Upstream package-list conditions select only AMD64 and i386. |

The shipped `.packages` manifest records the exact package names and versions
for each build. Archive presence checks do not establish that a package
marked architecture-independent has native versions of all bundled binaries.

## Sync Echo

1. Review the changes since the pinned commit in `echo-upstream.lock`,
   especially `auto/config`, `templates/common`, and `templates/spin-htb`.
2. Update the lock to the reviewed full Git commit. Adjust or drop local
   patches as upstream changes land. The build checks patch applicability.
3. Review changes in the AMD64 and ARM64 archive indices against the HTB
   package lists and metapackage recommendations. Update this audit for
   architecture differences and document any proposed exclusions.
4. Run the native workflow. Check the ISO package manifest and the QEMU
   UEFI boot log. For a VM compatibility check, boot on Apple Silicon,
   check the MATE session and HTB greeter, and exercise Calamares with a
   disposable virtual disk before tagging a release.
