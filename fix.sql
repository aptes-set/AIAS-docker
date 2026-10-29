-- 历史补丁脚本（非幂等，执行前请备份）
-- 注意：不要再用 UPDATE ... SET password=''：空 BCrypt 会永久锁死 admin。
-- 重置管理员密码请用：.\reset-admin-password.ps1
USE sentinel_x;

ALTER TABLE scan_task
  ADD COLUMN asset_type varchar(16) NOT NULL DEFAULT 'sandbox' COMMENT 'sandbox|real' AFTER auto_report,
  ADD COLUMN authorization_ref varchar(255) DEFAULT NULL COMMENT '授权凭证' AFTER asset_type,
  ADD COLUMN token_budget int DEFAULT NULL COMMENT 'token 预算',
  ADD COLUMN token_used int NOT NULL DEFAULT '0' COMMENT '已用 token',
  ADD COLUMN max_duration_seconds int DEFAULT NULL COMMENT '最大时长（秒）',
  ADD COLUMN stop_reason varchar(32) DEFAULT NULL COMMENT '停止原因';

ALTER TABLE http_exchange
  ADD COLUMN source varchar(16) NOT NULL DEFAULT 'engine' COMMENT '来源' AFTER id,
  ADD COLUMN body_truncated tinyint(1) NOT NULL DEFAULT '0' COMMENT 'body 是否截断',
  ADD COLUMN body_omitted tinyint(1) NOT NULL DEFAULT '0' COMMENT 'body 是否省略';
