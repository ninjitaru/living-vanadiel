SET FOREIGN_KEY_CHECKS=0;
-- --------------------------------------
-- Table structure for adventurers
-- Characters the server plays by itself, see docs/living-adventurers/design.md
-- --------------------------------------
CREATE TABLE IF NOT EXISTS `adventurers` (
  `charid` int(10) unsigned NOT NULL,
  PRIMARY KEY (`charid`),
  CONSTRAINT `fk_adventurers_charid` FOREIGN KEY (`charid`) REFERENCES `chars` (`charid`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
