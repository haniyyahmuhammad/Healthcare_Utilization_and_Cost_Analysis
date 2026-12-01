
-- ============================================================================
-- 6.3: Clinical Procedures & Cost Analysis
-- ============================================================================
--Database: PostgreSQL
-- Total Validated Records: 289,843
-- ============================================================================


-- ============================================================================
-- 1. RAW TABLE CREATION
-- ============================================================================

CREATE TABLE procedures_raw (
    start_date          TIMESTAMPTZ,
    end_date            TIMESTAMPTZ,
    patient             VARCHAR(50),
    encounter           VARCHAR(50),
    system              VARCHAR(100),
    code                VARCHAR(50),
    description         TEXT,
    base_cost           NUMERIC(12, 2),
    reason_code         VARCHAR(50),
    reasondescription   TEXT
);


-- ============================================================================
-- 2. DUPLICATE RECORD VALIDATION
-- ============================================================================
-- Result: No duplicate records identified.
-- Decision: Retain all records.

SELECT
    start_date,
    end_date,
    patient,
    encounter,
    system,
    code,
    description,
    base_cost,
    reason_code,
    reasondescription,
    COUNT(*) AS occurrences
FROM procedures_raw
GROUP BY
    start_date,
    end_date,
    patient,
    encounter,
    system,
    code,
    description,
    base_cost,
    reason_code,
    reasondescription
HAVING COUNT(*) > 1;


-- ============================================================================
-- 3. MISSING VALUE VALIDATION
-- ============================================================================

-- 3.1 Missing Values Across All Columns
-- ----------------------------------------------------------------------------
--
-- Results:
--   Missing core field values: 0
--   Missing reason codes: 156,377
--   Missing reason descriptions: 156,377

SELECT
    COUNT(*) FILTER (
        WHERE start_date IS NULL
    ) AS missing_start_dates,

    COUNT(*) FILTER (
        WHERE end_date IS NULL
    ) AS missing_end_dates,

    COUNT(*) FILTER (
        WHERE patient IS NULL
    ) AS missing_patient,

    COUNT(*) FILTER (
        WHERE encounter IS NULL
    ) AS missing_encounter,

    COUNT(*) FILTER (
        WHERE system IS NULL
    ) AS missing_system,

    COUNT(*) FILTER (
        WHERE code IS NULL
    ) AS missing_code,

    COUNT(*) FILTER (
        WHERE description IS NULL
    ) AS missing_description,

    COUNT(*) FILTER (
        WHERE base_cost IS NULL
    ) AS missing_base_cost,

    COUNT(*) FILTER (
        WHERE reason_code IS NULL
    ) AS missing_reason_code,

    COUNT(*) FILTER (
        WHERE reasondescription IS NULL
    ) AS missing_reason_description

FROM procedures_raw;


-- 3.2 Missing Reason Code and Description Consistency
-- ----------------------------------------------------------------------------
-- Objective: Determine whether missing reason codes and descriptions
-- occur together or independently.
--
-- Results:
--   Missing reason code only: 0
--   Missing reason description only: 0
--   Both fields missing: 156,377
--
-- Decision: Preserve NULL values because missing reason information
-- does not necessarily invalidate a procedure record.

SELECT
    COUNT(*) FILTER (
        WHERE reason_code IS NULL
          AND reasondescription IS NOT NULL
    ) AS missing_reason_code,

    COUNT(*) FILTER (
        WHERE reasondescription IS NULL
          AND reason_code IS NOT NULL
    ) AS missing_reason_description,

    COUNT(*) FILTER (
        WHERE reason_code IS NULL
          AND reasondescription IS NULL
    ) AS missing_reason_code_and_description

FROM procedures_raw;


-- ============================================================================
-- 4. PATIENT REFERENCE VALIDATION
-- ============================================================================

-- 4.1 Unmatched Patient Records
-- ----------------------------------------------------------------------------
-- Objective: Identify procedure records referencing patient IDs
-- that do not exist in the cleaned patients table.
-- Result: 322 unmatched procedure records.

SELECT
    COUNT(*) AS unmatched_patient_records
FROM procedures_raw p
LEFT JOIN patients i
    ON p.patient = i.id
WHERE i.id IS NULL;


-- 4.2 Distinct Unmatched Patient IDs
-- ----------------------------------------------------------------------------
-- Objective: Determine the number of distinct unmatched patient IDs.
-- Result: 45 distinct unmatched patient IDs.
--
-- Decision: Retain procedure records and assign patient match status
-- flags to support appropriate filtering during subsequent analysis.

SELECT
    COUNT(DISTINCT p.patient) AS unique_unmatched_patients
FROM procedures_raw p
LEFT JOIN patients i
    ON p.patient = i.id
WHERE i.id IS NULL;


-- ============================================================================
-- 5. ENCOUNTER REFERENCE VALIDATION
-- ============================================================================

-- 5.1 Unmatched Encounter Records
-- ----------------------------------------------------------------------------
-- Objective: Identify procedure records referencing encounters
-- that do not exist in the cleaned encounters table.
-- Result: 457 unmatched procedure records.

SELECT
    COUNT(*) AS unmatched_encounter_records
FROM procedures_raw p
LEFT JOIN encounters e
    ON p.encounter = e.id
WHERE e.id IS NULL;


-- 5.2 Distinct Unmatched Encounter IDs
-- ----------------------------------------------------------------------------
-- Objective: Determine the number of distinct unmatched encounter IDs.
-- Result: 157 distinct unmatched encounter IDs.

SELECT
    COUNT(DISTINCT p.encounter) AS unique_unmatched_encounters
FROM procedures_raw p
LEFT JOIN encounters e
    ON p.encounter = e.id
WHERE e.id IS NULL;


-- 5.3 Encounter References Absent From Raw Data
-- ----------------------------------------------------------------------------
-- Objective: Determine whether unmatched encounter references were
-- absent from the original encounter dataset.
--
-- Results:
--   Procedure records referencing encounters absent from raw data: 204
--   Procedure records referencing excluded encounters: 253

SELECT
    COUNT(*) AS unmatched_encounter_records_in_raw
FROM procedures_raw p
LEFT JOIN encounters_raw e
    ON p.encounter = e.id
WHERE e.id IS NULL;


-- 5.4 Encounters Excluded During Data Cleaning
-- ----------------------------------------------------------------------------
-- Objective: Identify encounters present in the raw encounters table
-- but absent from the cleaned encounters table.
--
-- Results:
--   Distinct excluded encounters: 62
--   Distinct associated patient IDs: 3

SELECT
    COUNT(DISTINCT p.encounter) AS excluded_encounters,
    COUNT(DISTINCT r.patient) AS unique_patients
FROM procedures_raw p
INNER JOIN encounters_raw r
    ON p.encounter = r.id
LEFT JOIN encounters e
    ON p.encounter = e.id
WHERE e.id IS NULL;


-- 5.5 Identify Patients Associated With Excluded Encounters
-- ----------------------------------------------------------------------------
-- Objective: Retrieve the distinct patient IDs associated with
-- encounters excluded during encounter data cleaning.

SELECT DISTINCT
    r.patient AS unique_patients
FROM procedures_raw p
INNER JOIN encounters_raw r
    ON p.encounter = r.id
LEFT JOIN encounters e
    ON p.encounter = e.id
WHERE e.id IS NULL;


-- 5.6 Validate Patient References for Excluded Encounters
-- ----------------------------------------------------------------------------
-- Objective: Determine whether the patients associated with excluded
-- encounters are absent from the cleaned patients table.
--
-- Result: All 3 associated patient IDs are absent.
--
-- Interpretation: This finding supports the explanation that these
-- encounters were excluded due to unmatched patient references.
--
-- Decision: Preserve procedure records and assign encounter match
-- status flags rather than removing unmatched records.

SELECT
    COUNT(DISTINCT r.patient) AS unique_patients
FROM procedures_raw p
INNER JOIN encounters_raw r
    ON p.encounter = r.id
LEFT JOIN patients i
    ON r.patient = i.id
LEFT JOIN encounters e
    ON p.encounter = e.id
WHERE e.id IS NULL
  AND i.id IS NULL;


-- ============================================================================
-- 6. TIMESTAMP AND DURATION VALIDATION
-- ============================================================================

-- 6.1 Procedure Duration Validation
-- ----------------------------------------------------------------------------
-- Objective: Identify positive, zero, and negative recorded durations.
--
-- Results:
--   Positive durations: 289,820
--   Zero durations: 23
--   Negative durations: 0

SELECT
    COUNT(*) FILTER (
        WHERE end_date > start_date
    ) AS positive_duration,

    COUNT(*) FILTER (
        WHERE end_date = start_date
    ) AS zero_duration,

    COUNT(*) FILTER (
        WHERE end_date < start_date
    ) AS negative_duration

FROM procedures_raw;


-- 6.2 Investigation of Zero-Duration Procedures
-- ----------------------------------------------------------------------------
-- Objective: Identify procedure types associated with zero-duration
-- records and assess their financial relevance.
--
-- Results:
--   Combined chemotherapy and radiation therapy:
--       Records: 16
--       Average base cost: $11,476.26
--
--   Operative procedure planned:
--       Records: 7
--       Average base cost: $431.40
--
-- Decision:
--   Retain these records because they contain valuable clinical
--   and financial information.
--
-- Analytical Limitation:
--   Exclude zero-duration records from analyses requiring meaningful
--   elapsed procedure time, such as duration-based facility efficiency
--   assessments. Identical timestamps may reflect documentation or
--   synthetic data limitations rather than actual procedure duration.

SELECT
    description,
    COUNT(*) AS record_count,
    ROUND(AVG(base_cost), 2) AS avg_base_cost
FROM procedures_raw
WHERE end_date = start_date
GROUP BY description
ORDER BY record_count DESC;


-- ============================================================================
-- 7. COST VALIDATION
-- ============================================================================
-- Objective: Identify invalid financial values and establish
-- the observed range of recorded procedure costs.
--
-- Results:
--   Negative costs: 0
--   Zero costs: 0
--   Positive costs: 289,843
--   Minimum base cost: $0.32
--   Maximum base cost: $101,977.82
--
-- Decision: Retain all original cost values.
-- High-cost procedures will be investigated during cost analysis.

SELECT
    COUNT(*) FILTER (
        WHERE base_cost < 0
    ) AS negative_costs,

    COUNT(*) FILTER (
        WHERE base_cost = 0
    ) AS zero_costs,

    COUNT(*) FILTER (
        WHERE base_cost > 0
    ) AS positive_cost,

    MIN(base_cost) AS min_cost,
    MAX(base_cost) AS max_cost

FROM procedures_raw;


-- ============================================================================
-- 8. CLINICAL CODE CONSISTENCY VALIDATION
-- ============================================================================

-- 8.1 Procedure Code Consistency
-- ----------------------------------------------------------------------------
-- Objective: Identify procedure codes associated with multiple
-- descriptions within the same coding system.
--
-- Grouping by system and code prevents codes from different
-- clinical coding systems from being incorrectly combined.
--
-- Result: No inconsistencies identified.

SELECT
    system,
    code,
    COUNT(DISTINCT description) AS unique_descriptions
FROM procedures_raw
GROUP BY
    system,
    code
HAVING COUNT(DISTINCT description) > 1;


-- 8.2 Reason Code Consistency
-- ----------------------------------------------------------------------------
-- Objective: Identify non-NULL reason codes associated with
-- multiple distinct reason descriptions.
--
-- Result: No inconsistencies identified.
-- Decision: No description standardization required based on these checks.

SELECT
    reason_code,
    COUNT(DISTINCT reasondescription) AS unique_descriptions
FROM procedures_raw
WHERE reason_code IS NOT NULL
GROUP BY reason_code
HAVING COUNT(DISTINCT reasondescription) > 1;


-- ============================================================================
-- 9. CLEANED PROCEDURES TABLE CREATION
-- ============================================================================
-- Objective: Create an analysis-ready procedures table while
-- preserving all original procedure records and values.
--
-- Added Columns:
--   patient_match_status
--   encounter_match_status
--
-- Methodology:
--   CASE WHEN EXISTS is used to validate reference existence
--   without introducing duplicate records through joins.
--
-- Analytical Rationale:
--   Unmatched records may still contain valuable information for
--   procedure-level frequency and cost analyses. Match status flags
--   allow appropriate filtering for patient-level and encounter-level
--   analyses.
--
-- Limitation:
--   These flags independently validate reference existence.
--   They do not establish whether a matched encounter belongs
--   to the same patient identified in the procedure record.

CREATE TABLE procedures AS
SELECT
    p.*,

    CASE
        WHEN EXISTS (
            SELECT 1
            FROM patients i
            WHERE i.id = p.patient
        ) THEN 'matched'
        ELSE 'unmatched'
    END AS patient_match_status,

    CASE
        WHEN EXISTS (
            SELECT 1
            FROM encounters e
            WHERE e.id = p.encounter
        ) THEN 'matched'
        ELSE 'unmatched'
    END AS encounter_match_status

FROM procedures_raw p;


-- ============================================================================
-- 10. CLEANED TABLE AND MATCH STATUS VALIDATION
-- ============================================================================
-- Objective: Confirm that all original procedure records were
-- preserved and match status flags were correctly assigned.
--
-- Validated Results:
--   Total procedure records:       289,843
--   Matched patient records:       289,521
--   Unmatched patient records:         322
--   Matched encounter records:     289,386
--   Unmatched encounter records:       457

SELECT
    COUNT(*) AS total_records,

    COUNT(*) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS matched_patient_records,

    COUNT(*) FILTER (
        WHERE patient_match_status = 'unmatched'
    ) AS unmatched_patient_records,

    COUNT(*) FILTER (
        WHERE encounter_match_status = 'matched'
    ) AS matched_encounter_records,

    COUNT(*) FILTER (
        WHERE encounter_match_status = 'unmatched'
    ) AS unmatched_encounter_records

FROM procedures;


-- ============================================================================
-- DATA PREPARATION AND VALIDATION COMPLETE
-- ============================================================================
-- All 289,843 imported procedure records have been preserved.
-- The cleaned procedures table is ready for subsequent analysis.
--
-- Upcoming Analysis:
--   11. Procedure Frequency and Patient Reach
--   12. Procedure Cost and Financial Impact
--   13. Procedure Distribution Across Encounter Types
--   14. Relationships Between Procedures and Clinical Conditions
-- ============================================================================

	
	
