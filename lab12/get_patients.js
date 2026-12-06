// get_patients.js
// Uses the Hospital Triage database designed in Lab 11 (see schema.sql).
//
// Start with:  node get_patients.js
// Then visit:  http://localhost:3000/patients
//
// Endpoints
//   GET  /patients  -> full list of patients (what administrators see)
//   POST /signin    -> a patient signs in with their name + unique email and
//                      gets an approximate wait time (Assignment #3)
//   GET  /triage    -> the waiting list, highest attention first (bonus)

require('dotenv').config();              // loads DB_* values from the .env file
const express = require('express');
const mysql = require('mysql2/promise'); // promise version of the MySQL driver

const app = express();
const port = process.env.PORT || 3000;

app.use(express.json());                 // lets us read JSON sent in a request body

// A pool keeps a few connections open and reuses them for each request
const pool = mysql.createPool({
  host:     process.env.DB_HOST     || '127.0.0.1',
  port:     process.env.DB_PORT     || 3306,
  user:     process.env.DB_USER     || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME     || 'hospital_triage',
  waitForConnections: true,
  connectionLimit: 10,
  dateStrings: true                      // return dates as plain text, e.g. "1998-04-12"
});

// GET /patients  ->  list all patients 
app.get('/patients', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM Patient');
    res.json(rows);
  } catch (err) {
    console.error('Database error:', err.message);
    res.status(500).send('Server error');
  }
});

// POST /signin  ->  patient signs in with name + unique identifier (email)
// Body: { "name": "Maya Chen", "email": "maya.chen@example.com" }
//
// Approximate wait = treatment time of every WAITING patient ranked ahead of
// this one (higher necessary_attention first, then earlier arrival).
// It is calculated on every request, so it shrinks as patients are treated.
app.post('/signin', async (req, res) => {
  const { name, email } = req.body || {};
  if (!name || !email) {
    return res.status(400).json({ error: 'Please provide both name and email.' });
  }

  try {
    // Find the patient: the email must match AND the full name must match
    const [patients] = await pool.query(
      `SELECT patient_id, first_name, last_name
         FROM Patient
        WHERE email = ?
          AND LOWER(CONCAT(first_name, ' ', last_name)) = LOWER(?)`,
      [email.trim(), name.trim()]
    );
    if (patients.length === 0) {
      return res.status(401).json({ error: 'No patient found with that name and email.' });
    }
    const patient = patients[0];

    // Find their current entry (still waiting, or being treated)
    const [entries] = await pool.query(
      `SELECT entry_id, status, necessary_attention, submitted_at
         FROM triage_entries
        WHERE patient_id = ? AND status IN ('waiting', 'in_treatment')
        ORDER BY submitted_at DESC
        LIMIT 1`,
      [patient.patient_id]
    );
    const who = `${patient.first_name} ${patient.last_name}`;
    if (entries.length === 0) {
      return res.json({ patient: who, status: 'not_waiting',
                        message: 'You are not currently on the waiting list.' });
    }
    const entry = entries[0];
    if (entry.status === 'in_treatment') {
      return res.json({ patient: who, status: 'in_treatment', approx_wait_minutes: 0,
                        message: 'You are being treated now.' });
    }

    // Add up the treatment time of everyone waiting ahead of this patient
    const [ahead] = await pool.query(
      `SELECT COUNT(*) AS patients_ahead,
              COALESCE(SUM(pr.avg_treatment_minutes), 0) AS approx_wait_minutes
         FROM triage_entries t
         JOIN priorities pr ON pr.priority_id = t.priority_id
        WHERE t.status = 'waiting'
          AND t.entry_id <> ?
          AND (t.necessary_attention > ?
               OR (t.necessary_attention = ? AND t.submitted_at < ?))`,
      [entry.entry_id, entry.necessary_attention, entry.necessary_attention, entry.submitted_at]
    );

    res.json({
      patient: who,
      status: 'waiting',
      patients_ahead: Number(ahead[0].patients_ahead),
      approx_wait_minutes: Number(ahead[0].approx_wait_minutes)
    });
  } catch (err) {
    console.error('Database error:', err.message);
    res.status(500).send('Server error');
  }
});

// GET /triage  ->  the waiting list the Admin page needs
app.get('/triage', async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT  e.entry_id,
              CONCAT(p.first_name, ' ', p.last_name) AS patient,
              i.name AS injury_type,
              e.pain_level,
              e.necessary_attention,
              pr.name AS priority,
              e.status
      FROM    triage_entries e
      JOIN    Patient       p  ON p.patient_id      = e.patient_id
      JOIN    injury_types  i  ON i.injury_type_id  = e.injury_type_id
      JOIN    priorities    pr ON pr.priority_id    = e.priority_id
      WHERE   e.status = 'waiting'
      ORDER BY e.necessary_attention DESC, e.submitted_at ASC`);
    res.json(rows);
  } catch (err) {
    console.error('Database error:', err.message);
    res.status(500).send('Server error');
  }
});

app.listen(port, () => {
  console.log(`Server running on port ${port}`);
});