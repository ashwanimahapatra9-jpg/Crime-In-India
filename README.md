Crime in India — SQL Data Cleaning & Analysis Project
A structured SQL project (Crime_India.sql) focused on ingesting, cleaning, joining, and analyzing Indian crime statistics across states, union territories, years (2001–2022), crime categories, and source documents.


DATA SOURCE: NCRB Dataset available in Kaggle
https://www.kaggle.com/datasets/arjunsinghgangwar/ncrb-crime-20172022-with-25-crime-categories

Table of Contents 
Project Overview 
Database Schema
Data Cleaning Pipeline
Data Joining Strategy
Analysis & SQL Queries
    State & National Overview
    Comparative Deep Dive (UP vs. SK vs. LD)
    Vulnerable Groups & Specific Crime Scopes
    Enforcement, Conviction & Rates
    Data Quality & Document Provenance


Project Overview: This project transforms raw, multi-source crime records into a clean, analysis-ready relational database. 
It answers key questions about:
  National crime trends over two decades (2001–2022).
  State and Union Territory rankings for registered cases (IPC & SLL).
  Comparisons between high-volume states (Uttar Pradesh), low-volume states (Sikkim), and Union Territories (Lakshadweep).
  Vulnerable-group crimes (women, children, cybercrime, senior citizens).
  Arrest-to-case and conviction-to-case ratios.
  Source document reliability and disputed data tracking.

Database Schema

The project creates five relational tables:
crime_state_year
crime_india_year
documents
ref_states
ref_categories


Data Cleaning Pipeline

Before running analysis, the script performs systematic data standardization across all five tables:

Whitespace & Case Normalization: Applied TRIM(), UPPER(), and LOWER() to codes, categories, metrics, scopes, statuses, and file names.

Empty String Handling: Converted blank strings ('') in table_id, wayback_url, title_hint, state_code, state, category, and description to NULL.

Encoding & Typo Fixes: Replaced corrupted dash/encoding characters (â€“, â€, –, |) with standard hyphens (-) and corrected OCR/spacing typos (Foeti cide → Foeticide, Infanti cide → Infanticide, prostitu tion → prostitution).

Disputed Data Flagging: Automatically marked non-rate, non-percentage metrics with fractional values (value_ <> ROUND(value_)) in crime_india_year as disputed = TRUE.

Temporal Sanity Check: Ensured first_capture never exceeds last_capture in the documents table.

Deduplication Validation: Verified unique counts for state_code, state, and category in reference tables.



Data Joining Strategy

To enrich state-level crime facts with category descriptions and document metadata without losing records:

Used LEFT JOIN from crime_state_year to ref_categories (mapping 'other' to 'other_crime' via a CASE expression).

Used LEFT JOIN to documents on file_ to attach publisher, extension, status, and source URL metadata.

Included a row-count validation query comparing original_rows vs. joined_rows to ensure no unintended fan-out or duplication occurred.




Analysis & SQL Queries 
Below are the analytical questions answered by the project, along with the corresponding SQL queries and what each query computes. 


1. State & National Overview


Q1: Which states had the highest cases_registered in 2022?
SELECT
  state_code,
  state_,
  SUM(value_) AS total_cases
FROM crime_state_year
WHERE year_ = 2022
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND crime_category <> 'all_crimes'
GROUP BY state_code, state_
ORDER BY total_cases DESC
LIMIT 10;

Q2: How did total cases_registered across India change year by year (2001–2022)?
SELECT
  year_,
  SUM(value_) AS total_cases
FROM crime_india_year
WHERE metric = 'cases_registered'
  AND disputed = FALSE
  AND crime_category <> 'all_crimes'
GROUP BY year_
ORDER BY year_;


Q3: Which crime categories had the most cases_registered (with category descriptions)?.
SELECT
  c.crime_category,
  cat.description,
  SUM(c.value_) AS total_cases
FROM crime_state_year c
LEFT JOIN ref_categories cat
  ON CASE
       WHEN c.crime_category = 'other' THEN 'other_crime'
       ELSE c.crime_category
     END = cat.category
WHERE c.metric = 'cases_registered'
  AND c.disputed = FALSE
  AND c.crime_category <> 'all_crimes'
GROUP BY c.crime_category, cat.description
ORDER BY total_cases DESC;


Q4: Which state/UT had the highest vs. lowest registered cognizable cases (IPC + SLL) in 2022?
SELECT
  state_code,
  state_,
  SUM(value_) AS total_cognizable_cases
FROM crime_state_year
WHERE year_ = 2022
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND crime_head IN ('Total Cognizable IPC Crimes', 'Total Cognizable SLL Crimes')
GROUP BY state_code, state_
ORDER BY total_cognizable_cases DESC;


Q5: Which top 5 states account for the largest share of IPC + SLL cases in 2022?
SELECT
  state_code,
  state_,
  SUM(value_) AS total_cases
FROM crime_state_year
WHERE year_ = 2022
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND crime_head IN ('Total Cognizable IPC Crimes', 'Total Cognizable SLL Crimes')
GROUP BY state_code, state_
ORDER BY total_cases DESC
LIMIT 5;


2. Comparative Deep Dive (UP vs. SK vs. LD)

Q6: How do the highest state (UP), lowest full state (SK), and lowest UT (LD) compare side-by-side by crime category in 2022.
SELECT
  c.crime_category,
  cat.description,
  SUM(CASE WHEN c.state_code = 'UP' THEN c.value_ ELSE 0 END) AS uttar_pradesh,
  SUM(CASE WHEN c.state_code = 'SK' THEN c.value_ ELSE 0 END) AS sikkim,
  SUM(CASE WHEN c.state_code = 'LD' THEN c.value_ ELSE 0 END) AS lakshadweep
FROM crime_state_year c
LEFT JOIN ref_categories cat
  ON CASE WHEN c.crime_category = 'other' THEN 'other_crime' ELSE c.crime_category END = cat.category
WHERE c.year_ = 2022
  AND c.metric = 'cases_registered'
  AND c.disputed = FALSE
  AND c.source_ = 'state_table'
  AND c.scope_ IN ('ipc', 'sll')
  AND c.crime_category <> 'all_crimes'
  AND c.state_code IN ('UP', 'SK', 'LD')
GROUP BY c.crime_category, cat.description
ORDER BY uttar_pradesh DESC;

Q7: How did UP vs. SK vs. LD trend year-by-year from 2015 to 2022?
SELECT
  year_,
  SUM(CASE WHEN state_code = 'UP' THEN value_ ELSE 0 END) AS uttar_pradesh,
  SUM(CASE WHEN state_code = 'SK' THEN value_ ELSE 0 END) AS sikkim,
  SUM(CASE WHEN state_code = 'LD' THEN value_ ELSE 0 END) AS lakshadweep
FROM crime_state_year
WHERE year_ BETWEEN 2015 AND 2022
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND crime_head IN ('Total Cognizable IPC Crimes', 'Total Cognizable SLL Crimes')
GROUP BY year_
ORDER BY year_;

Q8: How do UP, SK, and LD compare across vulnerable-group scopes (women, children, cyber, senior_citizens) in 2022?
SELECT
  scope_,
  SUM(CASE WHEN state_code = 'UP' THEN value_ ELSE 0 END) AS uttar_pradesh,
  SUM(CASE WHEN state_code = 'SK' THEN value_ ELSE 0 END) AS sikkim,
  SUM(CASE WHEN state_code = 'LD' THEN value_ ELSE 0 END) AS lakshadweep
FROM crime_state_year
WHERE year_ = 2022
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND scope_ IN ('women', 'children', 'cyber', 'senior_citizens')
  AND crime_category <> 'all_crimes'
GROUP BY scope_
ORDER BY uttar_pradesh DESC;


3. Vulnerable Groups & Specific Crime ScopesQ9:

Q9.Which states had the highest cybercrime cases in 2022?
SELECT
  state_code,
  state_,
  SUM(value_) AS cyber_cases
FROM crime_state_year
WHERE year_ = 2022
  AND scope_ = 'cyber'
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND crime_category <> 'all_crimes'
GROUP BY state_code, state_
ORDER BY cyber_cases DESC
LIMIT 10;

Q10: Which states reported the highest crimes against women in 2022?
SELECT
  state_code,
  state_,
  SUM(value_) AS crimes_against_women
FROM crime_state_year
WHERE year_ = 2022
  AND scope_ = 'women'
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND crime_head = 'Total Crime against Women (IPC+SLL)'
GROUP BY state_code, state_
ORDER BY crimes_against_women DESC
LIMIT 10;

Q11: Which specific crime_head offenses are most common across all states in 2022? 
SELECT
  crime_head,
  crime_category,
  SUM(value_) AS total_cases
FROM crime_state_year
WHERE year_ = 2022
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND scope_ = 'ipc'
  AND crime_category <> 'all_crimes'
GROUP BY crime_head, crime_category
ORDER BY total_cases DESC
LIMIT 15;

Q12: How did India-wide cybercrime cases grow from 2014 to 2022 (crime_india_year)?Answer Approach: Tracks national-level cybercrime cases_registered over time from crime_india_year.SELECT
  year_,
  SUM(value_) AS india_cyber_cases
FROM crime_india_year
WHERE scope_ = 'cyber'
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND crime_category <> 'all_crimes'
GROUP BY year_
ORDER BY year_;


4. Enforcement, Conviction & Rates

Q13: What is the ratio of persons arrested to cases registered in UP vs. SK in 2022?
SELECT
  state_code,
  state_,
  SUM(CASE WHEN metric = 'cases_registered' THEN value_ ELSE 0 END) AS cases_registered,
  SUM(CASE WHEN metric = 'persons_arrested' THEN value_ ELSE 0 END) AS persons_arrested,
  ROUND(
    SUM(CASE WHEN metric = 'persons_arrested' THEN value_ ELSE 0 END) /
    NULLIF(SUM(CASE WHEN metric = 'cases_registered' THEN value_ ELSE 0 END), 0),
    2
  ) AS arrests_per_case
FROM crime_state_year
WHERE year_ = 2022
  AND state_code IN ('UP', 'SK')
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND scope_ = 'ipc'
  AND crime_category <> 'all_crimes'
GROUP BY state_code, state_;


Q14: Which crime categories have the highest conviction-to-cases ratio across states in 2022?
SELECT
  crime_category,
  SUM(CASE WHEN metric = 'cases_registered' THEN value_ ELSE 0 END) AS registered,
  SUM(CASE WHEN metric = 'cases_convicted' THEN value_ ELSE 0 END) AS convicted,
  ROUND(
    100.0 * SUM(CASE WHEN metric = 'cases_convicted' THEN value_ ELSE 0 END) /
    NULLIF(SUM(CASE WHEN metric = 'cases_registered' THEN value_ ELSE 0 END), 0),
    2
  ) AS conviction_pct
FROM crime_state_year
WHERE year_ = 2022
  AND disputed = FALSE
  AND source_ = 'state_table'
  AND scope_ = 'ipc'
  AND crime_category <> 'all_crimes'
GROUP BY crime_category
ORDER BY conviction_pct DESC;

Q15: What are the national crime rates (metric = 'rate') by category in 2022?
SELECT
  crime_category,
  ROUND(AVG(value_), 2) AS avg_crime_rate,
  MAX(value_) AS max_crime_rate
FROM crime_india_year
WHERE year_ = 2022
  AND metric = 'rate'
  AND disputed = FALSE
GROUP BY crime_category
ORDER BY avg_crime_rate DESC;

5. Data Quality & Document ProvenanceQ16: Which publishers and document types contributed the most extracted facts?Answer Approach: Groups documents by publisher and file extension (ext), counting total documents and summing n_facts.SELECT
  publisher,
  ext,
  COUNT(*) AS doc_count,
  SUM(n_facts) AS total_facts
FROM documents
GROUP BY publisher, ext
ORDER BY total_facts DESC;
Q17: Which years have the most disputed rows in crime_state_year?Answer Approach: Counts rows flagged with disputed = TRUE per year to highlight periods requiring extra data validation.SELECT
  year_,
  COUNT(*) AS disputed_rows
FROM crime_state_year
WHERE disputed = TRUE
GROUP BY year_
ORDER BY disputed_rows DESC;


Q18: Which source documents generated the most rows in crime_state_year?
SELECT
  d.file_,
  d.publisher,
  d.title_hint,
  d.year_hint,
  COUNT(*) AS rows_in_state_table
FROM crime_state_year c
JOIN documents d
  ON c.file_ = d.file_
GROUP BY d.file_, d.publisher, d.title_hint, d.year_hint
ORDER BY rows_in_state_table DESC
LIMIT 10;

Q19: How many documents were parsed cleanly vs. had low confidence or no tables?
SELECT
  status,
  ext,
  COUNT(*) AS total_files,
  SUM(n_facts) AS total_extracted_facts
FROM documents
GROUP BY status, ext
ORDER BY total_files DESC;


How to RunCreate Database: Initialize a PostgreSQL, MySQL, or compatible relational database.
Create Tables: Run Section 1 (CREATE TABLE statements) from Crime_India.sql.
Import Data: Load your CSV/source data into crime_state_year, crime_india_year, documents, ref_states, and ref_categories.Execute Script: Run the cleaning, joining, and analysis sections in Crime_India.sql.
