<?php

/**
 * CIS 344 — Pharmacy Portal 2.0 (STUDENT STARTER)
 * Database access layer. Complete the marked TODO methods.
 * Expected tables: Users, Medications, Prescriptions, Inventory, Sales.
 * Expected view: MedicationInventoryView.
 * Uses the schema from the project handout; no real patient information.
 */
class PharmacyDatabase
{
    private mysqli $connection;

    public function __construct()
    {
        // Set these environment variables, or replace the defaults locally.
        // Never commit real credentials to a public repository.
        $host = getenv('PHARMACY_DB_HOST') ?: 'localhost';
        $port = (int) (getenv('PHARMACY_DB_PORT') ?: 3306);
        $name = getenv('PHARMACY_DB_NAME') ?: 'pharmacy_portal_db';
        $user = getenv('PHARMACY_DB_USER') ?: 'root';
        $password = getenv('PHARMACY_DB_PASSWORD') ?: '';

        mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
        $this->connection = new mysqli($host, $user, $password, $name, $port);
        $this->connection->set_charset('utf8mb4');
    }

    /** WORKING EXAMPLE: retrieve prescriptions and medication names with a JOIN. */
    public function getAllPrescriptions(): array
    {
        $sql = 'SELECT p.prescriptionId, p.userId, p.medicationId,
                       m.medicationName, p.prescribedDate,
                       p.dosageInstructions, p.quantity, p.refillCount
                FROM Prescriptions AS p
                INNER JOIN Medications AS m ON m.medicationId = p.medicationId
                ORDER BY p.prescribedDate DESC';
        return $this->connection->query($sql)->fetch_all(MYSQLI_ASSOC);
    }

    /** WORKING EXAMPLE: look up a patient safely using a prepared statement. */
    public function findPatientByUsername(string $userName): ?array
    {
        $stmt = $this->connection->prepare(
            "SELECT userId, userName, contactInfo, userType
             FROM Users WHERE userName = ? AND userType = 'patient'"
        );
        $stmt->bind_param('s', $userName);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        $stmt->close();
        return $row ?: null;
    }

    /** STUDENT TASK 1: complete prescription creation. */
    public function addPrescription(
        string $patientUserName,
        int $medicationId,
        string $dosageInstructions,
        int $quantity
    ): int {
        // TODO: Validate positive quantity and valid medication ID.
        if (
            $patientUserName === '' || $medicationId < 1 || $quantity < 1
        ) {
            echo 'Medication or quantity not postive or null: ' . mysqli_error($this->connection);
        }

        // TODO: Use findPatientByUsername() to locate an existing patient.
        $patientRow = $this->findPatientByUsername($patientUserName);
        if (!$patientRow) {
            throw new RuntimeException("Patient '{$patientUserName}'was not found.");
        }

        // TODO: Check that the medication exists.
        $stmt = $this->connection->prepare(
            "SELECT medicationId
             FROM medications WHERE medicationId = ?"
        );
        $stmt->bind_param('i', $medicationId);
        $stmt->execute();
        $medicationRow = $stmt->get_result()->fetch_assoc();
        $stmt->close();
        if (!$medicationRow) {
            throw new RuntimeException("Medication id: '{$medicationId}' does not exist.");
        }

        // TODO: Insert using a prepared statement. Include prescribedDate
        //       (required by the original schema), e.g. NOW().
        $stmt = $this->connection->prepare(
            "INSERT INTO prescriptions 
            (
                userId,
                medicationId,
                prescribedDate,
                dosageInstructions,
                quantity
            )
            VALUES (?, ?, NOW(), ?, ?)"
        );
        $stmt->bind_param(
            'iisi',
            $patientRow['userId'],
            $medicationRow['medicationId'],
            $dosageInstructions,
            $quantity
        );
        $success = $stmt->execute();
        if (!$success) {
            $stmt->close();
            throw new RuntimeException("Failed to create prescription record for '{$patientUserName}' id: '{$medicationId}'." . $stmt->error);
        }
        $newPrescriptionId = $this->connection->insert_id;
        $stmt->close();

        // TODO: Return the new prescriptionId. Throw a helpful exception on failure.
        if ($newPrescriptionId <= 0) {
            throw new RuntimeException('No prescription Id returned.');
        }
        return $newPrescriptionId;
    }

    /** STUDENT TASK 2: add a user, validating the user type and duplicates. */
    public function addUser(string $userName, string $contactInfo, string $userType): int
    {
        // TODO: Allow only 'patient' or 'pharmacist'.
        if ($userType != "patient" & $userType != "pharmacist") {
            throw new RuntimeException("User must be either patient or pharmacist. User type entered: '{$userType}.'");
        }

        // TODO: Reject blank usernames and handle duplicate usernames.
        if ($userName === "") {
            throw new RuntimeException("User name cannot be blank.'");
        }

        $stmt = $this->connection->prepare(
            "SELECT userId
             FROM users WHERE userName = ?"
        );
        $stmt->bind_param('s', $userName);
        $stmt->execute();
        $verify_userName = $stmt->get_result()->fetch_assoc();
        $stmt->close();
        if ($verify_userName) {
            throw new RuntimeException("Username already exists: '{$userName}'.");
        }

        // TODO: Use a prepared INSERT and return the new userId.
        $stmt = $this->connection->prepare(
            "INSERT INTO users
            (
                userName,
                contactInfo,
                userType
            )
            VALUES (?, ?, ?)"
        );
        $stmt->bind_param('sss', $userName, $contactInfo, $userType);
        $success = $stmt->execute();
        if (!$success) {
            $stmt->close();
            throw new RuntimeException("Failed to create user record for '{$userName}'." . $stmt->error);
        }
        $newUserId = $this->connection->insert_id;
        $stmt->close();

        // TODO: Return the new userId. Throw a helpful exception on failure.
        if ($newUserId <= 0) {
            throw new RuntimeException('No user Id returned.');
        }
        return $newUserId;
    }

    /** STUDENT TASK 3: query the required database view. */
    public function medicationInventory(): array
    {
        // TODO: SELECT from MedicationInventoryView.
        $sql = 'SELECT * FROM medicationinventoryview';

        // TODO: Return an array of associative rows.
        return $this->connection->query($sql)->fetch_all(MYSQLI_ASSOC);
        // throw new LogicException('TODO: implement medicationInventory()');
    }

    /** STUDENT TASK 4: patient-specific prescription history using JOINs. */
    public function getPatientPrescriptionHistory(int $patientId): array
    {
        // TODO: Query prescriptions for this patient with medication details.
        $stmt = $this->connection->prepare(
            'SELECT *
            FROM patientprescriptionsummaryview AS p
            WHERE userId = ?
            ORDER BY p.prescribedDate DESC'
        );
        $stmt->bind_param('i', $patientId);
        $stmt->execute();
        $patientHistory = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        return $patientHistory;

        // TODO: Use a prepared statement and order newest first.
        // throw new LogicException('TODO: implement getPatientPrescriptionHistory()');
    }

    /** STUDENT TASK 5: low-stock report with a configurable threshold. */
    public function getLowStockMedications(int $threshold): array
    {
        // TODO: Validate threshold >= 0.
        if (!($threshold >= 0)) {
            throw new RuntimeException('Threshold must be >= 0.');
        }
        // TODO: Join Medications with Inventory and filter low stock.

        $stmt = $this->connection->prepare(
            'SELECT m.medicationName, m.manufacturer, m.medicationPrice, m.dosage,
                    i.quantityAvailable, i.lastUpdated
            FROM inventory AS i
            INNER JOIN medications AS m ON m.medicationId = i.medicationId
            WHERE i.quantityAvailable <= ?'
        );
        $stmt->bind_param('i', $threshold);
        $stmt->execute();
        $lowStockMedications = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
        $stmt->close();

        return $lowStockMedications;
        // throw new LogicException('TODO: implement getLowStockMedications()');
    }

    /** STUDENT TASK 6: call a transactional MySQL ProcessSale procedure. */
    public function processSale(int $prescriptionId, int $quantitySold): void
    {
        // TODO: Validate inputs and CALL ProcessSale(?, ?).
        if (($prescriptionId === false || $prescriptionId < 1) &&
            ($quantitySold === false || $quantitySold < 1)
        ) {
            throw new RuntimeException("Prescription ID and Quantity Sold must be a positive number.");
        }
        // The stored procedure must atomically record the sale and decrement
        // inventory; insufficient stock must leave both tables unchanged.
        $stmt = $this->connection->prepare(
            "CALL processSale(?, ?)"
        );
        $stmt->bind_param('ii', $prescriptionId, $quantitySold);
        $stmt->execute();
        $stmt->close();
        echo "<p>Sale created successfully.</p>";
        // throw new LogicException('TODO: implement processSale()');
    }
}
