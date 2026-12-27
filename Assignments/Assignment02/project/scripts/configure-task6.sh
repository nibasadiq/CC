#!/usr/bin/env bash
# Run on the Nginx instance after Task 5: sudo bash configure-task6.sh
set -euo pipefail
conf=/etc/nginx/nginx.conf
pages=/usr/share/nginx/a02

if grep -q a02_limit "$conf"; then
  echo "Task 6 is already configured."
  exit 0
fi
cp "$conf" "$conf.before-task6"
mkdir -p "$pages"
for code in 404 502 503; do
  echo "<!doctype html><title>Error $code</title><h1>Assignment 02 - Custom $code page</h1>" > "$pages/$code.html"
done

# Rate limit zone (http block)
sed -i '/upstream backend_servers {/i\    limit_req_zone $binary_remote_addr zone=a02_limit:10m rate=5r/s;\n    limit_req_status 429;\n' "$conf"
# Custom error pages (HTTPS server)
sed -i "/ssl_protocols /a\\
\\
        proxy_intercept_errors on;\\
        error_page 404 /404.html;\\
        error_page 502 /502.html;\\
        error_page 503 /503.html;\\
        location ~ ^/(404|502|503)\\\\.html\$ {\\
            root $pages;\\
            internal;\\
        }" "$conf"
# Apply the limit in both proxied locations
sed -i '/proxy_pass http:\/\/backend_servers/a\            limit_req zone=a02_limit burst=10 nodelay;' "$conf"

nginx -t
systemctl reload nginx
echo "Task 6 configured."
