# -----------------------------------------------------------------------------------------------------------------------------------
# 📊 US HOUSEHOLD INCOME PROJECT – DATA CLEANING
# Database   : alex_the_analyst_project_db
# Tables     : us_income, us_income_statistics
# Purpose    : Identify and fix schema issues, duplicates, and ensure data quality
# ------------------------------------------------------------------------------------------------------------------------------------

-- Switch to the project database
USE alex_the_analyst_project_db;

# -----------------------------------------------------------------------------------------------------------------------------------
# 1. 🔍 Initial Data Exploration
# ---------------------------------------------------------------------------------------------------------------------------------

-- Preview main income table
SELECT *
FROM us_income
LIMIT 10;

-- Preview income statistics table
SELECT *
FROM us_income_statistics
LIMIT 10;


# ---------------------------------------------------------------------------------------------------------------------------------------
# 2. 🛠️ Fixing Column Name Issues
# ----------------------------------------------------------------------------------------------------------------------------------------

-- The column 'ï»¿id' (caused by encoding issues during CSV import) should be renamed to 'id'
ALTER TABLE us_income_statistics 
RENAME COLUMN ï»¿id TO id;


# -------------------------------------------------------------------------------------------------------------------------------------
# 3. 📏 Row Counts – Checking Table Sizes
# ---------------------------------------------------------------------------------------------------------------------------------------

-- Count rows in us_income
SELECT COUNT(id) AS total_income_records
FROM us_income;

-- Count rows in us_income_statistics
SELECT COUNT(id) AS total_statistics_records
FROM us_income_statistics;


# -------------------------------------------------------------------------------------------------------------------------------
# 4. 🔎 Duplicate Check
# ------------------------------------------------------------------------------------------------------------------------------

-- Find duplicate records based on 'id' in us_income
SELECT id, COUNT(id) AS duplicate_count
FROM us_income
GROUP BY id
HAVING COUNT(id) > 1;


-- Inspect duplicate rows using ROW_NUMBER()
SELECT *
FROM (
    SELECT row_id,
           id,
           ROW_NUMBER() OVER (PARTITION BY id ORDER BY id) AS row_num
    FROM us_income
) duplicates
WHERE row_num > 1;


# ---------------------------------------------------------------------------------------------------------------------------------
# 5. ❌ Removing Duplicates
# ------------------------------------------------------------------------------------------------------------------------------------

-- Delete duplicate rows but keep the first occurrence
DELETE FROM us_income
WHERE row_id IN (
    SELECT row_id
    FROM (
        SELECT row_id,
               id,
               ROW_NUMBER() OVER (PARTITION BY id ORDER BY id) AS row_num
        FROM us_income
    ) duplicates
    WHERE row_num > 1
);

# ------------------------------------------------------------------------------------------------
# 6) RE-CHECK DUPLICATES
# Context:
# - Ensure no duplicate IDs remain after initial cleaning.
# ------------------------------------------------------------------------------------------------

SELECT id, COUNT(id) AS duplicate_count
FROM us_income
GROUP BY id
HAVING COUNT(id) > 1;
-- ✅ Confirms no duplicate IDs remain after Part 1 cleaning.


# ------------------------------------------------------------------------------------------------
# 7) STATE NAME STANDARDIZATION
# Context:
# - Fix typos and inconsistent casing in State_Name column.
# ------------------------------------------------------------------------------------------------

-- Inspect distinct state names
SELECT DISTINCT(State_Name), COUNT(State_Name) AS state_count
FROM us_income
GROUP BY State_Name
ORDER BY State_Name;

-- Fix typo: "georia" → "Georgia"
UPDATE us_income
SET State_Name = 'Georgia'
WHERE State_Name = 'georia';

-- Fix lowercase: "alabama" → "Alabama"
UPDATE us_income
SET State_Name = 'Alabama'
WHERE State_Name = 'alabama';

-- Verify distinct state abbreviations
SELECT DISTINCT State_ab
FROM us_income
ORDER BY State_ab;


# ------------------------------------------------------------------------------------------------
# 8) PLACE COLUMN CLEANUP
# Context:
# - Identify and fix missing Place values using County/City references.
# ------------------------------------------------------------------------------------------------

-- Check rows where Place is empty
SELECT *
FROM us_income
WHERE Place = ''
ORDER BY id;

-- Example fix: Assign "Autaugaville" where County and City context is known
UPDATE us_income
SET Place = 'Autaugaville'
WHERE County = 'Autauga County'
  AND City = 'Vinemont';


# ------------------------------------------------------------------------------------------------
# 9) TYPE COLUMN STANDARDIZATION
# Context:
# - Normalize inconsistent type labels (Boroughs, CPD, etc.).
# ------------------------------------------------------------------------------------------------

-- Distribution of values in Type column
SELECT Type, COUNT(Type) AS type_count
FROM us_income
GROUP BY Type
ORDER BY type_count DESC;

-- Standardize common inconsistencies
UPDATE us_income
SET Type = 'Borough'
WHERE Type = 'Boroughs';

UPDATE us_income
SET Type = 'CDP'
WHERE Type = 'CPD';


# ------------------------------------------------------------------------------------------------
# 10) LAND/WATER AREA VALIDATION
# Context:
# - Identify rows with invalid land/water area values.
# ------------------------------------------------------------------------------------------------

SELECT AWater, ALand
FROM us_income
WHERE ALand = 0 
   OR ALand = '' 
   OR ALand IS NULL;
-- ⚠️ These rows may require manual inspection or data imputation.


#-------------------------------------------Exploratory Data Analysis------------------------------------------------------------------

# ------------------------------------------------------------------------------------------------
# 2.1) TOP STATES BY TOTAL LAND / WATER AREA
# Context:
# - Aggregate ALand/AWater to identify states with the largest footprints.
# - Units typically come from Census TIGER/ACS (square meters).
# ------------------------------------------------------------------------------------------------

-- Top 5 states by total land area
SELECT 
  State_Name,
  SUM(ALand)  AS total_land,
  SUM(AWater) AS total_water
FROM us_income
GROUP BY State_Name
ORDER BY total_land DESC
LIMIT 5;

-- Top 5 states by total water area
SELECT 
  State_Name,
  SUM(ALand)  AS total_land,
  SUM(AWater) AS total_water
FROM us_income
GROUP BY State_Name
ORDER BY total_water DESC
LIMIT 5;


# ------------------------------------------------------------------------------------------------
# 2.2) STATE-LEVEL INCOME STATS (JOIN WITH us_income_statistics)
# Context:
# - Join income with statistics to compute Mean & Median at the state level.
# - Exclude zero/NULL Mean values to avoid skewed averages.
# ------------------------------------------------------------------------------------------------

-- Bottom 5 states by avg Mean income
SELECT 
  u.State_Name,
  ROUND(AVG(us.Mean),   1) AS avg_mean_income,
  ROUND(AVG(us.Median), 1) AS avg_median_income
FROM us_income u
JOIN us_income_statistics us
  ON u.id = us.id
WHERE us.Mean IS NOT NULL AND us.Mean <> 0
GROUP BY u.State_Name
ORDER BY avg_mean_income ASC
LIMIT 5;

-- Top 5 states by avg Mean income
SELECT 
  u.State_Name,
  ROUND(AVG(us.Mean),   1) AS avg_mean_income,
  ROUND(AVG(us.Median), 1) AS avg_median_income
FROM us_income u
JOIN us_income_statistics us
  ON u.id = us.id
WHERE us.Mean IS NOT NULL AND us.Mean <> 0
GROUP BY u.State_Name
ORDER BY avg_mean_income DESC
LIMIT 5;


# ------------------------------------------------------------------------------------------------
# 2.3) INCOME BY PLACE TYPE
# Context:
# - Compare income across geographic "Type" categories (City, CDP, Borough, etc.).
# - Keep categories with more than 100 records for statistical reliability.
# ------------------------------------------------------------------------------------------------

SELECT 
  u.Type,
  COUNT(*)                  AS sample_size,
  ROUND(AVG(us.Mean),   1)  AS avg_mean_income,
  ROUND(AVG(us.Median), 1)  AS avg_median_income
FROM us_income u
JOIN us_income_statistics us
  ON u.id = us.id
WHERE us.Mean IS NOT NULL AND us.Mean <> 0
GROUP BY u.Type
HAVING COUNT(*) > 100
ORDER BY avg_median_income DESC;


# ------------------------------------------------------------------------------------------------
# 2.4) STATES WITH "COMMUNITY" PLACE TYPE
# Context:
# - Identify which states have rows where Type = 'Community'.
# ------------------------------------------------------------------------------------------------

SELECT DISTINCT State_Name
FROM us_income
WHERE Type = 'Community'
ORDER BY State_Name;


# ------------------------------------------------------------------------------------------------
# 2.5) TOP 10 CITIES BY AVERAGE MEAN INCOME
# Context:
# - Rank cities by average Mean income across states.
# - Useful for "Top Affluent Cities" analysis (subject to data coverage).
# ------------------------------------------------------------------------------------------------

SELECT 
  u.State_Name,
  u.City,
  ROUND(AVG(us.Mean), 1) AS avg_mean_income
FROM us_income u
JOIN us_income_statistics us
  ON u.id = us.id
WHERE us.Mean IS NOT NULL AND us.Mean <> 0
GROUP BY u.State_Name, u.City
ORDER BY avg_mean_income DESC
LIMIT 10;



























