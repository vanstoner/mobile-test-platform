#!/usr/bin/env bash
# GitHub's Linux runners have hardware acceleration, but not for the runner user until this rule exists.
set -euo pipefail
[ "$(uname)" = Linux ] || exit 0
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then exit 0; fi
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules
sudo udevadm control --reload-rules
sudo udevadm trigger --name-match=kvm
