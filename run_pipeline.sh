#!/usr/bin/env bash
set -euo pipefail

# Wrapper for running the full Pokemon Gym League Integrity Engine pipeline.
# Usage:
#   ./run_pipeline.sh user/password@host:port/service
# If no connection string is provided, pass it as the first argument.

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 user/password@host:port/service"
  exit 1
fi

CONNECT_STRING="$1"

if command -v sqlplus >/dev/null 2>&1; then
  EXECUTABLE="sqlplus"
elif command -v sql >/dev/null 2>&1; then
  EXECUTABLE="sql"
else
  echo "Neither sqlplus nor sql was found on PATH. Install an Oracle client first."
  exit 1
fi

echo "Using ${EXECUTABLE} to run sql/00_run_all.sql"
"${EXECUTABLE}" "${CONNECT_STRING}" @sql/00_run_all.sql
