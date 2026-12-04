#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
open -n "$PWD/FreeDelphi.app" --args "${1:-$PWD/examples/counter/counter.lpi}"
