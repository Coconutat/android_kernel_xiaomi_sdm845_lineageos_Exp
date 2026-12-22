#!/bin/bash
#
# Sync nomount from SDK/nomount (or upstream) into the kernel tree
# and (re)apply the kernel integration.
#
# Usage:
#   ./sync_nomount.sh            # update SDK repo (best effort) and sync
#   ./sync_nomount.sh <ref>      # checkout <ref> in SDK repo, then sync

set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

REF="${1:-}"
SDK_REPO="$ROOT/SDK/nomount"
REPO_URL="https://github.com/maxsteeel/nomount"
TARGET_DIR="$ROOT/fs/nomount"
CONFIG_FILE="$ROOT/arch/arm64/configs/vendor/xiaomi/extra.config"

# 0. Simple environment check
if [ ! -f Makefile ]; then
    echo "Warning: No Makefile found. Are you in the kernel source root directory?"
    read -p "Press Enter to continue anyway, or Ctrl+C to abort..."
fi

# 1. Update the SDK copy of nomount
if [ -d "$SDK_REPO/.git" ]; then
    echo "Syncing nomount repository: $SDK_REPO"
    git -C "$SDK_REPO" fetch --all --tags --quiet || \
        echo "Warning: git fetch failed, using existing local copy."

    if [ -n "$REF" ]; then
        git -C "$SDK_REPO" checkout "$REF" --quiet
    else
        branch="$(git -C "$SDK_REPO" rev-parse --abbrev-ref HEAD)"
        if [ "$branch" != "HEAD" ]; then
            git -C "$SDK_REPO" pull --ff-only --quiet origin "$branch" || \
                echo "Warning: git pull failed, using existing local copy."
        fi
    fi
elif [ -d "$SDK_REPO" ] && [ -f "$SDK_REPO/kernel/src/nomount.c" ]; then
    echo "Using local SDK copy (not a git repository): $SDK_REPO"
else
    if [ -e "$SDK_REPO" ]; then
        echo "Error: $SDK_REPO exists but is not a valid nomount checkout."
        exit 1
    fi
    echo "SDK/nomount repository not found, cloning..."
    git clone "$REPO_URL" "$SDK_REPO"
    if [ -n "$REF" ]; then
        git -C "$SDK_REPO" checkout "$REF" --quiet
    fi
fi

if [ ! -f "$SDK_REPO/kernel/src/nomount.c" ] || \
   [ ! -f "$SDK_REPO/kernel/src/Kconfig" ]; then
    echo "Error: nomount kernel sources not found in $SDK_REPO/kernel/src"
    exit 1
fi

# 2. Copy kernel source into fs/nomount
echo "Copying nomount -> $TARGET_DIR"
rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"
cp -a "$SDK_REPO/kernel/src/." "$TARGET_DIR/"

# 3. fs/Makefile entry
if ! grep -q 'CONFIG_NOMOUNT' fs/Makefile; then
    printf '\nobj-$(CONFIG_NOMOUNT) += nomount/\n' >> fs/Makefile
fi

# 4. fs/Kconfig entry (insert before the last endmenu)
if ! grep -q 'source "fs/nomount/Kconfig"' fs/Kconfig; then
    if grep -q '^endmenu' fs/Kconfig; then
        awk '
            /^endmenu/ { last_match = NR }
            { lines[NR] = $0 }
            END {
                for (i = 1; i <= NR; i++) {
                    if (i == last_match)
                        print "source \"fs/nomount/Kconfig\""
                    print lines[i]
                }
            }
        ' fs/Kconfig > fs/Kconfig.tmp && mv fs/Kconfig.tmp fs/Kconfig
    else
        printf '\nsource "fs/nomount/Kconfig"\n' >> fs/Kconfig
    fi
fi

# 5. Kernel config
if [ -f "$CONFIG_FILE" ] && ! grep -q '^CONFIG_NOMOUNT=y$' "$CONFIG_FILE"; then
    sed -i '/^# CONFIG_NOMOUNT is not set$/d; /^CONFIG_NOMOUNT=/d' "$CONFIG_FILE"
    if [ -n "$(tail -c 1 "$CONFIG_FILE")" ]; then
        printf '\n' >> "$CONFIG_FILE"
    fi
    printf 'CONFIG_NOMOUNT=y\n' >> "$CONFIG_FILE"
fi

echo "nomount sync done."
