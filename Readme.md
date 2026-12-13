# Phase III Hypertension Clinical Statistical Programming Portfolio

## 📌 Project Overview

This repository contains an end-to-end clinical statistical programming portfolio project simulating the workflow of a Clinical Statistical Programmer working on a **Phase III, Randomized, Double-Blind, Placebo-Controlled Clinical Trial (HTN101-301)** evaluating HTN-101 50 mg in 100 subjects with essential hypertension.

The project demonstrates the implementation of CDISC standards, clinical data transformation, ADaM dataset development, statistical analysis, TLF generation, independent QC programming, and data validation using SAS and R.

**Project Goal:** Demonstrate practical proficiency in SAS Programming, R Programming, CDISC SDTM & ADaM standards, Table and Listing generation, independent QC, and Pinnacle 21 validation.

---

## 🛠️ Technology Stack

| Category | Technologies |
|---|---|
| Programming Languages | SAS 9.4, R |
| Clinical Data Standards | CDISC SDTM-IG 3.2, ADaM-IG 1.3 |
| Metadata Standards | Define-XML 2.1 |
| Validation | Pinnacle 21 Community |
| Development Tools | SAS Studio, VS Code, RStudio |
| Version Control | Git & GitHub |
| Data Management | CSV, SAS Datasets, XPT, Excel, Word |

---

## 📂 Repository Structure

```text
phase3-hypertension-statistical-programming/
│
├── docs/
│   ├── protocol/
│   ├── acrf/
│   ├── sap/
│   └── specifications/
│
├── data/
│   ├── raw/
│   ├── sdtm/
│   └── adam/
│
├── programs/
│   ├── r/
│   │   └── raw_data_generation
│   │
│   ├──qc/
│   │  ├── sdtm/
│   │  └── adam/
│   │
│   ├──tlf/
│   │
│   └── sas/
│       ├── sdtm/
│       └── adam/
│ 
├── Logs/
│   ├── sdtm/
│   ├── adam/
│   └── TLFs/
│       
├── validation/
│   ├── adam_QC_Logs/
│   ├── sdtm_QC_Logs/
│   └── reports/
│
├── output/
│   ├── tables/
│   ├── listings/
│   ├── figures/
│   └── define-xml
│
└── README.md
```

---

## 📊 Key Project Deliverables

### 1. Raw Data Generation
- Generated synthetic clinical trial data using R.
- Created realistic subject-level and visit-level clinical datasets.
- Simulated demographics, adverse events, vital signs, laboratory results, exposure, concomitant medications, and disposition data.
- Incorporated realistic missing data and clinical scenarios.

### 2. SDTM Implementation

Programmed and mapped the following SDTM domains:

| Domain | Description | Status |
|---|---|---|
| DM | Demographics | Completed |
| AE | Adverse Events | Completed |
| EX | Exposure | Completed |
| VS | Vital Signs | Completed |
| LB | Laboratory Test Results | Completed |
| TS | Trial Summary | Completed |
| DS | Disposition | Completed |

Implemented SDTM variables, controlled terminology, domain structures, and relevant date and study-day derivations.

### 3. ADaM Dataset Development

| Dataset | Description | Status |
|---|---|---|
| ADSL | Subject-Level Analysis Dataset | Completed |
| ADAE | Adverse Event Analysis Dataset | Completed |
| ADVS | Vital Signs Analysis Dataset | Completed|
| ADLB | Laboratory Analysis Dataset | Planned |

**Key ADaM programming concepts implemented:**
- Subject-level analysis dataset development.
- Treatment and population flags.
- Baseline and analysis date derivations.
- Treatment-emergent adverse event (TEAE) flag derivation.
- Analysis parameter and analysis value derivations.
- CDISC-compliant variable attributes and metadata.

### 4. Tables, Listings and Figures (TLFs)

| Output | Description | Status |
|---|---|---|
| Table 14.1.1 | Subject Disposition | Completed |
| Table 14.2.1 | Demographic and Baseline Characteristics | Completed |
| Demographics Listing | Subject-Level Demographics Listing | Completed |
│ Mean SBP Figure │ Mean (SE) Systolic Blood Pressure by Visit and Treatment Group │ Completed |

Generated clinical outputs using SAS procedures, including PROC REPORT and supporting statistical procedures.

### 5. Independent QC Programming

Completed independent QC programming for:

 **SDTM:** 
- **DM:** Demographics 
- **AE:** Adverse Events
- **EX:** Exposure
- **LB:** Laboratory
- **VS:** Vital Signs

 **ADaM:**
- **ADSL:** Subject-level analysis dataset validation.
- **ADAE:** Adverse event analysis dataset validation.
- **ADVS:** Vital Signs Analysis Dataset validation.

Performed dataset comparisons and checked derivations, variable attributes, observations, and analysis consistency.

### 6. Pinnacle 21 Validation

- Executed Pinnacle 21 Community validation for SDTM and ADaM datasets.
- Generated and reviewed validation reports.
- Evaluated CDISC conformance findings and metadata-related issues.
- Reviewed dataset structure, variable attributes, and standard compliance.

---

## 📈 Project Progress

| Component | Current Status |
|---|---|
| Raw Data Generation (R) | Completed |
| SDTM Programming | Completed |
| ADaM – ADSL | Completed |
| ADaM – ADAE | Completed |
| ADaM – ADVS | Completed |
| ADaM – ADLB | Planned |
| Table 14.1.1 | Completed |
| Table 14.2.1 | Completed |
| Demographics Listing | Completed |
│ Mean SBP │ Figure │ Complted │ 
| Independent QC – DM | Completed |
| Independent QC – AE | Completed |
| Independent QC – EX | Completed |
| Independent QC – LB | Completed |
| Independent QC – VS | Completed |
| Independent QC – ADSL | Completed |
| Independent QC – ADAE | Completed |
| Independent QC – ADVS | Completed |
| Pinnacle 21 SDTM and ADaM Validation | Completed |
| Define-XML | In Progress |

---

## 🚀 How to Run

1. Clone this repository:

```bash
git clone <repository-url>
```

2. Run the R raw data generation program:

```text
programs/r/01_generate_raw_data.R
```

3. Initialize SAS libraries, project paths and importing raw data :

```text
programs/sas/admin/00_setup.sas
```

4. Execute the SDTM domain programs.

5. Execute the ADaM dataset programs.

6. Run the independent QC programs.

7. Execute the TLF programs to generate tables and listings.

8. Run Pinnacle 21 Community to review dataset compliance.

---

## 🎯 Skills Demonstrated

- SAS Base Programming (SAS 9.4)
- DATA Step Programming and PROC SQL
- Clinical Data Transformation
- CDISC SDTM and ADaM Standards
- Analysis Dataset Development
- Clinical Trial Data Derivations
- Statistical Summary Tables and Listings
- PROC REPORT and TLF Generation
- Independent QC Programming
- PROC COMPARE and Data Validation
- Pinnacle 21 Community
- R Programming for Clinical Data Generation
- Git and GitHub Version Control

---

## ⚠️ Disclaimer

This is a simulated educational portfolio project. All clinical trial data, sponsor information, treatment details, and study documentation are fictional and generated for learning and demonstration purposes.

This project is not associated with an actual clinical trial or pharmaceutical sponsor and is not intended for regulatory submission.

---

**Project:** HTN101-301  
**Domain:** Clinical Statistical Programming  
**Primary Technologies:** SAS 9.4 | R | CDISC SDTM | CDISC ADaM