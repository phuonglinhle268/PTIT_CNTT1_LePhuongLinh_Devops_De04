# Bài làm DevOps – ShopLite

Họ tên: Lê Phương Linh
Mã sinh viên:
Lớp: CNTT1
Repository: https://github.com/phuonglinhle268/PTIT_CNTT1_LePhuongLinh_Devops_De04

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | Chạy `docker compose up` hoặc `docker compose config` trong `junior/` báo lỗi `service "web" depends on undefined service "api": invalid compose project`. | Trong `junior/docker-compose.yml`, service backend tên là `shop` nhưng `web.depends_on` lại khai báo `api`. | Đổi `depends_on` của `web` từ `api` thành `shop` (kết hợp `condition: service_healthy`). | `cd junior && docker compose config` |
| 2 | Container `web` (Nginx) không khởi động được, báo lỗi mount (`not a directory` / không thể mount thư mục lên tệp) ở output của `docker compose up`. | `junior/docker-compose.yml` mount thư mục `./nginx` đè lên tệp `/etc/nginx/conf.d/default.conf:ro`. | Đổi volume mount thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro`. | `cd junior && docker compose up -d && docker compose ps` |
| 3 | Service `shop` lỗi kết nối CSDL trong `docker compose logs shop`: `FATAL: database "shoplite" does not exist`. | Không khớp tên CSDL trong `junior/docker-compose.yml`: `db` tạo `POSTGRES_DB: shop` nhưng `shop` kết nối tới `DB_NAME: shoplite`. | Sửa `POSTGRES_DB: shop` thành `POSTGRES_DB: shoplite` (xóa volume cũ bằng `docker compose down -v` nếu đã khởi tạo trước đó). | `docker compose logs shop` và `curl http://localhost:8085/actuator/health` |
| 4 | Gọi `http://localhost:8085/actuator/health` hoặc `/api/products` trả về `502 Bad Gateway`; `docker compose logs web` báo `connect() failed (111: Connection refused) while connecting to upstream`. | Theo quy định, `shop` chạy ở cổng `9090` (`SERVER_PORT: "9090"`), nhưng `junior/nginx/default.conf` cấu hình `proxy_pass http://shop:8080;`. | Sửa `proxy_pass http://shop:8080;` thành `proxy_pass http://shop:9090;` trong `junior/nginx/default.conf`. | `curl http://localhost:8085/api/version`, `curl http://localhost:8085/actuator/health`, `POST/GET http://localhost:8085/api/products` |
| 5 | Khởi động từ volume mới dễ lỗi `Connection refused` do `shop` chạy trước khi PostgreSQL sẵn sàng; cảnh báo thiếu biến `DB_PASSWORD` khi chưa có tệp `.env`. | `db` chưa có `healthcheck` và `shop` chỉ dùng `depends_on: [db]`; thư mục `junior/` mới chỉ có `.env.example`, chưa có `.env`. | Thêm `healthcheck` (`pg_isready`) cho `db`, cấu hình `condition: service_healthy` và `restart: unless-stopped`; tạo tệp `junior/.env` từ `junior/.env.example` (được `.gitignore` bỏ qua). | `cd junior && docker compose down -v && docker compose up -d --build && docker compose ps` |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Thiếu quyền đẩy image lên GHCR (`permissions`)**: Workflow chỉ khai báo `contents: read`, thiếu `packages: write` nên bước push lên `ghcr.io` sẽ lỗi `403 Forbidden / permission_denied`. Đã bổ sung `packages: write`.
2. **Thiếu tham số bắt buộc `distribution` ở `actions/setup-java@v4`**: Action yêu cầu bắt buộc `distribution`, thiếu sẽ fail ngay ở bước cài JDK. Đã bổ sung `distribution: 'temurin'` (và `cache: 'gradle'`).
3. **Sai lệnh gọi Gradle Wrapper trên Linux (`gradlew test`)**: Trên `ubuntu-latest`, thư mục hiện tại không nằm trong `PATH` nên `gradlew test` gây lỗi `gradlew: command not found`. Đã sửa thành `./gradlew test`.
4. **Cấu hình `push: false` ở `docker/build-push-action@v6`**: Image chỉ được build cục bộ mà không push lên GHCR. Đã đổi thành `push: true`, bổ sung `docker/setup-buildx-action@v3`, chuẩn hóa tên `github.repository_owner` về chữ thường (đáp ứng yêu cầu tên repository của GHCR) và truyền `build-args: APP_VERSION=${{ github.ref_name }}` để image mang đúng phiên bản phát hành.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Rà soát lại toàn bộ kết quả Pha 1 (Git, Nginx, PostgreSQL, Dockerfile, docker-compose, CI) xem đã chạy đúng và đạt yêu cầu chưa. | Kiểm tra từng hạng mục bằng lệnh thực tế (`git log`, `git show v1.0.1`, `curl` cổng 8084/8088, `pg_isready`, trạng thái CI trên GitHub) và chỉ ra vài điểm nhỏ có thể tối ưu thêm ở script/compose. | Giữ nguyên các tệp Pha 1 không sửa vì tất cả đã chạy đạt và đã push trước mốc 1, tránh làm thay đổi lịch sử/bài làm Pha 1. |
| 2 | Phân tích và sửa các lỗi khiến hệ thống `junior/` không chạy được khi dùng `docker compose up`. | Chỉ ra các lỗi nối tiếp nhau (`depends_on: api`, mount sai `./nginx` vào tệp `default.conf`, lệch `POSTGRES_DB`/`DB_NAME`, `proxy_pass` sai cổng `8080` -> `9090`, thiếu `healthcheck` cho `db`). | Giữ toàn bộ các sửa lỗi cốt lõi và tự kiểm chứng lại bằng `docker compose down -v && docker compose up -d --build` cùng các request `GET/POST` qua cổng `8085`; không thêm phần mở rộng ngoài đề. |
| 3 | Kiểm tra và sửa các lỗi trong `.github/workflows/release.yml` để phát hành image lên GHCR. | Bổ sung `packages: write`, `distribution: 'temurin'`, sửa `./gradlew test`, đổi `push: true`, thêm `setup-buildx-action`, chuẩn hóa owner chữ thường và truyền `APP_VERSION`. | Giữ các sửa lỗi cơ bản để pipeline chạy đúng và đẩy được image theo tag release; bỏ qua các tính năng nâng cao (quét lỗ hổng, multi-arch, ký image) theo đúng phạm vi cơ bản. |
