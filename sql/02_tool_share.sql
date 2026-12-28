-- Which tools do Data Analyst ads in the UAE ask for, and do they differ from the rest of the world?
-- Share = ads that name the tool / ads that name at least one tool.
-- One ad names several tools, so the shares add up to more than 100%.
WITH ads AS (
    SELECT job_id, CASE WHEN job_country = 'United Arab Emirates' THEN 1 ELSE 0 END AS in_uae
    FROM dbo.vAd
), totals AS (
    SELECT SUM(in_uae) AS uae, COUNT(*) AS world FROM ads
), counted AS (
    SELECT t.tool, SUM(a.in_uae) AS uae_ads, COUNT(*) AS world_ads
    FROM ads AS a
    JOIN dbo.vAdTool AS t ON t.job_id = a.job_id
    GROUP BY t.tool
)
SELECT TOP (15)
       RANK() OVER (ORDER BY c.uae_ads DESC) AS place,
       c.tool,
       c.uae_ads,
       CAST(100.0 * c.uae_ads / n.uae AS decimal(4, 1)) AS uae_share,
       CAST(100.0 * c.world_ads / n.world AS decimal(4, 1)) AS world_share,
       CAST(100.0 * c.uae_ads / n.uae - 100.0 * c.world_ads / n.world AS decimal(4, 1)) AS difference
FROM counted AS c
CROSS JOIN totals AS n
ORDER BY c.uae_ads DESC;
