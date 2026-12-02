#!/usr/bin/env bash
# Helpers around a SQL Server container. Same script runs on your laptop and on the GitHub runner.
SA_PASSWORD="${SA_PASSWORD:-Your_strong_Passw0rd}"
sql()      { docker exec "$1" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SA_PASSWORD" "${@:2}"; }
sql_file() { docker cp "$2" "$1:/tmp/$(basename "$2")" && sql "$1" -b -i "/tmp/$(basename "$2")" "${@:3}"; }
start_sql() { # start_sql NAME HOSTPORT
  docker rm -f "$1" >/dev/null 2>&1 || true
  docker run -d --name "$1" -e ACCEPT_EULA=Y -e "MSSQL_SA_PASSWORD=$SA_PASSWORD" -p "$2:1433" mcr.microsoft.com/mssql/server:2022-latest >/dev/null
  for i in $(seq 1 60); do sql "$1" -Q "SELECT 1" >/dev/null 2>&1 && { echo "SQL Server ready after ~$((i*2))s"; return 0; }; sleep 2; done
  docker logs "$1" | tail -20; echo "SQL Server did not start" >&2; return 1
}
