const express = require('express');
const mysql = require('mysql2/promise');

const app = express();
app.use(express.json());

const pool = mysql.createPool({
    host: 'localhost',
    user: 'root',
    password: 'your_mysql_password',
    database: 'vehicle_service_center',
    waitForConnections: true,
    connectionLimit: 10
});

app.get('/api/dashboard', async (req, res) => {
    try {
        const [[customers]] = await pool.query('SELECT COUNT(*) AS count FROM Customer');
        const [[vehicles]] = await pool.query('SELECT COUNT(*) AS count FROM Vehicle');
        const [[requests]] = await pool.query("SELECT COUNT(*) AS count FROM Service_Request WHERE Job_Status IN ('Requested','In_Service')");
        const [[lowStock]] = await pool.query("SELECT COUNT(*) AS count FROM Spare_Part WHERE Status IN ('Low_Stock','Out_of_Stock')");
        res.json({ customers: customers.count, vehicles: vehicles.count, activeRequests: requests.count, lowStockParts: lowStock.count });
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.get('/api/customers', async (req, res) => {
    try {
        const [rows] = await pool.query(`
            SELECT c.Customer_ID, CONCAT(c.First_Name, ' ', c.Last_Name) AS Name,
                   c.Email, c.City, c.State, c.Status,
                   GROUP_CONCAT(cp.Phone_Number SEPARATOR ', ') AS Phones
            FROM Customer c
            LEFT JOIN Customer_Phone cp ON c.Customer_ID = cp.Customer_ID
            GROUP BY c.Customer_ID ORDER BY c.Customer_ID DESC
        `);
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/customers', async (req, res) => {
    const { firstName, lastName, email, city, state, pin, phone } = req.body;
    const conn = await pool.getConnection();
    try {
        await conn.beginTransaction();
        const [result] = await conn.query(
            `INSERT INTO Customer (First_Name, Last_Name, Email, City, State, PIN_Code) VALUES (?, ?, ?, ?, ?, ?)`,
            [firstName, lastName, email || null, city, state, pin]
        );
        await conn.query('INSERT INTO Customer_Phone (Customer_ID, Phone_Number) VALUES (?, ?)', [result.insertId, phone]);
        await conn.commit();
        res.json({ message: 'Customer added successfully!', customerId: result.insertId });
    } catch (err) { await conn.rollback(); res.status(400).json({ error: err.message }); }
    finally { conn.release(); }
});

app.get('/api/requests', async (req, res) => {
    try {
        const [rows] = await pool.query(`
            SELECT sr.Request_ID, CONCAT(c.First_Name, ' ', c.Last_Name) AS Customer_Name,
                   v.Registration_Number, sc.Center_Name, COALESCE(sb.Bay_Number, 'Unassigned') AS Bay_Number,
                   sr.Preferred_Date, sr.Complaint, sr.Job_Status, sr.Estimated_Cost, sr.Final_Cost
            FROM Service_Request sr
            JOIN Customer c ON c.Customer_ID = sr.Customer_ID
            JOIN Vehicle v ON v.Vehicle_ID = sr.Vehicle_ID
            JOIN Service_Center sc ON sc.Center_ID = sr.Center_ID
            LEFT JOIN Service_Bay sb ON sb.Bay_ID = sr.Bay_ID
            ORDER BY sr.Request_ID DESC
        `);
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/requests/:id/invoice', async (req, res) => {
    try {
        await pool.query('CALL sp_generate_service_invoice(?, ?, @inv_id, @total)', [req.params.id, parseFloat(req.body.discount || 0)]);
        const [[result]] = await pool.query('SELECT @inv_id AS invoiceId, @total AS finalTotal');
        res.json({ message: 'Invoice generated!', ...result });
    } catch (err) { res.status(400).json({ error: err.message }); }
});

app.get('/api/parts', async (req, res) => {
    try {
        const [rows] = await pool.query('SELECT * FROM Spare_Part ORDER BY Part_ID');
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.post('/api/parts/use', async (req, res) => {
    const { requestId, partId, quantity } = req.body;
    try {
        await pool.query(
            `INSERT INTO Part_Usage (Request_ID, Part_ID, Quantity_Used, Unit_Price, Usage_Status) VALUES (?, ?, ?, 0, 'Installed')`,
            [requestId, partId, quantity]
        );
        res.json({ message: 'Part issued and stock updated by MySQL trigger!' });
    } catch (err) { res.status(400).json({ error: err.message }); }
});

app.get('/api/invoices', async (req, res) => {
    try {
        const [rows] = await pool.query(`
            SELECT Invoice_ID, Request_ID, Labour_Amount, Parts_Amount, Tax_Amount,
                   Discount_Amount, Total_Amount, fn_calculate_invoice_balance(Invoice_ID) AS Balance_Due, Invoice_Status
            FROM Invoice ORDER BY Invoice_ID DESC
        `);
        res.json(rows);
    } catch (err) { res.status(500).json({ error: err.message }); }
});

app.listen(3000, () => console.log('Server running at http://localhost:3000'));
