# mysql/ 目录说明（P0-1 / P0-4 之后）

这个目录**故意不再提供 `init.sql` 与 `90-admin-user.sh`**。

## 为什么删掉

旧链路是两条并行的建库路径：

```text
mysql/init.sql         → 容器首次启动时建 21 张旧表 + 种子数据 + 插 admin
Flyway (backend)       → 检测到 user_account 已存在就 baseline 到 V21，再跑 V22
```

结果：`init.sql` 没有 `task_*` 表，Flyway baseline 到 V21 后执行
`V22__v8_p2_indexes.sql` 直接报 `Table 'task_event' doesn't exist`，
**空 volume 装完起不来**。另外 `init.sql` 里硬编码 `USE aias` 且全是
`DROP TABLE IF EXISTS`，误对存量库执行会重建 `user_account`（审计期间已发生过一次）。

## 现在的唯一路径

```text
空 volume
  → MySQL 容器建库（MYSQL_DATABASE，utf8mb4 / utf8mb4_unicode_ci 由 compose 的
    --character-set-server / --collation-server 保证）
  → backend 启动，Flyway 跑 backend/src/main/resources/db/migration 的 V1..V23（全量建表）
  → AdminAccountInitializer 自举 admin 账号（ADMIN_PASSWORD_HASH 优先，其次 ADMIN_PASSWORD，
    都没有则随机密码并提示用 reset-admin-password 重置；must_change_password=1）
```

## 相关文件

```text
backend/src/main/resources/db/migration/**   schema 唯一来源（Flyway）
backend/.../config/FlywayConfig.java         migration runner（baseline 兼容旧库）
backend/.../config/AdminAccountInitializer.java   admin 自举
backend/.../config/AdminPasswordInitializer.java  旧占位密码重哈希（兼容老部署）
scripts/verify-fresh-deploy.ps1              空 volume 部署验收（临时库 + backend 真启动）
```

**不要**再往这个目录放建表 SQL：会重新制造“两条建库路径”。
