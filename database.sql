DROP DATABASE IF EXISTS vehicle_service_center;
CREATE DATABASE vehicle_service_center;
USE vehicle_service_center;

CREATE TABLE Customer (
    Customer_ID INT AUTO_INCREMENT PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Email VARCHAR(120) UNIQUE,
    House_No VARCHAR(30),
    Street VARCHAR(100),
    Area VARCHAR(100),
    City VARCHAR(60) NOT NULL,
    State VARCHAR(60) NOT NULL,
    PIN_Code VARCHAR(10) NOT NULL,
    Registration_Date DATE NOT NULL DEFAULT (CURRENT_DATE),
    Status VARCHAR(15) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_customer_status CHECK (Status IN ('Active', 'Inactive'))
);

CREATE TABLE Customer_Phone (
    Customer_ID INT NOT NULL,
    Phone_Number VARCHAR(15) NOT NULL,
    PRIMARY KEY (Customer_ID, Phone_Number),
    CONSTRAINT fk_cp_customer FOREIGN KEY (Customer_ID)
        REFERENCES Customer(Customer_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_phone_digits CHECK (Phone_Number REGEXP '^[0-9]{10,15}$')
);

CREATE TABLE Service_Center (
    Center_ID INT AUTO_INCREMENT PRIMARY KEY,
    Center_Name VARCHAR(120) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    Email VARCHAR(120) NOT NULL UNIQUE,
    Address VARCHAR(255) NOT NULL,
    City VARCHAR(60) NOT NULL,
    Operating_Hours VARCHAR(100) NOT NULL DEFAULT '08:00 AM - 07:00 PM',
    Status VARCHAR(25) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_center_status CHECK (Status IN ('Active', 'Under_Renovation', 'Closed'))
);

CREATE TABLE Service_Bay (
    Bay_ID INT AUTO_INCREMENT PRIMARY KEY,
    Center_ID INT NOT NULL,
    Bay_Number VARCHAR(20) NOT NULL,
    Bay_Type VARCHAR(40) NOT NULL,
    Availability_Status VARCHAR(25) NOT NULL DEFAULT 'Available',
    UNIQUE KEY uq_center_bay (Center_ID, Bay_Number),
    CONSTRAINT fk_sb_center FOREIGN KEY (Center_ID)
        REFERENCES Service_Center(Center_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_bay_type CHECK (Bay_Type IN ('Quick Lube', 'Engine Diagnostics', 'Alignment & Tyres', 'Heavy Repair', 'Washing & Detailing')),
    CONSTRAINT chk_bay_status CHECK (Availability_Status IN ('Available', 'Occupied', 'Under_Maintenance'))
);

CREATE TABLE Vehicle (
    Vehicle_ID INT AUTO_INCREMENT PRIMARY KEY,
    Customer_ID INT NOT NULL,
    Registration_Number VARCHAR(20) NOT NULL UNIQUE,
    VIN VARCHAR(17) NOT NULL UNIQUE,
    Make VARCHAR(50) NOT NULL,
    Model VARCHAR(50) NOT NULL,
    Model_Year SMALLINT NOT NULL,
    Fuel_Type VARCHAR(20) NOT NULL,
    Odometer_Reading INT NOT NULL DEFAULT 0,
    Status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_veh_customer FOREIGN KEY (Customer_ID)
        REFERENCES Customer(Customer_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_veh_vin_len CHECK (CHAR_LENGTH(VIN) = 17),
    CONSTRAINT chk_veh_year CHECK (Model_Year BETWEEN 1980 AND 2027),
    CONSTRAINT chk_veh_fuel CHECK (Fuel_Type IN ('Petrol', 'Diesel', 'Electric', 'Hybrid', 'CNG')),
    CONSTRAINT chk_veh_odo CHECK (Odometer_Reading >= 0)
);

CREATE TABLE Service (
    Service_ID INT AUTO_INCREMENT PRIMARY KEY,
    Service_Name VARCHAR(100) NOT NULL UNIQUE,
    Description TEXT,
    Standard_Price DECIMAL(10,2) NOT NULL,
    Estimated_Duration INT NOT NULL,
    Service_Category VARCHAR(60) NOT NULL,
    Status VARCHAR(15) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_srv_price CHECK (Standard_Price >= 0),
    CONSTRAINT chk_srv_dur CHECK (Estimated_Duration > 0),
    CONSTRAINT chk_srv_cat CHECK (Service_Category IN ('Routine Maintenance', 'Brake System', 'Engine & Transmission', 'Electrical & AC', 'Suspension & Steering')),
    CONSTRAINT chk_srv_status CHECK (Status IN ('Active', 'Discontinued'))
);

CREATE TABLE Service_Request (
    Request_ID INT AUTO_INCREMENT PRIMARY KEY,
    Customer_ID INT NOT NULL,
    Vehicle_ID INT NOT NULL,
    Center_ID INT NOT NULL,
    Bay_ID INT NULL,
    Request_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Preferred_Date DATE NOT NULL,
    Complaint TEXT,
    Job_Status VARCHAR(30) NOT NULL DEFAULT 'Requested',
    Odometer_At_Intake INT,
    Estimated_Cost DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Final_Cost DECIMAL(10,2) NULL,
    CONSTRAINT fk_sr_customer FOREIGN KEY (Customer_ID)
        REFERENCES Customer(Customer_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_sr_vehicle FOREIGN KEY (Vehicle_ID)
        REFERENCES Vehicle(Vehicle_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_sr_center FOREIGN KEY (Center_ID)
        REFERENCES Service_Center(Center_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_sr_bay FOREIGN KEY (Bay_ID)
        REFERENCES Service_Bay(Bay_ID) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT chk_sr_status CHECK (Job_Status IN ('Requested', 'Accepted', 'In_Service', 'Waiting_For_Parts', 'Completed', 'Cancelled')),
    CONSTRAINT chk_sr_odo CHECK (Odometer_At_Intake IS NULL OR Odometer_At_Intake >= 0),
    CONSTRAINT chk_sr_est CHECK (Estimated_Cost >= 0),
    CONSTRAINT chk_sr_final CHECK (Final_Cost IS NULL OR Final_Cost >= 0)
);

CREATE TABLE Job_Service (
    Job_Service_ID INT AUTO_INCREMENT PRIMARY KEY,
    Request_ID INT NOT NULL,
    Service_ID INT NOT NULL,
    Quantity INT NOT NULL DEFAULT 1,
    Agreed_Price DECIMAL(10,2) NOT NULL,
    Service_Status VARCHAR(25) NOT NULL DEFAULT 'Pending',
    Completed_DateTime DATETIME NULL,
    Service_Notes TEXT,
    Line_Total DECIMAL(10,2) GENERATED ALWAYS AS (Quantity * Agreed_Price) VIRTUAL,
    CONSTRAINT fk_js_request FOREIGN KEY (Request_ID)
        REFERENCES Service_Request(Request_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_js_service FOREIGN KEY (Service_ID)
        REFERENCES Service(Service_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_js_qty CHECK (Quantity > 0),
    CONSTRAINT chk_js_price CHECK (Agreed_Price >= 0),
    CONSTRAINT chk_js_status CHECK (Service_Status IN ('Pending', 'In_Progress', 'Completed', 'Cancelled'))
);

CREATE TABLE Mechanic (
    Mechanic_ID INT AUTO_INCREMENT PRIMARY KEY,
    Center_ID INT NOT NULL,
    Name VARCHAR(100) NOT NULL,
    Phone VARCHAR(20) NOT NULL UNIQUE,
    Skill_Level VARCHAR(30) NOT NULL,
    Specialization VARCHAR(100) NOT NULL,
    Joining_Date DATE NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Available',
    CONSTRAINT fk_mech_center FOREIGN KEY (Center_ID)
        REFERENCES Service_Center(Center_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_mech_skill CHECK (Skill_Level IN ('Apprentice', 'Junior Technician', 'Senior Technician', 'Master Specialist')),
    CONSTRAINT chk_mech_status CHECK (Status IN ('Available', 'Assigned', 'On_Leave', 'Inactive'))
);

CREATE TABLE Mechanic_Job_Service (
    Mechanic_ID INT NOT NULL,
    Job_Service_ID INT NOT NULL,
    Assignment_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Hours_Spent DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    Assignment_Notes VARCHAR(255),
    PRIMARY KEY (Mechanic_ID, Job_Service_ID),
    CONSTRAINT fk_mjs_mech FOREIGN KEY (Mechanic_ID)
        REFERENCES Mechanic(Mechanic_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_mjs_js FOREIGN KEY (Job_Service_ID)
        REFERENCES Job_Service(Job_Service_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_mjs_hours CHECK (Hours_Spent >= 0)
);

CREATE TABLE Spare_Part (
    Part_ID INT AUTO_INCREMENT PRIMARY KEY,
    Part_Name VARCHAR(100) NOT NULL,
    Part_Number VARCHAR(50) NOT NULL UNIQUE,
    Category VARCHAR(60) NOT NULL,
    Unit_Price DECIMAL(10,2) NOT NULL,
    Stock_Quantity INT NOT NULL DEFAULT 0,
    Reorder_Level INT NOT NULL DEFAULT 5,
    Status VARCHAR(20) NOT NULL DEFAULT 'Available',
    CONSTRAINT chk_sp_price CHECK (Unit_Price >= 0),
    CONSTRAINT chk_sp_stock CHECK (Stock_Quantity >= 0),
    CONSTRAINT chk_sp_reorder CHECK (Reorder_Level >= 0),
    CONSTRAINT chk_sp_status CHECK (Status IN ('Available', 'Low_Stock', 'Out_of_Stock', 'Discontinued'))
);

CREATE TABLE Part_Usage (
    Part_Usage_ID INT AUTO_INCREMENT PRIMARY KEY,
    Request_ID INT NOT NULL,
    Part_ID INT NOT NULL,
    Quantity_Used INT NOT NULL,
    Unit_Price DECIMAL(10,2) NOT NULL,
    Usage_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Usage_Status VARCHAR(20) NOT NULL DEFAULT 'Installed',
    Total_Part_Cost DECIMAL(10,2) GENERATED ALWAYS AS (Quantity_Used * Unit_Price) VIRTUAL,
    CONSTRAINT fk_pu_request FOREIGN KEY (Request_ID)
        REFERENCES Service_Request(Request_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_pu_part FOREIGN KEY (Part_ID)
        REFERENCES Spare_Part(Part_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_pu_qty CHECK (Quantity_Used > 0),
    CONSTRAINT chk_pu_price CHECK (Unit_Price >= 0)
);

CREATE TABLE Invoice (
    Invoice_ID INT AUTO_INCREMENT PRIMARY KEY,
    Request_ID INT NOT NULL UNIQUE,
    Invoice_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Labour_Amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Parts_Amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Tax_Amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Discount_Amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Total_Amount DECIMAL(10,2) GENERATED ALWAYS AS (Labour_Amount + Parts_Amount + Tax_Amount - Discount_Amount) VIRTUAL,
    Invoice_Status VARCHAR(25) NOT NULL DEFAULT 'Issued',
    CONSTRAINT fk_inv_request FOREIGN KEY (Request_ID)
        REFERENCES Service_Request(Request_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_inv_amounts CHECK (Labour_Amount >= 0 AND Parts_Amount >= 0 AND Tax_Amount >= 0 AND Discount_Amount >= 0),
    CONSTRAINT chk_inv_status CHECK (Invoice_Status IN ('Draft', 'Issued', 'Paid', 'Partially_Paid', 'Cancelled'))
);

CREATE TABLE Payment (
    Payment_ID INT AUTO_INCREMENT PRIMARY KEY,
    Invoice_ID INT NOT NULL,
    Payment_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Amount DECIMAL(10,2) NOT NULL,
    Payment_Method VARCHAR(30) NOT NULL,
    Payment_Status VARCHAR(25) NOT NULL DEFAULT 'Successful',
    Transaction_Reference VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT fk_pay_invoice FOREIGN KEY (Invoice_ID)
        REFERENCES Invoice(Invoice_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_pay_amount CHECK (Amount > 0),
    CONSTRAINT chk_pay_method CHECK (Payment_Method IN ('Cash', 'Card', 'UPI', 'Net Banking')),
    CONSTRAINT chk_pay_status CHECK (Payment_Status IN ('Pending', 'Successful', 'Failed', 'Refunded'))
);

CREATE INDEX idx_sr_status_date ON Service_Request(Job_Status, Preferred_Date);
CREATE INDEX idx_payment_inv_status ON Payment(Invoice_ID, Payment_Status);

CREATE VIEW vw_active_service_overview AS
SELECT sr.Request_ID,
       CONCAT(c.First_Name, ' ', c.Last_Name) AS Customer_Name,
       v.Registration_Number,
       sc.Center_Name,
       COALESCE(sb.Bay_Number, 'Unassigned') AS Bay_Number,
       sr.Preferred_Date,
       sr.Job_Status,
       sr.Estimated_Cost
FROM Service_Request sr
JOIN Customer c ON c.Customer_ID = sr.Customer_ID
JOIN Vehicle v ON v.Vehicle_ID = sr.Vehicle_ID
JOIN Service_Center sc ON sc.Center_ID = sr.Center_ID
LEFT JOIN Service_Bay sb ON sb.Bay_ID = sr.Bay_ID;

CREATE VIEW vw_invoice_summary AS
SELECT i.Invoice_ID,
       i.Request_ID,
       i.Total_Amount,
       COALESCE(SUM(CASE WHEN p.Payment_Status = 'Successful' THEN p.Amount ELSE 0 END), 0.00) AS Paid_Amount,
       (i.Total_Amount - COALESCE(SUM(CASE WHEN p.Payment_Status = 'Successful' THEN p.Amount ELSE 0 END), 0.00)) AS Balance_Due,
       i.Invoice_Status
FROM Invoice i
LEFT JOIN Payment p ON p.Invoice_ID = i.Invoice_ID
GROUP BY i.Invoice_ID, i.Request_ID, i.Total_Amount, i.Invoice_Status;

DELIMITER $$

CREATE TRIGGER trg_prevent_bay_double_booking
BEFORE UPDATE ON Service_Request
FOR EACH ROW
BEGIN
    DECLARE bay_occupied INT DEFAULT 0;
    IF NEW.Bay_ID IS NOT NULL AND NEW.Job_Status = 'In_Service' THEN
        SELECT COUNT(*) INTO bay_occupied
        FROM Service_Request
        WHERE Bay_ID = NEW.Bay_ID
          AND Job_Status = 'In_Service'
          AND Request_ID <> NEW.Request_ID;
        IF bay_occupied > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Conflict: Bay is currently occupied by another active vehicle.';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_before_part_usage_insert
BEFORE INSERT ON Part_Usage
FOR EACH ROW
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_status VARCHAR(20);

    SELECT Stock_Quantity, Unit_Price, Status
    INTO v_stock, v_price, v_status
    FROM Spare_Part WHERE Part_ID = NEW.Part_ID;

    IF v_status = 'Discontinued' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trigger Error: Cannot log usage for a Discontinued spare part.';
    END IF;
    IF v_stock < NEW.Quantity_Used THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trigger Error: Insufficient spare part stock.';
    END IF;
    IF NEW.Unit_Price IS NULL OR NEW.Unit_Price = 0 THEN
        SET NEW.Unit_Price = v_price;
    END IF;
END$$

CREATE TRIGGER trg_after_part_usage_insert
AFTER INSERT ON Part_Usage
FOR EACH ROW
BEGIN
    IF NEW.Usage_Status = 'Installed' THEN
        UPDATE Spare_Part
        SET Stock_Quantity = Stock_Quantity - NEW.Quantity_Used,
            Status = CASE
                WHEN (Stock_Quantity - NEW.Quantity_Used) = 0 THEN 'Out_of_Stock'
                WHEN (Stock_Quantity - NEW.Quantity_Used) <= Reorder_Level THEN 'Low_Stock'
                ELSE 'Available'
            END
        WHERE Part_ID = NEW.Part_ID;
    END IF;
END$$

CREATE FUNCTION fn_calculate_invoice_balance(p_invoice_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_bal DECIMAL(10,2);

    SELECT Total_Amount INTO v_total FROM Invoice WHERE Invoice_ID = p_invoice_id;
    IF v_total IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid Invoice_ID.';
    END IF;

    SELECT COALESCE(SUM(Amount), 0.00) INTO v_paid
    FROM Payment WHERE Invoice_ID = p_invoice_id AND Payment_Status = 'Successful';

    SET v_bal = v_total - v_paid;
    RETURN IF(v_bal < 0, 0.00, v_bal);
END$$

CREATE FUNCTION fn_get_vehicle_service_count(p_vehicle_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_cnt INT DEFAULT 0;

    SELECT COUNT(*) INTO v_exists FROM Vehicle WHERE Vehicle_ID = p_vehicle_id;
    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid Vehicle_ID.';
    END IF;

    SELECT COUNT(*) INTO v_cnt
    FROM Service_Request WHERE Vehicle_ID = p_vehicle_id AND Job_Status = 'Completed';
    RETURN v_cnt;
END$$

CREATE PROCEDURE sp_audit_low_stock_parts()
BEGIN
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_id INT;
    DECLARE v_num VARCHAR(50);
    DECLARE v_name VARCHAR(100);
    DECLARE v_stock INT;
    DECLARE v_reorder INT;
    DECLARE v_status VARCHAR(20);
    DECLARE v_new_status VARCHAR(20);
    DECLARE v_order_qty INT;

    DECLARE cur_parts CURSOR FOR
        SELECT Part_ID, Part_Number, Part_Name, Stock_Quantity, Reorder_Level, Status
        FROM Spare_Part WHERE Status <> 'Discontinued' ORDER BY Stock_Quantity ASC;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    DROP TEMPORARY TABLE IF EXISTS tmp_reorder_report;
    CREATE TEMPORARY TABLE tmp_reorder_report (
        Part_ID INT, Part_Number VARCHAR(50), Part_Name VARCHAR(100),
        Current_Stock INT, Reorder_Level INT, Updated_Status VARCHAR(20), Suggested_Reorder_Qty INT
    );

    OPEN cur_parts;
    read_loop: LOOP
        FETCH cur_parts INTO v_id, v_num, v_name, v_stock, v_reorder, v_status;
        IF v_done THEN LEAVE read_loop; END IF;

        SET v_new_status = CASE
            WHEN v_stock = 0 THEN 'Out_of_Stock'
            WHEN v_stock <= v_reorder THEN 'Low_Stock'
            ELSE 'Available'
        END;
        SET v_order_qty = IF(v_stock <= v_reorder, (v_reorder * 2) - v_stock, 0);

        UPDATE Spare_Part SET Status = v_new_status WHERE Part_ID = v_id;
        INSERT INTO tmp_reorder_report VALUES (v_id, v_num, v_name, v_stock, v_reorder, v_new_status, v_order_qty);
    END LOOP;
    CLOSE cur_parts;

    SELECT * FROM tmp_reorder_report;
END$$

CREATE PROCEDURE sp_generate_mechanic_workload_report(IN p_center_id INT)
BEGIN
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(100);
    DECLARE v_skill VARCHAR(30);
    DECLARE v_status VARCHAR(20);
    DECLARE v_jobs INT;
    DECLARE v_hours DECIMAL(7,2);
    DECLARE v_tag VARCHAR(25);

    DECLARE cur_mech CURSOR FOR
        SELECT Mechanic_ID, Name, Skill_Level, Status
        FROM Mechanic WHERE Center_ID = p_center_id AND Status <> 'Inactive' ORDER BY Mechanic_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    SELECT COUNT(*) INTO v_exists FROM Service_Center WHERE Center_ID = p_center_id;
    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid Center_ID.';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_mechanic_workload;
    CREATE TEMPORARY TABLE tmp_mechanic_workload (
        Mechanic_ID INT, Mechanic_Name VARCHAR(100), Skill_Level VARCHAR(30),
        Current_Status VARCHAR(20), Active_Jobs INT, Total_Hours_Logged DECIMAL(7,2), Workload_Classification VARCHAR(25)
    );

    OPEN cur_mech;
    mech_loop: LOOP
        FETCH cur_mech INTO v_id, v_name, v_skill, v_status;
        IF v_done THEN LEAVE mech_loop; END IF;

        SELECT COUNT(*), COALESCE(SUM(Hours_Spent), 0.00) INTO v_jobs, v_hours
        FROM Mechanic_Job_Service WHERE Mechanic_ID = v_id;

        SET v_tag = CASE
            WHEN v_hours = 0 THEN 'Idle / Ready'
            WHEN v_hours <= 5 THEN 'Optimal Load'
            ELSE 'High Workload'
        END;

        INSERT INTO tmp_mechanic_workload VALUES (v_id, v_name, v_skill, v_status, v_jobs, v_hours, v_tag);
    END LOOP;
    CLOSE cur_mech;

    SELECT * FROM tmp_mechanic_workload;
END$$

CREATE PROCEDURE sp_generate_service_invoice(
    IN p_request_id INT,
    IN p_discount_amount DECIMAL(10,2),
    OUT p_invoice_id INT,
    OUT p_final_total DECIMAL(10,2)
)
BEGIN
    DECLARE v_status VARCHAR(30);
    DECLARE v_labour DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_parts DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_tax DECIMAL(10,2) DEFAULT 0.00;

    IF p_discount_amount < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Discount cannot be negative.';
    END IF;

    SELECT Job_Status INTO v_status FROM Service_Request WHERE Request_ID = p_request_id;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Service Request does not exist.';
    END IF;
    IF v_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot invoice a Cancelled request.';
    END IF;

    SELECT COALESCE(SUM(Line_Total), 0.00) INTO v_labour
    FROM Job_Service WHERE Request_ID = p_request_id AND Service_Status <> 'Cancelled';

    SELECT COALESCE(SUM(Total_Part_Cost), 0.00) INTO v_parts
    FROM Part_Usage WHERE Request_ID = p_request_id AND Usage_Status = 'Installed';

    SET v_tax = ROUND((v_labour + v_parts) * 0.18, 2);
    SET p_final_total = v_labour + v_parts + v_tax - p_discount_amount;

    INSERT INTO Invoice (Request_ID, Labour_Amount, Parts_Amount, Tax_Amount, Discount_Amount, Invoice_Status)
    VALUES (p_request_id, v_labour, v_parts, v_tax, p_discount_amount, 'Issued');

    SET p_invoice_id = LAST_INSERT_ID();
    UPDATE Service_Request SET Final_Cost = p_final_total, Job_Status = 'Completed' WHERE Request_ID = p_request_id;
END$$

CREATE PROCEDURE sp_assign_mechanic_to_job(
    IN p_mechanic_id INT,
    IN p_job_service_id INT,
    IN p_notes VARCHAR(255),
    INOUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_mech_center INT;
    DECLARE v_mech_status VARCHAR(20);
    DECLARE v_job_center INT;
    DECLARE v_req_id INT;

    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SET p_status_message = 'FAILED: Mechanic already assigned to this Job Service.';
    END;

    START TRANSACTION;
    SELECT Center_ID, Status INTO v_mech_center, v_mech_status FROM Mechanic WHERE Mechanic_ID = p_mechanic_id;
    IF v_mech_center IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid Mechanic_ID.';
    END IF;
    IF v_mech_status IN ('On_Leave', 'Inactive') THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mechanic is On_Leave or Inactive.';
    END IF;

    SELECT js.Request_ID, sr.Center_ID INTO v_req_id, v_job_center
    FROM Job_Service js JOIN Service_Request sr ON sr.Request_ID = js.Request_ID
    WHERE js.Job_Service_ID = p_job_service_id;

    IF v_req_id IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid Job_Service_ID.';
    END IF;
    IF v_mech_center <> v_job_center THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mechanic and Service Request belong to different centers.';
    END IF;

    INSERT INTO Mechanic_Job_Service (Mechanic_ID, Job_Service_ID, Assignment_Notes)
    VALUES (p_mechanic_id, p_job_service_id, p_notes);

    UPDATE Mechanic SET Status = 'Assigned' WHERE Mechanic_ID = p_mechanic_id;
    UPDATE Job_Service SET Service_Status = 'In_Progress' WHERE Job_Service_ID = p_job_service_id;
    UPDATE Service_Request SET Job_Status = 'In_Service' WHERE Request_ID = v_req_id AND Job_Status = 'Requested';

    COMMIT;
    SET p_status_message = 'SUCCESS: Mechanic assigned.';
END$$

DELIMITER ;

INSERT INTO Customer (Customer_ID, First_Name, Last_Name, Email, House_No, Street, Area, City, State, PIN_Code) VALUES
(1, 'Aarav', 'Sharma', 'aarav@example.com', '12', 'Model Town', 'Sector 1', 'Chandigarh', 'Punjab', '160001'),
(2, 'Riya', 'Verma', 'riya@example.com', '8', 'Green Avenue', 'Phase 2', 'Mohali', 'Punjab', '160055');

INSERT INTO Customer_Phone VALUES (1, '9876543210'), (2, '9876543211');

INSERT INTO Service_Center (Center_ID, Center_Name, Phone, Email, Address, City) VALUES
(1, 'Prime Auto Care', '01721234567', 'center@example.com', 'Industrial Area Phase 1', 'Chandigarh');

INSERT INTO Service_Bay (Bay_ID, Center_ID, Bay_Number, Bay_Type) VALUES
(1, 1, 'B-01', 'Engine Diagnostics'),
(2, 1, 'B-02', 'Quick Lube');

INSERT INTO Vehicle (Vehicle_ID, Customer_ID, Registration_Number, VIN, Make, Model, Model_Year, Fuel_Type, Odometer_Reading) VALUES
(1, 1, 'CH01AB1234', '1HGCM82633A004352', 'Honda', 'City', 2021, 'Petrol', 32000),
(2, 2, 'PB65CD5678', '2HGFC2F59KH123456', 'Honda', 'Civic', 2020, 'Petrol', 41000);

INSERT INTO Service (Service_ID, Service_Name, Description, Standard_Price, Estimated_Duration, Service_Category) VALUES
(1, 'General Service', 'Periodic vehicle inspection and maintenance', 2500.00, 120, 'Routine Maintenance'),
(2, 'Brake Inspection', 'Inspection of brake pads and brake system', 800.00, 45, 'Brake System');

INSERT INTO Service_Request (Request_ID, Customer_ID, Vehicle_ID, Center_ID, Bay_ID, Preferred_Date, Complaint, Job_Status, Odometer_At_Intake, Estimated_Cost) VALUES
(1, 1, 1, 1, 1, '2026-11-20', 'Routine maintenance and brake noise', 'In_Service', 32000, 3300.00),
(2, 2, 2, 1, NULL, '2026-11-21', 'Periodic inspection', 'Requested', 41000, 2500.00);

INSERT INTO Job_Service (Job_Service_ID, Request_ID, Service_ID, Quantity, Agreed_Price, Service_Status) VALUES
(1, 1, 1, 1, 2400.00, 'In_Progress'),
(2, 1, 2, 1, 750.00, 'Pending'),
(3, 2, 1, 1, 2500.00, 'Pending');

INSERT INTO Mechanic (Mechanic_ID, Center_ID, Name, Phone, Skill_Level, Specialization, Joining_Date) VALUES
(1, 1, 'Raj Malhotra', '9811111111', 'Senior Technician', 'Engine Diagnostics', '2022-04-10'),
(2, 1, 'Karan Singh', '9822222222', 'Junior Technician', 'General Maintenance', '2023-06-15');

INSERT INTO Mechanic_Job_Service (Mechanic_ID, Job_Service_ID, Hours_Spent, Assignment_Notes) VALUES
(1, 1, 1.50, 'Initial diagnosis'),
(2, 1, 0.75, 'Assisted inspection');

INSERT INTO Spare_Part (Part_ID, Part_Name, Part_Number, Category, Unit_Price, Stock_Quantity, Reorder_Level) VALUES
(1, 'Oil Filter', 'OF-1001', 'Filters', 450.00, 25, 5),
(2, 'Brake Pad Set', 'BP-2001', 'Brakes', 1800.00, 12, 3);

INSERT INTO Part_Usage (Part_Usage_ID, Request_ID, Part_ID, Quantity_Used, Unit_Price, Usage_Status) VALUES
(1, 1, 1, 1, 450.00, 'Installed');

INSERT INTO Invoice (Invoice_ID, Request_ID, Labour_Amount, Parts_Amount, Tax_Amount, Discount_Amount, Invoice_Status) VALUES
(1, 1, 3150.00, 450.00, 180.00, 100.00, 'Issued');

INSERT INTO Payment (Payment_ID, Invoice_ID, Amount, Payment_Method, Payment_Status, Transaction_Reference) VALUES
(1, 1, 2000.00, 'UPI', 'Successful', 'TXN-DEMO-0001'),
(2, 1, 1680.00, 'Card', 'Pending', 'TXN-DEMO-0002');
