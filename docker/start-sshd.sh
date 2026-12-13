#!/usr/bin/env bash
set -euo pipefail

install -d -m 700 /root/.ssh
install -m 600 /run/lab5/id_ed25519.pub /root/.ssh/authorized_keys
ssh-keygen -A
exec /usr/sbin/sshd -D -e -o PermitRootLogin=prohibit-password -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no
