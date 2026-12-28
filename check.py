"""The second route: the same numbers as the SQL files, calculated again with pandas from the raw CSV files.
It also writes the small tables in data/ that the Power BI report and the page read.

    python check.py "folder with the three CSV files"
"""
import json
import sys
from pathlib import Path

import pandas as pd
from statsmodels.stats.proportion import confint_proportions_2indep

UAE = "United Arab Emirates"
KNOWN = {"sql", "excel", "python", "tableau"}
SAME = {"powerbi": "power bi", "sqlserver": "sql server", "t-sql": "sql", "no-sql": "nosql"}
WORDS = ["go", "flow"]  # ordinary words that were read as tools
# how the tools write their own names; the others only get a capital letter
NAMES = {n.lower(): n for n in """SQL,Power BI,SAS,PowerPoint,SPSS,JavaScript,SAP,SQL Server,AWS,VBA,DAX,NoSQL,MATLAB,GDPR,SSIS,SharePoint,SSRS,HTML,GCP,Neo4j,
MongoDB,MicroStrategy,BigQuery,PostgreSQL,PyTorch,MySQL,NumPy,MS Access,CSS,PHP,TensorFlow,GitLab,GitHub,TypeScript,ASP.NET,Ruby on Rails,Node.js,jQuery,
IBM Cloud,GraphQL,FastAPI,macOS,DynamoDB,Red Hat,PowerShell,OpenCV,VB.NET,WSL,scikit-learn,ggplot2,Microsoft Teams""".replace("\n", "").split(",")} | {"redhat": "Red Hat"}


def star(raw):
    """One line per ad, and one line per tool in an ad, by the rules of sql/01_setup.sql."""
    posts = pd.read_csv(raw / "job_postings_fact.csv", usecols=["job_id", "company_id", "job_title_short", "job_title", "job_location", "job_posted_date", "job_country"])
    posts = posts[posts.job_title_short == "Data Analyst"]
    skills = pd.read_csv(raw / "skills_dim.csv")
    skills = skills[~skills.skills.isin(WORDS)]
    named = pd.read_csv(raw / "skills_job_dim.csv").merge(skills, on="skill_id")
    named = named[named.job_id.isin(posts.job_id)]
    named["tool"] = named.skills.replace(SAME)
    named = named.drop_duplicates(["job_id", "tool"]).sort_values(["job_id", "tool"])
    ads = posts.merge(named.groupby("job_id").tool.agg(tools="size", tool_list=",".join).reset_index(), on="job_id")
    ads["title"] = ads.job_title.fillna("").str.strip(" ").str.lower()
    ads = ads.sort_values(["job_posted_date", "job_id"]).drop_duplicates(["company_id", "job_country", "title", "tool_list"])
    return ads, named.loc[named.job_id.isin(ads.job_id), ["job_id", "tool", "type"]]


def emirate(place):
    for name in ("Abu Dhabi", "Dubai", "Sharjah"):
        if name in str(place):
            return name
    return "Not named" if place in (UAE, "Anywhere") else "Other emirates"


def label(tool):
    return NAMES.get(tool, tool.capitalize())


def next_tools(sets, known):
    """How many ads each missing tool opens on its own."""
    return pd.Series([next(iter(s - known)) for s in sets if len(s - known) == 1]).value_counts()


if __name__ == "__main__":
    ads, named = star(Path(sys.argv[1]))
    uae = ads[ads.job_country == UAE].copy()
    in_uae = named[named.job_id.isin(uae.job_id)]
    share = pd.DataFrame({"uae_ads": in_uae.tool.value_counts(), "world_share": named.tool.value_counts() / len(ads)}).fillna({"uae_ads": 0})
    share = share[share.uae_ads > 0].astype({"uae_ads": int}).sort_values("uae_ads", ascending=False)
    share["uae_share"] = share.uae_ads / len(uae)

    sets = [frozenset(t.split(",")) for t in uae.tool_list]
    print(f"Ads: {len(ads):,} in the world, {len(uae):,} in the UAE")
    print((share[["uae_share", "world_share"]].head(15) * 100).round(1).to_string())
    either = [s - {"power bi"} if "tableau" in s else s for s in sets]  # Tableau is known, so it stands for both
    for reading, need in {"both are needed": sets, "one of the two is enough": either}.items():
        covered = sum(s <= KNOWN for s in need)
        print(f"\nTableau and Power BI in one ad, {reading}. Covered by {', '.join(sorted(KNOWN))}: {covered} = {covered / len(uae):.1%}")
        for tool, n in next_tools(need, KNOWN).head(5).items():
            print(f"  + {tool:<11}{n:>4} ads -> {(covered + n) / len(uae):.1%}")

    uae["emirate"] = uae.job_location.map(emirate)
    sides = [uae[uae.emirate == e].tool_list for e in ("Dubai", "Abu Dhabi")]
    hits, ads_in = [sum("power bi" in t.split(",") for t in side) for side in sides], [len(side) for side in sides]
    low, high = confint_proportions_2indep(hits[0], ads_in[0], hits[1], ads_in[1])
    print(f"\nPower BI: {hits[0]} of {ads_in[0]} ads in Dubai, {hits[1]} of {ads_in[1]} in Abu Dhabi. The real difference lies between {low:.1%} and {high:.1%}")

    data = Path(__file__).parent / "data"
    data.mkdir(exist_ok=True)
    kind = named.drop_duplicates("tool").set_index("tool")["type"]
    uae.sort_values("job_id")[["job_id", "emirate", "tools"]].to_csv(data / "ad.csv", index=False, lineterminator="\n")
    in_uae.assign(tool=in_uae.tool.map(label))[["job_id", "tool"]].to_csv(data / "ad_tool.csv", index=False, lineterminator="\n")
    share.assign(type=kind)[["type", "world_share"]].round(4).rename(label).rename_axis("tool").reset_index().to_csv(data / "tool.csv", index=False, lineterminator="\n")
    # the page needs only: which set of tools, in how many ads
    combos = uae.tool_list.value_counts().rename_axis("t").reset_index(name="n").sort_values(["n", "t"], ascending=[False, True])
    names = share.index.tolist()
    (data / "sets.js").write_text("const DATA = " + json.dumps({"tools": [label(t) for t in names], "sets": [[n, *(names.index(t) for t in s.split(","))] for s, n in combos.itertuples(index=False)]}, separators=(",", ":")) + ";\n", "utf-8", newline="\n")
