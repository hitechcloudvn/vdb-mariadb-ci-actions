#!/usr/bin/env bash
# Implementation of the setup-vdb-mariadb composite action. Inputs come from VDB_* env vars.
set -euo pipefail

die() { echo "::error title=setup-vdb-mariadb::$*"; exit 1; }
out() { echo "$1=$2" >>"${GITHUB_OUTPUT:-/dev/stdout}"; }

version="${VDB_VERSION:-11.4}"
database="${VDB_DATABASE:-app}"
user="${VDB_USER:-app}"
password="${VDB_PASSWORD:-}"
port="${VDB_PORT:-3306}"
tls="${VDB_TLS:-true}"
max_connections="${VDB_MAX_CONNECTIONS:-200}"
wait_timeout="${VDB_WAIT_TIMEOUT:-180}"

case "$version" in
  10.11 | 11.4 | 11.8) ;;
  *) die "version must be 10.11, 11.4 or 11.8 (the versions offered by vDB MariaDB), got '${version}'" ;;
esac
[[ "$tls" == true || "$tls" == false ]] || die "tls must be true or false"
[[ "$port" =~ ^[0-9]+$ && "$port" -ge 1 && "$port" -le 65535 ]] || die "invalid port '${port}'"
[[ "$max_connections" =~ ^[0-9]+$ ]] || die "max-connections must be a number"
[[ "$wait_timeout" =~ ^[0-9]+$ ]] || die "wait-timeout must be a number"
[[ "$database" =~ ^[A-Za-z0-9_]{1,64}$ ]] || die "database must match [A-Za-z0-9_]{1,64}"
[[ "$user" =~ ^[A-Za-z0-9_]{1,80}$ ]] || die "user must match [A-Za-z0-9_]{1,80}"

if [[ -z "$password" ]]; then
  password="$(openssl rand -hex 16)"
fi
[[ "$password" != *"'"* && "$password" != *"\\"* ]] || die "password must not contain ' or \\"
root_password="$(openssl rand -hex 24)"
echo "::add-mask::${password}"
echo "::add-mask::${root_password}"

name="vdb-mariadb-${port}"
dir="${RUNNER_TEMP:-/tmp}/${name}"
rm -rf "$dir"
mkdir -p "$dir/certs" "$dir/conf"

{
  echo "[mariadb]"
  echo "character_set_server = utf8mb4"
  echo "collation_server = utf8mb4_uca1400_ai_ci"
  echo "sql_mode = STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION"
  echo "max_connections = ${max_connections}"
  echo "skip_name_resolve = ON"
  if [[ "$tls" == true ]]; then
    echo "ssl_ca = /etc/mysql/certs/ca.pem"
    echo "ssl_cert = /etc/mysql/certs/server.pem"
    echo "ssl_key = /etc/mysql/certs/server-key.pem"
    echo "require_secure_transport = ON"
  fi
  if [[ -n "${VDB_EXTRA_CONFIG:-}" ]]; then
    printf '%s\n' "$VDB_EXTRA_CONFIG"
  fi
} >"$dir/conf/vdb.cnf"

ca_file=""
if [[ "$tls" == true ]]; then
  (
    cd "$dir/certs"
    openssl req -x509 -newkey rsa:2048 -nodes -days 7 -subj "/CN=vdb-ci-ca" \
      -keyout ca-key.pem -out ca.pem 2>/dev/null
    openssl req -newkey rsa:2048 -nodes -subj "/CN=localhost" \
      -keyout server-key.pem -out server.csr 2>/dev/null
    printf 'subjectAltName=DNS:localhost,IP:127.0.0.1\nextendedKeyUsage=serverAuth\n' >ext
    openssl x509 -req -in server.csr -CA ca.pem -CAkey ca-key.pem -CAcreateserial -days 7 \
      -extfile ext -out server.pem 2>/dev/null
    rm -f server.csr ext ca.srl ca-key.pem
    chmod 644 ca.pem server.pem server-key.pem
  )
  ca_file="$dir/certs/ca.pem"
fi

docker rm -f "$name" >/dev/null 2>&1 || true
echo "Starting MariaDB ${version} as ${name} on 127.0.0.1:${port} (tls=${tls})"
docker run -d --name "$name" -p "127.0.0.1:${port}:3306" \
  -e MARIADB_ROOT_PASSWORD="$root_password" \
  -e MARIADB_DATABASE="$database" \
  -e MARIADB_USER="$user" \
  -e MARIADB_PASSWORD="$password" \
  -v "$dir/conf/vdb.cnf:/etc/mysql/conf.d/90-vdb.cnf:ro" \
  -v "$dir/certs:/etc/mysql/certs:ro" \
  --health-cmd "healthcheck.sh --connect --innodb_initialized" \
  --health-interval 2s --health-retries 1000 \
  "mariadb:${version}" >/dev/null

deadline=$((SECONDS + wait_timeout))
until [[ "$(docker inspect -f '{{.State.Health.Status}}' "$name")" == healthy ]]; do
  if ((SECONDS > deadline)) || [[ "$(docker inspect -f '{{.State.Running}}' "$name")" != true ]]; then
    docker logs "$name" || true
    die "MariaDB did not become healthy within ${wait_timeout}s"
  fi
  sleep 2
done

sql() { docker exec -i -e MYSQL_PWD="$root_password" "$name" mariadb --protocol=socket -uroot --batch --skip-column-names "$@"; }
if [[ "$tls" == true ]]; then
  sql -e "ALTER USER '${user}'@'%' REQUIRE SSL"
fi
server_version="$(sql -e 'SELECT VERSION()')"
echo "MariaDB ${server_version} is ready"

dsn="mariadb://${user}:${password}@127.0.0.1:${port}/${database}"
[[ -n "$ca_file" ]] && dsn+="?ssl-ca=${ca_file}"
out dsn "$dsn"
out host 127.0.0.1
out port "$port"
out database "$database"
out user "$user"
out password "$password"
out ca-file "$ca_file"
out container "$name"
out server-version "$server_version"
