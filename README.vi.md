> [English](README.md) | **Tiếng Việt**

# vdb-mariadb-ci-actions

[![CI](https://github.com/hitechcloudvn/vdb-mariadb-ci-actions/actions/workflows/ci.yml/badge.svg)](https://github.com/hitechcloudvn/vdb-mariadb-ci-actions/actions/workflows/ci.yml)

> Dự án độc lập của HiTechCloud. Không phải sản phẩm chính thức của, và không được MariaDB
> Foundation hay MariaDB plc bảo trợ. MariaDB là nhãn hiệu của MariaDB plc / MariaDB Foundation.

GitHub Actions để kiểm thử ứng dụng trong CI với MariaDB cấu hình giống HiTechCloud vDB
MariaDB. vDB MariaDB cung cấp 11.8 LTS, 11.4 LTS và 10.11 LTS; MariaDB Vector cần 11.8.

* **`setup-vdb-mariadb`** — composite action: chạy MariaDB 10.11 / 11.4 / 11.8 trong Docker
  với CA và chứng chỉ máy chủ tạo riêng cho mỗi lượt chạy, bắt buộc TLS
  (`require_secure_transport=ON`), `utf8mb4` + `utf8mb4_uca1400_ai_ci`, `sql_mode` nghiêm
  ngặt, user ứng dụng có `REQUIRE SSL`; trả về một DSN.
* **`compat-matrix.yml`** — reusable workflow: chạy lệnh test của bạn một lần cho mỗi phiên
  bản (mặc định `["10.11", "11.4", "11.8"]`).

Hãy ghim theo tag phát hành (`@v0.1.0`) hoặc SHA commit. Không cần thông tin đăng nhập: mọi
thứ chạy trên runner GitHub, không kết nối tới HiTechCloud.

## setup-vdb-mariadb

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - id: db
        uses: hitechcloudvn/vdb-mariadb-ci-actions/setup-vdb-mariadb@v0.1.0
        with:
          version: "11.4"
      - run: npm test
        env:
          DATABASE_URL: ${{ steps.db.outputs.dsn }}
          DATABASE_SSL_CA: ${{ steps.db.outputs.ca-file }}
```

| Input | Mặc định | |
|---|---|---|
| `version` | `11.4` | `10.11`, `11.4` hoặc `11.8` |
| `database` / `user` | `app` / `app` | `[A-Za-z0-9_]` |
| `password` | ngẫu nhiên | được che trong log |
| `port` | `3306` | mở trên `127.0.0.1`; dùng cổng khác nhau khi chạy nhiều instance |
| `tls` | `true` | `false` cho phép kết nối không mã hoá |
| `max-connections` | `200` | |
| `extra-config` | | thêm dòng vào `[mariadb]` |
| `wait-timeout` | `180` | giây |

| Output | Ví dụ |
|---|---|
| `dsn` | `mariadb://app:***@127.0.0.1:3306/app?ssl-ca=/home/runner/work/_temp/vdb-mariadb-3306/certs/ca.pem` |
| `host`, `port`, `database`, `user`, `password` | từng giá trị riêng |
| `ca-file` | CA để xác minh chứng chỉ máy chủ (tên máy `localhost` hoặc `127.0.0.1`) |
| `container`, `server-version` | `vdb-mariadb-3306`, `11.4.x-MariaDB-…` |

Với driver không đọc `ssl-ca` từ URL, hãy truyền đường dẫn CA riêng (`ca-file`). Xác minh
chứng chỉ trong cấu hình test giống như trên production — vDB bắt buộc TLS.

## compat-matrix.yml

```yaml
jobs:
  mariadb-compat:
    uses: hitechcloudvn/vdb-mariadb-ci-actions/.github/workflows/compat-matrix.yml@v0.1.0
    with:
      python-version: "3.12"
      setup-command: pip install -e ".[test]"
      test-command: pytest -m db
      # versions: '["11.4", "11.8"]'   # mặc định: cả ba phiên bản của vDB
```

Lệnh test nhận các biến `VDB_DSN`, `VDB_HOST`, `VDB_PORT`, `VDB_DATABASE`, `VDB_USER`,
`VDB_PASSWORD`, `VDB_SSL_CA` và `VDB_MARIADB_VERSION`. Input khác: `tls`, `node-version`,
`working-directory`, `runs-on`, `timeout-minutes`, `actions-ref` (ref của repository này
dùng cho action; giữ bằng ref trong `uses:`).

## Khác biệt so với dịch vụ vDB thật

Cùng phiên bản MariaDB chính và các thiết lập ở trên, nhưng không phải cùng máy chủ: không
HA, không sao lưu, phần cứng khác, CA tự ký thay cho CA của dịch vụ, và chỉ một tài khoản
`app` có toàn quyền trên cơ sở dữ liệu của nó. Kiểm tra giá trị biến thực tế trên dịch vụ
của bạn bằng `SHOW VARIABLES` và truyền qua `extra-config` nếu test phụ thuộc vào chúng.

## Giấy phép

Apache-2.0 — xem [LICENSE](LICENSE).
