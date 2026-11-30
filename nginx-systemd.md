# Ubuntu 24 nginx and systemd setup

These commands assume:

- Project path: `/opt/LedgerFlow`
- Backend: `127.0.0.1:8080`
- Frontend static files: `/opt/LedgerFlow/frontend/dist`
- Domain: `finance.zfye.site`
- Cloudflare Origin certificate:
  - `/etc/ssl/cloudflare/origin.pem`
  - `/etc/ssl/cloudflare/origin.key`

Install JDK 21, Maven, Node.js, npm, MySQL Server 9.7.0, and nginx before running the app. `scripts/linux/start.sh` only builds changed files and starts the backend by default. It does not install software, run `git pull`, initialize the database, edit nginx, or register systemd.

## First database initialization

Run this only once on first deployment. Do not run it during normal updates.

```bash
cd /opt/LedgerFlow
mysql --default-character-set=utf8mb4 -u root -p < database/schema.sql
mysql --default-character-set=utf8mb4 -u root -p daily_finance < database/security-upgrade.sql
```

## Production environment file

```bash
cd /opt/LedgerFlow
cp .env.example .env.production
nano .env.production
```

Example:

```env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_NAME=daily_finance
DB_USERNAME=daily_finance
DB_PASSWORD=change_me
DB_SSL_MODE=REQUIRED
SERVER_PORT=8080
SERVER_ADDRESS=127.0.0.1
SERVER_FORWARD_HEADERS_STRATEGY=framework
TRUST_LOCAL_PROXY=true
CORS_ALLOWED_ORIGINS=
SPRING_PROFILES_ACTIVE=prod
FRONTEND_PORT=4173
FRONTEND_MODE=static
FORCE_BUILD=0
```

`FRONTEND_MODE=static` is recommended on low-memory servers. nginx serves `frontend/dist` directly, so the server does not need a long-running Vite preview process. Use `FRONTEND_MODE=preview` only when you want to keep the old preview-server behavior.

Grant the runtime MySQL account `SELECT, INSERT, UPDATE, DELETE` on the application schema. A database operator should apply DDL. Keep the environment file readable only by the service account and administrators. `REQUIRED` encrypts a loopback MySQL connection. For a remote database, use `VERIFY_IDENTITY` with the server DNS name and a trusted certificate. Leave the CORS list empty for same-origin hosting. For a separate frontend, set a comma-separated list of exact HTTP(S) origins.

Enable `SERVER_FORWARD_HEADERS_STRATEGY=framework` and `TRUST_LOCAL_PROXY=true` only on a loopback backend behind a trusted proxy configured to overwrite the forwarding headers below.

## Manual start

```bash
cd /opt/LedgerFlow
chmod +x scripts/linux/start.sh
./scripts/linux/start.sh
```

## nginx config for finance.zfye.site

```bash
sudo install -m 0644 /opt/LedgerFlow/scripts/linux/nginx-security-headers.conf /etc/nginx/snippets/ledgerflow-security-headers.conf
sudo tee /etc/nginx/sites-available/finance.zfye.site >/dev/null <<'EOF'
server {
    listen 80;
    server_name finance.zfye.site;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name finance.zfye.site;
    root /opt/LedgerFlow/frontend/dist;
    index index.html;

    ssl_certificate     /etc/ssl/cloudflare/origin.pem;
    ssl_certificate_key /etc/ssl/cloudflare/origin.key;

    ssl_session_timeout 1d;
    ssl_protocols TLSv1.2 TLSv1.3;
    include /etc/nginx/snippets/ledgerflow-security-headers.conf;
    add_header Strict-Transport-Security "max-age=31536000" always;

    location /api/ {
        proxy_pass http://127.0.0.1:8080/api/;
        proxy_set_header Host $http_host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header Forwarded "";
        proxy_set_header X-Forwarded-For "";
        proxy_set_header X-Forwarded-Host $http_host;
        proxy_set_header X-Forwarded-Port "";
        proxy_set_header X-Forwarded-Prefix "";
        proxy_set_header X-Forwarded-Ssl "";
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_hide_header X-Content-Type-Options;
        proxy_hide_header X-Frame-Options;
        proxy_hide_header Referrer-Policy;
        proxy_hide_header Content-Security-Policy;
    }

    location / {
        try_files $uri $uri/ /index.html;
    }
}
EOF
```

Enable nginx config:

```bash
sudo ln -s /etc/nginx/sites-available/finance.zfye.site /etc/nginx/sites-enabled/finance.zfye.site
sudo nginx -t
sudo systemctl reload nginx
```

## systemd service

```bash
sudo tee /etc/systemd/system/ledgerflow.service >/dev/null <<'EOF'
[Unit]
Description=LedgerFlow Personal Finance System
After=network.target mysql.service

[Service]
Type=simple
WorkingDirectory=/opt/LedgerFlow
ExecStart=/opt/LedgerFlow/scripts/linux/start.sh
Restart=always
RestartSec=5
User=www-data
EnvironmentFile=/opt/LedgerFlow/.env.production

[Install]
WantedBy=multi-user.target
EOF
```

Manage service:

```bash
sudo systemctl daemon-reload
sudo systemctl enable ledgerflow
sudo systemctl start ledgerflow
sudo systemctl status ledgerflow
sudo systemctl restart ledgerflow
sudo systemctl stop ledgerflow
journalctl -u ledgerflow -f
```

## Update flow

```bash
cd /opt/LedgerFlow
git pull
sudo systemctl restart ledgerflow
```

For the security upgrade, back up the application schema, current artifacts, environment file and nginx site first. Run `database/security-upgrade.sql` on the application schema before restarting the new backend. It creates the session table and disables only the legacy demo account with the original seed hash. Existing in-memory tokens expire at cutover and users sign in again. Install the nginx header snippet and validate with `nginx -t` before reload. If deployment fails, restore the previous binaries and site configuration from the backup. The additional session table can stay in place for older binaries.

For a forced rebuild, run:

```bash
cd /opt/LedgerFlow
FORCE_BUILD=1 ./scripts/linux/start.sh
```
