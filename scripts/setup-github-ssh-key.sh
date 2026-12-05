#!/bin/bash
# Generate the GitHub deploy key used by the swift checkout when
# SWIFT_USE_SSH=1 (see .env.example), and register it on GitHub.
#
# Usage: ./scripts/setup-github-ssh-key.sh [key-path]
#   key-path defaults to the SSH_KEY_FILE from ./.env, or .ssh/github-deploy-key.

set -e

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEY="${1:-${SSH_KEY_FILE:-$ROOT_DIR/.ssh/github-deploy-key}}"

if [ "${KEY#/}" = "$KEY" ]; then
    KEY="$ROOT_DIR/$KEY"
fi

mkdir -p "$(dirname "$KEY")"
if [ ! -f "$KEY" ]; then
    ssh-keygen -t ed25519 -N "" -f "$KEY" -C "swift-checkout-deploy-key" -q
    echo "Generated $KEY"
else
    echo "Using existing $KEY"
fi

echo
echo "Public key (register at https://github.com/settings/ssh/new if gh is unavailable):"
cat "$KEY.pub"

if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh ssh-key add "$KEY.pub" --title "swift-checkout-deploy-key" && echo "Registered on GitHub."
fi
