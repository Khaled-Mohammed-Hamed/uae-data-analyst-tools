-- Somebody knows SQL, Excel, Python and Tableau. Which tool next opens the most ads in the UAE?
-- An ad is covered when nothing it names is missing. When exactly one tool is missing, that tool alone opens the ad,
-- so counting those ads by the missing tool gives the answer.
-- An ad that names Tableau and Power BI may need both, or accept either one. The ad does not say, so both readings are counted.
WITH known AS (
    SELECT tool FROM (VALUES ('sql'), ('excel'), ('python'), ('tableau')) AS v (tool)
), readings AS (
    SELECT reading FROM (VALUES ('both are needed'), ('one of the two is enough')) AS v (reading)
), needs AS (
    SELECT r.reading, a.job_id, t.tool, k.tool AS known_tool
    FROM dbo.vAd AS a
    JOIN dbo.vAdTool AS t ON t.job_id = a.job_id
    CROSS JOIN readings AS r
    LEFT JOIN known AS k ON k.tool = t.tool
    WHERE a.job_country = 'United Arab Emirates'
      AND NOT (r.reading = 'one of the two is enough' AND t.tool = 'power bi' AND ',' + a.tool_list + ',' LIKE '%,tableau,%')
), gaps AS (
    SELECT reading, job_id,
           COUNT(*) - COUNT(known_tool) AS missing,
           MAX(CASE WHEN known_tool IS NULL THEN tool END) AS missing_tool
    FROM needs
    GROUP BY reading, job_id
), totals AS (
    SELECT reading, COUNT(*) AS ads, SUM(CASE WHEN missing = 0 THEN 1 ELSE 0 END) AS covered
    FROM gaps
    GROUP BY reading
), ranked AS (
    SELECT reading, missing_tool, COUNT(*) AS ads_opened,
           ROW_NUMBER() OVER (PARTITION BY reading ORDER BY COUNT(*) DESC, missing_tool) AS place
    FROM gaps
    WHERE missing = 1
    GROUP BY reading, missing_tool
)
SELECT r.reading, r.place, r.missing_tool AS next_tool, r.ads_opened,
       CAST(100.0 * n.covered / n.ads AS decimal(4, 1)) AS covered_now,
       CAST(100.0 * (n.covered + r.ads_opened) / n.ads AS decimal(4, 1)) AS covered_with_it
FROM ranked AS r
JOIN totals AS n ON n.reading = r.reading
WHERE r.place <= 5
ORDER BY r.reading, r.place;
