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
FROM integrated_patient_summary;




		

	
	


	

	
	
