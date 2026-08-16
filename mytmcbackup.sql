-- --------------------------------------------------------
-- Host:                         127.0.0.1
-- Server version:               10.4.32-MariaDB - mariadb.org binary distribution
-- Server OS:                    Win64
-- HeidiSQL Version:             12.10.0.7000
-- --------------------------------------------------------

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET NAMES utf8 */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;


-- Dumping database structure for tmc_557fe3
DROP DATABASE IF EXISTS `tmc_557fe3`;
CREATE DATABASE IF NOT EXISTS `tmc_557fe3` /*!40100 DEFAULT CHARACTER SET utf8 COLLATE utf8_general_ci */;
USE `tmc_557fe3`;

-- Dumping structure for table tmc_557fe3.accounts
DROP TABLE IF EXISTS `accounts`;
CREATE TABLE IF NOT EXISTS `accounts` (
  `number` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL,
  `type` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL,
  `name` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL DEFAULT '',
  `owner` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL,
  `is_primary` bit(1) NOT NULL DEFAULT b'0',
  `balance` decimal(24,4) NOT NULL DEFAULT 0.0000,
  `access` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`access`)),
  `max_overdraft` decimal(24,4) NOT NULL DEFAULT 0.0000,
  `is_deleted` bit(1) NOT NULL DEFAULT b'0',
  `is_frozen` bit(1) NOT NULL DEFAULT b'0',
  PRIMARY KEY (`number`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.advent_calendar
DROP TABLE IF EXISTS `advent_calendar`;
CREATE TABLE IF NOT EXISTS `advent_calendar` (
  `citizenid` varchar(45) NOT NULL,
  `data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`data`)),
  PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.apartments
DROP TABLE IF EXISTS `apartments`;
CREATE TABLE IF NOT EXISTS `apartments` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) DEFAULT NULL,
  `building` varchar(255) DEFAULT NULL,
  `apartment` int(11) DEFAULT NULL,
  `type` varchar(455) DEFAULT NULL,
  `extras` varchar(255) DEFAULT NULL,
  `newExtras` varchar(255) DEFAULT NULL,
  `lease` varchar(255) DEFAULT NULL,
  `keyholders` longtext DEFAULT NULL,
  `cancelled` int(11) DEFAULT 0,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=1570 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.bans
DROP TABLE IF EXISTS `bans`;
CREATE TABLE IF NOT EXISTS `bans` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `name` varchar(50) DEFAULT NULL,
  `steam` varchar(50) DEFAULT NULL,
  `license` varchar(50) DEFAULT NULL,
  `discord` varchar(50) DEFAULT NULL,
  `reason` text DEFAULT NULL,
  `expire` int(11) DEFAULT NULL,
  `bannedby` varchar(255) NOT NULL DEFAULT 'BanHammer',
  `xbl` varchar(50) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `steam` (`steam`),
  KEY `license` (`license`),
  KEY `discord` (`discord`)
) ENGINE=InnoDB AUTO_INCREMENT=675 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.boostcontracts
DROP TABLE IF EXISTS `boostcontracts`;
CREATE TABLE IF NOT EXISTS `boostcontracts` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `owner` varchar(45) NOT NULL,
  `level` varchar(10) NOT NULL,
  `vehicle` bigint(20) NOT NULL,
  `expires` bigint(20) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.businesses
DROP TABLE IF EXISTS `businesses`;
CREATE TABLE IF NOT EXISTS `businesses` (
  `name` varchar(50) NOT NULL,
  `permissions` longtext DEFAULT NULL,
  `systems` longtext DEFAULT NULL,
  `settings` longtext DEFAULT NULL,
  `metadata` longtext DEFAULT NULL,
  `revenue` longtext DEFAULT NULL,
  `hasPaid` int(11) DEFAULT 1,
  PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.charcount
DROP TABLE IF EXISTS `charcount`;
CREATE TABLE IF NOT EXISTS `charcount` (
  `steam` varchar(50) NOT NULL,
  `num` int(11) DEFAULT 0,
  PRIMARY KEY (`steam`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.chopping
DROP TABLE IF EXISTS `chopping`;
CREATE TABLE IF NOT EXISTS `chopping` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(50) DEFAULT NULL,
  `bucketid` int(11) DEFAULT NULL,
  `cars` text DEFAULT NULL,
  `upgrades` text DEFAULT NULL,
  `access` text DEFAULT NULL,
  `membercap` int(11) DEFAULT NULL,
  `vehiclecap` int(11) DEFAULT NULL,
  `password` int(11) DEFAULT NULL,
  `garageloc` text DEFAULT NULL,
  `carsstored` text DEFAULT NULL,
  `arcadegames` text DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.clothing_whitelist
DROP TABLE IF EXISTS `clothing_whitelist`;
CREATE TABLE IF NOT EXISTS `clothing_whitelist` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `gender` varchar(45) DEFAULT NULL,
  `type` varchar(45) DEFAULT NULL,
  `item` int(11) DEFAULT NULL,
  `access` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`access`)),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.crimecooldown
DROP TABLE IF EXISTS `crimecooldown`;
CREATE TABLE IF NOT EXISTS `crimecooldown` (
  `type` varchar(45) NOT NULL,
  `data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  PRIMARY KEY (`type`),
  CONSTRAINT `crimecooldown_chk_1` CHECK (json_valid(`data`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.doorlocklocations
DROP TABLE IF EXISTS `doorlocklocations`;
CREATE TABLE IF NOT EXISTS `doorlocklocations` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `location` varchar(100) NOT NULL,
  `access` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`access`)),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.evidence
DROP TABLE IF EXISTS `evidence`;
CREATE TABLE IF NOT EXISTS `evidence` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `requestor` varchar(50) DEFAULT NULL,
  `name` varchar(50) DEFAULT NULL,
  `timer` bigint(20) DEFAULT NULL,
  `contents` longtext DEFAULT NULL,
  `info` varchar(400) DEFAULT NULL,
  `type` varchar(50) DEFAULT NULL,
  `collected` bit(1) DEFAULT b'0',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB AUTO_INCREMENT=18313 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.forms
DROP TABLE IF EXISTS `forms`;
CREATE TABLE IF NOT EXISTS `forms` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `form` varchar(50) DEFAULT NULL,
  `cid` varchar(50) DEFAULT NULL,
  `info` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `forms_chk_1` CHECK (json_valid(`data`)),
  CONSTRAINT `forms_chk_2` CHECK (json_valid(`info`))
) ENGINE=InnoDB AUTO_INCREMENT=223 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.garageslots
DROP TABLE IF EXISTS `garageslots`;
CREATE TABLE IF NOT EXISTS `garageslots` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) NOT NULL,
  `garage` varchar(45) DEFAULT NULL,
  `info` longtext DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=421 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.gms_reports
DROP TABLE IF EXISTS `gms_reports`;
CREATE TABLE IF NOT EXISTS `gms_reports` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `reporter_csn` varchar(50) NOT NULL COMMENT 'Reporter CitizenID',
  `reporter_server_id` int(11) NOT NULL COMMENT 'Reporter Server ID',
  `reporter_name` varchar(100) NOT NULL,
  `reported_player_id` varchar(50) DEFAULT NULL,
  `reported_player_name` varchar(100) DEFAULT NULL,
  `type` varchar(50) NOT NULL,
  `title` varchar(255) NOT NULL,
  `description` text NOT NULL,
  `status` enum('pending','investigating','resolved','rejected','on_hold') NOT NULL DEFAULT 'pending',
  `admin_notes` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `admin_id` varchar(50) DEFAULT NULL,
  `admin_name` varchar(100) DEFAULT NULL,
  `priority` enum('low','medium','high','urgent') NOT NULL DEFAULT 'medium',
  `category` varchar(50) DEFAULT NULL,
  `evidence_urls` text DEFAULT NULL,
  `resolved_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `reporter_csn` (`reporter_csn`),
  KEY `reporter_server_id` (`reporter_server_id`),
  KEY `status` (`status`),
  KEY `type` (`type`),
  KEY `created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.handling_profiles
DROP TABLE IF EXISTS `handling_profiles`;
CREATE TABLE IF NOT EXISTS `handling_profiles` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `vehicle` varchar(100) NOT NULL,
  `edited_at` datetime NOT NULL DEFAULT current_timestamp(),
  `edited_by` varchar(255) DEFAULT NULL,
  `handling_data` text NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.handling_vehicle_data
DROP TABLE IF EXISTS `handling_vehicle_data`;
CREATE TABLE IF NOT EXISTS `handling_vehicle_data` (
  `plate` varchar(100) NOT NULL,
  `vehicle_hash` varchar(100) NOT NULL,
  `base_handling_data` text NOT NULL,
  `handling_data` text NOT NULL,
  PRIMARY KEY (`plate`,`vehicle_hash`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.hotels
DROP TABLE IF EXISTS `hotels`;
CREATE TABLE IF NOT EXISTS `hotels` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) DEFAULT NULL,
  `building` varchar(255) DEFAULT NULL,
  `room` varchar(45) DEFAULT NULL,
  `lease` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=1340 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.interactionobjects
DROP TABLE IF EXISTS `interactionobjects`;
CREATE TABLE IF NOT EXISTS `interactionobjects` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `type` varchar(100) NOT NULL,
  `owner` varchar(100) NOT NULL,
  `location` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT json_object(),
  PRIMARY KEY (`id`),
  CONSTRAINT `interactionobjects_chk_1` CHECK (json_valid(`location`)),
  CONSTRAINT `interactionobjects_chk_2` CHECK (json_valid(`metadata`))
) ENGINE=InnoDB AUTO_INCREMENT=426 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.jobs
DROP TABLE IF EXISTS `jobs`;
CREATE TABLE IF NOT EXISTS `jobs` (
  `job` varchar(50) NOT NULL,
  `label` varchar(50) NOT NULL,
  `payment` int(11) NOT NULL DEFAULT 0,
  `grades` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `defaultDuty` bit(1) NOT NULL DEFAULT b'0',
  `isPolice` bit(1) NOT NULL DEFAULT b'0',
  `isBusiness` bit(1) NOT NULL DEFAULT b'0',
  `supplementaryEnabled` int(11) DEFAULT 0,
  `supplementalPay` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `paymentAccount` varchar(255) DEFAULT NULL,
  `supplementaryPayTracking` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  PRIMARY KEY (`job`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.mdt_civilians
DROP TABLE IF EXISTS `mdt_civilians`;
CREATE TABLE IF NOT EXISTS `mdt_civilians` (
  `citizenid` varchar(15) NOT NULL,
  `type` varchar(45) NOT NULL DEFAULT 'police',
  `markers` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `notes` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `pictures` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `digitalInfo` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  PRIMARY KEY (`citizenid`,`type`),
  UNIQUE KEY `UNIQUE` (`citizenid`,`type`),
  CONSTRAINT `mdt_civilians_chk_1` CHECK (json_valid(`markers`)),
  CONSTRAINT `mdt_civilians_chk_2` CHECK (json_valid(`notes`)),
  CONSTRAINT `mdt_civilians_chk_3` CHECK (json_valid(`pictures`)),
  CONSTRAINT `mdt_civilians_chk_4` CHECK (json_valid(`digitalInfo`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.mdt_crimes
DROP TABLE IF EXISTS `mdt_crimes`;
CREATE TABLE IF NOT EXISTS `mdt_crimes` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` text NOT NULL,
  `fine` int(11) NOT NULL DEFAULT 0,
  `jailtime` int(11) NOT NULL DEFAULT 0,
  `aggravatedfine` int(11) NOT NULL DEFAULT 0,
  `aggravatedtime` int(11) NOT NULL DEFAULT 0,
  `attempted` bit(1) NOT NULL DEFAULT b'0',
  `type` text NOT NULL,
  `description` text NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `id` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=9152 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.mdt_incidents
DROP TABLE IF EXISTS `mdt_incidents`;
CREATE TABLE IF NOT EXISTS `mdt_incidents` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `title` varchar(300) NOT NULL,
  `details` longtext NOT NULL,
  `location` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  `involvements` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `suspects` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `evidence` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `tags` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_array(),
  `created` timestamp NOT NULL DEFAULT current_timestamp(),
  `createdBy` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  `lastUpdated` timestamp NOT NULL DEFAULT current_timestamp(),
  `lastUpdatedBy` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  PRIMARY KEY (`id`),
  CONSTRAINT `mdt_incidents_chk_1` CHECK (json_valid(`location`)),
  CONSTRAINT `mdt_incidents_chk_2` CHECK (json_valid(`involvements`)),
  CONSTRAINT `mdt_incidents_chk_3` CHECK (json_valid(`suspects`)),
  CONSTRAINT `mdt_incidents_chk_4` CHECK (json_valid(`evidence`)),
  CONSTRAINT `mdt_incidents_chk_5` CHECK (json_valid(`tags`)),
  CONSTRAINT `mdt_incidents_chk_6` CHECK (json_valid(`createdBy`)),
  CONSTRAINT `mdt_incidents_chk_7` CHECK (json_valid(`lastUpdatedBy`))
) ENGINE=InnoDB AUTO_INCREMENT=6463 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.mdt_medic_reports
DROP TABLE IF EXISTS `mdt_medic_reports`;
CREATE TABLE IF NOT EXISTS `mdt_medic_reports` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(20) NOT NULL,
  `medicName` varchar(150) NOT NULL,
  `followUpRequired` bit(1) NOT NULL DEFAULT b'0',
  `followUpNotes` varchar(2048) DEFAULT '',
  `followUpDate` bigint(20) DEFAULT NULL,
  `info` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  `submitted` timestamp NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  CONSTRAINT `mdt_medic_reports_chk_1` CHECK (json_valid(`info`))
) ENGINE=InnoDB AUTO_INCREMENT=4164 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.mdt_records
DROP TABLE IF EXISTS `mdt_records`;
CREATE TABLE IF NOT EXISTS `mdt_records` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(20) NOT NULL,
  `officerName` varchar(150) NOT NULL,
  `isCitation` bit(1) NOT NULL DEFAULT b'0',
  `crimeSummary` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  `info` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  `submitted` timestamp NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  CONSTRAINT `mdt_records_chk_1` CHECK (json_valid(`crimeSummary`)),
  CONSTRAINT `mdt_records_chk_2` CHECK (json_valid(`info`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.motels
DROP TABLE IF EXISTS `motels`;
CREATE TABLE IF NOT EXISTS `motels` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) DEFAULT NULL,
  `building` varchar(255) DEFAULT NULL,
  `room` varchar(45) DEFAULT NULL,
  `lease` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2397 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.outfits
DROP TABLE IF EXISTS `outfits`;
CREATE TABLE IF NOT EXISTS `outfits` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) DEFAULT NULL,
  `name` varchar(100) DEFAULT NULL,
  `outfit` text DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=72622 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.permissions
DROP TABLE IF EXISTS `permissions`;
CREATE TABLE IF NOT EXISTS `permissions` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `steam` varchar(255) NOT NULL,
  `license` varchar(255) NOT NULL,
  `permission` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  PRIMARY KEY (`id`),
  KEY `steam` (`steam`),
  CONSTRAINT `permissions_chk_1` CHECK (json_valid(`permission`))
) ENGINE=InnoDB AUTO_INCREMENT=288 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.players
DROP TABLE IF EXISTS `players`;
CREATE TABLE IF NOT EXISTS `players` (
  `citizenid` varchar(255) NOT NULL,
  `steam` varchar(255) NOT NULL,
  `license` varchar(255) NOT NULL,
  `name` varchar(255) NOT NULL,
  `money` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `charinfo` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `jobs` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `position` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `rep` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT json_object(),
  `dealerrep` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `paycheck` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `wounds` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `inventory` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `is_deleted` bit(1) NOT NULL DEFAULT b'0',
  `fullname` varchar(250) GENERATED ALWAYS AS (concat(convert(json_unquote(json_extract(`charinfo`,_utf8mb4'$.firstname')) using utf8mb4),_utf8mb4' ',convert(json_unquote(json_extract(`charinfo`,_utf8mb4'$.lastname')) using utf8mb4))) VIRTUAL,
  PRIMARY KEY (`citizenid`),
  KEY `last_updated` (`last_updated`),
  KEY `steam` (`steam`),
  CONSTRAINT `players_chk_1` CHECK (json_valid(`money`)),
  CONSTRAINT `players_chk_2` CHECK (json_valid(`charinfo`)),
  CONSTRAINT `players_chk_3` CHECK (json_valid(`jobs`)),
  CONSTRAINT `players_chk_4` CHECK (json_valid(`position`)),
  CONSTRAINT `players_chk_5` CHECK (json_valid(`metadata`)),
  CONSTRAINT `players_chk_6` CHECK (json_valid(`rep`)),
  CONSTRAINT `players_chk_7` CHECK (json_valid(`inventory`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.publicmoneywash
DROP TABLE IF EXISTS `publicmoneywash`;
CREATE TABLE IF NOT EXISTS `publicmoneywash` (
  `location` varchar(255) NOT NULL,
  `amount` int(11) DEFAULT 0,
  `reset` int(11) DEFAULT NULL,
  PRIMARY KEY (`location`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.scenepresets
DROP TABLE IF EXISTS `scenepresets`;
CREATE TABLE IF NOT EXISTS `scenepresets` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) NOT NULL,
  `name` varchar(100) DEFAULT NULL,
  `preset` text NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2928 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.scenes
DROP TABLE IF EXISTS `scenes`;
CREATE TABLE IF NOT EXISTS `scenes` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `data` longtext DEFAULT NULL,
  `cid` varchar(50) DEFAULT NULL,
  `created` varchar(50) DEFAULT NULL,
  `hours` int(11) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=49202 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.skilledworker_orders
DROP TABLE IF EXISTS `skilledworker_orders`;
CREATE TABLE IF NOT EXISTS `skilledworker_orders` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `cid` varchar(50) NOT NULL,
  `orderdata` varchar(250) NOT NULL,
  `notifsent` bit(1) NOT NULL DEFAULT b'0',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=118 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.skins
DROP TABLE IF EXISTS `skins`;
CREATE TABLE IF NOT EXISTS `skins` (
  `citizenid` varchar(255) NOT NULL,
  `model` varchar(255) DEFAULT NULL,
  `skin` text DEFAULT NULL,
  `clothing` text DEFAULT NULL,
  `tattoos` longtext DEFAULT NULL,
  PRIMARY KEY (`citizenid`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.smelter
DROP TABLE IF EXISTS `smelter`;
CREATE TABLE IF NOT EXISTS `smelter` (
  `citizenid` varchar(50) NOT NULL,
  `paidSlots` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`paidSlots`)),
  `fuelData` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`fuelData`)),
  PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for procedure tmc_557fe3.sp_civVehicleData
DROP PROCEDURE IF EXISTS `sp_civVehicleData`;
DELIMITER //
CREATE PROCEDURE `sp_civVehicleData`(IN citizenid VARCHAR(10))
BEGIN
    SET @prepStmt = CONCAT(
        "SELECT `vin`, `model`, `type`, `props`, `garage`, `stored`, `status`, ",
        (CASE WHEN EXISTS (
            SELECT * FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = 'vehicles' AND COLUMN_NAME = 'seizeduntil')
        THEN
            'seizeduntil'
        ELSE
            'NULL as seizeduntil'
        END),
        " FROM `vehicles` WHERE `citizenid` = '",
        citizenid,
        "'");

    PREPARE stmt FROM @prepStmt;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
END//
DELIMITER ;

-- Dumping structure for table tmc_557fe3.stashes
DROP TABLE IF EXISTS `stashes`;
CREATE TABLE IF NOT EXISTS `stashes` (
  `stash` varchar(100) NOT NULL,
  `items` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  PRIMARY KEY (`stash`),
  CONSTRAINT `stashes_chk_1` CHECK (json_valid(`items`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.styles
DROP TABLE IF EXISTS `styles`;
CREATE TABLE IF NOT EXISTS `styles` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) NOT NULL,
  `name` varchar(100) DEFAULT 'Change Me',
  `style` text NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5459 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.tattoos
DROP TABLE IF EXISTS `tattoos`;
CREATE TABLE IF NOT EXISTS `tattoos` (
  `citizenid` varchar(15) NOT NULL,
  `tattoos` longtext DEFAULT NULL,
  PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.trap_houses
DROP TABLE IF EXISTS `trap_houses`;
CREATE TABLE IF NOT EXISTS `trap_houses` (
  `name` varchar(255) NOT NULL,
  `data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`data`)),
  PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_520_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.vehicles
DROP TABLE IF EXISTS `vehicles`;
CREATE TABLE IF NOT EXISTS `vehicles` (
  `vin` varchar(50) NOT NULL,
  `citizenid` varchar(50) DEFAULT NULL,
  `model` varchar(50) DEFAULT NULL,
  `type` varchar(45) DEFAULT NULL,
  `status` text DEFAULT NULL,
  `props` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `degradation` longtext DEFAULT NULL,
  `deformation` longtext DEFAULT NULL,
  `garage` varchar(50) DEFAULT NULL,
  `stored` varchar(50) DEFAULT 'stored',
  `job` varchar(50) DEFAULT NULL,
  `lastseized` date DEFAULT curdate(),
  `transferhistory` longtext DEFAULT NULL,
  `plate` varchar(250) GENERATED ALWAYS AS (json_unquote(json_extract(`props`,_utf8mb4'$.plate'))) VIRTUAL,
  `finance` longtext DEFAULT NULL,
  `canTransfer` int(11) DEFAULT 1,
  `seizeduntil` bigint(20) DEFAULT NULL,
  `seizedinvoice` varchar(50) DEFAULT NULL,
  `stolen` bit(1) DEFAULT b'0',
  PRIMARY KEY (`vin`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.vpnusers
DROP TABLE IF EXISTS `vpnusers`;
CREATE TABLE IF NOT EXISTS `vpnusers` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(45) NOT NULL,
  `username` varchar(255) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.warehouse_orders
DROP TABLE IF EXISTS `warehouse_orders`;
CREATE TABLE IF NOT EXISTS `warehouse_orders` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(50) NOT NULL,
  `business` varchar(50) NOT NULL,
  `order` longtext NOT NULL,
  `cost` longtext NOT NULL,
  `timeSubmitted` bigint(20) NOT NULL,
  `allowedDeliveryBusinesses` longtext DEFAULT NULL,
  `timeAccepted` bigint(20) DEFAULT NULL,
  `deliveryBusiness` varchar(50) DEFAULT NULL,
  `status` int(11) DEFAULT NULL,
  `timeDelivered` bigint(20) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.weaponrecords
DROP TABLE IF EXISTS `weaponrecords`;
CREATE TABLE IF NOT EXISTS `weaponrecords` (
  `serial` varchar(100) NOT NULL,
  `citizenid` varchar(10) NOT NULL,
  `weapon` varchar(100) NOT NULL,
  `store` varchar(100) DEFAULT NULL,
  `date` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`serial`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;

-- Data exporting was unselected.

-- Dumping structure for table tmc_557fe3.whitelist
DROP TABLE IF EXISTS `whitelist`;
CREATE TABLE IF NOT EXISTS `whitelist` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `forumid` int(11) NOT NULL,
  `steamid` varchar(20) NOT NULL DEFAULT '',
  `discordid` varchar(20) NOT NULL DEFAULT '',
  `license` varchar(50) NOT NULL DEFAULT '',
  `priority` tinyint(4) NOT NULL DEFAULT 0,
  `locked` tinyint(1) NOT NULL DEFAULT 0,
  `banned` tinyint(1) NOT NULL DEFAULT 0,
  `unban_time` timestamp NULL DEFAULT NULL,
  `ban_report` varchar(255) DEFAULT NULL,
  `ban_reason` varchar(255) DEFAULT NULL,
  `updated` tinyint(1) NOT NULL DEFAULT 0,
  `insert_time` timestamp NOT NULL DEFAULT current_timestamp(),
  `update_time` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `Ind_discordid` (`discordid`),
  KEY `Ind_forumid` (`forumid`),
  KEY `Ind_rdrlicense` (`license`),
  KEY `Ind_steamid` (`steamid`),
  KEY `priority` (`priority`),
  KEY `banned` (`banned`)
) ENGINE=InnoDB AUTO_INCREMENT=11074 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Data exporting was unselected.

/*!40103 SET TIME_ZONE=IFNULL(@OLD_TIME_ZONE, 'system') */;
/*!40101 SET SQL_MODE=IFNULL(@OLD_SQL_MODE, '') */;
/*!40014 SET FOREIGN_KEY_CHECKS=IFNULL(@OLD_FOREIGN_KEY_CHECKS, 1) */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40111 SET SQL_NOTES=IFNULL(@OLD_SQL_NOTES, 1) */;
