<p align="center"><img src="docs/presentation/images/banner-vi.png" alt="GitHub Actions kiểm thử với vDB MariaDB: Bật MariaDB chỉ nhận TLS trong job CI, hoặc chạy test trên cả ba phiên bản vDB"></p>

# GitHub Actions kiểm thử với vDB MariaDB

[English](README.md) · **Tiếng Việt**

Một composite action và một reusable workflow cho đội ngũ có ứng dụng chạy trên HiTechCloud vDB MariaDB. Action khởi động MariaDB 10.11, 11.4 hoặc 11.8 trong Docker với cấu hình gần giống dịch vụ; workflow lặp lại lệnh test của bạn cho từng phiên bản. Mọi thứ chạy trên runner của GitHub: không cần thông tin đăng nhập, không kết nối tới HiTechCloud.

> Dự án độc lập của HiTechCloud. Không phải sản phẩm chính thức của, và không được MariaDB Foundation hay MariaDB plc bảo trợ. MariaDB là nhãn hiệu của MariaDB plc / MariaDB Foundation.

**Showcase**: [tính năng, luồng xử lý, thành phần](docs/presentation/SHOWCASE.vi.md) · **Bài giới thiệu**: [PowerPoint](docs/presentation/vdb-mariadb-ci-actions-vi.pptx), [PDF](docs/presentation/vdb-mariadb-ci-actions-vi.pdf)

<p align="center"><img src="docs/presentation/images/features-vi.png" alt="Action chuẩn bị sẵn những gì: Ba phiên bản MariaDB; TLS cho từng lượt; Ma trận phiên bản; Có sẵn DSN; Mật khẩu được che; Cấu hình thêm"></p>

## Cách hoạt động

<p align="center"><img src="docs/presentation/images/flow-vi.png" alt="Job bắt đầu → Tạo chứng chỉ → Bật máy chủ → Trả kết quả → Chạy test"></p>

## Có gì trong kho này

* **`setup-vdb-mariadb`**: composite action: chạy MariaDB 10.11 / 11.4 / 11.8 trong Docker
  với CA và chứng chỉ máy chủ tạo riêng cho mỗi lượt chạy, bắt buộc TLS
  (`require_secure_transport=ON`), `utf8mb4` + `utf8mb4_uca1400_ai_ci`, `sql_mode` nghiêm
  ngặt, user ứng dụng có `REQUIRE SSL`; trả về một DSN.
* **`compat-matrix.yml`**: reusable workflow: chạy lệnh test của bạn một lần cho mỗi phiên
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
chứng chỉ trong cấu hình test giống như trên production: vDB bắt buộc TLS.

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

## CI

[![CI](https://github.com/hitechcloudvn/vdb-mariadb-ci-actions/actions/workflows/ci.yml/badge.svg)](https://github.com/hitechcloudvn/vdb-mariadb-ci-actions/actions/workflows/ci.yml)

## Giấy phép

Apache-2.0, xem [LICENSE](LICENSE).

## Tài liệu dự án

[Giấy phép](LICENSE) · [Thông báo pháp lý](NOTICE) · [Chính sách bảo mật](SECURITY.md) · [Đóng góp](CONTRIBUTING.md) · [Quy tắc ứng xử](CODE_OF_CONDUCT.md) · [Hỗ trợ](SUPPORT.md) · [Nhật ký thay đổi](CHANGELOG.md)
