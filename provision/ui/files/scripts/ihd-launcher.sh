#!/usr/bin/env bash

# Copyright 2026 Mark Mandel All Rights Reserved..
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Prefix every Exec= line in the given .desktop file(s) (including those in
# [Desktop Action ...] sections) with `/usr/bin/env LIBVA_DRIVER_NAME=iHD`.
# Lines that already set LIBVA_DRIVER_NAME are left alone, and an existing
# `env` prefix is reused rather than doubled. Uses sudo if the file isn't
# writable by the current user.
#
# Usage: ihd-launcher.sh <file.desktop> [more.desktop ...]

set -eo pipefail

ENV_PREFIX="/usr/bin/env LIBVA_DRIVER_NAME=iHD"

if [[ $# -eq 0 ]]; then
    echo "Usage: $(basename "$0") <file.desktop> [more.desktop ...]" >&2
    exit 1
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

for file in "$@"; do
    if [[ ! -f "$file" ]]; then
        echo "Skipping ${file}: not a file" >&2
        continue
    fi

    awk -v prefix="$ENV_PREFIX" '
        /^Exec[[:space:]]*=/ {
            cmd = $0
            sub(/^Exec[[:space:]]*=[[:space:]]*/, "", cmd)
            if (cmd ~ /(^|[[:space:]])LIBVA_DRIVER_NAME=/) {
                print
                next
            }
            if (cmd ~ /^(\/usr\/bin\/)?env[[:space:]]/) {
                sub(/^(\/usr\/bin\/)?env[[:space:]]+/, prefix " ", cmd)
            } else {
                cmd = prefix " " cmd
            }
            print "Exec=" cmd
            next
        }
        { print }
    ' "$file" >"$tmp"

    if cmp -s "$file" "$tmp"; then
        echo "No changes needed: ${file}"
        continue
    fi

    diff -u "$file" "$tmp" || true

    # Write in place (rather than mv) so ownership and permissions are kept.
    if [[ -w "$file" ]]; then
        cat "$tmp" >"$file"
    else
        echo "${file} is not writable, using sudo"
        sudo tee "$file" <"$tmp" >/dev/null
    fi
    echo "Updated: ${file}"
done
