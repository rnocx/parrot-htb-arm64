#!/usr/bin/env bash
set -euo pipefail

tag=${1:?Pass a Git tag}
version=${2:?Pass an ISO version}
output=${3:?Pass the build output directory}
repository=${GITHUB_REPOSITORY:-${GH_REPO:?Set GH_REPO to the release repository}}
revision=$(cat "$(dirname "$0")/../echo-upstream.lock")
cd "$output"

image="Parrot-spin-htb-${version}_arm64.iso"
mv filesystem.packages "$image.packages"
sha256sum --check "$image.sha256"
assets=("$image.sha256" "$image.packages" serial.log)

if (( $(wc -c <"$image") >= 2147483648 )); then
    split -b 1992294400 -d -a 3 "$image" "$image.part-"
    parts=("$image".part-*)
    cat "${parts[@]}" | sha256sum | awk -v image="$image" '{print $1 "  " image}' >reassembled.sha256
    cmp "$image.sha256" reassembled.sha256
    sha256sum "${parts[@]}" >"$image.parts.sha256"
    assets+=("${parts[@]}" "$image.parts.sha256")
    download="Download all \`$image.part-*\` files and both checksum files. Verify and reassemble with:"
    commands="sha256sum -c $image.parts.sha256
cat $image.part-* > $image
sha256sum -c $image.sha256"
else
    assets+=("$image")
    download="Download the ISO and its checksum and run:"
    commands="sha256sum -c $image.sha256"
fi

cat > release-notes.md <<EOF_NOTES
ARM64 UEFI live ISO for Apple Silicon VMs. The build passed an AArch64 UEFI
boot smoke test. See the attached serial log and installed-package manifest.

$download

\`\`\`sh
$commands
\`\`\`

Echo source revision \`$revision\`. The repository documentation records
the ARM64 package differences and VM setup.
EOF_NOTES
gh release create "$tag" --repo "$repository" "${assets[@]}" --verify-tag --draft \
    --title "Parrot HTB ARM64 $version" --notes-file release-notes.md
gh release edit "$tag" --repo "$repository" --draft=false
