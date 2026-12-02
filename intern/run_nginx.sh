#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
#!/bin/sh
set -e

docker rm -f web-static 2>/dev/null || true

docker run -d \
  --name web-static \
  -p 8084:80 \
  -v "$(pwd)/intern/site:/usr/share/nginx/html:ro" \
  --restart on-failure:3 \
  nginx:1.27-alpine