-- --------------------------------------------------------
-- Host:                         127.0.0.1
-- Server version:               8.4.3 - MySQL Community Server - GPL
-- Server OS:                    Win64
-- HeidiSQL Version:             12.8.0.6908
-- --------------------------------------------------------

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET NAMES utf8 */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;


-- Dumping database structure for konveksiku_api
CREATE DATABASE IF NOT EXISTS `konveksiku_api` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;
USE `konveksiku_api`;

-- Dumping structure for table konveksiku_api.app_notifications
DROP TABLE IF EXISTS `app_notifications`;
CREATE TABLE IF NOT EXISTS `app_notifications` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned DEFAULT NULL,
  `order_id` bigint unsigned DEFAULT NULL,
  `kind` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `title` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `body` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `read_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `app_notifications_order_id_foreign` (`order_id`),
  KEY `app_notifications_user_id_read_at_index` (`user_id`,`read_at`),
  CONSTRAINT `app_notifications_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE SET NULL,
  CONSTRAINT `app_notifications_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.app_notifications: ~18 rows (approximately)

-- Dumping structure for table konveksiku_api.bordir_prices
DROP TABLE IF EXISTS `bordir_prices`;
CREATE TABLE IF NOT EXISTS `bordir_prices` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `size` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `price` int unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `bordir_prices_size_unique` (`size`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.bordir_prices: ~7 rows (approximately)
INSERT INTO `bordir_prices` (`id`, `size`, `price`, `created_at`, `updated_at`) VALUES
	(1, '2 cm', 3000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(2, '3 cm', 4000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(3, '4 cm', 4500, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(4, '5 cm', 5000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(5, '6 cm', 6000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(6, '8 cm', 8000, '2026-12-08 17:06:23', '2026-12-10 05:52:57'),
	(7, '10 cm', 12000, '2026-12-08 17:06:23', '2026-12-08 17:06:23');

-- Dumping structure for table konveksiku_api.cache
DROP TABLE IF EXISTS `cache`;
CREATE TABLE IF NOT EXISTS `cache` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` mediumtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.cache: ~7 rows (approximately)

-- Dumping structure for table konveksiku_api.cache_locks
DROP TABLE IF EXISTS `cache_locks`;
CREATE TABLE IF NOT EXISTS `cache_locks` (
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration` bigint NOT NULL,
  PRIMARY KEY (`key`),
  KEY `cache_locks_expiration_index` (`expiration`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.cache_locks: ~0 rows (approximately)

-- Dumping structure for table konveksiku_api.chat_messages
DROP TABLE IF EXISTS `chat_messages`;
CREATE TABLE IF NOT EXISTS `chat_messages` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `customer_id` bigint unsigned NOT NULL,
  `from_admin` tinyint(1) NOT NULL DEFAULT '0',
  `text` text COLLATE utf8mb4_unicode_ci,
  `file_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `file_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `read_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `chat_messages_customer_id_created_at_index` (`customer_id`,`created_at`),
  CONSTRAINT `chat_messages_customer_id_foreign` FOREIGN KEY (`customer_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.chat_messages: ~2 rows (approximately)

-- Dumping structure for table konveksiku_api.fabrics
DROP TABLE IF EXISTS `fabrics`;
CREATE TABLE IF NOT EXISTS `fabrics` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `price_per_m` int unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `fabrics_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=60 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.fabrics: ~58 rows (approximately)
INSERT INTO `fabrics` (`id`, `name`, `price_per_m`, `created_at`, `updated_at`) VALUES
	(1, 'Polyester', 25000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(2, 'Katun', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(3, 'Drill', 29000, '2026-12-08 17:06:23', '2026-12-10 05:52:57'),
	(4, 'CVC', 32000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(5, 'Toyobo', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(6, 'Fleece', 45000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(7, 'Denim', 55000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(8, 'Baby terry', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(9, 'Lacoste', 42000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(10, 'Rayon', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(11, 'Satin', 35000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(12, 'Cotton combed', 45000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(13, 'Linen', 60000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(14, 'Flanel', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(15, 'Kanvas', 35000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(16, 'Canvas', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(17, 'Beludru', 55000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(18, 'Oxford', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(19, 'Twill', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(20, 'Spandek', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(21, 'Voal', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(22, 'Paris', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(23, 'Sifon', 32000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(24, 'Jersey', 34000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(25, 'Wolfis', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(26, 'Ceruty', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(27, 'Crinkle', 33000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(28, 'Premium silk', 65000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(29, 'Bubble pop', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(30, 'Rafael', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(31, 'Taslan', 28000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(32, 'Jaring', 22000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(33, 'Corduroy', 52000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(34, 'Nilon', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(35, 'Wol', 50000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(36, 'Bambu', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(37, 'Terry (handuk)', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(38, 'Akrilik', 35000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(39, 'Katun + spandex', 36000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(40, 'Microfiber', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(41, 'Rajut', 35000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(42, 'Jacquard', 60000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(43, 'Sutra imitasi', 48000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(44, 'Tetoron', 27000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(45, 'Marcopolo', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(46, 'Dobby', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(47, 'Hyget', 34000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(48, 'Scuba', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(49, 'Katun poplin', 32000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(50, 'Katun jepang', 55000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(51, 'Batik cap', 45000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(52, 'Batik printing', 40000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(53, 'Cotton carded', 38000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(54, 'Bahan kaos 30s', 42000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(55, 'Poplin', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(56, 'Kain tenun', 70000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(57, 'Jeans', 55000, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(58, 'Kain parasut', 30000, '2026-12-08 17:06:23', '2026-12-08 17:06:23');

-- Dumping structure for table konveksiku_api.failed_jobs
DROP TABLE IF EXISTS `failed_jobs`;
CREATE TABLE IF NOT EXISTS `failed_jobs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `uuid` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connection` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `exception` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`),
  KEY `failed_jobs_connection_queue_failed_at_index` (`connection`,`queue`,`failed_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.failed_jobs: ~0 rows (approximately)

-- Dumping structure for table konveksiku_api.jobs
DROP TABLE IF EXISTS `jobs`;
CREATE TABLE IF NOT EXISTS `jobs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `queue` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempts` smallint unsigned NOT NULL,
  `reserved_at` int unsigned DEFAULT NULL,
  `available_at` int unsigned NOT NULL,
  `created_at` int unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `jobs_queue_index` (`queue`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.jobs: ~0 rows (approximately)

-- Dumping structure for table konveksiku_api.job_batches
DROP TABLE IF EXISTS `job_batches`;
CREATE TABLE IF NOT EXISTS `job_batches` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `total_jobs` int NOT NULL,
  `pending_jobs` int NOT NULL,
  `failed_jobs` int NOT NULL,
  `failed_job_ids` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `options` mediumtext COLLATE utf8mb4_unicode_ci,
  `cancelled_at` int DEFAULT NULL,
  `created_at` int NOT NULL,
  `finished_at` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.job_batches: ~0 rows (approximately)

-- Dumping structure for table konveksiku_api.migrations
DROP TABLE IF EXISTS `migrations`;
CREATE TABLE IF NOT EXISTS `migrations` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `batch` int NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.migrations: ~11 rows (approximately)
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
	(1, '0001_01_01_000000_create_users_table', 1),
	(2, '0001_01_01_000001_create_cache_table', 1),
	(3, '0001_01_01_000002_create_jobs_table', 1),
	(4, '2026_12_08_124643_create_personal_access_tokens_table', 1),
	(5, '2026_12_08_125835_add_phone_role_to_users_table', 2),
	(6, '2026_12_09_000001_create_price_tables', 3),
	(7, '2026_12_09_000002_create_orders_tables', 3),
	(8, '2026_12_09_000003_create_stock_chat_tables', 3),
	(9, '2026_12_09_000004_add_order_id_to_stock_moves', 4),
	(10, '2026_12_09_000005_add_note_to_stock_moves', 5),
	(11, '2026_12_09_000006_allow_walk_in_orders', 6),
	(12, '2026_12_10_000007_add_avatar_to_users', 7);

-- Dumping structure for table konveksiku_api.orders
DROP TABLE IF EXISTS `orders`;
CREATE TABLE IF NOT EXISTS `orders` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_id` bigint unsigned DEFAULT NULL,
  `customer_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `title` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `product` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `service` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Jahit Baju',
  `fabric` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `colors` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `size_text` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `bsize` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `positions` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `threads` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `note` text COLLATE utf8mb4_unicode_ci,
  `bordir_text` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `detail` text COLLATE utf8mb4_unicode_ci,
  `with_bordir` tinyint(1) NOT NULL DEFAULT '1',
  `has_design` tinyint(1) NOT NULL DEFAULT '0',
  `own_material` tinyint(1) NOT NULL DEFAULT '0',
  `qty` int unsigned NOT NULL,
  `bahan_unit` int unsigned NOT NULL DEFAULT '0',
  `jahit_unit` int unsigned NOT NULL DEFAULT '0',
  `bordir_unit` int unsigned NOT NULL DEFAULT '0',
  `total` bigint unsigned NOT NULL DEFAULT '0',
  `status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'menunggu_dp',
  `prod_stage` tinyint unsigned NOT NULL DEFAULT '0',
  `revisi` tinyint(1) NOT NULL DEFAULT '0',
  `revisi_note` text COLLATE utf8mb4_unicode_ci,
  `operator` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `goods_received` tinyint(1) NOT NULL DEFAULT '0',
  `stock_used` tinyint(1) NOT NULL DEFAULT '0',
  `pay_method` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `orders_code_unique` (`code`),
  KEY `orders_user_id_status_index` (`user_id`,`status`),
  CONSTRAINT `orders_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.orders: ~3 rows (approximately)

-- Dumping structure for table konveksiku_api.order_files
DROP TABLE IF EXISTS `order_files`;
CREATE TABLE IF NOT EXISTS `order_files` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint unsigned NOT NULL,
  `kind` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `stage` tinyint unsigned DEFAULT NULL,
  `path` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `original_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `order_files_order_id_foreign` (`order_id`),
  CONSTRAINT `order_files_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.order_files: ~2 rows (approximately)

-- Dumping structure for table konveksiku_api.order_items
DROP TABLE IF EXISTS `order_items`;
CREATE TABLE IF NOT EXISTS `order_items` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint unsigned NOT NULL,
  `size` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `fabric` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `qty` int unsigned NOT NULL,
  `meters` decimal(5,2) NOT NULL,
  `price_per_m` int unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `order_items_order_id_foreign` (`order_id`),
  CONSTRAINT `order_items_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.order_items: ~4 rows (approximately)

-- Dumping structure for table konveksiku_api.password_reset_tokens
DROP TABLE IF EXISTS `password_reset_tokens`;
CREATE TABLE IF NOT EXISTS `password_reset_tokens` (
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.password_reset_tokens: ~0 rows (approximately)

-- Dumping structure for table konveksiku_api.payments
DROP TABLE IF EXISTS `payments`;
CREATE TABLE IF NOT EXISTS `payments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint unsigned NOT NULL,
  `type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` bigint unsigned NOT NULL,
  `method` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `proof_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `note` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `verified_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `payments_order_id_status_index` (`order_id`,`status`),
  CONSTRAINT `payments_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.payments: ~3 rows (approximately)

-- Dumping structure for table konveksiku_api.personal_access_tokens
DROP TABLE IF EXISTS `personal_access_tokens`;
CREATE TABLE IF NOT EXISTS `personal_access_tokens` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `tokenable_type` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tokenable_id` bigint unsigned NOT NULL,
  `name` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `token` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `abilities` text COLLATE utf8mb4_unicode_ci,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`),
  KEY `personal_access_tokens_expires_at_index` (`expires_at`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.personal_access_tokens: ~3 rows (approximately)

-- Dumping structure for table konveksiku_api.products
DROP TABLE IF EXISTS `products`;
CREATE TABLE IF NOT EXISTS `products` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `sew_fee` int unsigned NOT NULL,
  `default_meters` decimal(5,2) NOT NULL DEFAULT '1.50',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `products_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.products: ~11 rows (approximately)
INSERT INTO `products` (`id`, `name`, `sew_fee`, `default_meters`, `created_at`, `updated_at`) VALUES
	(1, 'Seragam', 40000, 2.00, '2026-12-08 17:06:23', '2026-12-10 05:52:57'),
	(2, 'Kemeja', 45000, 1.50, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(3, 'Kaos', 30000, 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(4, 'Jaket', 70000, 2.50, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(5, 'Rompi', 35000, 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(6, 'Batik', 50000, 2.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(7, 'Topi', 20000, 0.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(8, 'Dasi', 15000, 0.50, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(9, 'Hijab', 15000, 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(10, 'Kaos Kaki', 8000, 0.30, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(11, 'Tas', 30000, 0.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23');

-- Dumping structure for table konveksiku_api.sessions
DROP TABLE IF EXISTS `sessions`;
CREATE TABLE IF NOT EXISTS `sessions` (
  `id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint unsigned DEFAULT NULL,
  `ip_address` varchar(45) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_agent` text COLLATE utf8mb4_unicode_ci,
  `payload` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_activity` int NOT NULL,
  PRIMARY KEY (`id`),
  KEY `sessions_user_id_index` (`user_id`),
  KEY `sessions_last_activity_index` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.sessions: ~0 rows (approximately)

-- Dumping structure for table konveksiku_api.settings
DROP TABLE IF EXISTS `settings`;
CREATE TABLE IF NOT EXISTS `settings` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `key` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` json NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `settings_key_unique` (`key`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.settings: ~4 rows (approximately)
INSERT INTO `settings` (`id`, `key`, `value`, `created_at`, `updated_at`) VALUES
	(1, 'bordir_other', '0', '2026-12-08 17:06:23', '2026-12-10 05:52:57'),
	(2, 'default_fabric_price', '30000', '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(3, 'shop', '{"days": [{"open": true, "open_min": 420, "close_min": 1020}, {"open": true, "open_min": 420, "close_min": 1020}, {"open": true, "open_min": 420, "close_min": 1020}, {"open": true, "open_min": 420, "close_min": 1020}, {"open": true, "open_min": 420, "close_min": 1020}, {"open": true, "open_min": 420, "close_min": 1020}, {"open": true, "open_min": 420, "close_min": 1020}], "name": "Modeste Ameda", "address": "Jl. Yos Sudarso No. 79A, Marengan Daya, Sumenep", "open_min": 420, "close_min": 1020, "temp_closed": false, "same_every_day": true}', '2026-12-08 17:06:23', '2026-12-10 05:55:13'),
	(4, 'payment', '{"banks": {"BCA": "0987 6543 21", "BRI": "3643 0104 1485 539", "Mandiri": "1122 3344 55"}, "holder": "Nazwa Aurellia Ababiluna Putri", "qris_on": true, "wallets": {"OVO": "082338958254", "DANA": "082338958254", "GoPay": "082338958254", "LinkAja": "082338958254", "ShopeePay": "082338958254"}, "banks_on": ["BRI", "BCA", "Mandiri"], "qris_path": null, "wallets_on": ["GoPay", "OVO", "DANA", "ShopeePay", "LinkAja"]}', '2026-12-08 17:06:23', '2026-12-10 05:53:34');

-- Dumping structure for table konveksiku_api.size_meters
DROP TABLE IF EXISTS `size_meters`;
CREATE TABLE IF NOT EXISTS `size_meters` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `product` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `size` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `meters` decimal(5,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `size_meters_product_size_unique` (`product`,`size`)
) ENGINE=InnoDB AUTO_INCREMENT=51 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.size_meters: ~48 rows (approximately)
INSERT INTO `size_meters` (`id`, `product`, `size`, `meters`, `created_at`, `updated_at`) VALUES
	(1, 'Seragam', 'Anak', 1.50, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(2, 'Seragam', 'S', 1.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(3, 'Seragam', 'M', 2.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(4, 'Seragam', 'L', 2.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(5, 'Seragam', 'XL', 2.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(6, 'Seragam', 'XXL', 2.60, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(7, 'Kemeja', 'Anak', 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(8, 'Kemeja', 'S', 1.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(9, 'Kemeja', 'M', 1.60, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(10, 'Kemeja', 'L', 1.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(11, 'Kemeja', 'XL', 2.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(12, 'Kemeja', 'XXL', 2.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(13, 'Kaos', 'Anak', 0.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(14, 'Kaos', 'S', 1.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(15, 'Kaos', 'M', 1.10, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(16, 'Kaos', 'L', 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(17, 'Kaos', 'XL', 1.30, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(18, 'Kaos', 'XXL', 1.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(19, 'Jaket', 'Anak', 1.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(20, 'Jaket', 'S', 2.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(21, 'Jaket', 'M', 2.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(22, 'Jaket', 'L', 2.60, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(23, 'Jaket', 'XL', 2.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(24, 'Jaket', 'XXL', 3.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(25, 'Rompi', 'Anak', 0.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(26, 'Rompi', 'S', 1.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(27, 'Rompi', 'M', 1.10, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(28, 'Rompi', 'L', 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(29, 'Rompi', 'XL', 1.30, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(30, 'Rompi', 'XXL', 1.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(31, 'Batik', 'Anak', 1.50, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(32, 'Batik', 'S', 1.80, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(33, 'Batik', 'M', 2.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(34, 'Batik', 'L', 2.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(35, 'Batik', 'XL', 2.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(36, 'Batik', 'XXL', 2.60, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(37, 'Hijab', 'Anak', 1.00, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(38, 'Hijab', 'Standar', 1.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(39, 'Hijab', 'Besar', 1.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(40, 'Dasi', 'Dewasa', 0.50, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(41, 'Dasi', 'Remaja', 0.40, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(42, 'Dasi', 'Anak', 0.30, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(43, 'Topi', 'Dewasa', 0.40, '2026-12-08 17:06:23', '2026-12-10 05:53:06'),
	(44, 'Topi', 'Anak', 0.30, '2026-12-08 17:06:23', '2026-12-10 05:53:06'),
	(45, 'Kaos Kaki', 'Anak', 0.20, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(46, 'Kaos Kaki', 'S', 0.25, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(47, 'Kaos Kaki', 'M', 0.30, '2026-12-08 17:06:23', '2026-12-08 17:06:23'),
	(48, 'Kaos Kaki', 'L', 0.35, '2026-12-08 17:06:23', '2026-12-08 17:06:23');

-- Dumping structure for table konveksiku_api.stock_items
DROP TABLE IF EXISTS `stock_items`;
CREATE TABLE IF NOT EXISTS `stock_items` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `cat` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `unit` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `qty` int NOT NULL DEFAULT '0',
  `min` int NOT NULL DEFAULT '0',
  `notify` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `stock_items_cat_index` (`cat`)
) ENGINE=InnoDB AUTO_INCREMENT=64 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.stock_items: ~63 rows (approximately)
INSERT INTO `stock_items` (`id`, `name`, `cat`, `unit`, `qty`, `min`, `notify`, `created_at`, `updated_at`) VALUES
	(1, 'Drill hitam', 'Kain', 'm', 12, 30, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(2, 'Polyester biru dongker', 'Kain', 'm', 38, 30, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(3, 'Voal maroon', 'Kain', 'm', 0, 20, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(4, 'Satin biru dongker', 'Kain', 'm', 25, 20, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(5, 'Benang hitam', 'Benang bordir', 'cone', 6, 5, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(6, 'Benang kuning', 'Benang bordir', 'cone', 2, 4, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(7, 'Benang emas', 'Benang bordir', 'cone', 1, 3, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(8, 'Strap logam topi', 'Aksesori', 'pcs', 150, 100, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(9, 'Label etiket', 'Aksesori', 'pcs', 400, 200, 1, '2026-12-08 17:06:23', '2026-12-10 08:12:20'),
	(10, 'Akrilik', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(11, 'Baby terry', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(12, 'Bahan kaos 30s', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(13, 'Bambu', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(14, 'Batik cap', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(15, 'Batik printing', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(16, 'Beludru', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(17, 'Bubble pop', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(18, 'Canvas', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(19, 'Ceruty', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(20, 'Corduroy', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(21, 'Cotton carded', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(22, 'Cotton combed', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(23, 'Crinkle', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(24, 'CVC', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(25, 'Denim', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(26, 'Dobby', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(27, 'Flanel', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(28, 'Fleece', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(29, 'Hyget', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(30, 'Jacquard', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(31, 'Jaring', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(32, 'Jeans', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(33, 'Jersey', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(34, 'Kain parasut', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(35, 'Kain tenun', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(36, 'Kanvas', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(37, 'Katun', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(38, 'Katun + spandex', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(39, 'Katun jepang', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(40, 'Katun poplin', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(41, 'Lacoste', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(42, 'Linen', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(43, 'Marcopolo', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(44, 'Microfiber', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(45, 'Nilon', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(46, 'Oxford', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(47, 'Paris', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(48, 'Poplin', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(49, 'Premium silk', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(50, 'Rafael', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(51, 'Rajut', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(52, 'Rayon', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(53, 'Scuba', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(54, 'Sifon', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(55, 'Spandek', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(56, 'Sutra imitasi', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(57, 'Taslan', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(58, 'Terry (handuk)', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(59, 'Tetoron', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(60, 'Toyobo', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(61, 'Twill', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(62, 'Wol', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20'),
	(63, 'Wolfis', 'Kain', 'm', 0, 0, 1, '2026-12-10 05:52:57', '2026-12-10 08:12:20');

-- Dumping structure for table konveksiku_api.stock_moves
DROP TABLE IF EXISTS `stock_moves`;
CREATE TABLE IF NOT EXISTS `stock_moves` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `stock_item_id` bigint unsigned NOT NULL,
  `kind` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `delta` int NOT NULL,
  `after` int NOT NULL,
  `reason` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `note` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `order_id` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `stock_moves_stock_item_id_foreign` (`stock_item_id`),
  KEY `stock_moves_order_id_foreign` (`order_id`),
  CONSTRAINT `stock_moves_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE SET NULL,
  CONSTRAINT `stock_moves_stock_item_id_foreign` FOREIGN KEY (`stock_item_id`) REFERENCES `stock_items` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.stock_moves: ~11 rows (approximately)
INSERT INTO `stock_moves` (`id`, `stock_item_id`, `kind`, `delta`, `after`, `reason`, `note`, `order_id`, `created_at`, `updated_at`) VALUES
	(1, 1, 'Stok masuk', 12, 12, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(2, 2, 'Stok masuk', 38, 38, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(3, 4, 'Stok masuk', 25, 25, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(4, 5, 'Stok masuk', 6, 6, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(5, 6, 'Stok masuk', 2, 2, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(6, 7, 'Stok masuk', 1, 1, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(7, 8, 'Stok masuk', 150, 150, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20'),
	(8, 9, 'Stok masuk', 400, 400, 'Stok awal', NULL, NULL, '2026-12-10 08:12:20', '2026-12-10 08:12:20');

-- Dumping structure for table konveksiku_api.users
DROP TABLE IF EXISTS `users`;
CREATE TABLE IF NOT EXISTS `users` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `phone` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `avatar_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `role` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'customer',
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `remember_token` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email_unique` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Dumping data for table konveksiku_api.users: ~3 rows (approximately)
INSERT INTO `users` (`id`, `name`, `email`, `phone`, `avatar_path`, `role`, `email_verified_at`, `password`, `remember_token`, `created_at`, `updated_at`) VALUES
	(2, 'Admin', 'adminmodesteameda@gmail.com', NULL, NULL, 'admin', NULL, '$2y$12$dWwEpnhuUgwsGlb65qQuzeonsOM1fLsj7cLih/UuC/7WBEDjr5AKq', NULL, '2026-12-08 16:58:41', '2026-12-10 08:16:02');

/*!40103 SET TIME_ZONE=IFNULL(@OLD_TIME_ZONE, 'system') */;
/*!40101 SET SQL_MODE=IFNULL(@OLD_SQL_MODE, '') */;
/*!40014 SET FOREIGN_KEY_CHECKS=IFNULL(@OLD_FOREIGN_KEY_CHECKS, 1) */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40111 SET SQL_NOTES=IFNULL(@OLD_SQL_NOTES, 1) */;
