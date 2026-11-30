# 日常记账理财管理系统

课程设计项目：基于 Vue 3、Spring Boot、MyBatis 和 MySQL Server 9.7.0 的个人记账理财管理系统。

## 技术栈

- 前端：Vue 3 + Vite + Element Plus + ECharts
- 后端：Java 21 + Spring Boot + MyBatis + Maven
- 数据库：MySQL Server 9.7.0
- 架构：前后端分离，前端统一调用 `/api/**`

## 目录结构

```text
backend/                 Spring Boot 后端
frontend/                Vue 3 前端
database/                数据库 SQL
scripts/windows/         Windows 测试脚本
scripts/linux/           Ubuntu 24 启动脚本
nginx-systemd.md         nginx 与 systemd 手动配置说明
```

## 本地开发

1. 安装 JDK 21、Maven、Node.js、MySQL Server 9.7.0。
2. 创建并初始化数据库：

```bash
mysql -u root -p < database/schema.sql
mysql -u root -p daily_finance < database/security-upgrade.sql
```

3. 使用专用 MySQL 应用账号启动 Windows 开发环境。先设置 `DB_USERNAME`（默认为 `daily_finance`）、`DB_PASSWORD` 等环境变量：

```bat
scripts\windows\start.cmd
```

或：

```powershell
.\scripts\windows\start.ps1
```

4. 访问：

- 前端：http://localhost:5173
- 后端：http://localhost:8080

首次访问时在注册页创建账号，再到登录页登录。注册密码至少 12 个字符，UTF-8 编码最多 72 字节。自定义 Vite 访问域名可通过逗号分隔的 `VITE_ALLOWED_HOSTS` 配置。

## Ubuntu 24 运行

`scripts/linux/start.sh` 默认只在源码变化时重新编译，并启动后端服务；生产环境推荐由 nginx 直接托管 `frontend/dist`，减少低内存服务器上的常驻 Node 进程。脚本不执行 `git pull`、不初始化数据库、不修改 nginx、不注册 systemd。

```bash
cd /opt/daily-finance
git pull
./scripts/linux/start.sh
```

已有站点升级时先备份数据库和站点配置，执行数据库升级脚本，再部署前后端。nginx、数据库权限和回滚步骤见 [nginx-systemd.md](nginx-systemd.md)。
