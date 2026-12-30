#!/usr/bin/env bash
# Gets the Colab command line tool ready on a cloud machine (Linux). See docs/recipes/colab.md.
set -euo pipefail
command -v colab >/dev/null || uv tool install -q google-colab-cli==0.8.1
if [ -z "${COLAB_TOKEN_B64:-}" ]; then
    echo "No COLAB_TOKEN_B64 in this environment: run tools/colab/sign_in.ipynb once (docs/recipes/colab.md)." >&2
    exit 1
fi
umask 077
mkdir -p "$HOME/.config/colab-cli"
printf '%s' "$COLAB_TOKEN_B64" | base64 -d > "$HOME/.config/colab-cli/token.json"
echo "Colab tool ready. Check it with: colab sessions"
