#!/usr/bin/env bash
# Gitleaks Local Pre-Commit Secret Scanner
set -e

echo "=== Running Gitleaks Secret Detection ==="
if command -v gitleaks &> /dev/null; then
    gitleaks detect --source . --verbose --redact
    echo "[PASS] No secrets detected in local workspace."
else
    echo "[WARN] Gitleaks is not installed locally. Run 'brew install gitleaks' or 'choco install gitleaks'."
fi
