CREATE TABLE IF NOT EXISTS `sprtn_lifepaths` (
    `citizenid` varchar(50) NOT NULL,
    `life_path` enum('legal','illegal') NOT NULL,
    `selected_at` int unsigned NOT NULL,
    `next_change_at` int unsigned DEFAULT NULL,
    `changed_at` int unsigned DEFAULT NULL,
    `permanently_illegal` tinyint(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (`citizenid`),
    KEY `idx_life_path` (`life_path`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `sprtn_lifepath_history` (
    `id` bigint unsigned NOT NULL AUTO_INCREMENT,
    `citizenid` varchar(50) NOT NULL,
    `old_path` enum('legal','illegal') DEFAULT NULL,
    `new_path` enum('legal','illegal') DEFAULT NULL,
    `action` varchar(50) NOT NULL,
    `amount` int unsigned NOT NULL DEFAULT 0,
    `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_history_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

