#!/usr/bin/env bash
# Terraform Disaster Recovery & Rollback Runbook Script
set -e

echo "=== Terraform Pipeline Rollback Utility ==="
echo "WARNING: This runbook is intended for emergency rollback or state recovery."

if [ -z "$1" ]; then
    echo "Usage: ./rollback-plan.sh <TARGET_COMMIT_HASH>"
    exit 1
fi

TARGET_COMMIT=$1
echo "Reverting repository state to stable commit: $TARGET_COMMIT"

git checkout -b "hotfix/rollback-to-$TARGET_COMMIT"
git revert --no-commit "$TARGET_COMMIT"..HEAD
git commit -m "chore(rollback): revert infrastructure changes to commit $TARGET_COMMIT"

echo "Branch 'hotfix/rollback-to-$TARGET_COMMIT' prepared. Push and open an expedited Pull Request."
