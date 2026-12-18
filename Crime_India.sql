--1. Setting up table
CREATE TABLE crime_state_year (
  state_code  VARCHAR(5),
  state_       VARCHAR(60),
  year_       INT,
  scope_       VARCHAR(30),
  crime_head  TEXT,
  crime_category VARCHAR(40),
  metric      VARCHAR(30),
  value_       NUMERIC,
  disputed    BOOLEAN,
  source_      VARCHAR(20),
  table_id    VARCHAR(20),
  file_        VARCHAR(30)
);

CREATE TABLE crime_india_year (
  year_       INT,
  scope_       VARCHAR(30),
  crime_head  TEXT,
  crime_category VARCHAR(40),
  metric      VARCHAR(30),
  value_       NUMERIC,
  disputed    BOOLEAN,
  checked     BOOLEAN,
  table_id    VARCHAR(20),
  file_        VARCHAR(30)
);

CREATE TABLE documents (
  file_          VARCHAR(30),
  raw_path      VARCHAR(60),
  ext           VARCHAR(10),
  bytes         NUMERIC,
  publisher     VARCHAR(200),
  title_hint    VARCHAR(200),
  year_hint     NUMERIC,
  source_url    TEXT,
  wayback_url   TEXT,
  first_capture BIGINT,
  last_capture  BIGINT,
  n_urls        INT,
  status        VARCHAR(30),
  n_facts       INT
);

CREATE TABLE ref_states (state_code VARCHAR(5) PRIMARY KEY, state VARCHAR(60));
CREATE TABLE ref_categories (category VARCHAR(40) PRIMARY KEY, description VARCHAR(200));

--Loading Dataset and Cross Examining 

SELECT * FROM crime_state_year;
SELECT * FROM crime_india_year;
SELECT * FROM documents;
SELECT * FROM ref_states;
SELECT * FROM ref_categories;

--Cleaning Dataset--

--Cleaning table crime_state_year
UPDATE crime_state_year
SET
  state_code     = UPPER(TRIM(state_code)),
  state_         = TRIM(state_),
  scope_         = LOWER(TRIM(scope_)),
  crime_category = LOWER(TRIM(crime_category)),
  metric         = LOWER(TRIM(metric)),
  source_        = LOWER(TRIM(source_)),
  table_id       = UPPER(TRIM(table_id)),
  file_          = TRIM(file_);

UPDATE crime_state_year
SET table_id = NULL
WHERE table_id = '';

UPDATE crime_state_year
SET crime_head = REPLACE(crime_head, 'â€“', '-')
WHERE crime_head LIKE '%â€“%';

UPDATE crime_state_year
SET crime_head = REPLACE(crime_head, 'â€', '-')
WHERE crime_head LIKE '%â€%';

UPDATE crime_state_year
SET crime_head = REPLACE(crime_head, 'Foeti cide', 'Foeticide')
WHERE crime_head LIKE '%Foeti cide%';

UPDATE crime_state_year
SET crime_head = REPLACE(crime_head, 'Infanti cide', 'Infanticide')
WHERE crime_head LIKE '%Infanti cide%';

UPDATE crime_state_year
SET crime_head = REPLACE(crime_head, 'prostitu tion', 'prostitution')
WHERE crime_head LIKE '%prostitu tion%';

SELECT * FROM crime_state_year;

--Cleaning table crime_india_year
UPDATE crime_india_year
SET
  scope_         = LOWER(TRIM(scope_)),
  crime_head     = TRIM(crime_head),
  crime_category = LOWER(TRIM(crime_category)),
  metric         = LOWER(TRIM(metric)),
  table_id       = UPPER(TRIM(table_id)),
  file_          = TRIM(file_);

UPDATE crime_india_year
SET table_id = NULL
WHERE table_id = '';

UPDATE crime_india_year
SET crime_head = REPLACE(crime_head, '–', '-')
WHERE crime_head LIKE '%–%';

UPDATE crime_india_year
SET crime_head = REPLACE(crime_head, ' | ', ' - ')
WHERE crime_head LIKE '% | %';

UPDATE crime_india_year
SET crime_head = REPLACE(crime_head, 'Foeti cide', 'Foeticide')
WHERE crime_head LIKE '%Foeti cide%';

UPDATE crime_india_year
SET crime_head = REPLACE(crime_head, 'Infanti cide', 'Infanticide')
WHERE crime_head LIKE '%Infanti cide%';

UPDATE crime_india_year
SET crime_head = REPLACE(crime_head, 'prostitu tion', 'prostitution')
WHERE crime_head LIKE '%prostitu tion%';

UPDATE crime_india_year
SET disputed = TRUE
WHERE metric NOT IN ('rate', 'percentage')
  AND value_ <> ROUND(value_);

SELECT * FROM crime_india_year;

--Cleaning documents--
UPDATE documents
SET
  file_      = TRIM(file_),
  raw_path   = TRIM(raw_path),
  ext        = LOWER(TRIM(ext)),
  publisher  = TRIM(publisher),
  title_hint = TRIM(title_hint),
  source_url = TRIM(source_url),
  wayback_url = TRIM(wayback_url),
  status     = LOWER(TRIM(status));

UPDATE documents
SET wayback_url = NULL
WHERE wayback_url = '';

UPDATE documents
SET title_hint = NULL
WHERE title_hint = '';

UPDATE documents
SET title_hint = REPLACE(title_hint, '  ', ' ')
WHERE title_hint LIKE '%  %';

UPDATE documents
SET first_capture = last_capture
WHERE first_capture IS NOT NULL
  AND last_capture IS NOT NULL
  AND first_capture > last_capture;

SELECT * FROM documents;

--Cleaning table ref_states
UPDATE ref_states
SET
  state_code = UPPER(TRIM(state_code)),
  state      = TRIM(state);

UPDATE ref_states
SET state_code = NULL
WHERE state_code = '';

UPDATE ref_states
SET state = NULL
WHERE state = '';

UPDATE ref_states
SET state = REPLACE(state, '  ', ' ')
WHERE state LIKE '%  %';

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT state_code) AS unique_codes,
  COUNT(DISTINCT state) AS unique_states
FROM ref_states;

--Cleaning table ref_categories
UPDATE ref_categories
SET
  category    = LOWER(TRIM(category)),
  description = TRIM(description);

UPDATE ref_categories
SET category = NULL
WHERE category = '';

UPDATE ref_categories
SET description = NULL
WHERE description = '';

UPDATE ref_categories
SET description = REPLACE(description, '  ', ' ')
WHERE description LIKE '%  %';

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT category) AS unique_categories
FROM ref_categories;

--Data Joining--
--Join crime_state_year with ref_categories
SELECT
  c.state_code,
  c.state_,
  c.year_,
  c.crime_head,
  c.crime_category,
  cat.description,
  c.metric,
  c.value_
FROM crime_state_year c
LEFT JOIN ref_categories cat
  ON c.crime_category = cat.category
LIMIT 20;

--Add documents to the Same Query
SELECT
  c.state_code,
  c.state_,
  c.year_,
  c.crime_head,
  c.crime_category,
  cat.description AS category_description,
  c.metric,
  c.value_,
  d.publisher,
  d.ext,
  d.status,
  d.source_url
FROM crime_state_year c
LEFT JOIN ref_categories cat
  ON CASE
       WHEN c.crime_category = 'other' THEN 'other_crime'
       ELSE c.crime_category
     END = cat.category
LEFT JOIN documents d
  ON c.file_ = d.file_
LIMIT 20;

SELECT
  (SELECT COUNT(*) FROM crime_state_year) AS original_rows,
  (SELECT COUNT(*)
   FROM crime_state_year c
   LEFT JOIN ref_categories cat
     ON CASE
          WHEN c.crime_category = 'other' THEN 'other_crime'
          ELSE c.crime_category
        END = cat.category
   LEFT JOIN documents d
     ON c.file_ = d.file_
  ) AS joined_rows;

--Answering Questions related to the dataset-

--Which states had the highest cases_registered in 2022?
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


--How did total cases_registered across India change year by year (2001–2022)?
SELECT
  year_,
  SUM(value_) AS total_cases
FROM crime_india_year
WHERE metric = 'cases_registered'
  AND disputed = FALSE
  AND crime_category <> 'all_crimes'
GROUP BY year_
ORDER BY year_;

--Which crime categories had the most cases_registered (with category descriptions)?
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

--Which publishers and document types contributed the most extracted facts?
SELECT
  publisher,
  ext,
  COUNT(*) AS doc_count,
  SUM(n_facts) AS total_facts
FROM documents
GROUP BY publisher, ext
ORDER BY total_facts DESC;

--Which state/UT had the highest vs. lowest registered cognizable cases (IPC + SLL) in 2022?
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

--How do the highest state (UP), lowest full state (SK), and lowest UT (LD) compare side-by-side by crime category in 2022?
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

--How did UP vs. SK vs. LD trend year-by-year from 2015 to 2022?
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


--How do UP, SK, and LD compare across vulnerable-group scopes (women, children, cyber, senior_citizens) in 2022?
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

--What is the ratio of persons arrested to cases registered in UP vs. SK in 2022?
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

--Which top 5 states account for the largest share of IPC + SLL cases in 2022?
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

--Which states had the highest cybercrime cases in 2022?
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

--Which states reported the highest crimes against women in 2022?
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

--Which crime categories have the highest conviction-to-cases ratio across states in 2022?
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

--Which specific crime_head offenses are most common across all states in 2022?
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

--How did India-wide cybercrime cases grow from 2014 to 2022 (crime_india_year)?
SELECT
  year_,
  SUM(value_) AS india_cyber_cases
FROM crime_india_year
WHERE scope_ = 'cyber'
  AND metric = 'cases_registered'
  AND disputed = FALSE
  AND crime_category <> 'all_crimes'
GROUP BY year_
ORDER BY year_;

--What are the national crime rates (metric = 'rate') by category in 2022?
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

--Which years have the most disputed rows in crime_state_year
SELECT
  year_,
  COUNT(*) AS disputed_rows
FROM crime_state_year
WHERE disputed = TRUE
GROUP BY year_
ORDER BY disputed_rows DESC;

--Which source documents (documents) generated the most rows in crime_state_year?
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

--How many documents in documents were parsed cleanly vs. had low confidence or no tables?
SELECT
  status,
  ext,
  COUNT(*) AS total_files,
  SUM(n_facts) AS total_extracted_facts
FROM documents
GROUP BY status, ext
ORDER BY total_files DESC;