-- =============================================================
-- Sentinel-X V4.0 数据库初始化脚本
-- 字符集：utf8mb4 / utf8mb4_unicode_ci
-- 表结构：21 张表（与运行库一致）
-- 种子数据：role / permission / role_permission / user_account(admin)
-- 默认管理员：admin / Admin@SentinelX2026（首次登录后请立即修改）
-- =============================================================

SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;

CREATE DATABASE IF NOT EXISTS `sentinel_x`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;
USE `sentinel_x`;

-- ==================== 表结构 ====================

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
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
  `provider` varchar(32) NOT NULL COMMENT 'æä¾›æ–¹: openai/deepseek/qwen/claude/local',
  `model` varchar(64) NOT NULL COMMENT 'æ¨¡åž‹æ ‡è¯†, å¦‚ deepseek-chat',
  `display_name` varchar(64) NOT NULL DEFAULT '' COMMENT 'å‰ç«¯å±•ç¤ºå',
  `price` decimal(10,4) NOT NULL DEFAULT '0.0000' COMMENT 'å•ä»·: ç§¯åˆ†/åƒtoken(è¾“å…¥+è¾“å‡ºåˆè®¡)',
  `status` varchar(16) NOT NULL DEFAULT 'enabled' COMMENT 'enabled/disabled',
  `description` varchar(255) NOT NULL DEFAULT '' COMMENT 'èƒ½åŠ›è¯´æ˜Ž(ä¾›å‰ç«¯å±•ç¤º)',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ai_models_model` (`model`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='AI æ¨¡åž‹ç›®å½•ä¸Žè®¡è´¹å•ä»·';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `ai_rule_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `ai_rule_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `rule_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'è§„åˆ™åç§°ï¼ˆè‹±æ–‡çŸ­æ¨ªçº¿å‘½åï¼‰',
  `rule_type` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'regex' COMMENT 'è§„åˆ™ç±»åž‹ï¼šregex|ast|semantic',
  `rule_content` longtext COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'è§„åˆ™å†…å®¹ï¼ˆJSONï¼špattern/flags/target ç­‰ï¼‰',
  `explanation` varchar(2000) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è§„åˆ™è¯´æ˜Ž',
  `target_type` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'ä½œç”¨ç›®æ ‡ï¼šbody/header/url/js/config',
  `source` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ai' COMMENT 'æ¥æºï¼šai=AI ç”Ÿæˆï¼Œmanual=äººå·¥å½•å…¥',
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'draft' COMMENT 'çŠ¶æ€ï¼šdraft=è‰ç¨¿ï¼Œenabled=å·²å¯ç”¨ï¼ˆå¼•æ“Žå¯è§ï¼‰ï¼Œdisabled=åœç”¨',
  `sync_time` datetime DEFAULT NULL COMMENT 'æœ€è¿‘ä¸€æ¬¡åŒæ­¥/å¯ç”¨æ—¶é—´ï¼ˆå¼•æ“ŽåŒæ­¥é€šé“é¢„ç•™ï¼‰',
  `created_by` bigint NOT NULL COMMENT 'åˆ›å»ºäººç”¨æˆ· ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ai_rule_name` (`rule_name`),
  KEY `idx_ai_rule_status` (`status`),
  KEY `idx_ai_rule_creator` (`created_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='AI è§„åˆ™æ¨¡æ¿è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `asset`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `asset` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `asset_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'èµ„äº§åç§°',
  `target` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'ç›®æ ‡ï¼ˆåŸŸå/IP/URLï¼‰',
  `asset_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'èµ„äº§ç±»åž‹ï¼šdomain/ip/url/web',
  `group_id` bigint DEFAULT NULL COMMENT 'æ‰€å±žåˆ†ç»„ ID',
  `owner` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è´Ÿè´£äºº',
  `user_id` bigint DEFAULT NULL COMMENT 'æ‰€å±žç”¨æˆ·',
  `status` tinyint DEFAULT NULL COMMENT 'çŠ¶æ€',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT 'é€»è¾‘åˆ é™¤ï¼š0 æœªåˆ é™¤ / 1 å·²åˆ é™¤',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_asset_user` (`user_id`),
  KEY `idx_asset_group` (`group_id`),
  KEY `idx_asset_target` (`target`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='èµ„äº§è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `asset_group`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `asset_group` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `group_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'åˆ†ç»„åç§°',
  `description` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æè¿°',
  `user_id` bigint DEFAULT NULL COMMENT 'æ‰€å±žç”¨æˆ·',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_asset_group_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='èµ„äº§åˆ†ç»„è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `expert_analysis`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `expert_analysis` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `user_id` bigint NOT NULL COMMENT 'å½’å±žç”¨æˆ· ID',
  `vuln_id` bigint DEFAULT NULL COMMENT 'å…³è”æ¼æ´ž IDï¼ˆå¯é€‰ï¼Œç”¨äºŽæ¼æ´žè¯¦æƒ…é¡µå±•ç¤ºï¼‰',
  `vuln_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ¼æ´žç±»åž‹ï¼ˆidor/privilege_escalation/logic_bypass...ï¼‰',
  `target_url` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è„±æ•åŽçš„ç›®æ ‡è·¯å¾„',
  `attack_chain` text COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ”»å‡»é“¾è·¯ï¼ˆJSON æ•°ç»„ï¼šstep/action/resultï¼‰',
  `key_params` text COLLATE utf8mb4_unicode_ci COMMENT 'å…³é”®å‚æ•°æ ‡æ³¨ï¼ˆJSON æ•°ç»„ï¼šname/type/riskï¼‰',
  `key_evidence` text COLLATE utf8mb4_unicode_ci COMMENT 'å…³é”®è¯æ®ï¼ˆJSON æ•°ç»„ï¼štype/descriptionï¼‰',
  `conclusion` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'ç»“è®ºï¼šconfirmed/suspected/false_positive',
  `expert_notes` text COLLATE utf8mb4_unicode_ci COMMENT 'äººå·¥è¡¥å……è¯´æ˜Ž',
  `ai_signal` text COLLATE utf8mb4_unicode_ci COMMENT 'AI è®­ç»ƒä¿¡å·ï¼ˆconvert-expert-signal å›žå†™ï¼‰',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT NULL COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_vuln_id` (`vuln_id`),
  KEY `idx_vuln_type` (`vuln_type`),
  KEY `idx_conclusion` (`conclusion`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='äººå·¥ç ”åˆ¤è®°å½•è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `knowledge_contribution`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `knowledge_contribution` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `user_id` bigint NOT NULL COMMENT 'å½’å±žç”¨æˆ· ID',
  `vuln_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ¼æ´žç±»åž‹',
  `target_type` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'ç›®æ ‡ç³»ç»Ÿç±»åž‹ï¼ˆå¦‚ ç”µå•†ç³»ç»Ÿï¼‰',
  `attack_chain` text COLLATE utf8mb4_unicode_ci COMMENT 'æ”»å‡»é“¾è·¯ï¼ˆJSONï¼Œå·²è„±æ•ï¼‰',
  `key_params` text COLLATE utf8mb4_unicode_ci COMMENT 'å…³é”®å‚æ•°ï¼ˆJSONï¼Œå·²è„±æ•ï¼‰',
  `success_evidence` text COLLATE utf8mb4_unicode_ci COMMENT 'æˆåŠŸè¯æ®ï¼ˆå·²è„±æ•ï¼‰',
  `ai_analysis_result` text COLLATE utf8mb4_unicode_ci COMMENT 'AI åˆ†æžç»“è®ºæ‘˜è¦',
  `expert_confirmation` tinyint NOT NULL DEFAULT '0' COMMENT 'ä¸“å®¶æ˜¯å¦ç¡®è®¤ï¼š1 æ˜¯ / 0 å¦',
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending' COMMENT 'å®¡æ ¸çŠ¶æ€ï¼špending/approved/rejected',
  `reject_reason` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ‹’ç»åŽŸå› ',
  `qdrant_ingested` tinyint NOT NULL DEFAULT '0' COMMENT 'æ˜¯å¦å·²å…¥åº“çŸ¥è¯†åº“ï¼š1 æ˜¯ / 0 å¦',
  `ingest_result` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'AI ä¸­å°å…¥åº“å›žæ‰§ï¼ˆchunk æ•°/é›†åˆåï¼‰',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT NULL COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_kc_user_id` (`user_id`),
  KEY `idx_kc_vuln_type` (`vuln_type`),
  KEY `idx_kc_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='çŸ¥è¯†è´¡çŒ®æ¡ˆä¾‹è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `operation_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `operation_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `user_id` bigint DEFAULT NULL COMMENT 'æ“ä½œç”¨æˆ· ID',
  `username` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ“ä½œç”¨æˆ·å',
  `ip` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ¥æº IP',
  `method` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'HTTP æ–¹æ³•',
  `path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è¯·æ±‚è·¯å¾„',
  `params` text COLLATE utf8mb4_unicode_ci COMMENT 'è¯·æ±‚å‚æ•°',
  `result` text COLLATE utf8mb4_unicode_ci COMMENT 'è¿”å›žç»“æžœæ‘˜è¦',
  `operation` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ“ä½œç±»åž‹',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_oplog_user` (`user_id`),
  KEY `idx_oplog_time` (`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=26 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æ“ä½œæ—¥å¿—è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `orders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `orders` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `out_trade_no` varchar(64) NOT NULL COMMENT 'å•†æˆ·è®¢å•å·(å¹³å°ç”Ÿæˆ)',
  `user_id` bigint NOT NULL,
  `channel` varchar(16) NOT NULL COMMENT 'wechat/alipay/mock',
  `amount` decimal(12,2) NOT NULL COMMENT 'å……å€¼é‡‘é¢(å…ƒ)',
  `credits` decimal(14,4) NOT NULL COMMENT 'åˆ°è´¦ç§¯åˆ†(amount Ã— æ±‡çŽ‡)',
  `status` varchar(16) NOT NULL DEFAULT 'created' COMMENT 'created/paid/failed/refunded/closed',
  `payment_time` datetime DEFAULT NULL COMMENT 'æ”¯ä»˜å®Œæˆæ—¶é—´(å›žè°ƒå†™å…¥)',
  `channel_trade_no` varchar(64) NOT NULL DEFAULT '' COMMENT 'æ¸ é“æµæ°´å·(å›žè°ƒå†™å…¥)',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_orders_out_trade_no` (`out_trade_no`),
  KEY `idx_orders_user` (`user_id`,`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='å……å€¼è®¢å•';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `permission` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `perm_name` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æƒé™åç§°',
  `perm_code` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æƒé™ç¼–ç ',
  `perm_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æƒé™ç±»åž‹ï¼šmenu/button/api',
  `parent_id` bigint DEFAULT NULL COMMENT 'çˆ¶æƒé™ ID',
  `path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æŽ¥å£è·¯å¾„',
  `method` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'HTTP æ–¹æ³•',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_permission_code` (`perm_code`)
) ENGINE=InnoDB AUTO_INCREMENT=41 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æƒé™è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `report_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `report_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `template_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ¨¡æ¿åç§°',
  `css_style` longtext COLLATE utf8mb4_unicode_ci COMMENT 'æ¨¡æ¿ CSS æ ·å¼',
  `is_default` tinyint NOT NULL DEFAULT '0' COMMENT 'æ˜¯å¦é»˜è®¤æ¨¡æ¿ï¼š0/1',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æŠ¥å‘Šæ¨¡æ¿è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `role_name` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'è§’è‰²åç§°',
  `role_code` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'è§’è‰²ç¼–ç ',
  `description` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æè¿°',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_code` (`role_code`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='è§’è‰²è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `role_permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `role_permission` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `role_id` bigint NOT NULL COMMENT 'è§’è‰² ID',
  `permission_id` bigint NOT NULL COMMENT 'æƒé™ ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_permission` (`role_id`,`permission_id`),
  KEY `idx_role_permission_perm` (`permission_id`)
) ENGINE=InnoDB AUTO_INCREMENT=63 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='è§’è‰²-æƒé™å…³è”è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scan_report`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scan_report` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `report_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æŠ¥å‘Šåç§°',
  `task_id` bigint DEFAULT NULL COMMENT 'å…³è”ä»»åŠ¡ ID',
  `report_content` longtext COLLATE utf8mb4_unicode_ci COMMENT 'æŠ¥å‘Šå†…å®¹ï¼ˆHTMLï¼‰',
  `user_id` bigint DEFAULT NULL COMMENT 'æ‰€å±žç”¨æˆ·',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_report_task` (`task_id`),
  KEY `idx_report_user` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æ‰«ææŠ¥å‘Šè¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scan_task`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scan_task` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `task_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'ä»»åŠ¡åç§°',
  `target` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ‰«æç›®æ ‡',
  `scan_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ‰«æç±»åž‹',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'ä»»åŠ¡çŠ¶æ€ï¼ˆTaskStatus codeï¼‰',
  `progress` int DEFAULT NULL COMMENT 'è¿›åº¦ 0-100',
  `user_id` bigint DEFAULT NULL COMMENT 'æ‰€å±žç”¨æˆ·',
  `error_msg` text COLLATE utf8mb4_unicode_ci COMMENT 'é”™è¯¯ä¿¡æ¯',
  `options` text COLLATE utf8mb4_unicode_ci COMMENT 'æ‰«æé€‰é¡¹ï¼ˆJSON å­—ç¬¦ä¸²ï¼‰',
  `result_json` longtext COLLATE utf8mb4_unicode_ci COMMENT 'æ‰«æç»“æžœï¼ˆJSON å­—ç¬¦ä¸²ï¼‰',
  `auto_report` tinyint(1) DEFAULT NULL COMMENT 'æ˜¯å¦è‡ªåŠ¨ç”ŸæˆæŠ¥å‘Šï¼š0/1',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_scan_task_user` (`user_id`),
  KEY `idx_scan_task_status` (`status`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æ‰«æä»»åŠ¡è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `token_usage`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `token_usage` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `provider` varchar(32) NOT NULL DEFAULT '' COMMENT 'æä¾›æ–¹',
  `model` varchar(64) NOT NULL COMMENT 'æ¨¡åž‹æ ‡è¯†',
  `endpoint` varchar(64) NOT NULL DEFAULT '' COMMENT 'AI æŽ¥å£è·¯å¾„, å¦‚ /api/v1/chat',
  `input_tokens` int NOT NULL DEFAULT '0',
  `output_tokens` int NOT NULL DEFAULT '0',
  `cost` decimal(12,4) NOT NULL DEFAULT '0.0000' COMMENT 'æœ¬æ¬¡æ¶ˆè€—ç§¯åˆ†(å‘åŽå…¼å®¹å­—æ®µ)',
  `credits` decimal(12,4) NOT NULL DEFAULT '0.0000' COMMENT 'æœ¬æ¬¡å®žé™…æ‰£å‡ç§¯åˆ†',
  `duration_ms` int NOT NULL DEFAULT '0' COMMENT 'AI è°ƒç”¨è€—æ—¶(æ¯«ç§’)',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_token_usage_user_time` (`user_id`,`create_time`),
  KEY `idx_token_usage_model` (`model`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='AI Token ç”¨é‡ä¸Žè®¡è´¹æµæ°´';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `user_account`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_account` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `username` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'ç”¨æˆ·å',
  `password` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'BCrypt å¯†ç æ‘˜è¦',
  `role` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è§’è‰²ï¼ˆæ—§å­—æ®µï¼Œä¿ç•™ä¸ç”¨ï¼Œå®žé™…ä»¥ user_role ä¸ºå‡†ï¼‰',
  `refresh_token` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'åˆ·æ–°ä»¤ç‰Œ',
  `last_login_ip` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æœ€åŽç™»å½• IP',
  `device_code` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'ç»‘å®šè®¾å¤‡ç ',
  `last_login_time` datetime DEFAULT NULL COMMENT 'æœ€åŽç™»å½•æ—¶é—´',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT 'çŠ¶æ€ï¼š1 æ­£å¸¸ / 0 ç¦ç”¨',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT 'é€»è¾‘åˆ é™¤ï¼š0 æœªåˆ é™¤ / 1 å·²åˆ é™¤',
  `must_change_password` tinyint NOT NULL DEFAULT '0' COMMENT '1 é¦–æ¬¡ç™»å½•/è¢«é‡ç½®å¯†ç åŽéœ€å¼ºåˆ¶ä¿®æ”¹å¯†ç ï¼›0 æ­£å¸¸',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_account_username` (`username`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='ç”¨æˆ·è´¦æˆ·è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `user_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `user_id` bigint NOT NULL COMMENT 'ç”¨æˆ· ID',
  `role_id` bigint NOT NULL COMMENT 'è§’è‰² ID',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_role` (`user_id`,`role_id`),
  KEY `idx_user_role_role` (`role_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='ç”¨æˆ·-è§’è‰²å…³è”è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `user_wallet`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_wallet` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `balance` decimal(14,4) NOT NULL DEFAULT '0.0000' COMMENT 'ç§¯åˆ†ä½™é¢',
  `total_charged` decimal(14,4) NOT NULL DEFAULT '0.0000' COMMENT 'ç´¯è®¡å……å€¼/èµ é€',
  `total_consumed` decimal(14,4) NOT NULL DEFAULT '0.0000' COMMENT 'ç´¯è®¡æ¶ˆè´¹',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_wallet_user` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ç”¨æˆ·ç§¯åˆ†é’±åŒ…';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `vuln_evidence`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vuln_evidence` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `vuln_id` bigint NOT NULL COMMENT 'å…³è”æ¼æ´ž ID',
  `evidence_type` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è¯æ®ç±»åž‹ï¼šrequest/response/log/JS_ANALYSIS ç­‰',
  `content` longtext COLLATE utf8mb4_unicode_ci COMMENT 'è¯æ®å†…å®¹',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_vuln_evidence_vuln` (`vuln_id`),
  KEY `idx_vuln_evidence_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æ¼æ´žè¯æ®è¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `vulnerability`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vulnerability` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `vuln_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'æ¼æ´žåç§°',
  `level` varchar(16) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'å±é™©ç­‰çº§ï¼šcritical/high/medium/low/info',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'å¤„ç†çŠ¶æ€',
  `asset_id` bigint DEFAULT NULL COMMENT 'å…³è”èµ„äº§ ID',
  `description` text COLLATE utf8mb4_unicode_ci COMMENT 'æ¼æ´žæè¿°',
  `evidence` text COLLATE utf8mb4_unicode_ci COMMENT 'æ¼æ´žè¯æ®',
  `fix_suggestion` text COLLATE utf8mb4_unicode_ci COMMENT 'ä¿®å¤å»ºè®®',
  `user_id` bigint DEFAULT NULL COMMENT 'æ‰€å±žç”¨æˆ·',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  PRIMARY KEY (`id`),
  KEY `idx_vuln_asset` (`asset_id`),
  KEY `idx_vuln_user` (`user_id`),
  KEY `idx_vuln_level` (`level`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='æ¼æ´žè¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `wallet_transaction`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wallet_transaction` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` bigint NOT NULL,
  `type` varchar(16) NOT NULL COMMENT 'recharge/consume/refund/grant',
  `amount` decimal(14,4) NOT NULL COMMENT 'å˜åŠ¨ç§¯åˆ†(æ­£è´Ÿå·è¡¨ç¤ºæ–¹å‘)',
  `balance_after` decimal(14,4) NOT NULL COMMENT 'å˜åŠ¨åŽä½™é¢',
  `ref_type` varchar(24) NOT NULL DEFAULT '' COMMENT 'å…³è”å¯¹è±¡: order/ai_call/system',
  `ref_id` varchar(64) NOT NULL DEFAULT '' COMMENT 'å…³è”å•å·/æµæ°´ID',
  `remark` varchar(255) NOT NULL DEFAULT '',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_wallet_txn_user_time` (`user_id`,`create_time`)
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='é’±åŒ…äº¤æ˜“æµæ°´';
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
/*!50503 SET NAMES utf8mb4 */;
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
/*!50503 SET NAMES utf8mb4 */;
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
/*!50503 SET NAMES utf8mb4 */;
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
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `user_account` WRITE;
/*!40000 ALTER TABLE `user_account` DISABLE KEYS */;
INSERT INTO `user_account` (`id`, `username`, `password`, `role`, `refresh_token`, `last_login_ip`, `device_code`, `last_login_time`, `status`, `deleted`, `must_change_password`, `create_time`) VALUES (1,'admin','$2a$10$TTn9g1L4unM9dMceI7E/fOidJPYQDZi15N1MPTRw.Q9qt.nkQcKIS','ADMIN',NULL,'39.152.149.41','Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:157.0) Gecko/20100101 Firefox/157.0','2026-10-09 22:25:26',1,0,0,'2026-10-08 22:37:12');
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
  `task_id` bigint NOT NULL COMMENT 'å…³è” scan_task.id',
  `user_id` bigint NOT NULL COMMENT 'å½’å±žç”¨æˆ·',
  `target_url` varchar(2048) NOT NULL COMMENT 'ç›®æ ‡æ ¹ URL',
  `target_hash` char(64) NOT NULL COMMENT 'sha256(è§„èŒƒåŒ–URL) è£¸ hexï¼Œä¸å« sha256: å‰ç¼€',
  `tech_stack` json DEFAULT NULL,
  `versions` json DEFAULT NULL,
  `endpoints` json DEFAULT NULL,
  `auth_flow` json DEFAULT NULL,
  `business_flows` json DEFAULT NULL COMMENT 'é˜¶æ®µ 0 æ’ä¸ºç©ºæ•°ç»„ï¼Œé˜¶æ®µ 3 ç”± state_machine_extract å›žå¡«',
  `waf_fingerprint` json DEFAULT NULL,
  `middleware` json DEFAULT NULL,
  `data_flow` json DEFAULT NULL,
  `findings_summary` json DEFAULT NULL COMMENT 'æ´¾ç”Ÿç¼“å­˜ï¼ŒçœŸå€¼åœ¨ finding è¡¨',
  `recon_rounds` int NOT NULL DEFAULT '0',
  `version` int NOT NULL DEFAULT '0' COMMENT 'ä¹è§‚é”ï¼Œå†²çªè¿”å›ž 409',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_target_task` (`task_id`),
  KEY `idx_target_hash` (`target_hash`),
  KEY `idx_target_user` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='6.0 ç›®æ ‡ç”»åƒï¼›JSON å¤§å­—æ®µæ•´è¡Œè¦†ç›–å¿…é¡»èµ° version ä¹è§‚é”';

-- attack_state
CREATE TABLE IF NOT EXISTS `attack_state` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT 'å…³è” scan_task.id',
  `node_type` varchar(16) NOT NULL COMMENT 'fact | intent',
  `node_id` varchar(64) NOT NULL COMMENT 'fact-a1b2 / intent-x1y2ï¼Œä»»åŠ¡å†…å”¯ä¸€',
  `parent_ids` json DEFAULT NULL COMMENT 'ä¸Šæ¸¸èŠ‚ç‚¹ id æ•°ç»„ï¼›å•å‘è¾¹',
  `content` text COMMENT 'fact æè¿° / intent å‡è®¾',
  `fact_type` varchar(24) DEFAULT NULL COMMENT 'observation | confirmed_vuln | negativeï¼ˆnode_type=fact æ—¶å¿…å¡«ï¼‰',
  `source` varchar(16) DEFAULT NULL COMMENT 'recon | planner | exploit | review',
  `attack_pattern_id` varchar(64) DEFAULT NULL,
  `verification_plan` json DEFAULT NULL,
  `status` varchar(16) NOT NULL DEFAULT 'pending',
  `attempts` int NOT NULL DEFAULT '0',
  `max_attempts` int NOT NULL DEFAULT '20',
  `confidence` float DEFAULT NULL,
  `evidence_ids` json DEFAULT NULL COMMENT 'å…³è” http_exchange.id',
  `finding_ids` json DEFAULT NULL COMMENT 'æ´¾ç”Ÿç¼“å­˜ï¼ŒçœŸå€¼åœ¨ finding.intent_id',
  `token_spent` int NOT NULL DEFAULT '0' COMMENT 'æœ¬ intent ç´¯è®¡ tokenï¼ˆSP-03ï¼‰',
  `elapsed_ms` int NOT NULL DEFAULT '0',
  `version` int NOT NULL DEFAULT '0' COMMENT 'claim çš„ CAS ç‰ˆæœ¬å·',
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='6.0 Fact-Intent DAG èŠ‚ç‚¹ï¼›äº‹å®žä¸Žæ„å›¾åŒè¡¨';

-- finding
CREATE TABLE IF NOT EXISTS `finding` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT 'å…³è” scan_task.id',
  `user_id` bigint NOT NULL,
  `intent_id` varchar(64) DEFAULT NULL COMMENT 'äº§å‡ºè¯¥ finding çš„ attack_state.node_id',
  `report_id` bigint DEFAULT NULL COMMENT 'å®šç¨¿å½’å…¥çš„ scan_report.id',
  `vuln_type` varchar(64) NOT NULL,
  `severity` varchar(16) NOT NULL,
  `confidence` float DEFAULT NULL COMMENT 'Review ç ”åˆ¤å‰å…è®¸ä¸ºç©º',
  `location_url` varchar(2048) NOT NULL,
  `location_method` varchar(16) NOT NULL,
  `location_param` varchar(128) DEFAULT NULL,
  `injection_point` varchar(512) DEFAULT NULL,
  `title` varchar(255) NOT NULL,
  `description` text NOT NULL,
  `attack_chain` json DEFAULT NULL,
  `evidence_ids` json DEFAULT NULL COMMENT 'å¯ç©ºï¼šçº¯ Nuclei å‘½ä¸­å¯èƒ½æ— å¼•æ“Žè¯æ®',
  `poc_curl` text COMMENT 'è½åº“å‰å¿…é¡»è„±æ•ï¼ˆSP-04ï¼‰',
  `fix_suggestion` text,
  `reference_urls` json DEFAULT NULL COMMENT 'åŽŸå references æ˜¯ MySQL ä¿ç•™å­—',
  `fingerprint` char(64) NOT NULL COMMENT 'sha256(task_id|vuln_type|url|param)ï¼ŒåŽ»é‡é”®',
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='6.0 å‘çŽ°ï¼›candidate ç”± Review æŽ¨è¿›ï¼Œé»˜è®¤ä¸å‡ºçŽ°åœ¨å‰ç«¯åˆ—è¡¨';

-- attack_experience
CREATE TABLE IF NOT EXISTS `attack_experience` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `target_hash` char(64) NOT NULL COMMENT 'sha256(è§„èŒƒåŒ–URL)',
  `tech_fingerprint` char(64) DEFAULT NULL COMMENT 'sha256(æŽ’åºåŽ tech_stack+versions)ï¼Œè·¨ç›®æ ‡å¤ç”¨çš„æ£€ç´¢ä¸»é”®',
  `attack_pattern_id` varchar(64) NOT NULL,
  `tech_stack_snapshot` json DEFAULT NULL,
  `attempt_plan` json DEFAULT NULL,
  `result` varchar(16) NOT NULL,
  `effective_payloads` json DEFAULT NULL COMMENT 'è½åº“å‰è„±æ•ï¼Œç¦æ­¢å­˜ Cookie/Token åŽŸæ–‡',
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='6.0 æ”»å‡»ç»éªŒï¼›æ£€ç´¢ä¼˜å…ˆ tech_fingerprintï¼Œtarget_hash ä»…åŠ æƒ';

-- http_exchange_archive
CREATE TABLE IF NOT EXISTS `http_exchange_archive` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `orig_id` bigint NOT NULL COMMENT 'æºè¡¨ http_exchange.id',
  `task_id` bigint DEFAULT NULL COMMENT 'å†—ä½™è‡ªå¿«ç…§ï¼Œä¾¿äºŽæŒ‰ä»»åŠ¡æ¸…ç†',
  `body_sha256` char(64) DEFAULT NULL,
  `payload` longblob NOT NULL COMMENT 'zlib(JSON æ•´è¡Œå¿«ç…§)',
  `archived_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_arch_orig` (`orig_id`),
  KEY `idx_arch_task` (`task_id`),
  KEY `idx_arch_time` (`archived_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='6.0 è¯æ®å½’æ¡£ï¼šæ•´è¡Œå¿«ç…§ + zlibï¼Œä¸Žæºè¡¨ç»“æž„è§£è€¦';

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
      ADD COLUMN stop_reason varchar(32) DEFAULT NULL COMMENT 'user_stop|token_budget|duration_budget|intent_exhausted|kill_switch|error';
  END IF;
END//
DELIMITER ;
CALL __v8_add_task_cols();
DROP PROCEDURE __v8_add_task_cols;

-- ---------- 3. http_exchange 新列 ----------
DROP PROCEDURE IF EXISTS __v8_add_exch_cols;
DELIMITER //
CREATE PROCEDURE __v8_add_exch_cols()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS
                 WHERE TABLE_SCHEMA='sentinel_x' AND TABLE_NAME='http_exchange' AND COLUMN_NAME='body_truncated') THEN
    ALTER TABLE http_exchange
      ADD COLUMN body_truncated tinyint(1) NOT NULL DEFAULT 0 COMMENT '1=body 已按上限截断',
      ADD COLUMN body_omitted tinyint(1) NOT NULL DEFAULT 0 COMMENT '1=body 未入库';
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
SET NAMES utf8mb4;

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='爬虫任务表';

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='爬虫页面表';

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='爬虫发现表';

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='AI会话表';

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户AI配置表';

-- 修复：原 init.sql 缺失 user_role 种子，导致重建后 admin 无角色 → 登录后所有接口 403
INSERT IGNORE INTO `user_role` (`user_id`, `role_id`) VALUES (1, 1);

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