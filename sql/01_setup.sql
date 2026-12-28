/* Step 1: the database, the three CSV files, and two views that clean them.
   Run it once from the top (F5, about a minute). It only adds, so a second run leaves the tables as they are.
   Put the CSV files in C:\jobs, or change that folder in the three BULK INSERT lines. */

IF DB_ID('JobMarket') IS NULL CREATE DATABASE JobMarket;
GO
USE JobMarket;
GO

IF OBJECT_ID('dbo.job_postings_fact') IS NULL
CREATE TABLE dbo.job_postings_fact (
    job_id                int           NOT NULL PRIMARY KEY,
    company_id            int           NOT NULL,
    job_title_short       varchar(30)   NOT NULL,
    job_title             nvarchar(200) NULL,
    job_location          nvarchar(200) NULL,
    job_via               nvarchar(200) NULL,
    job_schedule_type     nvarchar(100) NULL,
    job_work_from_home    varchar(5)    NULL,
    search_location       nvarchar(100) NULL,
    job_posted_date       datetime2(0)  NOT NULL,
    job_no_degree_mention varchar(5)    NULL,
    job_health_insurance  varchar(5)    NULL,
    job_country           nvarchar(100) NULL,
    salary_rate           varchar(10)   NULL,
    salary_year_avg       float         NULL,
    salary_hour_avg       float         NULL
);

IF OBJECT_ID('dbo.skills_dim') IS NULL
CREATE TABLE dbo.skills_dim (
    skill_id int         NOT NULL PRIMARY KEY,
    skills   varchar(50) NOT NULL,
    type     varchar(30) NULL
);

-- one ad asks for many tools and one tool is in many ads, so a table stands between them
IF OBJECT_ID('dbo.skills_job_dim') IS NULL
CREATE TABLE dbo.skills_job_dim (
    job_id   int NOT NULL REFERENCES dbo.job_postings_fact (job_id),
    skill_id int NOT NULL REFERENCES dbo.skills_dim (skill_id),
    PRIMARY KEY (job_id, skill_id)
);
GO

IF NOT EXISTS (SELECT 1 FROM dbo.job_postings_fact)
BULK INSERT dbo.job_postings_fact FROM 'C:\jobs\job_postings_fact.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);

IF NOT EXISTS (SELECT 1 FROM dbo.skills_dim)
BULK INSERT dbo.skills_dim FROM 'C:\jobs\skills_dim.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);

-- CHECK_CONSTRAINTS: a line whose ad or tool does not exist stops the load
IF NOT EXISTS (SELECT 1 FROM dbo.skills_job_dim)
BULK INSERT dbo.skills_job_dim FROM 'C:\jobs\skills_job_dim.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK, CHECK_CONSTRAINTS);
GO

-- One line = one tool named in one Data Analyst ad.
-- Two spellings of a tool become one name, and DISTINCT keeps an ad that used both from counting twice.
-- "go" and "flow" are left out: Business Analyst ads name them as often as Data Analyst ads do,
-- so they are mostly the ordinary words and not the programming tools.
CREATE OR ALTER VIEW dbo.vAdTool AS
SELECT DISTINCT
       p.job_id,
       CASE s.skills
            WHEN 'powerbi'   THEN 'power bi'
            WHEN 'sqlserver' THEN 'sql server'
            WHEN 't-sql'     THEN 'sql'
            WHEN 'no-sql'    THEN 'nosql'
            ELSE s.skills
       END AS tool
FROM dbo.job_postings_fact AS p
JOIN dbo.skills_job_dim    AS b ON b.job_id = p.job_id
JOIN dbo.skills_dim        AS s ON s.skill_id = b.skill_id
WHERE p.job_title_short = 'Data Analyst'
  AND s.skills NOT IN ('go', 'flow');
GO

-- One line = one ad that names at least one tool.
-- Job boards post the same ad again and again, once for every emirate. The same company, country, title and tools
-- count once, and the oldest one stays.
CREATE OR ALTER VIEW dbo.vAd AS
WITH lists AS (
    SELECT job_id,
           COUNT(*) AS tools,
           STRING_AGG(CAST(tool AS varchar(8000)), ',') WITHIN GROUP (ORDER BY tool) AS tool_list
    FROM dbo.vAdTool
    GROUP BY job_id
), numbered AS (
    SELECT p.job_id, p.job_country, p.job_location, l.tools, l.tool_list,
           ROW_NUMBER() OVER (
               PARTITION BY p.company_id, p.job_country, LOWER(TRIM(p.job_title)) COLLATE Latin1_General_BIN2, l.tool_list
               ORDER BY p.job_posted_date, p.job_id) AS copy_no
    FROM dbo.job_postings_fact AS p
    JOIN lists AS l ON l.job_id = p.job_id
)
SELECT job_id, job_country, job_location, tools, tool_list
FROM numbered
WHERE copy_no = 1;
GO

SELECT 'job_postings_fact' AS [table], COUNT(*) AS [rows], 787686 AS rows_in_the_file FROM dbo.job_postings_fact
UNION ALL
SELECT 'skills_dim', COUNT(*), 259 FROM dbo.skills_dim
UNION ALL
SELECT 'skills_job_dim', COUNT(*), 3669604 FROM dbo.skills_job_dim;
