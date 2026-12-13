#!/bin/sh

# Legacy entry point. The full installer now lives at the repository root.
# This wrapper exists so old instructions ("sh quickInstall/setup.sh") still work.

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$BASE_DIR/.." && pwd)"

printf '\033[0;33mquickInstall/setup.sh is deprecated; using install.sh instead.\033[0m\n\n'
exec sh "$REPO_DIR/install.sh" "$@"
