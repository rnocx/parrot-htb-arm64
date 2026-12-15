#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
version=${1:?Usage: scripts/build-arm64.sh VERSION [OUTPUT_DIRECTORY]}
# The upstream "Parrot spin-htb " prefix consumes 16 of ISO9660's 32 bytes.
if [[ ! $version =~ ^[0-9][0-9A-Za-z.-]{0,15}$ ]]; then
    echo "Use a version of up to 16 letters, digits, dots and hyphens, starting with a digit." >&2
    exit 1
fi

if [[ $(uname -m) != aarch64 && $(uname -m) != arm64 ]] ||
   [[ $(docker info --format '{{.OSType}}/{{.Architecture}}') != linux/aarch64 ]]; then
    echo "Use ARM64 Linux with Docker, or Apple Silicon with a native ARM64 Docker VM." >&2
    exit 1
fi

output=${2:-"$root/dist"}
mkdir -p "$output"
output=$(cd "$output" && pwd)
iso="Parrot-spin-htb-${version}_arm64.iso"
scratch=$(mktemp -d)
container=

cleanup() {
    if [[ -n $container ]]; then
        for record in filesystem.packages serial.log; do
            docker cp "$container:/build/$record" "$output/$record" 2>/dev/null || true
        done
        docker rm -f "$container" >/dev/null
    fi
    rm -rf "$scratch"
}
trap cleanup EXIT

revision=$(cat "$root/echo-upstream.lock")
git -C "$scratch" init -q
git -C "$scratch" fetch --no-tags --depth=1 \
    https://gitlab.com/parrotsec/build/echo-iso-build.git "$revision"
git -C "$scratch" checkout --detach "$revision"
for patch in "$root"/patches/*.patch; do
    git -C "$scratch" apply --check "$patch"
    git -C "$scratch" apply "$patch"
done
git -C "$scratch" add -u

# Use the container filesystem for the chroot, including on Docker Desktop.
builder=parrotsec/core@sha256:08bf9181ec95337a4a7152f934ae3eeb3fc806fc5178b3e9e07db34a4511185b
container=$(docker create -i --privileged --platform linux/arm64 \
    --env BUILD_MIRROR --mount "type=bind,source=$root/scripts,target=/scripts,readonly" \
    "$builder" bash -c 'mkdir /build && tar -x -C /build && exec bash /scripts/build-in-container.sh "$1"' \
    bash "$version")
tree=$(git -C "$scratch" write-tree)
git -C "$scratch" archive --format=tar "$tree" |
    docker start -a -i "$container" 2>&1 | tee "$output/build.log"

docker cp "$container:/build/iso/$version/$iso" "$output/.$iso.tmp"
mv "$output/.$iso.tmp" "$output/$iso"
(
    cd "$output"
    if command -v sha256sum >/dev/null; then
        sha256sum "$iso" >"$iso.sha256"
    else
        shasum -a 256 "$iso" >"$iso.sha256"
    fi
)
