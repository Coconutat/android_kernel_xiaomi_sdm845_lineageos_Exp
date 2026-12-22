#!/bin/bash
#
# Sync Baseband-guard from SDK/Baseband-guard (or upstream) into the kernel tree
# and (re)apply the kernel integration.
#
# Usage:
#   ./sync_baseband_guard.sh            # update SDK repo (best effort) and sync
#   ./sync_baseband_guard.sh <ref>      # checkout <ref> in SDK repo, then sync

set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

REF="${1:-}"
SDK_REPO="$ROOT/SDK/Baseband-guard"
REPO_URL="https://github.com/vc-teahouse/Baseband-guard"
TARGET_DIR="$ROOT/Baseband-guard"
CONFIG_FILE="$ROOT/arch/arm64/configs/vendor/xiaomi/extra.config"

# 0. Simple environment check
if [ ! -f Makefile ]; then
    echo "Warning: No Makefile found. Are you in the kernel source root directory?"
    read -p "Press Enter to continue anyway, or Ctrl+C to abort..."
fi

# 1. Update the SDK copy of Baseband-guard
if [ -d "$SDK_REPO/.git" ]; then
    echo "Syncing Baseband-guard repository: $SDK_REPO"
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
elif [ -d "$SDK_REPO" ] && [ -f "$SDK_REPO/baseband_guard.c" ]; then
    echo "Using local SDK copy (not a git repository): $SDK_REPO"
else
    if [ -e "$SDK_REPO" ]; then
        echo "Error: $SDK_REPO exists but is not a valid Baseband-guard checkout."
        exit 1
    fi
    echo "SDK/Baseband-guard repository not found, cloning..."
    git clone "$REPO_URL" "$SDK_REPO"
    if [ -n "$REF" ]; then
        git -C "$SDK_REPO" checkout "$REF" --quiet
    fi
fi

if [ ! -f "$SDK_REPO/baseband_guard.c" ] || [ ! -f "$SDK_REPO/Kconfig" ]; then
    echo "Error: Baseband-guard sources not found in $SDK_REPO"
    exit 1
fi

# 2. Copy source into the kernel tree
echo "Copying Baseband-guard -> $TARGET_DIR"
rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"
cp -a "$SDK_REPO/." "$TARGET_DIR/"

# 3. Symlinks used by the kernel build
ln -sfn "../Baseband-guard" security/baseband-guard
ln -sfn "../../../Baseband-guard/tracing/tracing.h" \
    security/selinux/include/bbg_tracing.h

# 4. security/Makefile entry
if ! grep -q 'baseband-guard/' security/Makefile; then
    printf '\nobj-$(CONFIG_BBG) += baseband-guard/\n' >> security/Makefile
fi

# 5. security/Kconfig entry (insert before the last endmenu)
if ! grep -q 'source "security/baseband-guard/Kconfig"' security/Kconfig; then
    if grep -q '^endmenu' security/Kconfig; then
        awk '
            /^endmenu/ { last_match = NR }
            { lines[NR] = $0 }
            END {
                for (i = 1; i <= NR; i++) {
                    if (i == last_match)
                        print "source \"security/baseband-guard/Kconfig\""
                    print lines[i]
                }
            }
        ' security/Kconfig > security/Kconfig.tmp && mv security/Kconfig.tmp security/Kconfig
    else
        printf '\nsource "security/baseband-guard/Kconfig"\n' >> security/Kconfig
    fi
fi

# 6. Non-GKI selinux integration (kernels without DEFINE_LSM)
if [ -f include/linux/lsm_hooks.h ] && \
   ! grep -q '#define DEFINE_LSM(lsm)' include/linux/lsm_hooks.h; then
    echo "Applying selinux hooks for Baseband-guard (non-GKI)..."

    if ! grep -q 'BBG_USE_DEFINE_LSM' security/selinux/Makefile; then
        if [ -n "$(tail -c 1 security/selinux/Makefile)" ]; then
            printf '\n' >> security/selinux/Makefile
        fi
        cat "$TARGET_DIR/sepatch.txt" >> security/selinux/Makefile
    fi

    OBJSEC="security/selinux/include/objsec.h"
    if ! grep -q 'bbg_tracing.h' "$OBJSEC"; then
        if grep -q '^//#include "avc.h"' "$OBJSEC"; then
            sed -i '/^\/\/#include "avc.h"/a #ifndef BBG_USE_DEFINE_LSM\n#include "bbg_tracing.h"\n#endif' "$OBJSEC"
        elif grep -q '^#include "avc.h"' "$OBJSEC"; then
            sed -i '/^#include "avc.h"/a #ifndef BBG_USE_DEFINE_LSM\n#include "bbg_tracing.h"\n#endif' "$OBJSEC"
        else
            echo "Warning: avc.h include not found in $OBJSEC; add bbg_tracing.h include manually."
        fi
    fi

    if ! grep -q 'bbg_cred_security_struct' "$OBJSEC"; then
        sed -i '/^[[:space:]]*u32 sockcreate_sid;/a #ifndef BBG_USE_DEFINE_LSM\n\tstruct bbg_cred_security_struct  bbg_cred; /* bbg cred security */\n#endif' "$OBJSEC"
    fi
else
    echo "Modern LSM infrastructure detected (GKI/Modern Kernel). Skipping selinux patch."
fi

# 7. Kernel config
if [ -f "$CONFIG_FILE" ] && ! grep -q '^CONFIG_BBG=y$' "$CONFIG_FILE"; then
    sed -i '/^# CONFIG_BBG is not set$/d; /^CONFIG_BBG=/d' "$CONFIG_FILE"
    if [ -n "$(tail -c 1 "$CONFIG_FILE")" ]; then
        printf '\n' >> "$CONFIG_FILE"
    fi
    printf 'CONFIG_BBG=y\n' >> "$CONFIG_FILE"
fi

echo "Baseband-guard sync done."
