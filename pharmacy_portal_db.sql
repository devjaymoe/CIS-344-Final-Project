-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Nov 29, 2026 at 07:48 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `pharmacy_portal_db`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `ADDORUPDATEUSER` (IN `param_entryType` INT, IN `param_userName` VARCHAR(90), IN `param_userType` ENUM('patient','pharmacist'), IN `param_contactInfo` TEXT)   BEGIN
	DECLARE verify_userName VARCHAR(90);

	IF param_userType != 'patient' AND param_userType != 'pharmacist' THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Not valid user type.';
	END IF;

	SELECT userName INTO verify_userName
	FROM users
	WHERE userName = param_userName;

	IF verify_userName = param_userName THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'User name is not unique.';
	END IF;
	
CASE param_entryType
WHEN 1 THEN 
			INSERT INTO users (userName, userType, contactInfo)
			VALUES (param_userName, param_userType, param_contactInfo);
        		WHEN 2 THEN 
            		UPDATE users
			SET contactInfo = param_contactInfo
			WHERE userName = verify_userName;
        		ELSE 
            		SIGNAL SQLSTATE '45000'
       			SET MESSAGE_TEXT = 'Not valid entry type';
    	END CASE;

END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `processSale` (IN `param_prescriptionId` INT, IN `param_quantitySold` INT)   BEGIN
    DECLARE verify_medicationId INT;
    DECLARE verify_quantityAvailable INT;
    DECLARE verify_price DECIMAL(10,2);
    DECLARE saleAmount DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF param_quantitySold <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantity sold must be greater than zero.';
    END IF;

    SELECT medicationId INTO verify_medicationId
    FROM prescriptions
    WHERE prescriptionId = param_prescriptionId;

    IF verify_medicationId IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Prescription does not exist.';
    END IF;

    SELECT quantityAvailable INTO verify_quantityAvailable
    FROM inventory
    WHERE medicationId = verify_medicationId;
    
    IF verify_quantityAvailable IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Inventory record does not exist.';
    END IF;
    
    IF verify_quantityAvailable < param_quantitySold THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient inventory available.';
    END IF;

    SELECT medicationprice INTO verify_price
    FROM medications
    WHERE medicationId = verify_medicationId;

    SET saleAmount = param_quantitySold * verify_price;

    INSERT INTO sales
    (
        prescriptionId,
        quantitySold,
        saleAmount,
        saleDate
    )
    VALUES
    (
        param_prescriptionId,
        param_quantitySold,
        saleAmount,
        NOW()
    );

    UPDATE inventory
    SET quantityAvailable = quantityAvailable - param_quantitySold
    WHERE medicationId = verify_medicationId;

END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `inventory`
--

CREATE TABLE `inventory` (
  `inventoryId` int(11) NOT NULL,
  `medicationId` int(11) NOT NULL,
  `quantityAvailable` int(11) NOT NULL,
  `lastUpdated` date NOT NULL
) ;

--
-- Dumping data for table `inventory`
--

INSERT INTO `inventory` (`inventoryId`, `medicationId`, `quantityAvailable`, `lastUpdated`) VALUES
(1, 1, 4899, '2026-11-20'),
(2, 2, 1000, '2026-11-20'),
(3, 3, 2500, '2026-11-20');

--
-- Triggers `inventory`
--
DELIMITER $$
CREATE TRIGGER `nonneginventory` BEFORE UPDATE ON `inventory` FOR EACH ROW IF NEW.quantityAvailable < 0 THEN
	SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Inventory quantity cannot be negative.';
END IF
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Stand-in structure for view `medicationinventoryview`
-- (See below for the actual view)
--
CREATE TABLE `medicationinventoryview` (
`medicationId` int(11)
,`medicationName` varchar(90)
,`dosage` decimal(10,2)
,`manufacturer` varchar(90)
,`quantityAvailable` int(11)
);

-- --------------------------------------------------------

--
-- Table structure for table `medications`
--

CREATE TABLE `medications` (
  `medicationId` int(11) NOT NULL,
  `medicationName` varchar(90) NOT NULL,
  `dosage` decimal(10,2) NOT NULL,
  `manufacturer` varchar(90) NOT NULL,
  `medicationPrice` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `medications`
--

INSERT INTO `medications` (`medicationId`, `medicationName`, `dosage`, `manufacturer`, `medicationPrice`) VALUES
(1, 'Pain Pills', 0.50, 'pill corp', 15.50),
(2, 'Sleep Pills', 0.80, 'Sleep corp', 5.25),
(3, 'Placebo Pills', 1.00, 'Placebo Corp', 35.75);

-- --------------------------------------------------------

--
-- Stand-in structure for view `patientprescriptionsummaryview`
-- (See below for the actual view)
--
CREATE TABLE `patientprescriptionsummaryview` (
`userId` int(11)
,`userName` varchar(90)
,`medicationName` varchar(90)
,`prescribedDate` date
,`quantity` int(11)
,`refillCount` int(11)
);

-- --------------------------------------------------------

--
-- Table structure for table `prescriptions`
--

CREATE TABLE `prescriptions` (
  `prescriptionId` int(11) NOT NULL,
  `userId` int(11) NOT NULL,
  `medicationId` int(11) NOT NULL,
  `prescribedDate` date NOT NULL,
  `dosageInstructions` text NOT NULL,
  `quantity` int(11) NOT NULL,
  `refillCount` int(11) NOT NULL DEFAULT 0
) ;

--
-- Dumping data for table `prescriptions`
--

INSERT INTO `prescriptions` (`prescriptionId`, `userId`, `medicationId`, `prescribedDate`, `dosageInstructions`, `quantity`, `refillCount`) VALUES
(1, 1, 1, '2026-11-20', 'Take 2 every hour for 24 hours.', 1, 0),
(2, 2, 3, '2026-11-20', 'Take as many as you like.', 1, 1),
(3, 3, 2, '2026-11-20', 'Take 3 before bed.', 1, 3),
(4, 2, 1, '2026-11-20', 'When desired.', 5, 0),
(7, 2, 3, '2026-11-25', 'Whenever sleepy', 10, 0),
(9, 2, 3, '2026-11-25', 'When tired', 9, 0),
(10, 11, 1, '2026-11-29', 'Take when pain is felt', 25, 0);

-- --------------------------------------------------------

--
-- Table structure for table `sales`
--

CREATE TABLE `sales` (
  `saleId` int(11) NOT NULL,
  `prescriptionId` int(11) NOT NULL,
  `saleDate` date NOT NULL,
  `quantitySold` int(11) NOT NULL,
  `saleAmount` decimal(10,2) NOT NULL
) ;

--
-- Dumping data for table `sales`
--

INSERT INTO `sales` (`saleId`, `prescriptionId`, `saleDate`, `quantitySold`, `saleAmount`) VALUES
(1, 1, '2026-11-20', 1, 20.00),
(2, 2, '2026-11-20', 1, 3.50),
(3, 3, '2026-11-20', 1, 500.25),
(4, 1, '2026-11-20', 1, 15.50),
(5, 1, '2026-11-24', 4, 62.00),
(6, 1, '2026-11-27', 63, 976.50),
(7, 1, '2026-11-27', 10, 155.00),
(8, 1, '2026-11-27', 3, 46.50),
(9, 10, '2026-11-29', 25, 387.50);

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `userId` int(11) NOT NULL,
  `userName` varchar(90) NOT NULL,
  `contactInfo` text NOT NULL,
  `userType` enum('patient','pharmacist') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`userId`, `userName`, `contactInfo`, `userType`) VALUES
(1, 'Devin', '123-4567', 'pharmacist'),
(2, 'Chloe', '444-4444', 'patient'),
(3, 'Roxie', '333-3333', 'patient'),
(4, 'Paul', '789-4561', 'pharmacist'),
(5, 'debby', '888-8888', 'patient'),
(6, 'allan', '156-7984', 'pharmacist'),
(11, 'Dexter', 'dexter@email.com', 'patient');

-- --------------------------------------------------------

--
-- Structure for view `medicationinventoryview`
--
DROP TABLE IF EXISTS `medicationinventoryview`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `medicationinventoryview`  AS SELECT `meds`.`medicationId` AS `medicationId`, `meds`.`medicationName` AS `medicationName`, `meds`.`dosage` AS `dosage`, `meds`.`manufacturer` AS `manufacturer`, `inv`.`quantityAvailable` AS `quantityAvailable` FROM (`medications` `meds` join `inventory` `inv` on(`meds`.`medicationId` = `inv`.`medicationId`)) ORDER BY `meds`.`medicationPrice` DESC ;

-- --------------------------------------------------------

--
-- Structure for view `patientprescriptionsummaryview`
--
DROP TABLE IF EXISTS `patientprescriptionsummaryview`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `patientprescriptionsummaryview`  AS SELECT `u`.`userId` AS `userId`, `u`.`userName` AS `userName`, `m`.`medicationName` AS `medicationName`, `p`.`prescribedDate` AS `prescribedDate`, `p`.`quantity` AS `quantity`, `p`.`refillCount` AS `refillCount` FROM ((`prescriptions` `p` join `users` `u` on(`p`.`userId` = `u`.`userId`)) join `medications` `m` on(`p`.`medicationId` = `m`.`medicationId`)) ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `inventory`
--
ALTER TABLE `inventory`
  ADD PRIMARY KEY (`inventoryId`),
  ADD KEY `medicationId` (`medicationId`);

--
-- Indexes for table `medications`
--
ALTER TABLE `medications`
  ADD PRIMARY KEY (`medicationId`);

--
-- Indexes for table `prescriptions`
--
ALTER TABLE `prescriptions`
  ADD PRIMARY KEY (`prescriptionId`),
  ADD KEY `userId` (`userId`),
  ADD KEY `medicationId` (`medicationId`);

--
-- Indexes for table `sales`
--
ALTER TABLE `sales`
  ADD PRIMARY KEY (`saleId`),
  ADD KEY `prescriptionId` (`prescriptionId`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`userId`),
  ADD UNIQUE KEY `userName` (`userName`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `inventory`
--
ALTER TABLE `inventory`
  MODIFY `inventoryId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `medications`
--
ALTER TABLE `medications`
  MODIFY `medicationId` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `prescriptions`
--
ALTER TABLE `prescriptions`
  MODIFY `prescriptionId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `sales`
--
ALTER TABLE `sales`
  MODIFY `saleId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `userId` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `inventory`
--
ALTER TABLE `inventory`
  ADD CONSTRAINT `inventory_ibfk_1` FOREIGN KEY (`medicationId`) REFERENCES `medications` (`medicationId`);

--
-- Constraints for table `prescriptions`
--
ALTER TABLE `prescriptions`
  ADD CONSTRAINT `prescriptions_ibfk_1` FOREIGN KEY (`userId`) REFERENCES `users` (`userId`),
  ADD CONSTRAINT `prescriptions_ibfk_2` FOREIGN KEY (`medicationId`) REFERENCES `medications` (`medicationId`);

--
-- Constraints for table `sales`
--
ALTER TABLE `sales`
  ADD CONSTRAINT `sales_ibfk_1` FOREIGN KEY (`prescriptionId`) REFERENCES `prescriptions` (`prescriptionId`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
