#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source bin/environment
website_bundle
bundle exec rake build
COPYFILE_DISABLE=1 tar -czf website.tgz -C _site .
printf 'Created %s/website.tgz\n' "$PWD"
