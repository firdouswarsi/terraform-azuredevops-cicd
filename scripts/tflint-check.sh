#!/usr/bin/env bash
# TFLint Syntax and Azure Best Practice Check
set -e

echo "=== Running TFLint Static Analysis ==="
if command -v tflint &> /dev/null; then
    tflint --init --config=terraform/.tflint.hcl || true
    tflint --chdir=terraform
    echo "[PASS] TFLint checks passed successfully."
else
    echo "[WARN] TFLint is not installed locally. Run 'brew install tflint' or 'choco install tflint'."
fi
