#!/usr/bin/env bash
# Invoked over SSH by bin/deploy. WEBSITE_DEPLOY_HOME is used only by local tests.
set -euo pipefail
umask 077
operation=${1:?Missing operation}
site=${2:?Missing site directory}
release=${3:-}
restore=${4:-}
[[ "$site" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ && "$site" != *..* ]] || { echo 'Invalid site directory' >&2; exit 1; }
for identifier in "$release" "$restore"; do
  [[ -z "$identifier" || "$identifier" =~ ^[0-9]{8}T[0-9]{6}Z-[a-f0-9]{8}$ ]] || { echo 'Invalid release identifier' >&2; exit 1; }
done
deploy_home=${WEBSITE_DEPLOY_HOME:-$HOME}
live="$deploy_home/$site"
state="$deploy_home/.website-deploy/$site"
fail() { echo "$*" >&2; exit 1; }
check() {
  command -v rsync >/dev/null || fail 'rsync is required on the server'
  command -v tar >/dev/null || fail 'tar is required on the server'
  [[ -d "$live" && ! -L "$live" && -O "$live" && -w "$live" ]] || fail "Expected an owned, writable, non-symlink web directory: $live"
  [[ -f "$live/index.html" ]] || fail "No index.html in $live; verify the deployment directory first"
  for directory in "$deploy_home/.website-deploy" "$state" "$state/staging" "$state/backups"; do
    [[ ! -L "$directory" ]] || fail "Refusing symlink: $directory"
    [[ ! -e "$directory" || ( -d "$directory" && -O "$directory" ) ]] || fail "Invalid deployment directory: $directory"
  done
}
lock() {
  mkdir "$state/lock" 2>/dev/null || fail "Deployment lock exists: $state/lock. Check for a running deployment before removing an abandoned lock."
  trap 'rmdir "$state/lock" 2>/dev/null || true' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
}
backup() {
  [[ ! -e "$state/backups/$release" ]] || fail 'Backup already exists'
  mkdir "$state/backups/$release"
  mkdir "$state/backups/$release/files"
  cp -a "$live/." "$state/backups/$release/files/"
  touch "$state/backups/$release/ready"
  echo "Backup: $state/backups/$release/files"
}
sync_site() (
  umask 022
  # Preserve hosting configuration and ACME challenges at the web-root level.
  # Delayed updates limit partial-file exposure; this is not a whole-site atomic swap.
  rsync -rlptc --delay-updates --delete-after --itemize-changes \
    --exclude='/.*' "$1/" "$live/"
)
check
case "$operation" in
  check)
    printf 'SSH access and deployment tools OK.\nWeb directory: %s\nBackups: %s/backups\n' "$live" "$state"
    ;;
  prepare)
    [[ -n "$release" ]] || fail 'Release required'
    mkdir -p "$state/staging" "$state/backups"
    chmod 700 "$deploy_home/.website-deploy" "$state" "$state/staging" "$state/backups"
    mkdir "$state/staging/$release"
    ;;
  apply)
    [[ -n "$release" ]] || fail 'Release required'
    stage="$state/staging/$release"
    [[ -d "$stage" && ! -L "$stage" && -f "$stage/website.tgz" ]] || fail 'Missing staged archive'
    lock
    mkdir "$stage/site"
    tar -xzf "$stage/website.tgz" -C "$stage/site"
    [[ -f "$stage/site/.website-generated" && -s "$stage/site/index.html" ]] || fail 'Archive is not a generated website with an index.html'
    [[ -z "$(find "$stage/site" -type l -print -quit)" ]] || fail 'Generated site contains symlinks'
    find "$stage/site" -type d -exec chmod 755 {} +
    find "$stage/site" -type f -exec chmod 644 {} +
    backup
    if ! sync_site "$stage/site"; then
      echo 'Upload failed; restoring the previous site.' >&2
      sync_site "$state/backups/$release/files" || fail "Automatic restore failed. Backup remains at $state/backups/$release/files"
      fail 'Deployment failed; previous content restored'
    fi
    rm -rf "$stage"
    printf 'Deployment complete. Roll back with: bin/deploy --rollback %s\n' "$release"
    ;;
  rollback)
    [[ -n "$release" && -n "$restore" ]] || fail 'Backup and new release identifiers required'
    [[ -f "$state/backups/$restore/ready" && -s "$state/backups/$restore/files/index.html" ]] || fail 'Backup is missing or incomplete'
    lock
    backup
    sync_site "$state/backups/$restore/files"
    printf 'Restored %s. Previous content is saved as %s.\n' "$restore" "$release"
    ;;
  *) fail 'Unknown deployment operation' ;;
esac
