<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Patient History — Student TODO | Pharmacy Portal 2.0</title>
</head>

<body>
    <header>
        <h1>Patient History — Student TODO</h1>
        <nav><a href="index.php">Home</a> | <a href="index.php?action=addPrescription">Add Prescription</a> | <a
                href="index.php?action=viewPrescription">View Prescriptions</a> | <a
                href="index.php?action=viewInventory">Inventory</a></nav>
    </header>
    <main>
        <form method="get" action="index.php"><input type="hidden" name="action" value="patientHistory">
            <label>Patient ID <input type="number" name="patient_id" min="1" required></label><button
                type="submit">Search</button>
        </form>
        <p>TODO: Controller validates patient_id, queries the database, and displays the patient's prescriptions.</p>
        <?php /* TODO: controller passes $history rows from getPatientPrescriptionHistory(). */ ?>
        <?php if (!empty($patientName)): ?>
            <h2>
                Prescription History for <?php echo htmlspecialchars($patientName) ?>
            </h2>
        <?php endif; ?>
        <table border="1" cellpadding="6">
            <thead>
                <tr>
                    <th>Medication Name</th>
                    <th>Prescribed Date</th>
                    <th>Quantity</th>
                    <th>Refill Count</th>
                </tr>
            </thead>
            <tbody>
                <?php foreach (($history ?? []) as $h): ?>
                    <tr>
                        <?php foreach (
                            [
                                'medicationName',
                                'prescribedDate',
                                'quantity',
                                'refillCount',
                            ] as $field
                        ): ?>
                            <td>
                                <?= htmlspecialchars((string) ($h[$field] ?? ''), ENT_QUOTES, 'UTF-8') ?>
                            </td>
                        <?php endforeach; ?>
                    </tr><?php endforeach; ?>
            </tbody>
        </table>
        <?php if (empty($history)): ?>
            <p>No history found.</p>
        <?php endif; ?>
    </main>
</body>

</html>