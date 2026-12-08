
-- ============================================================================
-- Phase 9: Clinical Procedures & Cost Analysis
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

-- ============================================================
-- PHASE 6.3: CLINICAL PROCEDURES & COST ANALYSIS
-- Dataset: Synthea Synthetic Healthcare Data
-- Database: PostgreSQL
--
-- Analysis Objectives:
--   1. Evaluate procedure frequency and patient reach.
--   2. Identify major procedure cost drivers.
--   3. Examine the relationship between utilization and cost.
--
-- Data Scope:
--   Total procedure records: 289,843
--   Total patient population: 1,798
--   Procedure records with matched patients: 289,521
--   Procedure records with matched encounters: 289,386
--
-- Methodology:
--   All procedure records are retained for procedure-level
--   frequency and cost calculations.
--   Patient-level reach calculations include only matched
--   patient identifiers.
--
-- Limitations:
--   Synthetic base costs do not represent verified healthcare
--   expenditures, reimbursements, or patient out-of-pocket costs.
-- ============================================================


-- ============================================================
-- SECTION 11: PROCEDURE FREQUENCY & PATIENT REACH
-- ============================================================


-- ------------------------------------------------------------
-- 11.1: Most Frequently Recorded Procedures
-- Objective: Identify the 15 procedures with the highest
-- recorded frequency.
-- ------------------------------------------------------------

SELECT
    description,
    COUNT(*) AS procedure_records
FROM procedures
GROUP BY description
ORDER BY procedure_records DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 11.2: Procedure Reach by Unique Patients
-- Objective: Compare procedure frequency with the number
-- of distinct matched patients receiving each procedure.
-- ------------------------------------------------------------

SELECT
    description,
    COUNT(*) AS procedure_records,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients
FROM procedures
GROUP BY description
ORDER BY procedure_records DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 11.3: Procedure Reach as a Percentage of the Population
-- Objective: Identify procedures with the broadest recorded
-- reach across the total patient population.
-- ------------------------------------------------------------

SELECT
    description,
    COUNT(*) AS procedure_records,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients,
    ROUND(
        COUNT(DISTINCT patient) FILTER (
            WHERE patient_match_status = 'matched'
        ) * 100.0 /
        (SELECT COUNT(*) FROM patients),
        2
    ) AS percentage_of_population
FROM procedures
GROUP BY description
ORDER BY percentage_of_population DESC
LIMIT 15;


-- ============================================================
-- SECTION 12: PROCEDURE COST & FINANCIAL IMPACT
-- ============================================================


-- ------------------------------------------------------------
-- 12.1: Procedures with the Highest Average Base Cost
-- Objective: Identify procedures with the highest average
-- recorded base cost per procedure record.
--
-- Key Findings:
--   Lung transplantation:
--       Average base cost: $78,636.10
--       Procedure records: 3
--
--   Coronary artery bypass grafting:
--       Average base cost: $30,622.89
--       Procedure records: 39
--
--   Lung volume reduction surgery:
--       Average base cost: $30,142.70
--       Procedure records: 10
--
-- Limitation:
--   Procedures with low record counts may have averages
--   that are less representative of typical procedure costs.
-- ------------------------------------------------------------

SELECT
    description,
    COUNT(*) AS procedure_records,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients,
    ROUND(
        AVG(base_cost),
        2
    ) AS avg_base_cost
FROM procedures
GROUP BY description
ORDER BY avg_base_cost DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 12.2: Procedures with the Highest Total Base Cost
-- Objective: Identify procedures contributing most
-- significantly to cumulative recorded procedure costs.
--
-- Key Findings:
--   Combined chemotherapy and radiation therapy:
--       Procedure records: 4,457
--       Unique matched patients: 42
--       Average base cost: $9,974.65
--       Total base cost: $44,457,008.59
--
--   Subcutaneous immunotherapy:
--       Procedure records: 1,837
--       Unique matched patients: 48
--       Total base cost: $17,912,147.27
--
--   Renal dialysis:
--       Procedure records: 17,226
--       Unique matched patients: 58
--       Average base cost: $833.16
--       Total base cost: $14,352,055.29
--
--   Depression screening:
--       Procedure records: 29,390
--       Unique matched patients: 1,514
--       Average base cost: $431.40
--       Total base cost: $12,678,846.00
--
-- Interpretation:
--   Cumulative financial impact is influenced by both
--   procedure frequency and average base cost.
--   High average cost does not necessarily indicate
--   the greatest cumulative financial impact.
-- ------------------------------------------------------------

SELECT
    description,
    COUNT(*) AS procedure_records,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients,
    ROUND(
        AVG(base_cost),
        2
    ) AS avg_base_cost,
    SUM(base_cost) AS total_base_cost
FROM procedures
GROUP BY description
ORDER BY total_base_cost DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 12.3: Correlation Between Procedure Frequency and Total Cost
-- Objective: Evaluate the linear relationship between
-- procedure frequency and cumulative base cost.
-- Result:
--   Pearson correlation coefficient (r) = 0.494
--
-- Interpretation:
--   Moderate positive linear relationship between procedure
--   frequency and cumulative base cost.
--
-- ------------------------------------------------------------

WITH procedure_cost_summary AS (
    SELECT
        description,
        COUNT(*) AS procedure_records,
        SUM(base_cost) AS total_base_cost
    FROM procedures
    GROUP BY description
)

SELECT
    ROUND(
        CORR(procedure_records, total_base_cost)::numeric,
        3
    ) AS utilization_cost_correlation
FROM procedure_cost_summary;


-- ============================================================
-- 13. PROCEDURES & ENCOUNTER TYPES
-- ============================================================
-- Objective:
-- Evaluate procedure utilization, financial impact, and
-- procedure frequency across healthcare settings.
--
-- Methodology:
-- Use LEFT JOIN to preserve all procedure records, including
-- records without matching encounter identifiers.
-- Use COALESCE to classify missing encounter types as 'Unknown'.
-- ============================================================


-- ============================================================
-- 13.1 Procedure Volume by Encounter Type
-- ============================================================
-- Objective:
-- Identify healthcare settings with the highest procedure
-- volume to support operational and resource planning.
--
-- Key Findings:
--   Ambulatory: 138,177 records (47.67%)
--   Wellness:    67,625 records (23.33%)
--   Inpatient:   11,934 records (4.12%)
--   Unknown:        457 records (0.16%)
--
-- Total procedure records: 289,843
--
-- Interpretation:
-- Procedure volume alone does not determine resource
-- requirements, clinical complexity, or financial impact.
-- ============================================================

SELECT 
	COUNT(*) as procedure_records,
	COALESCE(e.encounterclass, 'Unknown') AS encounter_class
FROM procedures p 
LEFT JOIN encounters e 
		ON p.encounter = e.id
GROUP BY e.encounterclass
ORDER BY procedure_records DESC;


-- ============================================================
-- 13.2 Average and Total Procedure Costs by Encounter Type
-- ============================================================
-- Objective:
-- Evaluate financial impact across healthcare settings
-- by comparing procedure volume, average base cost,
-- and cumulative base cost.
--
-- Key Findings:
--   Highest total base cost:
--       Ambulatory - $148,842,149.96
--
--   Highest reported average base cost:
--       Inpatient - $4,278.61
--
--   Inpatient total base cost:
--       $51,060,928.85
--
-- Interpretation:
-- Ambulatory care generates the highest cumulative base cost,
-- while inpatient care has the highest reported average
-- base cost despite substantially lower procedure volume.
--
-- ============================================================

SELECT 
	COUNT(*) as procedure_records,
	COALESCE(e.encounterclass, 'Unknown') AS encounter_class,
	ROUND(
	AVG(p.base_cost),2) as avg_base_cost,
	SUM (p.base_cost) as total_base_cost
	
FROM procedures p 
LEFT JOIN encounters e 
		ON p.encounter = e.id
GROUP BY e.encounterclass
ORDER BY total_base_cost DESC;


-- ============================================================
-- 13.3 Top Five Procedures Within Each Encounter Type
-- ============================================================
-- Objective:
-- Identify the five most frequently recorded procedures
-- within each healthcare setting to evaluate differences
-- in clinical activities and utilization patterns.
--
-- Key Findings:
--   Ambulatory:
--       Renal dialysis - 17,197 records
--
--   Inpatient:
--       Combined chemotherapy and radiation therapy
--       - 4,343 records
--
--   Wellness:
--       Depression screening - 16,299 records
--
--   Skilled Nursing Facility:
--       Nursing care/supplementary surveillance
--       - 4,765 records
--
--   Hospice:
--       Hospice care - 4,640 records
-- ============================================================

WITH procedure_frequency AS(
		SELECT
		COALESCE(e.encounterclass, 'Unknown') AS encounter_class,	
			p. description,
	COUNT (*) as procedure_records	
FROM procedures p 
LEFT JOIN encounters e 
		ON p.encounter = e.id
GROUP BY e.encounterclass, p.description
),

ranked_procedures AS(
	SELECT 
	encounter_class,
	description,
	procedure_records, 

	ROW_NUMBER()OVER(
		PARTITION BY encounter_class
		ORDER BY procedure_records DESC
	) as procedure_ranking
FROM procedure_frequency
)

SELECT * FROM ranked_procedures
WHERE procedure_ranking <= 5
ORDER BY encounter_class,procedure_ranking;



-- ============================================================
-- SECTION 14: PROCEDURES & CLINICAL CONDITIONS
-- ============================================================

-- ------------------------------------------------------------
-- 14.1: Most Common Documented Clinical Reasons for Procedures
-- ------------------------------------------------------------
-- Objective:
-- Identify the most frequently documented reasons for procedures
-- and measure their reach across the validated patient population.
--
-- Key Findings:
-- Gingivitis: 35,448 procedure records; 1,409 unique patients.
-- Dental referral: 32,466 records; 1,518 unique patients.
-- Normal pregnancy: 20,839 records; 307 unique patients.
-- Chronic kidney disease stage 4: 12,499 records; 51 unique patients.

SELECT
    reasondescription,
    COUNT(*) AS procedure_frequency,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients
FROM procedures
WHERE reasondescription IS NOT NULL
GROUP BY reasondescription
ORDER BY procedure_frequency DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 14.2: Procedure Utilization and Cost by Clinical Reason
-- ------------------------------------------------------------
-- Objective:
-- Identify documented clinical reasons associated with the
-- greatest cumulative procedure base costs.
--
-- Key Findings:
-- Normal pregnancy generated the highest reported cumulative
-- procedure base cost, followed by non-small cell lung carcinoma.
--
-- High cumulative costs may reflect frequent procedures,
-- expensive interventions, or a combination of both.
--

SELECT
    reasondescription,
    COUNT(*) AS procedure_frequency,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients,
    ROUND(AVG(base_cost), 2) AS avg_base_cost,
    SUM(base_cost) AS total_base_cost
FROM procedures
WHERE reasondescription IS NOT NULL
GROUP BY reasondescription
ORDER BY total_base_cost DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 14.3: Correlation Between Disorder Burden and Procedure
--       Utilization
-- ------------------------------------------------------------
-- Objective:
-- Evaluate the relationship between the number of distinct
-- recorded disorders per patient and total procedure utilization.
--

-- Results:
-- Pearson correlation coefficient (r): 0.724
-- Validated patient population: 1,798
--
-- Interpretation:
-- A strong positive linear association exists between recorded
-- disorder burden and procedure utilization.

WITH patient_disorder_summary AS (
    SELECT
        patient,
        COUNT(DISTINCT description) AS disorder_count
    FROM conditions
    WHERE description LIKE '%(disorder)%'
    GROUP BY patient
),

patient_procedure_summary AS (
    SELECT
        patient,
        COUNT(*) AS procedure_count
    FROM procedures
    WHERE patient_match_status = 'matched'
    GROUP BY patient
),

patient_clinical_summary AS (
    SELECT
        p.id,
        COALESCE(d.disorder_count, 0) AS disorder_count,
        COALESCE(s.procedure_count, 0) AS procedure_count
    FROM patients p
    LEFT JOIN patient_disorder_summary d
        ON p.id = d.patient
    LEFT JOIN patient_procedure_summary s
        ON p.id = s.patient
)

SELECT
    ROUND(
        CORR(disorder_count, procedure_count)::NUMERIC,
        3
    ) AS disorder_procedure_correlation
FROM patient_clinical_summary;


-- ============================================================
-- SECTION 15: FINAL ANALYTICAL VALIDATION
-- ============================================================

-- ------------------------------------------------------------
-- 15.1: Patient-Level Correlation Dataset Validation
-- ------------------------------------------------------------
-- Objective:
-- Verify patient-level granularity, aggregate completeness,
-- and procedure record preservation before interpreting
-- the disorder-procedure correlation.
--
-- Conclusion:
-- The analytical dataset contains one record per validated
-- patient, no NULL aggregate counts, and preserves all
-- procedure records associated with matched patient IDs.

WITH patient_disorder_summary AS (
    SELECT
        patient,
        COUNT(DISTINCT description) AS disorder_count
    FROM conditions
    WHERE description LIKE '%(disorder)%'
    GROUP BY patient
),

patient_procedure_summary AS (
    SELECT
        patient,
        COUNT(*) AS procedure_count
    FROM procedures
    WHERE patient_match_status = 'matched'
    GROUP BY patient
),

patient_clinical_summary AS (
    SELECT
        p.id,
        COALESCE(d.disorder_count, 0) AS disorder_count,
        COALESCE(s.procedure_count, 0) AS procedure_count
    FROM patients p
    LEFT JOIN patient_disorder_summary d
        ON p.id = d.patient
    LEFT JOIN patient_procedure_summary s
        ON p.id = s.patient
)

SELECT
    COUNT(*) AS patient_records,
    COUNT(DISTINCT id) AS unique_patients,
    COUNT(*) FILTER (
        WHERE procedure_count IS NULL
    ) AS missing_procedure_count,
    COUNT(*) FILTER (
        WHERE disorder_count IS NULL
    ) AS missing_disorder_count,
    SUM(procedure_count) AS total_procedure_count
FROM patient_clinical_summary;


-- ------------------------------------------------------------
-- 15.2: Financial Validation by Procedure Description
-- ------------------------------------------------------------
-- Objective:
-- Validate average base cost calculations for the 15 procedures
-- with the highest cumulative base costs.
--
-- Observed Results:
-- Procedure counts and non-NULL cost counts matched.
-- Both SQL-calculated average cost columns matched across
-- all 15 returned procedure descriptions.
--
-- Validation Limitation:
-- This verifies consistency between calculation methods,
-- not the accuracy of the underlying source costs.
-- Exact reported totals require export-level reconciliation.

SELECT
    description,
    COUNT(*) AS procedure_records,
    COUNT(base_cost) AS cost_records,
    ROUND(AVG(base_cost), 2) AS avg_base_cost,
    SUM(base_cost) AS total_base_cost,
    ROUND(
        SUM(base_cost) / COUNT(base_cost),
        2
    ) AS calculated_avg_cost
FROM procedures
GROUP BY description
ORDER BY total_base_cost DESC
LIMIT 15;


-- ------------------------------------------------------------
-- 15.3: Financial Validation by Encounter Class
-- ------------------------------------------------------------
-- Objective:
-- Validate procedure cost calculations across encounter
-- categories while retaining unmatched encounter records.
--
-- Procedure counts and non-NULL cost counts matched.
-- Both SQL-calculated average cost columns matched across
-- all returned encounter categories.
--

SELECT
    COALESCE(e.encounterclass, 'Unknown') AS encounterclass,
    COUNT(*) AS procedure_records,
    COUNT(p.base_cost) AS cost_records,
    ROUND(AVG(p.base_cost), 2) AS avg_base_cost,
    SUM(p.base_cost) AS total_base_cost,
    ROUND(
        SUM(p.base_cost) / COUNT(p.base_cost),
        2
    ) AS calculated_avg_cost
FROM procedures p
LEFT JOIN encounters e
    ON e.id = p.encounter
GROUP BY e.encounterclass
ORDER BY total_base_cost DESC;


-- ------------------------------------------------------------
-- 15.4: Financial Validation by Documented Clinical Reason
-- ------------------------------------------------------------
-- Objective:
-- Validate average procedure base costs across the 15 documented
-- clinical reasons with the highest cumulative base costs.
--
-- Observed Results:
-- Procedure counts and non-NULL cost counts matched.
-- Both SQL-calculated average cost columns matched across
-- all 15 returned clinical reasons.

SELECT
    reasondescription,
    COUNT(*) AS procedure_records,
    COUNT(base_cost) AS cost_records,
    ROUND(AVG(base_cost), 2) AS avg_base_cost,
    SUM(base_cost) AS total_base_cost,
    ROUND(
        SUM(base_cost) / COUNT(base_cost),
        2
    ) AS calculated_avg_cost
FROM procedures
WHERE reasondescription IS NOT NULL
GROUP BY reasondescription
ORDER BY total_base_cost DESC
LIMIT 15;


-- ============================================================
-- END OF PHASE 9: CLINICAL PROCEDURES & COST ANALYSIS
-- ============================================================
--
-- Project Summary:
-- Total procedure records:           289,843
-- Matched patient procedure records: 289,521
-- Unmatched patient records:             322
-- Unmatched encounter records:           457
-- Validated patient population:        1,798
-- Analytical queries completed:           12
-- Final validation queries executed:       4
--
-- Statistical Findings:
-- Procedure frequency vs. cumulative base cost: r = 0.494
-- Disorder burden vs. procedure utilization:    r = 0.724
--
-- Technical Skills Demonstrated:
-- Data cleaning and structural validation
-- Referential integrity assessment
-- Conditional aggregation
-- Patient-level aggregation
-- Common table expressions (CTEs)
-- Window functions and partitioned ranking
-- LEFT JOIN and NULL handling
-- Financial calculation validation
-- Pearson correlation analysis
--
-- General Limitations:
-- This analysis uses synthetic healthcare data generated
-- through Synthea. Findings demonstrate analytical methods
-- and should not be interpreted as real-world clinical evidence.
--
-- Procedure base costs should not be interpreted as actual
-- reimbursements, patient expenses, or complete healthcare
-- expenditures.
--
-- Financial figures should be reconciled with original
-- database exports before external publication.
--
-- ============================================================

	
	
