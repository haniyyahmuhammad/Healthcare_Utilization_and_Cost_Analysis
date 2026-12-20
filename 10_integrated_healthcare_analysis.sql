-- ============================================================
-- PHASE 8: INTEGRATED HEALTHCARE ANALYSIS
-- ============================================================
-- Section 8.1: Integrated Patient Dataset Development
--
-- Objective:
-- Integrate demographic, clinical, utilization, and financial
-- metrics into a reusable patient-level dataset.
-- ============================================================


-- ============================================================
-- QUERY 1: PATIENT-LEVEL ENCOUNTER SUMMARY
-- Result: 1,752 patient groups
-- ============================================================

SELECT
    patient,
    COUNT(*) AS encounter_count,
    SUM(total_claim_cost) AS cum_claim_cost,
    ROUND(AVG(total_claim_cost), 2) AS avg_claim_cost,
    SUM(payer_coverage) AS total_payer_coverage,
    SUM(total_claim_costs) - SUM(payer_coverage)
        AS total_uncovered_claim_cost
FROM encounters
GROUP BY patient;


-- ============================================================
-- QUERY 2: PATIENT-LEVEL CONDITION SUMMARY
-- Result: 1,753 patient groups
-- ============================================================

SELECT
    patient,
    COUNT(*) AS condition_count,
    COUNT(description) FILTER (
        WHERE description LIKE '%(disorder)%'
    ) AS disorder_count,
    COUNT(DISTINCT description) FILTER (
        WHERE description LIKE '%(disorder)%'
    ) AS unique_disorder_count
FROM conditions
GROUP BY patient;


-- ============================================================
-- QUERY 3: PATIENT-LEVEL MEDICATION SUMMARY
-- Result: 1,710 matched patients
-- ============================================================

SELECT
    patient,
    COUNT(*) AS medication_record_count,
    COUNT(DISTINCT description) AS unique_medications,
    SUM(dispenses) AS total_dispenses,
    SUM(totalcost) AS cum_medication_cost,
    ROUND(AVG(base_cost), 2) AS avg_medication_base_cost,
    SUM(base_cost - payer_coverage) AS total_uncovered_base_cost,
    COUNT(payer_coverage) FILTER (
        WHERE payer_coverage = 0
    ) AS zero_coverage_records
FROM medications
WHERE patient_match_status = 'matched'
GROUP BY patient;

-- ============================================================
-- QUERY 4: PATIENT-LEVEL PROCEDURE SUMMARY
-- Result: 1,742 matched patients
-- ============================================================

SELECT
    patient,
    COUNT(*) AS procedure_record_count,
    COUNT(DISTINCT description) AS unique_procedure_count,
    SUM(base_cost) AS cum_procedure_cost,
    MAX(base_cost) AS max_procedure_cost,
    ROUND(AVG(base_cost), 2) AS avg_procedure_cost
FROM procedures
WHERE patient_match_status = 'matched'
GROUP BY patient;

-- ============================================================
-- QUERY 5: INTEGRATED PATIENT DATASET
-- ============================================================
-- Create a reusable SQL view combining patient demographics
-- with independently aggregated clinical and financial metrics.
--
-- Includes Query 4: Patient-Level Procedure Summary
-- Procedure summary: 1,742 matched patients
--
-- Validated output:
--     1,798 patient records
--     1,798 unique patients
--     26 columns
-- ============================================================

CREATE VIEW integrated_patient_view AS

WITH patient_encounter_summary AS (

    -- --------------------------------------------------------
    -- CTE 1: Encounter Utilization and Financial Summary
    -- --------------------------------------------------------

    SELECT
        patient,
        COUNT(*) AS encounter_count,
        SUM(total_claim_cost) AS cum_claim_cost,
        ROUND(AVG(total_claim_cost), 2) AS avg_claim_cost,
        SUM(payer_coverage) AS total_payer_coverage,
        SUM(total_claim_cost) - SUM(payer_coverage)
            AS total_uncovered_claim_cost
    FROM encounters
    GROUP BY patient

),

patient_condition_summary AS (

    -- --------------------------------------------------------
    -- CTE 2: Clinical Condition and Disorder Summary
    -- --------------------------------------------------------

    SELECT
        patient,
        COUNT(*) AS condition_count,
        COUNT(description) FILTER (
            WHERE description LIKE '%(disorder)%'
        ) AS disorder_count,
        COUNT(DISTINCT description) FILTER (
            WHERE description LIKE '%(disorder)%'
        ) AS unique_disorder_count
    FROM conditions
    GROUP BY patient

),

patient_medication_summary AS (

    -- --------------------------------------------------------
    -- CTE 3: Medication Utilization and Financial Summary
    -- --------------------------------------------------------

    SELECT
        patient,
        COUNT(*) AS medication_record_count,
        COUNT(DISTINCT description) AS unique_medications,
        SUM(dispenses) AS total_dispenses,
        SUM(totalcost) AS cum_medication_cost,
        ROUND(AVG(base_cost), 2) AS avg_medication_base_cost,
        SUM(base_cost - payer_coverage)
            AS total_uncovered_base_cost,
        COUNT(payer_coverage) FILTER (
            WHERE payer_coverage = 0
        ) AS zero_coverage_records
    FROM medications
    WHERE patient_match_status = 'matched'
    GROUP BY patient

),

patient_procedure_summary AS (

    -- --------------------------------------------------------
    -- CTE 4: Procedure Utilization and Financial Summary
    -- --------------------------------------------------------

    SELECT
        patient,
        COUNT(*) AS procedure_record_count,
        COUNT(DISTINCT description) AS unique_procedure_count,
        SUM(base_cost) AS cum_procedure_cost,
        MAX(base_cost) AS max_procedure_cost,
        ROUND(AVG(base_cost), 2) AS avg_procedure_cost
    FROM procedures
    WHERE patient_match_status = 'matched'
    GROUP BY patient

),

integrated_patient_summary AS (

    -- --------------------------------------------------------
    -- CTE 5: Integrated Patient-Level Dataset
    -- --------------------------------------------------------
    -- Preserve all patients through LEFT JOINs.
    -- Replace missing counts and cumulative metrics with zero.
    -- Preserve NULL values for averages and maximum costs.
    -- --------------------------------------------------------

    SELECT

        -- Patient Demographics
        p.id,
        p.birthdate,
        p.deathdate,
        p.gender,
        p.race,
        p.ethnicity,

        -- Encounter Utilization and Financial Metrics
        COALESCE(e.encounter_count, 0) AS encounter_count,
        COALESCE(e.cum_claim_cost, 0) AS cum_claim_cost,
        e.avg_claim_cost,
        COALESCE(e.total_payer_coverage, 0)
            AS total_payer_coverage,
        COALESCE(e.total_uncovered_claim_cost, 0)
            AS total_uncovered_claim_cost,

        -- Clinical Condition Metrics
        COALESCE(c.condition_count, 0) AS condition_count,
        COALESCE(c.disorder_count, 0) AS disorder_count,
        COALESCE(c.unique_disorder_count, 0)
            AS unique_disorder_count,

        -- Medication Utilization and Financial Metrics
        COALESCE(m.medication_record_count, 0)
            AS medication_record_count,
        COALESCE(m.unique_medications, 0) AS unique_medications,
        COALESCE(m.total_dispenses, 0) AS total_dispenses,
        COALESCE(m.cum_medication_cost, 0) AS cum_medication_cost,
        m.avg_medication_base_cost,
        COALESCE(m.total_uncovered_base_cost, 0)
            AS total_uncovered_base_cost,
        COALESCE(m.zero_coverage_records, 0)
            AS zero_coverage_records,

        -- Procedure Utilization and Financial Metrics
        COALESCE(s.procedure_record_count, 0)
            AS procedure_record_count,
        COALESCE(s.unique_procedure_count, 0)
            AS unique_procedure_count,
        COALESCE(s.cum_procedure_cost, 0) AS cum_procedure_cost,
        s.max_procedure_cost,
        s.avg_procedure_cost

    FROM patients p

    LEFT JOIN patient_encounter_summary e
        ON p.id = e.patient

    LEFT JOIN patient_condition_summary c
        ON p.id = c.patient

    LEFT JOIN patient_medication_summary m
        ON p.id = m.patient

    LEFT JOIN patient_procedure_summary s
        ON p.id = s.patient

)

-- Return the complete integrated patient dataset.

SELECT *
FROM integrated_patient_view;



-- QUERY 6: CLINICAL RECORD COUNT RECONCILIATION
-- Objective: Independently validate clinical record counts
-- and reconcile eligible records with the integrated view.


-- 6.1 Integrated Clinical Record Counts

SELECT
    SUM(encounter_count) AS total_encounters,
    SUM(condition_count) AS total_conditions,
    SUM(medication_record_count) AS total_medication_records,
    SUM(procedure_record_count) AS total_procedure_records
FROM integrated_patient_view;


-- ============================================================
-- 6.2 CONDITION RECORD RECONCILIATION
-- ============================================================

-- Validate cleaned condition records against master patients.

SELECT
    COUNT(*) AS total_condition_records,
    COUNT(p.id) AS matched_condition_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
    ) AS unmatched_condition_records
FROM conditions c
LEFT JOIN patients p
    ON p.id = c.patient;


-- Compare raw and cleaned condition record counts.

SELECT
    COUNT(*) AS total_raw_condition_records
FROM conditions_raw;

SELECT
    COUNT(*) AS total_cleaned_condition_records
FROM conditions;


-- Investigate the 68-record discrepancy.

SELECT
    COUNT(*) AS total_condition_records,
    COUNT(p.id) AS matched_condition_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
    ) AS unmatched_condition_records
FROM conditions_raw c
LEFT JOIN patients p
    ON p.id = c.patient;

-- Findings:
-- Raw condition records: 65,003
-- Cleaned condition records: 64,935
-- Unmatched raw records: 68
-- Integrated condition records: 64,935


-- ============================================================
-- 6.3 ENCOUNTER RECORD RECONCILIATION
-- ============================================================

SELECT
    COUNT(*) AS total_encounter_records,
    COUNT(p.id) AS matched_encounter_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
    ) AS unmatched_encounter_records
FROM encounters e
LEFT JOIN patients p
    ON p.id = e.patient;

-- Findings:
-- Total encounter records: 103,214
-- Matched encounter records: 103,214
-- Unmatched encounter records: 0


-- ============================================================
-- 6.4 MEDICATION RECORD RECONCILIATION
-- ============================================================

-- 6.4.1 Independent Patient Matching Validation

SELECT
    COUNT(*) AS total_medication_records,
    COUNT(p.id) AS matched_medication_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
    ) AS unmatched_medication_records
FROM medications m
LEFT JOIN patients p
    ON p.id = m.patient;


-- 6.4.2 Patient Classification Accuracy

SELECT
    COUNT(*) AS total_medication_records,
    COUNT(p.id) FILTER (
        WHERE p.id IS NOT NULL
          AND m.patient_match_status = 'unmatched'
    ) AS incorrect_unmatched_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
          AND m.patient_match_status = 'matched'
    ) AS incorrect_matched_records
FROM medications m
LEFT JOIN patients p
    ON p.id = m.patient;


-- 6.4.3 Patient Classification Completeness

SELECT
    patient_match_status,
    COUNT(*) AS record_count
FROM medications
GROUP BY patient_match_status;

-- Findings:
-- Total medication records: 93,983
-- Matched medication records: 93,911
-- Unmatched medication records: 72
-- Incorrect classifications: 0
-- Missing or unexpected classifications: 0


-- ============================================================
-- 6.5 PROCEDURE RECORD RECONCILIATION
-- ============================================================

-- 6.5.1 Independent Patient Matching Validation

SELECT
    COUNT(*) AS total_procedure_records,
    COUNT(p.id) AS matched_procedure_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
    ) AS unmatched_procedure_records
FROM procedures s
LEFT JOIN patients p
    ON p.id = s.patient;


-- 6.5.2 Patient Classification Accuracy

SELECT
    COUNT(*) AS total_procedure_records,
    COUNT(p.id) FILTER (
        WHERE p.id IS NOT NULL
          AND s.patient_match_status = 'unmatched'
    ) AS incorrect_unmatched_records,
    COUNT(*) FILTER (
        WHERE p.id IS NULL
          AND s.patient_match_status = 'matched'
    ) AS incorrect_matched_records
FROM procedures s
LEFT JOIN patients p
    ON p.id = s.patient;


-- 6.5.3 Patient Classification Completeness

SELECT
    patient_match_status,
    COUNT(*) AS record_count
FROM procedures
GROUP BY patient_match_status;

-- Findings:
-- Total procedure records: 289,843
-- Matched procedure records: 289,521
-- Unmatched procedure records: 322
-- Incorrect classifications: 0
-- Missing or unexpected classifications: 0


-- ============================================================
-- QUERY 6: FINAL VALIDATION SUMMARY
-- ============================================================

-- Dataset       Cleaned      Excluded     Integrated
-- Encounters    103,214             0        103,214
-- Conditions     64,935             0         64,935
-- Medications    93,983            72         93,911
-- Procedures    289,843           322        289,521
-- ------------------------------------------------------------
-- Total         551,975           394        551,581

-- All eligible clinical record counts reconcile with the
-- integrated patient view.

-- Medication and procedure patient classification flags
-- were independently validated for accuracy and completeness.

-- The 68 unmatched raw condition records were excluded
-- during the earlier data cleaning stage.







		

	
	


	

	
	
