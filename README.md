
---

## 🛠️ Tech Stack
- **Database:** MySQL 8+  
- **Language:** SQL (with CTEs, Window Functions, Aggregations)  

---

## 📊 Workflow

### **1. Data Cleaning**
- Fix BOM encoding issue (`ï»¿id` → `id`) in `us_income_statistics`.  
- Remove duplicate records using `ROW_NUMBER()`.  
- Standardize `State_Name` (fix typos like `georia` → `Georgia`).  
- Fix missing `Place` values where possible.  
- Normalize `Type` (e.g., `CPD` → `CDP`).  
- Validate `ALand` and `AWater` (flag `0` or nulls).  

### **2. Exploratory Data Analysis**
- **2.1** Top states by total **land & water area**.  
- **2.2** Bottom/Top 5 states by **avg Mean/Median income**.  
- **2.3** Income by **place type** (Cities, CDPs, Boroughs).  
- **2.4** States containing **"Community"** type.  
- **2.5** Top 10 cities by **average Mean income**.  

### **3. Advanced EDA** *(optional extensions)*
- **2.6** Income deciles & quartiles using NTILE.  
- **2.7** Skewness (Mean vs Median gap).  
- **2.8** Outlier detection (Z-scores, MAD).  
- **2.9** Correlations between income and Population/Land/Water.  
- **2.10** Regional rollups (Northeast, Midwest, South, West).  
- **2.11+** Gini coefficient, winsorized averages, league tables, etc.  

---

## 🗂️ Schema

### Tables
**`us_income`**
| Column       | Description                  |
|--------------|------------------------------|
| row_id       | Internal row identifier      |
| id           | Primary key (join to stats)  |
| State_Name   | State full name              |
| State_ab     | State abbreviation           |
| County       | County name                  |
| City         | City name                    |
| Place        | Place name                   |
| Type         | Place type (City, CDP, etc.) |
| ALand        | Land area (m²)               |
| AWater       | Water area (m²)              |
| Population   | Population count             |
| Lat, Lon     | Coordinates                  |

**`us_income_statistics`**
| Column   | Description                          |
|----------|--------------------------------------|
| id       | Foreign key (join to us_income)      |
| State_Name | State name                         |
| Mean     | Mean household income                |
| Median   | Median household income              |
| Stdev    | Standard deviation of income         |
| sum_w    | Weighted sum (sampling weight)       |

---

## 🔗 ER Diagram

```mermaid
erDiagram
    US_INCOME {
        BIGINT row_id
        BIGINT id PK
        VARCHAR State_Name
        VARCHAR State_ab
        VARCHAR County
        VARCHAR City
        VARCHAR Place
        VARCHAR Type
        BIGINT ALand
        BIGINT AWater
        BIGINT Population
        FLOAT Lat
        FLOAT Lon
    }

    US_INCOME_STATISTICS {
        BIGINT id PK, FK
        VARCHAR State_Name
        INT Mean
        INT Median
        INT Stdev
        FLOAT sum_w
    }

    US_INCOME ||--o{ US_INCOME_STATISTICS : "id"
