#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
bundle exec rake build
tar -czf website.tgz -C _site .
printf 'Created %s/website.tgz\n' "$PWD"
