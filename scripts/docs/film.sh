#!/usr/bin/env bash
# Films the examples into docs/images: film.sh [name...] (all without a name).
# They play behind the windows in use and leave the focus alone. Needs the
# Screen Recording permission, ffmpeg, webp (cwebp, webpmux) and uv.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
package="$PWD/Examples"
images="$PWD/docs/images"
swift build -c release --package-path "$package"
app="$(swift build -c release --package-path "$package" --show-bin-path)/$(basename "$package"/Sources/*)"
[[ $# -gt 0 ]] || { while read -r name _; do set -- "$@" "$name"; done < <("$app"); }
mkdir -p "$images"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Films one after another, so that nothing else is on the stage.
for name in "$@"; do
    # macOS sometimes sends black pictures; such a film is made again.
    for _ in 1 2 3 4 5; do
        report="$("$app" "$name" --out "$work/$name")"
        echo "$report"
        [[ $report == *BLANK* ]] || break
    done
    [[ $report != *BLANK* ]]
    [[ $report != *MISSING* ]]
done

encode() {
    local name="$1" part="$work/$1.frames"
    if [[ -f "$work/$name.png" ]]; then
        cwebp -quiet -q 92 "$work/$name.png" -o "$work/$name.webp"
    else
        mkdir "$part"
        ffmpeg -nostdin -v error -i "$work/$name.mov" -vf "fps=30,scale=iw*3/4:-2:flags=lanczos" "$part/%04d.png"
        uv run -q --no-project --with pillow --with numpy python scripts/docs/animate.py "$part" "$work/$name.webp"
        rm -r "$part"
    fi
    rm -f "$images/$name.png"
    mv "$work/$name.webp" "$images/$name.webp"
}
export -f encode
export work images
printf '%s\n' "$@" | xargs -P 4 -I {} bash -euo pipefail -c 'encode "$1"' _ {}
