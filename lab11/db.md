# Hospital Triage - Database Design

This document describes the database behind the Hospital Triage app. Patients submit an **injury type** and a **pain level** on the the User page. Staff review the list on the Admin page **raise or lower the necessary attention**, and **remove patients once they have been seen**

## 1. Database Schema (ERD)

![Database Schema](schema.png)

**How to read the diagram**

| Symbol | Meaning |
|:---:|---|
| `PK` | Primary key: uniquely identifies each row (the name is underlined) |
| `FK` | Foreign key: points to the primary key of another table |
| `──‖` | The **one** side of a relationship (exactly one) |
| `──○<` | The **many** side of a relationship (zero or more rows) |
| `(unique)` | The column cannot contain duplicate values |
| `(null)` / `int (null)` | The column is allowed to be empty |
| `(1-10)` | The value must be between 1 and 10 |

**How the diagram is arranged**

| Position | Tables | Role |
|---|---|---|
| Left column | `Patient`, `injury_types`, `priorities`, `rooms` | Reference tables that feed the main table |
| Centre | `triage_entries` | Main table: one row per submission |
| Right side | `attention_log`, `staff` | History of attention changes and who made them |

## 2. Entities Description 

| # | Entity | What it stores | Example row |
|:---:|---|---|---|
| 1 | **Patient** | The people who arrive at the emergency room | *Maya Chen, born 1998-04-12* |
| 2 | **triage_entries** | One submission from the User page: injury, pain level and current attention level. This is the main table. | *Entry 4: Heart, pain 9, attention 10, waiting* |
| 3 | **injury_types** | The fixed list of injury choices on the User page | *Head, Heart, Lung, Neck, Stomach, Bone or Muscle, Burn or Cut* |
| 4 | **priorities** | The four urgency bands and their colours | *Critical: attention 9–10, red* |
| 5 | **rooms** | Treatment rooms a patient can be assigned to | *Room T-02, trauma room, available* |
| 6 | **staff** | Hospital staff who use the Admin page | *Sam Rivera, nurse* |
| 7 | **attention_log** | A history of every time staff changed an entry's attention level | *Entry 1: 7 → 8 by Sam Rivera* |

## 3. Attributes Specfication

Legend: **PK** = primary key, **FK** foreign key, `NN` = not null, `UQ` = unique, `AI` = auto_increment

### 3.1 `Patient`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `patient_id` | `INT` | PK, AI | Unique patient number |
| `first_name` | `VARCHAR(50)` | NN | Given name |
| `last_name` | `VARCHAR(50)` | NN | Family name |
| `date_of_birth` | `DATE` | NN | Used to tell patients with the same name apart |
| `phone` | `VARCHAR(20)` | NULL allowed | Contact number |

### 3.2 `triage_entries`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `entry_id` | `INT` | PK, AI | The **Entry Number** shown on the Admin page |
| `patient_id` | `INT` | FK → `Patient.patient_id`, NN | Who submitted the entry |
| `injury_type_id` | `INT` | FK → `injury_types.injury_type_id`, NN | The injury the patient selected |
| `priority_id` | `INT` | FK → `priorities.priority_id`, NN | Urgency band, based on `necessary_attention` |
| `room_id` | `INT` | FK → `rooms.room_id`, **NULL allowed** | Room assigned later, empty while waiting |
| `pain_level` | `TINYINT` | NN, CHECK 1 to 10 | The pain rating the patient chose |
| `necessary_attention` | `TINYINT` | NN, CHECK 1 to 10 | How urgently staff should see the patient. Staff can change it. |
| `status` | `ENUM('waiting','in_treatment','removed')` | NN, default `'waiting'` | Where the patient is in the process |
| `submitted_at` | `DATETIME` | NN, default current time | When the patient submitted the form |
| `updated_at` | `DATETIME` | NN, updates automatically | Last change to this entry |

### 3.3 `injury_types`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `injury_type_id` | `INT` | PK, AI | Unique id |
| `name` | `VARCHAR(30)` | NN, UQ | Label shown on the button, such as "Heart" |
| `description` | `VARCHAR(100)` | NULL allowed | Short help text |

### 3.4 `priorities`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `priority_id` | `INT` | PK, AI | Unique id |
| `name` | `VARCHAR(20)` | NN, UQ | Low, Moderate, High or Critical |
| `min_attention` | `TINYINT` | NN | Lowest attention score in this band |
| `max_attention` | `TINYINT` | NN | Highest attention score in this band |
| `colour_hex` | `CHAR(7)` | NN | Badge colour from the design system, such as `#FEE2E2` |

### 3.5 `rooms`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `room_id` | `INT` | PK, AI | Unique id |
| `room_number` | `VARCHAR(10)` | NN, UQ | Door label, such as `T-02` |
| `room_type` | `ENUM('exam','trauma','observation')` | NN | What the room is used for |
| `is_available` | `BOOLEAN` | NN, default `TRUE` | Whether the room is free |

### 3.6 `staff`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `staff_id` | `INT` | PK, AI | Unique id |
| `full_name` | `VARCHAR(100)` | NN | Staff member's name |
| `role` | `ENUM('nurse','doctor','admin')` | NN | Job role |
| `username` | `VARCHAR(50)` | NN, UQ | Login name for the Admin page |

### 3.7 `attention_log`

| Attribute | Data type | Constraints | Description |
|---|---|---|---|
| `log_id` | `INT` | PK, AI | Unique id |
| `entry_id` | `INT` | FK → `triage_entries.entry_id`, NN | The entry that was changed |
| `staff_id` | `INT` | FK → `staff.staff_id`, NN | Who made the change |
| `old_value` | `TINYINT` | NN | Attention level before the change |
| `new_value` | `TINYINT` | NN | Attention level after the change |
| `changed_at` | `DATETIME` | NN, default current time | When the change happened |

## 4. Relationships 

| # | Parent (one) | Child (many) | Type | Foreign key | Meaning |
|:---:|---|---|:---:|---|---|
| 1 | `Patient` | `triage_entries` | 1 : N | `triage_entries.patient_id` | One patient can submit many entries over time. Each entry belongs to one patient. |
| 2 | `injury_types` | `triage_entries` | 1 : N | `triage_entries.injury_type_id` | Many entries can share the same injury type. |
| 3 | `priorities` | `triage_entries` | 1 : N | `triage_entries.priority_id` | Many entries fall in the same urgency band. |
| 4 | `rooms` | `triage_entries` | 0..1 : N | `triage_entries.room_id` | A room can be used by many entries over time. An entry has **no** room until one is assigned. |
| 5 | `triage_entries` | `attention_log` | 1 : N | `attention_log.entry_id` | One entry can be changed many times. |
| 6 | `staff` | `attention_log` | 1 : N | `attention_log.staff_id` | One staff member makes many changes. |

**Delete rules** 

| Foreign key | Rule | Why |
|---|---|---|
| `triage_entries.patient_id` | `ON DELETE RESTRICT` | A patient with entries cannot be deleted by mistake |
| `triage_entries.room_id` | `ON DELETE SET NULL` | If a room is retired, the entry simply has no room |
| `attention_log.entry_id` | `ON DELETE CASCADE` | History disappears only if the entry itself is deleted |

## 5. How the app uses the database

| App action | Page | SQL idea |
|---|:---:|---|
| Patient presses **Submit Entry** | User | `INSERT` a row into `triage_entries`. Attention starts equal to the pain level and the priority is found from `priorities`. |
| Staff presses **Load Data** | Admin | `SELECT` waiting entries, joined to `injury_types` and `priorities`, sorted by `necessary_attention` from highest to lowest |
| Staff presses **Increase / Decrease Necessary Attention** | Admin | `UPDATE` the entry's `necessary_attention` and `priority_id`, then `INSERT` a row into `attention_log` |
| Staff presses **Remove From Triage** | Admin | `UPDATE` the entry's `status` to `'removed'` |

## 6. Design decisions 

| Decision | Reason |
|---|---|
| **Separate `pain_level` and `necessary_attention`** | Pain is what the patient reports and never changes. Attention is staff's judgement and can be adjusted. Two columns keep both pieces of information. |
| **`injury_types` and `priorities` are lookup tables** | The list of injuries and the colour bands can change without editing the app code, and a typo like "Hart" cannot be stored. |
| **`status` instead of deleting a row** | "Remove From Triage" sets the status to `removed`. The patient's history is kept for records and reports. |
| **`room_id` can be `NULL`** | Patients wait before a room exists for them. |
| **`attention_log` table** | Gives staff accountability: every priority change shows who made it and when. |
| **`Patient` separate from `triage_entries`** | A returning patient is stored once, and each visit becomes a new entry (no repeated personal data). |
| **`priority_id` stored on the entry** | It makes the urgency colour fast to display. The app must update it whenever `necessary_attention` changes, as shown in the transaction above. |
| **Third normal form** | Each fact lives in exactly one table, so there are no repeated values to keep in sync. |
 