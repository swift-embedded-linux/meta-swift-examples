#!/bin/bash
set -e

# Load optional workspace .env (SWIFT_USE_SSH, SSH_KEY_FILE, ...).
# Values are exported and passed through to bitbake tasks via
# BB_ENV_PASSTHROUGH_ADDITIONS below (see .env.example).
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$ROOT_DIR/.env" ]; then
    set -a
    . "$ROOT_DIR/.env"
    set +a
fi
# Resolve a relative SSH_KEY_FILE against the workspace root.
if [ -n "${SSH_KEY_FILE:-}" ] && [ "${SSH_KEY_FILE#/}" = "$SSH_KEY_FILE" ]; then
    SSH_KEY_FILE="$ROOT_DIR/$SSH_KEY_FILE"
fi

# Configuration
BUILD_ROOT=${BUILD_ROOT:=$ROOT_DIR/builds}
SRC_ROOT="${SRC_ROOT:=$ROOT_DIR/sources}"
OE_DIR="${OE_DIR:=$SRC_ROOT/openembedded-core}"
META_SWIFT_DIR="${META_SWIFT_DIR:=$SRC_ROOT/meta-swift}"
META_RASPBERRYPI_DIR=${META_RASPBERRYPI_DIR:=$SRC_ROOT/meta-raspberrypi}

MACHINE="${MACHINE:=qemuarm}"
BUILD_DIR=${BUILD_DIR:=$BUILD_ROOT/build-$MACHINE}
DOWNLOADS_DIR=${DOWNLOADS_DIR:=$BUILD_ROOT/downloads}
SSTATE_DIR=${SSTATE_DIR:=$BUILD_ROOT/sstate-cache}

# For SWIFT_CXX_RUNTIME, we have 2 choices:
# - "gnu" = libstdc++
# - "llvm" = libc++
SWIFT_CXX_RUNTIME=${SWIFT_CXX_RUNTIME:="gnu"}
if [ $SWIFT_CXX_RUNTIME != "gnu" ] && [ $SWIFT_CXX_RUNTIME != "llvm" ]; then
    echo "Invalid value for SWIFT_CXX_RUNTIME: $SWIFT_CXX_RUNTIME"
    echo "Valid values are: gnu, llvm"
    exit 1
fi

# Build Yocto Poky
mkdir -p $BUILD_ROOT 2> /dev/null || true
source $OE_DIR/oe-init-build-env $BUILD_DIR
bitbake-layers add-layer $SRC_ROOT/meta-yocto/meta-poky
bitbake-layers add-layer $SRC_ROOT/meta-yocto/meta-yocto-bsp
bitbake-layers add-layer $META_SWIFT_DIR
# Support for Raspberry PI devices
if [[ $MACHINE == "raspberrypi"* ]]; then
    bitbake-layers add-layer $META_RASPBERRYPI_DIR
fi
# Customize build
touch conf/sanity.conf
CONF_FILE=./conf/local.conf
rm -rf $CONF_FILE
echo "# Swift for Yocto" >> $CONF_FILE
echo "MACHINE ??= \"${MACHINE}\"" >> $CONF_FILE
echo "DL_DIR ?= \"${DOWNLOADS_DIR}\"" >> $CONF_FILE
echo "SSTATE_DIR ?= \"${SSTATE_DIR}\"" >> $CONF_FILE
echo 'EXTRA_IMAGE_FEATURES += "allow-empty-password empty-root-password allow-root-login post-install-logging"' >> $CONF_FILE
echo "IMAGE_INSTALL:append = \" swift-hello-world ${EXTRA_IMAGE_INSTALL}\"" >> $CONF_FILE
echo "SWIFT_CXX_RUNTIME = \"$SWIFT_CXX_RUNTIME\"" >> $CONF_FILE
echo 'BB_ENV_PASSTHROUGH_ADDITIONS += " SWIFT_USE_SSH SSH_KEY_FILE"' >> $CONF_FILE

#echo 'SSTATE_MIRRORS ?= "file://.* http://sstate.yoctoproject.org/all/PATH;downloadfilename=PATH"' >> $CONF_FILE
#echo "USER_CLASSES += \"buildstats buildstats-summary\"" >> $CONF_FILE

COMMAND="$@"
COMMAND=${COMMAND:="bitbake core-image-minimal"}

# run build command
echo =============== BUILD COMMAND: $COMMAND
$COMMAND
