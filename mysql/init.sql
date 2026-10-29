-- =============================================================
-- Sentinel-X V4.0 数据库初始化脚本
-- 字符集：utf8mb4 / utf8mb4_unicode_ci
-- 表结构：21 张表（与运行库一致）
-- 种子数据：role / permission / role_permission / user_account(admin)
-- 默认管理员：admin / Admin@SentinelX2026（首次登录后请立即修改）
-- =============================================================

SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET CHARACTER SET utf8mb4;

CREATE DATABASE IF NOT EXISTS `sentinel_x`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;
USE `sentinel_x`;

-- MYSQL_DATABASE 由 entrypoint 预建库时用的是服务器默认 collation（MySQL 8 为 utf8mb4_0900_ai_ci），
-- CREATE DATABASE IF NOT EXISTS 不会纠正；这里强制对齐，避免 Illegal mix of collations。
ALTER DATABASE `sentinel_x` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- ==================== 表结构 ====================

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;




DROP TABLE IF EXISTS `ai_models`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `ai_models` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `provider` varchar(32) NOT NULL COMMENT 'Provider',
  `model` varchar(64) NOT NULL COMMENT 'Model',
  `display_name` varchar(64) NOT NULL DEFAULT '' COMMENT 'Display Name',
  `price` decimal(10,4) NOT NULL DEFAULT '0.0000' COMMENT 'Price',
  `status` varchar(16) NOT NULL DEFAULT 'enabled' COMMENT 'enabled/disabled',
  `description` varchar(255) NOT NULL DEFAULT '' COMMENT 'Description',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ai_models_model` (`model`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `ai_rule_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `ai_rule_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `rule_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Rule Name',
  `rule_type` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'regex' COMMENT 'Rule Type',
  `rule_content` longtext COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Rule Content',
  `explanation` varchar(2000) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Explanation',
  `target_type` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Target Type',
  `source` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ai' COMMENT 'Source',
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'draft' COMMENT 'Status',
  `sync_time` datetime DEFAULT NULL COMMENT 'Sync Time',
  `created_by` bigint NOT NULL COMMENT 'Created By',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update Time',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ai_rule_name` (`rule_name`),
  KEY `idx_ai_rule_status` (`status`),
  KEY `idx_ai_rule_creator` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `asset`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `asset` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `asset_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Asset Name',
  `target` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Target',
  `asset_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Asset Type',
  `group_id` bigint DEFAULT NULL COMMENT 'Group ID',
  `owner` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Owner',
  `user_id` bigint DEFAULT NULL COMMENT 'User ID',
  `status` tinyint DEFAULT NULL COMMENT 'Status',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT 'Deleted',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update Time',
  PRIMARY KEY (`id`),
  KEY `idx_asset_user` (`user_id`),
  KEY `idx_asset_group` (`group_id`),
  KEY `idx_asset_target` (`target`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `asset_group`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `asset_group` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `group_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Group Name',
  `description` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Description',
  `user_id` bigint DEFAULT NULL COMMENT 'User ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  KEY `idx_asset_group_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `expert_analysis`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `expert_analysis` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `user_id` bigint NOT NULL COMMENT 'User ID',
  `vuln_id` bigint DEFAULT NULL COMMENT 'Vuln ID',
  `vuln_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Vuln Type',
  `target_url` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Target URL',
  `attack_chain` text COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Attack Chain',
  `key_params` text COLLATE utf8mb4_unicode_ci COMMENT 'Key Params',
  `key_evidence` text COLLATE utf8mb4_unicode_ci COMMENT 'Key Evidence',
  `conclusion` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Conclusion',
  `expert_notes` text COLLATE utf8mb4_unicode_ci COMMENT 'Expert Notes',
  `ai_signal` text COLLATE utf8mb4_unicode_ci COMMENT 'Ai Signal',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT NULL COMMENT 'Update Time',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_vuln_id` (`vuln_id`),
  KEY `idx_vuln_type` (`vuln_type`),
  KEY `idx_conclusion` (`conclusion`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `knowledge_contribution`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `knowledge_contribution` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `user_id` bigint NOT NULL COMMENT 'User ID',
  `vuln_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Vuln Type',
  `target_type` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Target Type',
  `attack_chain` text COLLATE utf8mb4_unicode_ci COMMENT 'Attack Chain',
  `key_params` text COLLATE utf8mb4_unicode_ci COMMENT 'Key Params',
  `success_evidence` text COLLATE utf8mb4_unicode_ci COMMENT 'Success Evidence',
  `ai_analysis_result` text COLLATE utf8mb4_unicode_ci COMMENT 'Ai Analysis Result',
  `expert_confirmation` tinyint NOT NULL DEFAULT '0' COMMENT 'Expert Confirmation',
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending' COMMENT 'Status',
  `reject_reason` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Reject Reason',
  `qdrant_ingested` tinyint NOT NULL DEFAULT '0' COMMENT 'Qdrant Ingested',
  `ingest_result` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Ingest Result',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT NULL COMMENT 'Update Time',
  PRIMARY KEY (`id`),
  KEY `idx_kc_user_id` (`user_id`),
  KEY `idx_kc_vuln_type` (`vuln_type`),
  KEY `idx_kc_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `operation_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `operation_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `user_id` bigint DEFAULT NULL COMMENT 'User ID',
  `username` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Username',
  `ip` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'IP',
  `method` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Method',
  `path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Path',
  `params` text COLLATE utf8mb4_unicode_ci COMMENT 'Params',
  `result` text COLLATE utf8mb4_unicode_ci COMMENT 'Result',
  `operation` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Operation',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  KEY `idx_oplog_user` (`user_id`),
  KEY `idx_oplog_time` (`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=26 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `orders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `orders` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `out_trade_no` varchar(64) NOT NULL COMMENT 'Out Trade No',
  `user_id` bigint NOT NULL,
  `channel` varchar(16) NOT NULL COMMENT 'wechat/alipay/mock',
  `amount` decimal(12,2) NOT NULL COMMENT 'Amount',
  `credits` decimal(14,4) NOT NULL COMMENT 'Credits',
  `status` varchar(16) NOT NULL DEFAULT 'created' COMMENT 'created/paid/failed/refunded/closed',
  `payment_time` datetime DEFAULT NULL COMMENT 'Payment Time',
  `channel_trade_no` varchar(64) NOT NULL DEFAULT '' COMMENT 'Channel Trade No',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_orders_out_trade_no` (`out_trade_no`),
  KEY `idx_orders_user` (`user_id`,`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `permission` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `perm_name` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Perm Name',
  `perm_code` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Perm Code',
  `perm_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Perm Type',
  `parent_id` bigint DEFAULT NULL COMMENT 'Parent ID',
  `path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Path',
  `method` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Method',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_permission_code` (`perm_code`)
) ENGINE=InnoDB AUTO_INCREMENT=41 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `report_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `report_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `template_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Template Name',
  `css_style` longtext COLLATE utf8mb4_unicode_ci COMMENT 'Css Style',
  `is_default` tinyint NOT NULL DEFAULT '0' COMMENT 'Is Default',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update Time',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `role_name` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Role Name',
  `role_code` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Role Code',
  `description` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Description',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_code` (`role_code`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `role_permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `role_permission` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `role_id` bigint NOT NULL COMMENT 'Role ID',
  `permission_id` bigint NOT NULL COMMENT 'Permission ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_permission` (`role_id`,`permission_id`),
  KEY `idx_role_permission_perm` (`permission_id`)
) ENGINE=InnoDB AUTO_INCREMENT=63 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scan_report`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scan_report` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `report_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Report Name',
  `task_id` bigint DEFAULT NULL COMMENT 'Task ID',
  `report_content` longtext COLLATE utf8mb4_unicode_ci COMMENT 'Report Content',
  `user_id` bigint DEFAULT NULL COMMENT 'User ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  KEY `idx_report_task` (`task_id`),
  KEY `idx_report_user` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scan_task`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scan_task` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `task_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Task Name',
  `target` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Target',
  `scan_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Scan Type',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Status',
  `progress` int DEFAULT NULL COMMENT 'Progress',
  `user_id` bigint DEFAULT NULL COMMENT 'User ID',
  `error_msg` text COLLATE utf8mb4_unicode_ci COMMENT 'Error Msg',
  `options` text COLLATE utf8mb4_unicode_ci COMMENT 'Options',
  `result_json` longtext COLLATE utf8mb4_unicode_ci COMMENT 'Result JSON',
  `auto_report` tinyint(1) DEFAULT NULL COMMENT 'Auto Report',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update Time',
  PRIMARY KEY (`id`),
  KEY `idx_scan_task_user` (`user_id`),
  KEY `idx_scan_task_status` (`status`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `token_usage`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `token_usage` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `provider` varchar(32) NOT NULL DEFAULT '' COMMENT 'Provider',
  `model` varchar(64) NOT NULL COMMENT 'Model',
  `endpoint` varchar(64) NOT NULL DEFAULT '' COMMENT 'Endpoint',
  `input_tokens` int NOT NULL DEFAULT '0',
  `output_tokens` int NOT NULL DEFAULT '0',
  `cost` decimal(12,4) NOT NULL DEFAULT '0.0000' COMMENT 'Cost',
  `credits` decimal(12,4) NOT NULL DEFAULT '0.0000' COMMENT 'Credits',
  `duration_ms` int NOT NULL DEFAULT '0' COMMENT 'Duration Ms',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_token_usage_user_time` (`user_id`,`create_time`),
  KEY `idx_token_usage_model` (`model`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `user_account`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_account` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `username` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Username',
  `password` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Password',
  `role` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Role',
  `refresh_token` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Refresh Token',
  `last_login_ip` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Last Login IP',
  `device_code` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Device Code',
  `last_login_time` datetime DEFAULT NULL COMMENT 'Last Login Time',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT 'Status',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT 'Deleted',
  `must_change_password` tinyint NOT NULL DEFAULT '0' COMMENT 'Must Change Password',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_account_username` (`username`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `user_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `user_id` bigint NOT NULL COMMENT 'User ID',
  `role_id` bigint NOT NULL COMMENT 'Role ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_role` (`user_id`,`role_id`),
  KEY `idx_user_role_role` (`role_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `user_wallet`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_wallet` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `balance` decimal(14,4) NOT NULL DEFAULT '0.0000' COMMENT 'Balance',
  `total_charged` decimal(14,4) NOT NULL DEFAULT '0.0000' COMMENT 'Total Charged',
  `total_consumed` decimal(14,4) NOT NULL DEFAULT '0.0000' COMMENT 'Total Consumed',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_wallet_user` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `vuln_evidence`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vuln_evidence` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `vuln_id` bigint NOT NULL COMMENT 'Vuln ID',
  `evidence_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Evidence Type',
  `content` longtext COLLATE utf8mb4_unicode_ci COMMENT 'Content',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  PRIMARY KEY (`id`),
  KEY `idx_vuln_evidence_vuln` (`vuln_id`),
  KEY `idx_vuln_evidence_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `vulnerability`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vulnerability` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ID',
  `vuln_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Vuln Name',
  `level` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Level',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Status',
  `asset_id` bigint DEFAULT NULL COMMENT 'Asset ID',
  `description` text COLLATE utf8mb4_unicode_ci COMMENT 'Description',
  `evidence` text COLLATE utf8mb4_unicode_ci COMMENT 'Evidence',
  `fix_suggestion` text COLLATE utf8mb4_unicode_ci COMMENT 'Fix Suggestion',
  `user_id` bigint DEFAULT NULL COMMENT 'User ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'Create Time',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update Time',
  PRIMARY KEY (`id`),
  KEY `idx_vuln_asset` (`asset_id`),
  KEY `idx_vuln_user` (`user_id`),
  KEY `idx_vuln_level` (`level`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `wallet_transaction`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wallet_transaction` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `type` varchar(16) NOT NULL COMMENT 'recharge/consume/refund/grant',
  `amount` decimal(14,4) NOT NULL COMMENT 'Amount',
  `balance_after` decimal(14,4) NOT NULL COMMENT 'Balance After',
  `ref_type` varchar(24) NOT NULL DEFAULT '' COMMENT 'Ref Type',
  `ref_id` varchar(64) NOT NULL DEFAULT '' COMMENT 'Ref ID',
  `remark` varchar(255) NOT NULL DEFAULT '',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_wallet_txn_user_time` (`user_id`,`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


-- ==================== 种子数据 ====================

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `role` WRITE;
/*!40000 ALTER TABLE `role` DISABLE KEYS */;
INSERT INTO `role` (`id`, `role_name`, `role_code`, `description`, `create_time`) VALUES (1,'管理员','ADMIN','系统管理员','2026-10-08 22:37:11');
INSERT INTO `role` (`id`, `role_name`, `role_code`, `description`, `create_time`) VALUES (2,'普通用户','USER','普通用户','2026-10-08 22:37:11');
/*!40000 ALTER TABLE `role` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;



/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `permission` WRITE;
/*!40000 ALTER TABLE `permission` DISABLE KEYS */;
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (1,'资产查看','asset:read','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (2,'资产管理','asset:write','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (3,'任务查看','task:read','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (4,'任务管理','task:write','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (5,'漏洞查看','vuln:read','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (6,'漏洞管理','vuln:write','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (7,'报告查看','report:read','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (8,'报告管理','report:write','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (9,'用户管理','system:user:manage','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (10,'日志查看','log:read','api',NULL,NULL,NULL,'2026-10-08 22:37:11');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (11,'资产列表','asset:list','api',NULL,NULL,NULL,'2026-10-09 00:14:30');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (12,'资产新增','asset:add','api',NULL,NULL,NULL,'2026-10-09 00:14:30');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (13,'资产编辑','asset:edit','api',NULL,NULL,NULL,'2026-10-09 00:14:30');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (14,'资产删除','asset:delete','api',NULL,NULL,NULL,'2026-10-09 00:14:30');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (15,'漏洞列表','vuln:list','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (16,'漏洞新增','vuln:add','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (17,'漏洞编辑','vuln:edit','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (18,'漏洞删除','vuln:delete','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (19,'漏洞状态','vuln:status','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (20,'报告列表','report:list','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (21,'报告删除','report:delete','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (22,'报告模板','report:template','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (23,'用户列表','user:list','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (24,'用户详情','user:info','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (25,'用户删除','user:delete','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (26,'用户状态','user:status','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (27,'重置密码','user:resetPassword','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (28,'角色列表','role:list','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (29,'角色新增','role:add','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (30,'角色编辑','role:update','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (31,'角色删除','role:delete','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (32,'角色分配权限','role:assignPermission','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (33,'角色分配用户','role:assignUser','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (34,'权限列表','permission:list','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (35,'权限新增','permission:add','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (36,'权限编辑','permission:update','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (37,'权限删除','permission:delete','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (38,'日志列表','log:list','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (39,'日志详情','log:detail','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
INSERT INTO `permission` (`id`, `perm_name`, `perm_code`, `perm_type`, `parent_id`, `path`, `method`, `create_time`) VALUES (40,'缓存刷新','cache:refresh','api',NULL,NULL,NULL,'2026-10-09 00:48:47');
/*!40000 ALTER TABLE `permission` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;



/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `role_permission` WRITE;
/*!40000 ALTER TABLE `role_permission` DISABLE KEYS */;
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (1,1,1,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (2,1,2,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (3,1,10,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (4,1,7,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (5,1,8,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (6,1,9,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (7,1,3,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (8,1,4,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (9,1,5,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (10,1,6,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (16,2,1,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (17,2,2,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (18,2,10,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (19,2,7,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (20,2,8,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (21,2,3,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (22,2,4,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (23,2,5,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (24,2,6,'2026-10-08 22:37:11');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (25,1,12,'2026-10-09 00:14:40');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (26,1,14,'2026-10-09 00:14:40');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (27,1,13,'2026-10-09 00:14:40');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (28,1,11,'2026-10-09 00:14:40');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (32,1,40,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (33,1,39,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (34,1,38,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (35,1,35,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (36,1,37,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (37,1,34,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (38,1,36,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (39,1,21,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (40,1,20,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (41,1,22,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (42,1,29,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (43,1,32,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (44,1,33,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (45,1,31,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (46,1,28,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (47,1,30,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (48,1,25,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (49,1,24,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (50,1,23,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (51,1,27,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (52,1,26,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (53,1,16,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (54,1,18,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (55,1,17,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (56,1,15,'2026-10-09 00:48:53');
INSERT INTO `role_permission` (`id`, `role_id`, `permission_id`, `create_time`) VALUES (57,1,19,'2026-10-09 00:48:53');
/*!40000 ALTER TABLE `role_permission` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;



/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `user_account` WRITE;
/*!40000 ALTER TABLE `user_account` DISABLE KEYS */;
-- [security] 硬编码 admin 种子已移除：由 90-admin-user.sh 用部署随机密码创建
/*!40000 ALTER TABLE `user_account` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;




-- ============================================================
-- V8__attack_engine 追加（2026-10-24）
-- 来源：migration/V8__attack_engine.sql（已在线上执行并验证）
-- 说明：本段与 migration/V8 完全一致，用于全新部署时一次建全
-- ============================================================

-- ============================================================
-- V8__attack_engine.sql
-- 重建说明：原文件丢失，本文件从线上库反向生成（mysqldump --no-data）。
-- 幂等：5 表 CREATE TABLE IF NOT EXISTS，加列/约束用 INFORMATION_SCHEMA 探测。
-- ============================================================

-- ---------- 1. 5 张新表 ----------

-- target_profile
CREATE TABLE IF NOT EXISTS `target_profile` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT 'Task ID',
  `user_id` bigint NOT NULL COMMENT 'User ID',
  `target_url` varchar(2048) NOT NULL COMMENT 'Target URL',
  `target_hash` char(64) NOT NULL COMMENT 'Target Hash',
  `tech_stack` json DEFAULT NULL,
  `versions` json DEFAULT NULL,
  `endpoints` json DEFAULT NULL,
  `auth_flow` json DEFAULT NULL,
  `business_flows` json DEFAULT NULL COMMENT 'Business Flows',
  `waf_fingerprint` json DEFAULT NULL,
  `middleware` json DEFAULT NULL,
  `data_flow` json DEFAULT NULL,
  `findings_summary` json DEFAULT NULL COMMENT 'Findings Summary',
  `recon_rounds` int NOT NULL DEFAULT '0',
  `version` int NOT NULL DEFAULT '0' COMMENT 'Version',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_target_task` (`task_id`),
  KEY `idx_target_hash` (`target_hash`),
  KEY `idx_target_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- attack_state
CREATE TABLE IF NOT EXISTS `attack_state` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT 'Task ID',
  `node_type` varchar(16) NOT NULL COMMENT 'fact | intent',
  `node_id` varchar(64) NOT NULL COMMENT 'Node ID',
  `parent_ids` json DEFAULT NULL COMMENT 'Parent Ids',
  `content` text COMMENT 'Content',
  `fact_type` varchar(24) DEFAULT NULL COMMENT 'Fact Type',
  `source` varchar(16) DEFAULT NULL COMMENT 'recon | planner | exploit | review',
  `attack_pattern_id` varchar(64) DEFAULT NULL,
  `verification_plan` json DEFAULT NULL,
  `status` varchar(16) NOT NULL DEFAULT 'pending',
  `attempts` int NOT NULL DEFAULT '0',
  `max_attempts` int NOT NULL DEFAULT '20',
  `confidence` float DEFAULT NULL,
  `evidence_ids` json DEFAULT NULL COMMENT 'Evidence Ids',
  `finding_ids` json DEFAULT NULL COMMENT 'Finding Ids',
  `token_spent` int NOT NULL DEFAULT '0' COMMENT 'Token Spent',
  `elapsed_ms` int NOT NULL DEFAULT '0',
  `version` int NOT NULL DEFAULT '0' COMMENT 'Version',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_state_task_node` (`task_id`,`node_id`),
  KEY `idx_state_task` (`task_id`),
  KEY `idx_state_type` (`node_type`),
  KEY `idx_state_status` (`task_id`,`status`),
  KEY `idx_state_reaper` (`status`,`update_time`),
  CONSTRAINT `ck_state_attempts` CHECK (((`attempts` >= 0) and (`max_attempts` > 0))),
  CONSTRAINT `ck_state_fact` CHECK (((`node_type` <> _latin1'fact') or (`fact_type` is not null))),
  CONSTRAINT `ck_state_node_type` CHECK ((`node_type` in (_latin1'fact',_latin1'intent'))),
  CONSTRAINT `ck_state_status` CHECK ((`status` in (_latin1'pending',_latin1'verifying',_latin1'confirmed',_latin1'rejected',_latin1'needs_human')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- finding
CREATE TABLE IF NOT EXISTS `finding` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT 'Task ID',
  `user_id` bigint NOT NULL,
  `intent_id` varchar(64) DEFAULT NULL COMMENT 'Intent ID',
  `report_id` bigint DEFAULT NULL COMMENT 'Report ID',
  `vuln_type` varchar(64) NOT NULL,
  `severity` varchar(16) NOT NULL,
  `confidence` float DEFAULT NULL COMMENT 'Confidence',
  `location_url` varchar(2048) NOT NULL,
  `location_method` varchar(16) NOT NULL,
  `location_param` varchar(128) DEFAULT NULL,
  `injection_point` varchar(512) DEFAULT NULL,
  `title` varchar(255) NOT NULL,
  `description` text NOT NULL,
  `attack_chain` json DEFAULT NULL,
  `evidence_ids` json DEFAULT NULL COMMENT 'Evidence Ids',
  `poc_curl` text COMMENT 'Poc Curl',
  `fix_suggestion` text,
  `reference_urls` json DEFAULT NULL COMMENT 'Reference Urls',
  `fingerprint` char(64) NOT NULL COMMENT 'Fingerprint',
  `status` varchar(16) NOT NULL DEFAULT 'candidate',
  `verified_by` varchar(16) NOT NULL DEFAULT 'auto',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_finding_fp` (`fingerprint`),
  KEY `idx_finding_task` (`task_id`),
  KEY `idx_finding_user` (`user_id`),
  KEY `idx_finding_intent` (`intent_id`),
  KEY `idx_finding_report` (`report_id`),
  KEY `idx_finding_severity` (`severity`),
  KEY `idx_finding_type` (`vuln_type`),
  CONSTRAINT `ck_finding_conf` CHECK (((`confidence` is null) or ((`confidence` >= 0) and (`confidence` <= 1)))),
  CONSTRAINT `ck_finding_severity` CHECK ((`severity` in (_latin1'critical',_latin1'high',_latin1'medium',_latin1'low',_latin1'info'))),
  CONSTRAINT `ck_finding_status` CHECK ((`status` in (_latin1'candidate',_latin1'confirmed',_latin1'needs_human',_latin1'false_positive'))),
  CONSTRAINT `ck_finding_verified` CHECK ((`verified_by` in (_latin1'auto',_latin1'human')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- attack_experience
CREATE TABLE IF NOT EXISTS `attack_experience` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `target_hash` char(64) NOT NULL COMMENT 'Target Hash',
  `tech_fingerprint` char(64) DEFAULT NULL COMMENT 'Tech Fingerprint',
  `attack_pattern_id` varchar(64) NOT NULL,
  `tech_stack_snapshot` json DEFAULT NULL,
  `attempt_plan` json DEFAULT NULL,
  `result` varchar(16) NOT NULL,
  `effective_payloads` json DEFAULT NULL COMMENT 'Effective Payloads',
  `failure_reason` varchar(512) DEFAULT NULL,
  `elapsed_ms` int DEFAULT NULL,
  `token_spent` int NOT NULL DEFAULT '0',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_exp_tech` (`tech_fingerprint`,`attack_pattern_id`,`result`),
  KEY `idx_exp_target_hash` (`target_hash`),
  KEY `idx_exp_pattern` (`attack_pattern_id`),
  KEY `idx_exp_result` (`result`),
  CONSTRAINT `ck_exp_result` CHECK ((`result` in (_latin1'success',_latin1'failed',_latin1'partial')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- http_exchange_archive
CREATE TABLE IF NOT EXISTS `http_exchange_archive` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `orig_id` bigint NOT NULL COMMENT 'Orig ID',
  `task_id` bigint DEFAULT NULL COMMENT 'Task ID',
  `body_sha256` char(64) DEFAULT NULL,
  `payload` longblob NOT NULL COMMENT 'Payload',
  `archived_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_arch_orig` (`orig_id`),
  KEY `idx_arch_task` (`task_id`),
  KEY `idx_arch_time` (`archived_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------- 2. scan_task 新列 ----------
DROP PROCEDURE IF EXISTS __v8_add_task_cols;
DELIMITER //
CREATE PROCEDURE __v8_add_task_cols()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS
                 WHERE TABLE_SCHEMA='sentinel_x' AND TABLE_NAME='scan_task' AND COLUMN_NAME='authorization_ref') THEN
    ALTER TABLE scan_task
      ADD COLUMN authorization_ref varchar(255) DEFAULT NULL COMMENT '授权书编号/存档路径',
      ADD COLUMN token_budget int DEFAULT NULL COMMENT 'LLM token 上限；NULL=取全局默认',
      ADD COLUMN token_used int NOT NULL DEFAULT 0 COMMENT '已消耗 token，原子累加',
      ADD COLUMN max_duration_seconds int DEFAULT NULL COMMENT '运行预算秒数；NULL=默认3600；0=不限',
      ADD COLUMN stop_reason varchar(32) DEFAULT NULL COMMENT 'user_stop|token_budget|duration_budget|intent_exhausted|kill_switch|error',
      ADD COLUMN asset_type varchar(32) DEFAULT 'sandbox' COMMENT 'sandbox | real';
  END IF;
END//
DELIMITER ;
CALL __v8_add_task_cols();
DROP PROCEDURE __v8_add_task_cols;

-- ---------- 3. http_exchange 新列 ----------

-- V7 建表（原本由 migration/V7__http_exchange_and_ai_session.sql 负责）
-- 必须在 V8 的 ALTER TABLE http_exchange 之前执行
CREATE TABLE IF NOT EXISTS `http_exchange` (
  `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
  `task_id` BIGINT NOT NULL,
  `user_id` BIGINT NOT NULL,
  `session_id` VARCHAR(64) DEFAULT NULL,
  `label` VARCHAR(128) DEFAULT NULL,
  `method` VARCHAR(16) NOT NULL,
  `url` VARCHAR(2048) NOT NULL,
  `request_headers` TEXT,
  `request_cookies` TEXT,
  `request_body` LONGTEXT,
  `response_status` INT DEFAULT NULL,
  `response_headers` TEXT,
  `response_body` LONGTEXT,
  `body_hash` VARCHAR(80) DEFAULT NULL,
  `elapsed_ms` INT DEFAULT NULL,
  `error` VARCHAR(512) DEFAULT NULL,
  `tags` VARCHAR(255) DEFAULT NULL,
  `tls_info` TEXT COMMENT 'TLS 版本/SNI/ALPN/证书摘要',
  `artifact_path` VARCHAR(512) DEFAULT NULL COMMENT 'HAR/JS/截图等大文件目录',
  `console_log` LONGTEXT COMMENT '浏览器控制台日志',
  `create_time` DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY `idx_exchange_task` (`task_id`),
  KEY `idx_exchange_user` (`user_id`),
  KEY `idx_exchange_session` (`session_id`),
  KEY `idx_exchange_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='HTTP 交换证据';

DROP PROCEDURE IF EXISTS __v8_add_exch_cols;
DELIMITER //
CREATE PROCEDURE __v8_add_exch_cols()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS
                 WHERE TABLE_SCHEMA='sentinel_x' AND TABLE_NAME='http_exchange' AND COLUMN_NAME='body_truncated') THEN
    ALTER TABLE http_exchange
      ADD COLUMN body_truncated tinyint(1) NOT NULL DEFAULT 0 COMMENT '1=body truncated',
      ADD COLUMN body_omitted tinyint(1) NOT NULL DEFAULT 0 COMMENT '1=body not stored',
      ADD COLUMN source varchar(16) DEFAULT 'engine' COMMENT 'recon | planner | exploit | review';
  END IF;
END//
DELIMITER ;
CALL __v8_add_exch_cols();
DROP PROCEDURE __v8_add_exch_cols;

-- ---------- 4. CHECK 约束 ----------

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_exp_result;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_exp_result()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='attack_experience' AND CONSTRAINT_NAME='ck_exp_result') THEN
    ALTER TABLE attack_experience ADD CONSTRAINT ck_exp_result CHECK (result IN ('success','failed','partial'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_exp_result();
DROP PROCEDURE __v8_add_ck_ck_exp_result;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_state_attempts;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_state_attempts()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='attack_state' AND CONSTRAINT_NAME='ck_state_attempts') THEN
    ALTER TABLE attack_state ADD CONSTRAINT ck_state_attempts CHECK (attempts >= 0 AND max_attempts > 0);
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_state_attempts();
DROP PROCEDURE __v8_add_ck_ck_state_attempts;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_state_fact;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_state_fact()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='attack_state' AND CONSTRAINT_NAME='ck_state_fact') THEN
    ALTER TABLE attack_state ADD CONSTRAINT ck_state_fact CHECK (node_type <> 'fact' OR fact_type IS NOT NULL);
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_state_fact();
DROP PROCEDURE __v8_add_ck_ck_state_fact;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_state_node_type;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_state_node_type()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='attack_state' AND CONSTRAINT_NAME='ck_state_node_type') THEN
    ALTER TABLE attack_state ADD CONSTRAINT ck_state_node_type CHECK (node_type IN ('fact','intent'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_state_node_type();
DROP PROCEDURE __v8_add_ck_ck_state_node_type;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_state_status;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_state_status()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='attack_state' AND CONSTRAINT_NAME='ck_state_status') THEN
    ALTER TABLE attack_state ADD CONSTRAINT ck_state_status CHECK (status IN ('pending','verifying','confirmed','rejected','needs_human'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_state_status();
DROP PROCEDURE __v8_add_ck_ck_state_status;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_finding_conf;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_finding_conf()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='finding' AND CONSTRAINT_NAME='ck_finding_conf') THEN
    ALTER TABLE finding ADD CONSTRAINT ck_finding_conf CHECK (confidence IS NULL OR (confidence >= 0 AND confidence <= 1));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_finding_conf();
DROP PROCEDURE __v8_add_ck_ck_finding_conf;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_finding_severity;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_finding_severity()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='finding' AND CONSTRAINT_NAME='ck_finding_severity') THEN
    ALTER TABLE finding ADD CONSTRAINT ck_finding_severity CHECK (severity IN ('critical','high','medium','low','info'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_finding_severity();
DROP PROCEDURE __v8_add_ck_ck_finding_severity;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_finding_status;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_finding_status()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='finding' AND CONSTRAINT_NAME='ck_finding_status') THEN
    ALTER TABLE finding ADD CONSTRAINT ck_finding_status CHECK (status IN ('candidate','confirmed','needs_human','false_positive'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_finding_status();
DROP PROCEDURE __v8_add_ck_ck_finding_status;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_finding_verified;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_finding_verified()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='finding' AND CONSTRAINT_NAME='ck_finding_verified') THEN
    ALTER TABLE finding ADD CONSTRAINT ck_finding_verified CHECK (verified_by IN ('auto','human'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_finding_verified();
DROP PROCEDURE __v8_add_ck_ck_finding_verified;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_exch_source;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_exch_source()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='http_exchange' AND CONSTRAINT_NAME='ck_exch_source') THEN
    ALTER TABLE http_exchange ADD CONSTRAINT ck_exch_source CHECK (source IN ('engine','nuclei','sqlmap','nikto','manual','import'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_exch_source();
DROP PROCEDURE __v8_add_ck_ck_exch_source;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_task_asset;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_task_asset()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='scan_task' AND CONSTRAINT_NAME='ck_task_asset') THEN
    ALTER TABLE scan_task ADD CONSTRAINT ck_task_asset CHECK (asset_type IN ('sandbox','real'));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_task_asset();
DROP PROCEDURE __v8_add_ck_ck_task_asset;

DROP PROCEDURE IF EXISTS __v8_add_ck_ck_task_asset_real;
DELIMITER //
CREATE PROCEDURE __v8_add_ck_ck_task_asset_real()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
                 WHERE CONSTRAINT_SCHEMA='sentinel_x' AND TABLE_NAME='scan_task' AND CONSTRAINT_NAME='ck_task_asset_real') THEN
    ALTER TABLE scan_task ADD CONSTRAINT ck_task_asset_real CHECK (asset_type <> 'real' OR (authorization_ref IS NOT NULL AND authorization_ref <> ''));
  END IF;
END//
DELIMITER ;
CALL __v8_add_ck_ck_task_asset_real();
DROP PROCEDURE __v8_add_ck_ck_task_asset_real;

-- 重建完成：2026-10-24


-- ============================================================
-- 2026-10-25 补丁：补全 5 张缺失表 + user_role 种子
-- 原因：CrawlTaskMapper / AiSessionMapper / UserAiConfigMapper 引用了这些表
-- 原 init.sql 未包含，导致登录后页面 500
-- ============================================================
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `crawl_task` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `scan_task_id` bigint DEFAULT NULL COMMENT '关联扫描任务ID',
  `task_name` varchar(128) DEFAULT NULL COMMENT '任务名称',
  `seed_url` varchar(512) DEFAULT NULL COMMENT '种子URL',
  `target_domain` varchar(255) DEFAULT NULL COMMENT '目标域名',
  `max_depth` int DEFAULT NULL COMMENT '最大深度',
  `max_urls` int DEFAULT NULL COMMENT '最大URL数',
  `status` varchar(32) DEFAULT NULL COMMENT '状态',
  `crawled_urls` int DEFAULT NULL COMMENT '已爬URL数',
  `api_count` int DEFAULT NULL COMMENT 'API数',
  `js_count` int DEFAULT NULL COMMENT 'JS数',
  `sensitive_count` int DEFAULT NULL COMMENT '敏感信息数',
  `elapsed_seconds` decimal(10,3) DEFAULT NULL COMMENT '耗时(秒)',
  `user_id` bigint DEFAULT NULL COMMENT '用户ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `finish_time` datetime DEFAULT NULL COMMENT '完成时间',
  PRIMARY KEY (`id`),
  KEY `idx_crawl_task_user` (`user_id`),
  KEY `idx_crawl_task_scan` (`scan_task_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `crawl_page` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `crawl_task_id` bigint DEFAULT NULL COMMENT '爬虫任务ID',
  `url` varchar(1024) DEFAULT NULL COMMENT '页面URL',
  `depth` int DEFAULT NULL COMMENT '深度',
  `status` int DEFAULT NULL COMMENT 'HTTP状态',
  `content_type` varchar(128) DEFAULT NULL COMMENT '内容类型',
  `content_length` int DEFAULT NULL COMMENT '内容长度',
  `title` varchar(512) DEFAULT NULL COMMENT '标题',
  `elapsed` decimal(10,3) DEFAULT NULL COMMENT '耗时',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_crawl_page_task` (`crawl_task_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `crawl_finding` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `crawl_task_id` bigint DEFAULT NULL COMMENT '爬虫任务ID',
  `finding_type` varchar(64) DEFAULT NULL COMMENT '发现类型',
  `value` varchar(1024) DEFAULT NULL COMMENT '发现值',
  `source_url` varchar(1024) DEFAULT NULL COMMENT '来源URL',
  `risk_level` varchar(16) DEFAULT NULL COMMENT '风险等级',
  `extra` text COMMENT '额外信息',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_crawl_finding_task` (`crawl_task_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `ai_session` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `session_id` varchar(128) NOT NULL COMMENT '会话ID',
  `label` varchar(128) DEFAULT NULL COMMENT '标签',
  `role_tag` varchar(64) DEFAULT NULL COMMENT '角色标签',
  `encrypted_data` text COMMENT '加密数据',
  `status` varchar(32) DEFAULT 'active' COMMENT '状态',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `expires_at` datetime DEFAULT NULL COMMENT '过期时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ai_session_user_sid` (`user_id`, `session_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `user_ai_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `provider` varchar(32) NOT NULL COMMENT 'AI提供商',
  `api_key_enc` varchar(1024) DEFAULT NULL COMMENT 'API Key（加密）',
  `base_url` varchar(255) DEFAULT NULL COMMENT '接口地址',
  `model` varchar(128) DEFAULT NULL COMMENT '模型',
  `enabled` tinyint DEFAULT 1 COMMENT '启用',
  `is_default` tinyint DEFAULT 0 COMMENT '默认',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_ai_provider` (`user_id`, `provider`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 修复：原 init.sql 缺失 user_role 种子，导致重建后 admin 无角色 → 登录后所有接口 403
-- 只认 username=admin 的真实 id，避免把角色挂到任意 id=1 的用户上；admin 不存在时为空操作（由 90-admin-user.sh 负责）
INSERT IGNORE INTO `user_role` (`user_id`, `role_id`) SELECT id, 1 FROM `user_account` WHERE username = 'admin';

-- ============================================================
-- 2026-10-25 补丁：scan_task.asset_type 幂等补齐
-- 原因：ScanTaskMapper 查询含 asset_type，旧建表缺该列 → 定时任务报 Unknown column
-- 用 information_schema + PREPARE，可反复执行，docker compose down -v && up 后也生效
-- ============================================================
SET @col_exists = (SELECT COUNT(*) FROM information_schema.columns
                   WHERE table_schema = DATABASE()
                     AND table_name = 'scan_task'
                     AND column_name = 'asset_type');
SET @ddl = IF(@col_exists = 0,
    'ALTER TABLE `scan_task` ADD COLUMN `asset_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT ''资产类型'' AFTER `auto_report`',
    'SELECT 1');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
