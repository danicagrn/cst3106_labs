
-- Patients sign in with their name + unique email 

DROP DATABASE IF EXISTS hospital_triage;   -- start fresh each time this script runs
CREATE DATABASE hospital_triage;
USE hospital_triage;

-- ---------- Lookup tables ----------
CREATE TABLE injury_types (
  injury_type_id INT AUTO_INCREMENT PRIMARY KEY,
  name           VARCHAR(30)  NOT NULL UNIQUE,
  description    VARCHAR(100)
);

CREATE TABLE priorities (
  priority_id   INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(20) NOT NULL UNIQUE,
  min_attention TINYINT     NOT NULL,
  max_attention TINYINT     NOT NULL,
  colour_hex    CHAR(7)     NOT NULL,
  avg_treatment_minutes TINYINT NOT NULL,
  CHECK (avg_treatment_minutes > 0),
  CHECK (min_attention BETWEEN 1 AND 10),
  CHECK (max_attention BETWEEN 1 AND 10),
  CHECK (min_attention <= max_attention)
);

CREATE TABLE rooms (
  room_id      INT AUTO_INCREMENT PRIMARY KEY,
  room_number  VARCHAR(10) NOT NULL UNIQUE,
  room_type    ENUM('exam','trauma','observation') NOT NULL,
  is_available BOOLEAN NOT NULL DEFAULT TRUE
);

-- ---------- Core tables ----------
CREATE TABLE Patient (
  patient_id    INT AUTO_INCREMENT PRIMARY KEY,
  first_name    VARCHAR(50) NOT NULL,
  last_name     VARCHAR(50) NOT NULL,
  email         VARCHAR(100) NOT NULL UNIQUE,   -- unique sign-in identifier
  date_of_birth DATE        NOT NULL,
  phone         VARCHAR(20)
);

CREATE TABLE staff (
  staff_id  INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(100) NOT NULL,
  role      ENUM('nurse','doctor','admin') NOT NULL,
  username  VARCHAR(50)  NOT NULL UNIQUE
);

CREATE TABLE triage_entries (
  entry_id            INT AUTO_INCREMENT PRIMARY KEY,
  patient_id          INT NOT NULL,
  injury_type_id      INT NOT NULL,
  priority_id         INT NOT NULL,
  room_id             INT NULL,
  pain_level          TINYINT NOT NULL,
  necessary_attention TINYINT NOT NULL,
  status              ENUM('waiting','in_treatment','removed') NOT NULL DEFAULT 'waiting',
  submitted_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CHECK (pain_level BETWEEN 1 AND 10),
  CHECK (necessary_attention BETWEEN 1 AND 10),
  FOREIGN KEY (patient_id)     REFERENCES Patient(patient_id)          ON DELETE RESTRICT,
  FOREIGN KEY (injury_type_id) REFERENCES injury_types(injury_type_id),
  FOREIGN KEY (priority_id)    REFERENCES priorities(priority_id),
  FOREIGN KEY (room_id)        REFERENCES rooms(room_id)               ON DELETE SET NULL
);

-- ---------- History table ----------
CREATE TABLE attention_log (
  log_id     INT AUTO_INCREMENT PRIMARY KEY,
  entry_id   INT NOT NULL,
  staff_id   INT NOT NULL,
  old_value  TINYINT NOT NULL,
  new_value  TINYINT NOT NULL,
  changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (entry_id) REFERENCES triage_entries(entry_id) ON DELETE CASCADE,
  FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
);

-- ---------- Starting data for the lookup tables ----------
INSERT INTO injury_types (name) VALUES
  ('Head'), ('Heart'), ('Lung'), ('Neck'),
  ('Stomach'), ('Bone or Muscle'), ('Burn or Cut');

INSERT INTO priorities (name, min_attention, max_attention, colour_hex, avg_treatment_minutes) VALUES
  ('Low',      1,  3, '#DCFCE7', 10),
  ('Moderate', 4,  6, '#FEF9C3', 15),
  ('High',     7,  8, '#FFEDD5', 20),
  ('Critical', 9, 10, '#FEE2E2', 30);

INSERT INTO rooms (room_number, room_type) VALUES
  ('E-01', 'exam'), ('E-02', 'exam'),
  ('T-01', 'trauma'), ('O-01', 'observation');


-- Sample data 

INSERT INTO Patient (first_name, last_name, email, date_of_birth, phone) VALUES
  ('Maya',   'Chen',     'maya.chen@example.com',     '1998-04-12', '613-555-0101'),
  ('Liam',   'Patel',    'liam.patel@example.com',    '1985-09-30', '613-555-0102'),
  ('Sofia',  'Rossi',    'sofia.rossi@example.com',   '2001-01-17', NULL),
  ('Noah',   'Tremblay', 'noah.tremblay@example.com', '1962-07-08', '613-555-0104'),
  ('Ava',    'Nguyen',   'ava.nguyen@example.com',    '1993-11-25', '613-555-0105');

INSERT INTO staff (full_name, role, username) VALUES
  ('Sam Rivera',  'nurse',  'srivera'),
  ('Priya Shah',  'doctor', 'pshah'),
  ('Alex Morgan', 'admin',  'amorgan');

-- injury_type_id: 1 Head, 2 Heart, 3 Lung, 4 Neck, 5 Stomach, 6 Bone or Muscle, 7 Burn or Cut
-- priority_id:    1 Low,  2 Moderate, 3 High, 4 Critical
INSERT INTO triage_entries
  (patient_id, injury_type_id, priority_id, room_id, pain_level, necessary_attention, status, submitted_at)
VALUES
  (1, 1, 3, NULL, 7,  8, 'waiting',      '2026-11-22 08:05:00'),
  (2, 7, 1, NULL, 3,  3, 'waiting',      '2026-11-22 08:20:00'),
  (3, 6, 2, NULL, 6,  5, 'waiting',      '2026-11-22 08:40:00'),
  (4, 2, 4, 3,    9, 10, 'in_treatment', '2026-11-22 08:50:00'),
  (5, 5, 2, NULL, 5,  6, 'waiting',      '2026-11-22 09:10:00');

UPDATE rooms SET is_available = FALSE WHERE room_id = 3;

INSERT INTO attention_log (entry_id, staff_id, old_value, new_value) VALUES
  (1, 1, 7, 8),
  (4, 2, 9, 10);

-- Quick check
SELECT * FROM Patient;