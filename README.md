# Healthcare Analysis Project

## Project Overview

An end-to-end healthcare analytics project using PostgreSQL, Python, and synthetic electronic health record (EHR) data to investigate patient demographics, healthcare utilization, clinical conditions, medication affordability, procedure costs, and healthcare resource allocation.

This project demonstrates how healthcare data can be transformed into actionable insights that support operational efficiency, financial decision-making, population health, and patient-centered care.

## Table of Contents

- [Business Objectives](#business-objectives)
- [Tools & Technologies](#tools--technologies)
- [Dataset Overview](#dataset-overview)
- [Project Roadmap](#project-roadmap)
- [Phase 1 — Data Preparation & Database Setup](#phase-1--data-preparation--database-setup)
- [Phase 2 — Patient Demographics](#phase-2--patient-demographics)
- [Phase 3 — Healthcare Encounters & Costs](#phase-3--healthcare-encounters--costs)
- [Phase 4 — Patient Utilization](#phase-4--patient-utilization)
- [Phase 5 — Clinical Conditions](#phase-5--clinical-conditions)
- [Phase 6 — Medication Analysis](#phase-6--medication-analysis)
- [Phase 7 — Clinical Procedure Analysis](#phase-7--clinical-procedure-analysis)
- [Statistical Findings](#statistical-findings)
- [Business Recommendations](#business-recommendations)
- [Technical Skills](#technical-skills)
- [Analytical Limitations](#analytical-limitations)
- [Future Development](#future-development)

---

## Business Objectives

- Understand patient demographics and healthcare utilization patterns.
- Identify factors associated with healthcare costs.
- Evaluate medication affordability and payer coverage.
- Investigate relationships between clinical conditions and healthcare utilization.
- Identify high-cost and high-frequency clinical procedures.
- Support evidence-based resource allocation and operational planning.
- Evaluate data quality and communicate analytical limitations.

## Tools & Technologies

| Tool | Application |
|---|---|
| PostgreSQL 16 | Database management and SQL analysis |
| pgAdmin 4 | Database administration and query execution |
| Python | Data cleaning, repair, and validation |
| Synthea | Synthetic healthcare data generation |
| Terminal | File processing and data preparation |
| Git & GitHub | Version control and documentation |

## Dataset Overview

The project uses synthetic longitudinal healthcare data generated through Synthea.

| Dataset | Records |
|---|---:|
| Patients | 1,798 |
| Encounters | 103,214 |
| Conditions | 65,003 |
| Medications | 93,983 |
| Procedures | 289,843 |

Additional datasets available for future analysis include claims, payers, providers, organizations, observations, immunizations, and care plans.

---

## Project Roadmap

| Phase | Analytical Focus | Status |
|---|---|---|
| 1 | Data Preparation & Database Setup | Complete |
| 2 | Patient Demographics & Population Health | Complete |
| 3 | Healthcare Encounters & Cost Analysis | Complete |
| 4 | Patient Utilization & Financial Impact | Complete |
| 5 | Clinical Conditions & Disease Burden | Complete |
| 6 | Medication Utilization & Affordability | Complete |
| 7 | Clinical Procedures & Cost Analysis | Complete |
| 8 | Integrated Healthcare Analysis | Planned |
| 9 | Data Visualization & Dashboard Development | Planned |

---

## Phase 1 — Data Preparation & Database Setup

### Objective

Establish a reliable relational healthcare database and prepare source data for analytical use.

### Data Preparation

- Generated synthetic healthcare data using Synthea.
- Created PostgreSQL tables with appropriate data types.
- Imported healthcare datasets into staging and analytical tables.
- Identified malformed CSV records and structural inconsistencies.
- Developed Python scripts to recover valid records.
- Quarantined incomplete data fragments.
- Evaluated missing values and duplicate records.
- Assessed patient and encounter referential integrity.
- Preserved unmatched records using data quality indicators.

### Technical Skills

- Relational database design
- Python scripting
- CSV processing
- Data cleaning
- Data validation
- Referential integrity
- PostgreSQL database administration

---

## Phase 2 — Patient Demographics

### Objective

Understand the demographic characteristics of the patient population and establish a foundation for population health analysis.

### Population Overview

| Metric | Result |
|---|---:|
| Total patients | 1,798 |
| Female patients | 914 |
| Male patients | 884 |
| Living patients | 1,563 |
| Deceased patients | 235 |
| Hispanic patients | 11.57% |
| Non-Hispanic patients | 88.43% |

### Age Distribution

| Age Group | Patients | Population Share |
|---|---:|---:|
| 0–17 | 307 | 17.07% |
| 18–34 | 396 | 22.02% |
| 35–49 | 304 | 16.91% |
| 50–64 | 390 | 21.69% |
| 65+ | 401 | 22.30% |

### Business Applications

- Population health planning
- Age-specific resource allocation
- Demographic segmentation
- Identification of populations for further investigation

---

## Phase 3 — Healthcare Encounters & Costs

### Objective

Evaluate healthcare encounter patterns, financial impact, and payer coverage across different care settings.

### Encounter Distribution

| Encounter Class | Records |
|---|---:|
| Ambulatory | 55,823 |
| Wellness | 21,353 |
| Outpatient | 13,625 |
| Urgent care | 5,219 |
| Emergency | 4,163 |
| Inpatient | 1,839 |
| Home | 450 |
| Skilled nursing facility | 254 |
| Hospice | 245 |
| Virtual | 243 |

### Financial Findings

- Ambulatory encounters generated approximately $160.4 million in cumulative claim costs.
- Inpatient encounters had an average claim cost of approximately $30,401.
- Emergency encounters had an average claim cost of approximately $3,122.
- Inpatient encounters demonstrated substantial financial impact despite comparatively low encounter volume.

### Payer Coverage

| Encounter Class | Percentage Covered |
|---|---:|
| Home | 81.46% |
| Inpatient | 81.36% |
| Hospice | 76.61% |
| Urgent care | 75.61% |
| Ambulatory | 73.71% |
| Skilled nursing facility | 73.44% |
| Emergency | 69.81% |
| Outpatient | 60.75% |
| Virtual | 58.12% |
| Wellness | 44.61% |

### Key Insight

Encounter frequency and financial impact represent different dimensions of healthcare utilization. High-volume care settings are not necessarily the most expensive on a per-encounter basis.

### Business Applications

- Healthcare cost management
- Payer coverage assessment
- Care setting comparison
- Operational and financial planning

---

## Phase 4 — Patient Utilization

### Objective

Evaluate patient-level healthcare utilization and investigate its relationship with cumulative healthcare claim costs.

### Utilization Segmentation

Patients with recorded encounters were categorized according to encounter frequency.

| Utilization Group | Encounter Threshold | Patients | Average Encounters | Average Cumulative Claim Cost |
|---|---|---:|---:|---:|
| Low | 20 or fewer | 312 | 14.60 | $19,616.22 |
| Moderate | 21–60 | 1,052 | 36.30 | $107,212.43 |
| High | More than 60 | 388 | 155.86 | $428,350.10 |

### Statistical Analysis

**Encounter utilization vs. cumulative claim cost: r = 0.454**

The analysis identified a moderate positive linear association between encounter frequency and cumulative healthcare claim costs.

### Key Findings

- Higher-utilization patients generally accumulated greater claim costs.
- Encounter frequency alone does not fully explain financial impact.
- Disease severity, encounter type, treatment requirements, and clinical complexity warrant further investigation.

### SQL Example

```sql
WITH patient_cost AS (
    SELECT
        patient,
        COUNT(*) AS num_of_encounters,
        SUM(total_claim_cost) AS total_claim_cost
    FROM encounters
    GROUP BY patient
)

SELECT
    ROUND(
        CORR(
            num_of_encounters,
            total_claim_cost
        )::NUMERIC,
        3
    ) AS utilization_cost_correlation
FROM patient_cost;
```

### Business Applications

- High-utilization patient identification
- Care coordination
- Population segmentation
- Healthcare cost management
- Patient-centered resource allocation

---

## Phase 5 — Clinical Conditions

### Objective

Analyze documented clinical conditions and investigate the relationship between disorder burden and healthcare utilization.

### Analytical Approach

- Evaluated clinical condition frequency.
- Calculated unique patient reach.
- Distinguished disorders from findings and other clinical documentation.
- Aggregated distinct disorders at the patient level.
- Evaluated relationships between disorder burden and encounter utilization.

### Selected Clinical Findings

| Condition or Finding | Records | Unique Patients |
|---|---:|---:|
| Medication review due | 13,008 | 1,743 |
| Stress | 5,100 | 1,385 |
| Gingivitis | 4,840 | 1,409 |
| Viral sinusitis | 1,778 | 1,092 |

### Statistical Analysis

**Disorder burden vs. encounter utilization: r = 0.632**

Patients with more distinct recorded disorders generally demonstrated higher encounter utilization.

### Key Findings

- Clinical documentation frequency is not equivalent to disease prevalence.
- Disorder counts do not capture disease severity.
- Patients with similar disorder counts may have substantially different healthcare needs.
- Disorder burden provides useful context but is insufficient as a standalone predictive measure.

### Business Applications

- Chronic disease management
- Population health planning
- Care coordination
- Identification of complex patient needs

---

## Phase 6 — Medication Analysis

### Objective

Evaluate medication utilization, payer coverage, patient reach, and potential financial barriers to medication access.

### 6.1 — Data Preparation & Validation

- Repaired malformed medication CSV records using Python.
- Recovered valid records and quarantined incomplete fragments.
- Validated 93,983 medication records.
- Evaluated duplicate records and missing values.
- Assessed medication cost consistency.
- Created patient and encounter match-status indicators.

### 6.2 — Medication Coverage Distribution

Coverage categories were calculated relative to recorded medication base costs.

| Coverage Category | Records | Percentage |
|---|---:|---:|
| Zero coverage | 31,299 | 33.30% |
| Partial coverage | 53,551 | 56.98% |
| Full coverage | 9,133 | 9.72% |

Approximately 90% of medication records had either partial or zero coverage relative to recorded base costs.

### 6.3 — Medication Reach & Financial Impact

| Medication | Records | Matched Patients | Population Reach | Average Uncovered Base Cost | Total Uncovered Base Cost |
|---|---:|---:|---:|---:|---:|
| Alteplase | 24 | 24 | 1.33% | $30,254.53 | $726,108.78 |
| Humulin | 7,959 | 120 | 6.67% | $71.93 | $572,457.04 |
| Sodium fluoride gel | 4,824 | 1,462 | 81.31% | $68.36 | $329,747.76 |
| Epoetin alfa | 15,250 | 52 | 2.89% | $14.07 | $214,592.98 |
| Cisplatin | 4,343 | 23 | 1.28% | $41.72 | $181,208.09 |

### SQL Example

```sql
SELECT
    description,
    COUNT(*) AS medication_records,
    COUNT(DISTINCT patient) FILTER (
        WHERE patient_match_status = 'matched'
    ) AS unique_patients,
    ROUND(
        COUNT(DISTINCT patient) FILTER (
            WHERE patient_match_status = 'matched'
        ) * 100.0 /
        (SELECT COUNT(*) FROM patients),
        2
    ) AS population_reach,
    ROUND(
        AVG(base_cost - payer_coverage),
        2
    ) AS avg_uncovered_base_cost,
    SUM(
        base_cost - payer_coverage
    ) AS total_uncovered_base_cost
FROM medications
GROUP BY description
ORDER BY total_uncovered_base_cost DESC
LIMIT 15;
```

### Key Findings

- Medication record volume does not independently determine financial impact.
- Alteplase demonstrated substantial uncovered base costs despite low record volume.
- Sodium fluoride gel demonstrated broad population reach.
- Frequently recorded medications may reflect recurring treatment requirements rather than widespread population use.
- Medication affordability investigations should consider both population reach and potential financial burden.

### Business Recommendations

- Investigate medications with substantial uncovered base costs.
- Evaluate payer coverage alongside clinical necessity.
- Investigate potential medication access barriers.
- Assess therapeutic alternatives where clinically appropriate.
- Distinguish population-wide affordability opportunities from concentrated financial burden.

### Analytical Limitations

Uncovered base cost represents the difference between recorded base cost and payer coverage. It does not establish actual patient out-of-pocket expenses or total medication treatment costs.

Medication records do not confirm adherence or actual consumption.

---

## Phase 7 — Clinical Procedure Analysis

### Objective

Investigate clinical procedure utilization, patient reach, financial impact, encounter patterns, and relationships with documented clinical conditions.

### 7.1 — Data Preparation & Validation

| Validation Metric | Result |
|---|---:|
| Final procedure records | 289,843 |
| Structurally valid original records | 289,839 |
| Recovered complete records | 4 |
| Quarantined incomplete fragments | 4 |
| Exact duplicate records | 0 |
| Missing core procedure fields | 0 |
| Unmatched patient records | 322 |
| Unmatched encounter records | 457 |
| Missing documented clinical reasons | 156,377 |
| Negative procedure durations | 0 |
| Zero-duration procedures | 23 |

Unmatched records were retained and flagged to preserve analytical flexibility.

Zero-duration procedures were retained for frequency and cost analysis but identified as a limitation for duration-based analysis.

### 7.2 — Procedure Frequency & Patient Reach

| Procedure | Records | Matched Patients | Population Reach |
|---|---:|---:|---:|
| Depression screening | 29,390 | 1,514 | 84.20% |
| Health and social care needs assessment | 17,997 | 1,413 | 78.59% |
| Renal dialysis | 17,226 | 58 | 3.23% |
| Medication reconciliation | 12,532 | 1,720 | 95.66% |
| Substance use assessment | 11,713 | 1,423 | 79.14% |
| Dental referral | 10,587 | 1,658 | 92.21% |

### Key Findings

- Renal dialysis demonstrated high procedure frequency within a relatively small patient population.
- Medication reconciliation demonstrated broad population reach.
- Procedure frequency alone does not establish staffing, equipment, or resource requirements.

### 7.3 — Procedure Costs & Financial Impact

#### Highest Reported Average Base Costs

| Procedure | Records | Average Base Cost |
|---|---:|---:|
| Lung transplantation | 3 | $78,636.10 |
| Coronary artery bypass grafting | 39 | $30,622.89 |
| Lung volume reduction surgery | 10 | $30,142.70 |
| Intensive care unit admission | 26 | $29,505.24 |

#### Cumulative Financial Impact

Combined chemotherapy and radiation therapy ranked highest in reported cumulative procedure base costs, followed by subcutaneous immunotherapy.

#### Statistical Analysis

**Procedure frequency vs. cumulative base cost: r = 0.494**

The analysis identified a moderate positive linear association between procedure frequency and cumulative base costs across procedure descriptions.

### Key Findings

- Procedures with high average costs do not necessarily generate the highest cumulative costs.
- Financial impact reflects both procedure frequency and cost intensity.
- Small sample sizes may limit the reliability of average cost comparisons.
- High procedure costs do not independently establish operational inefficiency.

### 7.4 — Procedures Across Encounter Types

| Encounter Class | Procedure Records |
|---|---:|
| Ambulatory | 138,177 |
| Wellness | 67,625 |
| Outpatient | 28,303 |
| Urgent care | 20,291 |
| Inpatient | 11,934 |
| Skilled nursing facility | 8,561 |
| Emergency | 7,953 |
| Hospice | 5,727 |
| Home | 562 |
| Unknown | 457 |
| Virtual | 253 |

### Key Findings

- Ambulatory encounters accounted for approximately 47.67% of procedure records.
- Inpatient encounters demonstrated the highest reported average procedure base cost.
- Renal dialysis was predominantly associated with ambulatory encounters.
- Combined chemotherapy and radiation therapy was predominantly associated with inpatient encounters.
- Depression screening was frequently recorded across multiple care settings.

Window functions were used to identify the five most frequently recorded procedures within each encounter category.

### SQL Example

```sql
WITH procedure_frequency AS (
    SELECT
        COALESCE(
            e.encounterclass,
            'Unknown'
        ) AS encounter_class,
        p.description,
        COUNT(*) AS procedure_records
    FROM procedures p
    LEFT JOIN encounters e
        ON p.encounter = e.id
    GROUP BY
        e.encounterclass,
        p.description
),

ranked_procedures AS (
    SELECT
        encounter_class,
        description,
        procedure_records,
        ROW_NUMBER() OVER (
            PARTITION BY encounter_class
            ORDER BY procedure_records DESC
        ) AS procedure_ranking
    FROM procedure_frequency
)

SELECT *
FROM ranked_procedures
WHERE procedure_ranking <= 5
ORDER BY
    encounter_class,
    procedure_ranking;
```

### 7.5 — Procedures & Documented Clinical Reasons

| Clinical Reason | Procedure Records | Matched Patients |
|---|---:|---:|
| Gingivitis | 35,448 | 1,409 |
| Dental referral | 32,466 | 1,518 |
| Normal pregnancy | 20,839 | 307 |
| Chronic kidney disease stage 4 | 12,499 | 51 |
| Non-small cell lung carcinoma, stage 1 | 3,720 | 20 |

### Key Findings

- Normal pregnancy ranked highest in reported cumulative procedure base costs among documented clinical reasons.
- Lung carcinoma demonstrated substantial financial impact within a relatively small patient population.
- Chronic kidney disease demonstrated concentrated procedure utilization.
- Dental-related clinical reasons demonstrated broad population reach.

Approximately 53.95% of procedure records did not contain a documented clinical reason, limiting reason-specific analysis.

### 7.6 — Disorder Burden & Procedure Utilization

**Pearson correlation coefficient: r = 0.724**

The analysis identified a strong positive linear association between distinct recorded disorder counts and procedure utilization.

Patient-level summaries were independently aggregated before joining to prevent many-to-many join multiplication.

### SQL Example

```sql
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
        CORR(
            disorder_count,
            procedure_count
        )::NUMERIC,
        3
    ) AS disorder_procedure_correlation
FROM patient_clinical_summary;
```

### 7.7 — Final Analytical Validation

| Validation Metric | Result |
|---|---:|
| Patient-level records | 1,798 |
| Unique patient IDs | 1,798 |
| NULL disorder counts | 0 |
| NULL procedure counts | 0 |
| Matched procedure records preserved | 289,521 |
| Analytical queries completed | 12 |
| Final validation queries executed | 4 |

Financial validation compared:

```sql
ROUND(AVG(base_cost), 2)
```

With:

```sql
ROUND(
    SUM(base_cost) / COUNT(base_cost),
    2
)
```

Validation was performed across procedure descriptions, encounter categories, and documented clinical reasons.

Both SQL-calculated average columns matched across 41 returned groups. Exact financial totals remain subject to reconciliation against original database exports.

### Business Recommendations

- Evaluate clinical resource requirements rather than allocating resources solely according to procedure frequency.
- Investigate high-cost procedures for operational improvement opportunities.
- Incorporate disease severity and historical utilization into future demand analysis.
- Assess continuity of care and preventive care utilization.
- Protect patient access and care quality when evaluating cost optimization opportunities.

---

## Statistical Findings

| Analytical Relationship | Pearson Correlation |
|---|---:|
| Disorder burden vs. procedure utilization | 0.724 |
| Disorder burden vs. encounter utilization | 0.632 |
| Procedure frequency vs. cumulative base cost | 0.494 |
| Encounter utilization vs. cumulative claim cost | 0.454 |

All four analyses identified positive linear associations.

Correlation does not establish causation or predictive accuracy. These analyses also represent different analytical units and may use different population inclusion criteria.

---

## Business Recommendations

### Healthcare Utilization

Evaluate patient reach, service frequency, and resource intensity as separate dimensions of healthcare demand.

### Financial Management

Investigate both high-cost services and high-volume services to identify opportunities for operational improvement without compromising care quality.

### Medication Affordability

Assess payer coverage, uncovered base costs, population reach, and clinical necessity when investigating potential medication access barriers.

### Clinical Complexity

Incorporate disease severity, treatment requirements, historical utilization, and continuity of care rather than relying solely on disorder counts.

### Resource Allocation

Evaluate staffing requirements, equipment, treatment duration, clinical urgency, and patient outcomes when making operational decisions.

---

## Technical Skills

### SQL & Database Management

- PostgreSQL
- Relational database design
- INNER JOIN and LEFT JOIN
- Common table expressions (CTEs)
- Subqueries
- Conditional aggregation
- FILTER clauses
- CASE statements
- COALESCE and NULL handling
- Window functions
- Partitioned ranking
- Patient-level aggregation
- Pearson correlation
- Financial calculation validation

### Data Preparation & Quality Assurance

- Python-based CSV repair
- Structural data validation
- Duplicate detection
- Missing value assessment
- Referential integrity assessment
- Data quality flagging
- Record reconciliation
- Data granularity validation

### Healthcare & Business Analytics

- Population health analysis
- Healthcare utilization segmentation
- Healthcare cost analysis
- Payer coverage assessment
- Medication affordability analysis
- Clinical procedure analysis
- Resource allocation
- Statistical interpretation
- Stakeholder-focused recommendations

---

## Analytical Limitations

- The project uses synthetic healthcare data and does not represent actual clinical populations.
- Recorded healthcare events do not necessarily establish completed services.
- Medication records do not confirm adherence.
- Uncovered medication base costs do not establish actual patient out-of-pocket expenses.
- Procedure base costs do not represent actual reimbursements or complete operational costs.
- Costs across healthcare tables may overlap and should not be combined without evaluating their definitions.
- Patient reach is cumulative across the available observation period.
- Disorder counts do not measure disease severity.
- Missing clinical reasons limit reason-specific procedure analysis.
- Unmatched patient and encounter identifiers restrict some integrated analyses.
- Correlation does not establish causation.
- Findings support analytical exploration rather than independently validated clinical recommendations.

---

## Future Development

### Phase 8 — Integrated Healthcare Analysis

- Integrate patient demographics, conditions, medications, encounters, and procedures.
- Investigate healthcare utilization across demographic and clinical groups.
- Evaluate relationships between chronic conditions and healthcare resource requirements.
- Investigate potential medication affordability and healthcare access barriers.
- Develop integrated patient-level analytical datasets.
- Explore additional factors associated with healthcare utilization and costs.

### Phase 9 — Data Visualization & Dashboard Development

- Develop interactive healthcare analytics dashboards.
- Visualize patient demographics and utilization patterns.
- Present medication coverage and affordability findings.
- Compare procedure frequency, patient reach, and financial impact.
- Communicate actionable insights to healthcare stakeholders.

---

## Project Status

**Phases 1–7: Analytical work completed**

**Next Phase: Integrated Healthcare Analysis**

This project continues to develop as an end-to-end demonstration of healthcare analytics, business intelligence, data quality assurance, and evidence-based healthcare decision-making.

