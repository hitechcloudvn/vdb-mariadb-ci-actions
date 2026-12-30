<p align="center"><img src="images/banner-vi.png" alt="GitHub Actions kiểm thử với vDB MariaDB"></p>

# Showcase: GitHub Actions kiểm thử với vDB MariaDB

[English](SHOWCASE.md) · **Tiếng Việt** · [Về README](../../README.vi.md)

Bật MariaDB chỉ nhận TLS trong job CI, hoặc chạy test trên cả ba phiên bản vDB.

Tải về: [PowerPoint](vdb-mariadb-ci-actions-vi.pptx) · [PDF](vdb-mariadb-ci-actions-vi.pdf)

## Phát hiện lỗi database trước khi triển khai

| Trước đây | Với dự án này |
| --- | --- |
| Test dùng database không mã hoá, production lại bắt buộc TLS | Bắt buộc TLS, CA và chứng chỉ được tạo riêng cho mỗi lượt chạy |
| Collation và sql_mode khác với dịch vụ thật | Có sẵn utf8mb4_uca1400_ai_ci và sql_mode nghiêm ngặt |
| Muốn nâng phiên bản phải thử bằng tay | Gọi một workflow là test chạy trên 10.11, 11.4 và 11.8 |

## Action chuẩn bị sẵn những gì

<img src="images/features-vi.png" alt="Ba phiên bản MariaDB; TLS cho từng lượt; Ma trận phiên bản; Có sẵn DSN; Mật khẩu được che; Cấu hình thêm">

## Bên trong một job CI

<img src="images/flow-vi.png" alt="Job bắt đầu → Tạo chứng chỉ → Bật máy chủ → Trả kết quả → Chạy test">

## Hai cách dùng

| Thành phần | Nhiệm vụ |
| --- | --- |
| setup-vdb-mariadb/action.yml | Composite action: đầu vào, đầu ra và các bước |
| setup-vdb-mariadb/setup.sh | Kiểm đầu vào, tạo chứng chỉ, khởi động container |
| workflows/compat-matrix.yml | Reusable workflow lặp lệnh test theo phiên bản |
| tests/check_server.py | Tự kiểm phiên bản, TLS và DSN |

## Thêm vào workflow

1. Thêm bước này vào job, ghim theo tag hoặc SHA commit
2. Truyền đầu ra dsn và ca-file cho bước test
3. Gọi compat-matrix.yml để chạy đủ ba phiên bản

```yaml
steps:
- uses: actions/checkout@v4
- id: db
  uses: >-
    hitechcloudvn/vdb-mariadb-ci-actions/setup-vdb-mariadb@v0.1.0
  with:
    version: "11.4"
- run: npm test
  env:
    DATABASE_URL: ${{ steps.db.outputs.dsn }}
    DATABASE_SSL_CA: ${{ steps.db.outputs.ca-file }}
```

## Không giống hệt dịch vụ thật

- **Cần runner Linux có Docker.** Action khởi động một container trên runner
- **Gần giống, không giống hệt.** Không có HA, không sao lưu, phần cứng khác và CA tự ký. Xem giá trị thật bằng SHOW VARIABLES
- **Có thể phải khai báo CA riêng.** Một số driver không đọc ssl-ca trong URL. Hãy dùng đầu ra ca-file

## Xem trước bài giới thiệu

[<img src="images/deck-vi.png" alt="Xem trước bài giới thiệu">](vdb-mariadb-ci-actions-vi.pdf)
