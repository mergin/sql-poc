#!/usr/bin/env bash
set -euo pipefail

# Runs Oracle and PostgreSQL parity reports and stores timestamped snapshots.
#
# Usage:
#   ./parity/run_parity_snapshots.sh \
#     "oracle_user/oracle_password@host:port/service" \
#     "postgresql://pg_user:pg_password@host:5432/dbname"

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <oracle_connect_string> <postgres_connect_string>"
  exit 1
fi

ORACLE_CONNECT_STRING="$1"
POSTGRES_CONNECT_STRING="$2"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
SNAPSHOT_DIR="parity/snapshots"

mkdir -p "${SNAPSHOT_DIR}"

if command -v sqlplus >/dev/null 2>&1; then
  ORACLE_CLIENT="sqlplus"
elif command -v sql >/dev/null 2>&1; then
  ORACLE_CLIENT="sql"
else
  echo "Neither sqlplus nor sql was found on PATH. Install Oracle SQL*Plus or SQLcl."
  exit 1
fi

if ! command -v psql >/dev/null 2>&1; then
  echo "psql was not found on PATH. Install PostgreSQL client tools."
  exit 1
fi

ORACLE_OUT="${SNAPSHOT_DIR}/oracle_snapshot_${TIMESTAMP}.txt"
POSTGRES_OUT="${SNAPSHOT_DIR}/postgres_snapshot_${TIMESTAMP}.txt"

echo "Running Oracle parity report with ${ORACLE_CLIENT}"
"${ORACLE_CLIENT}" "${ORACLE_CONNECT_STRING}" @parity/oracle_parity_report.sql > "${ORACLE_OUT}"

echo "Running PostgreSQL parity report with psql"
psql "${POSTGRES_CONNECT_STRING}" -f parity/postgres_parity_report.sql > "${POSTGRES_OUT}"

echo "Created snapshots:"
echo "  ${ORACLE_OUT}"
echo "  ${POSTGRES_OUT}"
