#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_login
delete_projects amber basalt jade sequoia pearl topaz lotus-dev lotus-prod phoenix
