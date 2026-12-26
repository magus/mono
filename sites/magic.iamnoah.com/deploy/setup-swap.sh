#!/bin/bash

# Usage
# ./setup-swap.sh
#
# Adds a 2G swap file so running out of memory slows the server down instead of killing hasura or postgres.
# Safe to run again, it only does what is missing.

set -euo pipefail

SWAPFILE="/swapfile"
SIZE="2G"
SYSCTL_CONF="/etc/sysctl.d/99-swappiness.conf"
FSTAB_LINE="$SWAPFILE none swap sw,nofail 0 0"

TZ=${TZ:-"America/Los_Angeles"}

log() {
  printf '[%s][%s] %s\n' "$(date "+%Y-%m-%dT%H:%M:%S")" "$0" "$@"
}

if [ -e "$SWAPFILE" ]; then
  log "$SWAPFILE already exists"
else
  log "Creating $SIZE $SWAPFILE"
  # fallocate reserves the space without writing 2G to disk, works for swap on ext4
  fallocate -l "$SIZE" "$SWAPFILE"
  chmod 600 "$SWAPFILE"
  mkswap "$SWAPFILE"
fi

if swapon --show=NAME --noheadings | grep -qx "$SWAPFILE"; then
  log "$SWAPFILE already active"
else
  log "Activating $SWAPFILE"
  swapon "$SWAPFILE"
fi

# only use swap when memory is nearly full, default is 60
if [ "$(cat /proc/sys/vm/swappiness)" == "10" ] && [ -e "$SYSCTL_CONF" ]; then
  log "swappiness already set"
else
  log "Setting swappiness"
  echo "vm.swappiness=10" > "$SYSCTL_CONF"
  sysctl -p "$SYSCTL_CONF"
fi

# activate again after a reboot, nofail so a problem with swap never blocks startup
if grep -qxF "$FSTAB_LINE" /etc/fstab; then
  log "Already in /etc/fstab"
else
  log "Adding to /etc/fstab"
  cp -p /etc/fstab /etc/fstab.before-swap
  echo "$FSTAB_LINE" >> /etc/fstab
fi

swapon --show
free -m
