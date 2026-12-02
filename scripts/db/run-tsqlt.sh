#!/usr/bin/env bash
# Deploys the dacpac into a TEMP database, installs tSQLt, runs every test in database/tests, prints results.
# usage: run-tsqlt.sh CONTAINER HOSTPORT DACPAC OUT_DIR
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."
source "$here/sql.sh"
C="$1"; PORT="$2"; DACPAC="$3"; OUT="${4:-tsqlt-out}"; DB=QaPoc_tsqlt; mkdir -p "$OUT"

sql "$C" -Q "IF DB_ID('$DB') IS NOT NULL DROP DATABASE $DB; CREATE DATABASE $DB"
echo "== deploy dacpac to temp DB"
sqlpackage /Action:Publish /SourceFile:"$DACPAC" /TargetConnectionString:"Server=localhost,$PORT;Database=$DB;User Id=sa;Password=$SA_PASSWORD;TrustServerCertificate=True;Encrypt=False" /Quiet
echo "== install tSQLt"
sql "$C" -b -Q "EXEC sp_configure 'show advanced options',1; RECONFIGURE; EXEC sp_configure 'clr enabled',1; RECONFIGURE; EXEC sp_configure 'clr strict security',0; RECONFIGURE;" >/dev/null
sql "$C" -b -Q "ALTER DATABASE $DB SET TRUSTWORTHY ON" >/dev/null
sql_file "$C" "$root/database/tsqlt/tSQLt.class.sql" -d "$DB" >/dev/null
echo "== install test classes"
for f in "$root"/database/tests/*.sql; do sql_file "$C" "$f" -d "$DB" >/dev/null; done
echo "== run tests"
sql "$C" -d "$DB" -Q "EXEC tSQLt.RunAll" -W >"$OUT/tsqlt-console.txt" 2>&1 || true
cat "$OUT/tsqlt-console.txt" | tail -40
sql "$C" -d "$DB" -h -1 -W -s '|' -Q "SET NOCOUNT ON; SELECT Class, TestCase, Result FROM tSQLt.TestResult ORDER BY Id" > "$OUT/tsqlt-results.txt"
fails=$(sql "$C" -d "$DB" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM tSQLt.TestResult WHERE Result <> 'Success'" | tr -d '[:space:]')
total=$(sql "$C" -d "$DB" -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM tSQLt.TestResult" | tr -d '[:space:]')
echo "tSQLt: $total tests, $fails failed"
[[ "$total" -gt 0 && "$fails" -eq 0 ]]
