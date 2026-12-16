#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_script="$repo_root/build.cmd"
mode="${1:---apply}"

if [[ "$mode" != "--apply" && "$mode" != "--check" ]]; then
  printf 'Usage: %s [--apply|--check]\n' "$0" >&2
  exit 2
fi

release_json="$(curl -fsSL https://api.github.com/repos/nmeum/android-tools/releases/latest)"
latest_release="$(python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])' <<< "$release_json")"
if [[ ! "$latest_release" =~ ^[[:alnum:]._-]+$ ]]; then
  printf 'Unexpected upstream release tag format: %s\n' "$latest_release" >&2
  exit 1
fi

cmake_file="$(mktemp)"
trap 'rm -f "$cmake_file"' EXIT
curl -fsSL "https://raw.githubusercontent.com/nmeum/android-tools/$latest_release/CMakeLists.txt" -o "$cmake_file"

upstream_values="$(python3 - "$cmake_file" <<'EOF'
import re
import sys

with open(sys.argv[1], encoding="utf-8") as source_file:
    cmake = source_file.read()

for variable in ("ANDROID_VERSION", "ANDROID_TAG"):
    match = re.search(rf"(?m)^\s*set\(\s*{variable}\s+([^\s)]+)\s*\)", cmake)
    if not match:
        raise SystemExit(f"Could not find {variable} in upstream CMakeLists.txt")
    print(match.group(1))
EOF
)"
latest_version="${upstream_values%%$'\n'*}"
latest_android_tag="${upstream_values#*$'\n'}"
latest_version="${latest_version%$'\r'}"
latest_android_tag="${latest_android_tag%$'\r'}"

if [[ "$latest_release" != "$latest_version" ]]; then
  printf 'Latest release tag (%s) does not match ANDROID_VERSION (%s).\n' \
    "$latest_release" "$latest_version" >&2
  exit 1
fi
if [[ ! "$latest_version" =~ ^[[:alnum:]._-]+$ || ! "$latest_android_tag" =~ ^[[:alnum:]._-]+$ ]]; then
  printf 'Unexpected upstream version or Android tag format.\n' >&2
  exit 1
fi

current_values="$(python3 - "$build_script" <<'EOF'
import re
import sys

with open(sys.argv[1], encoding="utf-8", newline="") as build_file:
    build = build_file.read()

for variable in ("ANDROID_TOOLS_VERSION", "GIT_BRANCH"):
    matches = re.findall(rf'(?mi)^set "{variable}=([^"\r\n]+)"\r?$', build)
    if len(matches) != 1:
        raise SystemExit(f"Expected exactly one {variable} pin in build.cmd")
    print(matches[0])
EOF
)"
current_version="${current_values%%$'\n'*}"
current_android_tag="${current_values#*$'\n'}"
current_version="${current_version%$'\r'}"
current_android_tag="${current_android_tag%$'\r'}"

printf 'Pinned:  android-tools %s (%s)\n' "$current_version" "$current_android_tag"
printf 'Latest:  android-tools %s (%s)\n' "$latest_version" "$latest_android_tag"

if [[ "$current_version" == "$latest_version" && "$current_android_tag" == "$latest_android_tag" ]]; then
  printf 'Already up to date.\n'
  exit 0
fi
if [[ "$mode" == "--check" ]]; then
  printf 'Update available; run bash update-upstream.sh to apply it.\n'
  exit 0
fi

python3 - "$build_script" "$latest_version" "$latest_android_tag" <<'EOF'
import re
import sys

path, version, android_tag = sys.argv[1:]
with open(path, encoding="utf-8", newline="") as build_file:
    build = build_file.read()

for variable, value in (("ANDROID_TOOLS_VERSION", version), ("GIT_BRANCH", android_tag)):
    pattern = re.compile(rf'(?mi)^(set "{variable}=)[^"\r\n]+("\r?)$')
    build, count = pattern.subn(lambda match: match.group(1) + value + match.group(2), build)
    if count != 1:
        raise SystemExit(f"Expected exactly one {variable} pin in build.cmd")

with open(path, "w", encoding="utf-8", newline="") as build_file:
    build_file.write(build)
EOF

printf 'Updated build.cmd. Review the diff, then build and tag when ready.\n'
