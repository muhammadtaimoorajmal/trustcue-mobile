-- ==============================================================================
-- TrustCue Local MariaDB / phpMyAdmin Schema & Synthetic Demo Seed
-- Target Server: XAMPP MariaDB 10.4+ (127.0.0.1:3306) / phpMyAdmin
-- Cloud Equivalent: PostgreSQL 16 (Supabase Migrations 00001-00010)
-- ==============================================================================
-- Privacy Invariant:
--   - Mirrors ONLY metadata-only cloud tables (profiles, ai_usage_quotas,
--     synced_reports, ai_quota_reservations).
--   - Zero raw user message text, screenshots, OCR drafts, passwords, or tokens.
--   - All rows below are strictly synthetic demo data for local inspection.
-- ==============================================================================

CREATE DATABASE IF NOT EXISTS `trustcue_local`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `trustcue_local`;

-- Drop child tables first on clean re-import
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS `ai_quota_reservations`;
DROP TABLE IF EXISTS `synced_reports`;
DROP TABLE IF EXISTS `ai_usage_quotas`;
DROP TABLE IF EXISTS `profiles`;
SET FOREIGN_KEY_CHECKS = 1;

-- ------------------------------------------------------------------------------
-- 1. profiles (mirrors public.profiles from Migrations 00001, 00008, 00009)
-- ------------------------------------------------------------------------------
CREATE TABLE `profiles` (
  `id` CHAR(36) NOT NULL COMMENT 'User UUID (1:1 with Supabase auth.users.id)',
  `display_name` VARCHAR(64) DEFAULT NULL COMMENT 'Optional sanitized display name (max 64 chars)',
  `avatar_path` VARCHAR(255) DEFAULT NULL COMMENT 'Private avatars bucket object path (<user_id>/file)',
  `terms_version` VARCHAR(32) NOT NULL DEFAULT '1.0.0' COMMENT 'Accepted privacy notice version',
  `sync_enabled` TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Explicit opt-in flag for cloud metadata sync',
  `sync_generation` INT NOT NULL DEFAULT 1 COMMENT 'Monotonic purge generation counter (>= 1)',
  `sync_purged_at` DATETIME DEFAULT NULL COMMENT 'UTC timestamp of last cloud backup purge',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  CONSTRAINT `chk_profiles_sync_generation` CHECK (`sync_generation` >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 2. ai_usage_quotas (mirrors public.ai_usage_quotas from Migration 00002)
-- ------------------------------------------------------------------------------
CREATE TABLE `ai_usage_quotas` (
  `id` CHAR(36) NOT NULL,
  `user_id` CHAR(36) NOT NULL,
  `quota_date` DATE NOT NULL COMMENT 'UTC calendar date of daily quota window',
  `request_count` INT NOT NULL DEFAULT 0,
  `token_count` INT NOT NULL DEFAULT 0,
  `last_request_at` DATETIME DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_ai_usage_quotas_user_date` (`user_id`, `quota_date`),
  KEY `idx_ai_usage_quotas_user_date` (`user_id`, `quota_date`),
  CONSTRAINT `fk_quotas_profile` FOREIGN KEY (`user_id`) REFERENCES `profiles` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_quotas_requests_non_negative` CHECK (`request_count` >= 0),
  CONSTRAINT `chk_quotas_tokens_non_negative` CHECK (`token_count` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 3. ai_quota_reservations (mirrors public.ai_quota_reservations from Migration 00010)
-- ------------------------------------------------------------------------------
CREATE TABLE `ai_quota_reservations` (
  `id` CHAR(36) NOT NULL,
  `user_id` CHAR(36) NOT NULL,
  `quota_date` DATE NOT NULL,
  `status` ENUM('reserved', 'dispatched', 'committed', 'released', 'unsettled') NOT NULL DEFAULT 'reserved',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_ai_quota_reservations_user_date` (`user_id`, `quota_date`),
  KEY `idx_ai_quota_reservations_status` (`status`, `created_at`),
  CONSTRAINT `fk_reservations_profile` FOREIGN KEY (`user_id`) REFERENCES `profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- 4. synced_reports (mirrors public.synced_reports from Migrations 00003 & 00008)
-- ------------------------------------------------------------------------------
CREATE TABLE `synced_reports` (
  `id` CHAR(36) NOT NULL,
  `user_id` CHAR(36) NOT NULL,
  `client_report_id` VARCHAR(128) NOT NULL,
  `snapshot_id` VARCHAR(128) NOT NULL,
  `schema_version` INT NOT NULL DEFAULT 1,
  `revision` INT NOT NULL DEFAULT 1,
  `sync_generation` INT NOT NULL DEFAULT 1,
  `report_payload` LONGTEXT NOT NULL COMMENT 'Strict 6-key JSON summary (zero raw text/excerpts)',
  `is_deleted` TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Tombstone flag for cross-device deletion sync',
  `deleted_at` DATETIME DEFAULT NULL,
  `client_updated_at` DATETIME NOT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_synced_reports_user_report` (`user_id`, `client_report_id`),
  KEY `idx_synced_reports_user_sync` (`user_id`, `is_deleted`, `client_updated_at`),
  CONSTRAINT `fk_synced_reports_profile` FOREIGN KEY (`user_id`) REFERENCES `profiles` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_synced_reports_json` CHECK (JSON_VALID(`report_payload`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------------------------
-- Synthetic Demo Rows (Zero real user text, zero PII, zero secrets)
-- ------------------------------------------------------------------------------
INSERT INTO `profiles` (`id`, `display_name`, `avatar_path`, `terms_version`, `sync_enabled`, `sync_generation`)
VALUES
  ('a0000000-0000-0000-0000-000000000001', 'Demo Reviewer A', NULL, '1.0.0', 1, 1),
  ('b0000000-0000-0000-0000-000000000002', 'Demo Local-Only User', NULL, '1.0.0', 0, 1);

INSERT INTO `ai_usage_quotas` (`id`, `user_id`, `quota_date`, `request_count`, `token_count`, `last_request_at`)
VALUES
  ('c0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', CURRENT_DATE(), 1, 412, UTC_TIMESTAMP());

INSERT INTO `ai_quota_reservations` (`id`, `user_id`, `quota_date`, `status`)
VALUES
  ('d0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', CURRENT_DATE(), 'committed');

INSERT INTO `synced_reports` (`id`, `user_id`, `client_report_id`, `snapshot_id`, `schema_version`, `revision`, `sync_generation`, `report_payload`, `is_deleted`, `deleted_at`, `client_updated_at`)
VALUES
  (
    'e0000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-000000000001',
    'rep-demo-local-001',
    'snap-demo-local-001',
    1,
    1,
    1,
    '{"formatVersion":1,"outcomeState":"indicatorsDetected","hasAiAnalysis":true,"indicatorCount":2,"categories":["urgency_or_pressure","account_suspension_or_threats"],"source":"messageText"}',
    0,
    NULL,
    UTC_TIMESTAMP()
  ),
  (
    'e0000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-000000000001',
    'rep-demo-tombstone-002',
    'snap-demo-local-002',
    1,
    2,
    1,
    '{"formatVersion":1,"outcomeState":"cautious"}',
    1,
    UTC_TIMESTAMP(),
    UTC_TIMESTAMP()
  );
