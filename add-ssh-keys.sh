#!/bin/sh
# Adds this repository's SSH public keys to ~/.ssh/authorized_keys without duplicates.
# Usage: curl -fsSL https://raw.githubusercontent.com/febkosq8/_Febkosq8/main/add-ssh-keys.sh | sh
set -eu

log() {
    printf '[add-ssh-keys] %s\n' "$*"
}

log_error() {
    printf '[add-ssh-keys] ERROR: %s\n' "$*" >&2
}

umask 077
key_file=$(mktemp)
trap 'rm -f "$key_file"' 0
keys_url='https://raw.githubusercontent.com/febkosq8/_Febkosq8/main/ssh-keys.pub'

log "Downloading public keys from GitHub."
if ! curl -fsSL "$keys_url" -o "$key_file"; then
    log_error "Could not download public keys."
    exit 1
fi
if [ ! -s "$key_file" ]; then
    log_error "The downloaded public-key file is empty."
    exit 1
fi
log "Public keys downloaded."

ssh_dir="${HOME}/.ssh"
authorized_keys="${ssh_dir}/authorized_keys"

log "Updating $authorized_keys."
mkdir -p "$ssh_dir"
touch "$authorized_keys"
chmod 700 "$ssh_dir"
chmod 600 "$authorized_keys"

added=0
already_present=0
while IFS= read -r key || [ -n "$key" ]; do
    [ -n "$key" ] || continue
    key_type=${key%% *}
    key_data=${key#* }
    key_data=${key_data%% *}
    if ! awk -v type="$key_type" -v data="$key_data" \
        '{ for (i = 1; i < NF; i++) if ($i == type && $(i + 1) == data) found = 1 }
        END { exit !found }' \
        "$authorized_keys"; then
        printf '%s\n' "$key" >> "$authorized_keys"
        added=$((added + 1))
    else
        already_present=$((already_present + 1))
    fi
done < "$key_file"

log "Finished: added $added key(s); $already_present already present."
