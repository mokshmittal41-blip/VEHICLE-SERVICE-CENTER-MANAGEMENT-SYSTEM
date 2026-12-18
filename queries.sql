USE vehicle_service_center;

SHOW TABLES;
SELECT * FROM vw_active_service_overview;
SELECT * FROM vw_invoice_summary;

SELECT Invoice_ID, Total_Amount, fn_calculate_invoice_balance(Invoice_ID) AS Balance_Due, Invoice_Status
FROM Invoice;

SELECT Vehicle_ID, Registration_Number, fn_get_vehicle_service_count(Vehicle_ID) AS Completed_Visits
FROM Vehicle;

CALL sp_audit_low_stock_parts();
CALL sp_generate_mechanic_workload_report(1);

SET @msg = 'Start';
CALL sp_assign_mechanic_to_job(2, 2, 'Brake inspection', @msg);
SELECT @msg AS Assignment_Result;

CALL sp_generate_service_invoice(2, 150.00, @inv_id, @total);
SELECT @inv_id AS New_Invoice_ID, @total AS Final_Total;
