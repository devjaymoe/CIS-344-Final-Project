# CIS-344-Final-Project
Pharmacy database

Create a valid patient and reject a duplicate username
1. Select add User
2. Input username
3. Input Contact information
4. Select role
5. Click create user

Add a valid prescription and reject an invalid patient or medication
1. Select add prescription
2. Enter PATIENT username
3. Enter a medication ID
4. Enter dosage instructions
5. Input numerical quantity

Display all prescriptions and one patient’s prescription history
1. Select view all prescriptions
2. Select/return Home
3. Select Patient History
4. Input Patient ID

Display inventory and low-stock results for a chosen threshold
1. Select Inventory
2. Return/select Home
3. Select Low Stock
4. Input a threshold

Process a successful sale and verify inventory decreases and sales increases
1. Select Process Sale
2. Input Prescription ID
3. Input Quantity Sold

Attempt a sale with insufficient inventory and verify neither sale or inventory changes
1. Select Process Sale
2. Input Prescription ID
3. Input Quantity Sold

Show that your trigger or constraint rejects an invalid inventory state.
1. Input SQL code to update inventory to a negative number
