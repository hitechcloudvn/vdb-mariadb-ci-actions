"""Assertions about a server started by setup-vdb-mariadb (used by the self-test)."""

from __future__ import annotations

import os
import sys
from urllib.parse import parse_qs, urlparse

import pymysql


def main() -> int:
    expect_version = os.environ["EXPECT_VERSION"]
    expect_tls = os.environ.get("EXPECT_TLS", "true") == "true"
    dsn = urlparse(os.environ["VDB_DSN"])
    ca = parse_qs(dsn.query).get("ssl-ca", [""])[0]
    assert dsn.scheme == "mariadb", dsn.scheme
    assert dsn.hostname == os.environ["VDB_HOST"] == "127.0.0.1"
    assert str(dsn.port) == os.environ["VDB_PORT"]
    assert dsn.username == os.environ["VDB_USER"]
    assert dsn.password == os.environ["VDB_PASSWORD"]
    assert dsn.path.lstrip("/") == os.environ["VDB_DATABASE"]
    assert ca == os.environ.get("VDB_SSL_CA", ""), (
        "DSN ssl-ca differs from ca-file output"
    )
    assert bool(ca) == expect_tls

    def connect(ssl: dict[str, object] | None) -> pymysql.connections.Connection:  # type: ignore[type-arg]
        return pymysql.connect(
            host=dsn.hostname,
            port=dsn.port or 3306,
            user=dsn.username,
            password=dsn.password,
            database=dsn.path.lstrip("/"),
            ssl=ssl,
            # PyMySQL >= 1.2 tries TLS by default ("preferred"); disable it for the plain test.
            ssl_disabled=ssl is None,
            connect_timeout=10,
        )

    conn = connect({"ca": ca, "check_hostname": True} if expect_tls else None)
    with conn.cursor() as cur:
        cur.execute(
            "SELECT VERSION(), @@character_set_server, @@collation_server, @@sql_mode, "
            "@@require_secure_transport"
        )
        version, charset, collation, sql_mode, require_tls = cur.fetchone()
        cur.execute("SHOW SESSION STATUS LIKE 'Ssl_cipher'")
        cipher = cur.fetchone()[1]
        cur.execute("CREATE TABLE t (name VARCHAR(50)) ")
        cur.execute("INSERT INTO t VALUES ('Đà Nẵng')")
        cur.execute("SELECT COUNT(*) FROM t WHERE name = 'da nang'")
        accent_insensitive = cur.fetchone()[0]
        cur.execute("DROP TABLE t")
    conn.close()

    print(
        f"version={version} charset={charset} collation={collation} tls={cipher or 'none'}"
    )
    assert version.startswith(expect_version + "."), version
    assert charset == "utf8mb4", charset
    assert collation == "utf8mb4_uca1400_ai_ci", collation
    assert "STRICT_TRANS_TABLES" in sql_mode, sql_mode
    assert accent_insensitive == 1, "utf8mb4_uca1400_ai_ci should match 'da nang'"

    if expect_tls:
        assert cipher, "connection is not encrypted"
        assert int(require_tls) == 1
        try:
            connect(None).close()
        except pymysql.err.OperationalError as exc:
            print(f"plain-text connection rejected as expected: {exc.args[0]}")
        else:
            raise AssertionError("plain-text connection was accepted")
    else:
        assert int(require_tls) == 0
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
