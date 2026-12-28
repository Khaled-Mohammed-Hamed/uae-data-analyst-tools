# What should a data analyst in the UAE learn next? Power BI, then R

SQL, Excel, Python and Tableau cover **19%** of the Data Analyst ads in the UAE completely. With Power BI it is **28%**, and with R after it **35%**.

[![The page: tick the tools you know and see which tool would add the most ads](images/page.png)](https://khaled-mohammed-hamed.github.io/uae-data-analyst-tools/)

**Try it with your own tools:** https://khaled-mohammed-hamed.github.io/uae-data-analyst-tools/

- [SQL files](sql) for SQL Server: load, clean, and the first two questions below
- [Power BI report](powerbi), saved as a project, so the model and the DAX can be read as text
- [`check.py`](check.py): the same numbers a second time with pandas

## Data

- **Source:** job ads that Luke Barousse collected from Google's job search in 2023. I used the four CSV files of his [SQL course](https://www.lukebarousse.com/sql). He publishes the same collection as [`data_jobs`](https://huggingface.co/datasets/lukebarousse/data_jobs).
- **Licence:** Apache 2.0, as stated for `data_jobs`. The raw files are not in this repository. [`data`](data) holds the small tables I made from them.
- **Size:** 787,686 ads and 3,669,604 lines of ad and tool. 196,593 are Data Analyst ads, 2,601 of them in the UAE.

## Questions and answers

**1. Which tool opens the most ads?**

An ad is covered when I know every tool it names. These are the tools that open the most ads for somebody who knows SQL, Excel, Python and Tableau (245 of 1,268 ads covered):

| Next tool | More ads | Covered with it |
|---|---|---|
| Power BI | 108 | 27.8% |
| R | 52 | 23.4% |
| Oracle | 29 | 21.6% |
| SAP | 18 | 20.7% |
| Word | 18 | 20.7% |

One assumption changes the order. Some ads name both Tableau and Power BI, and they do not say whether one is enough. If it is, R comes first with 85 ads and Power BI second with 64. So the two tools are clear and their order is not. The page has a box to switch between the two readings.

**2. What do the ads ask for, and is the UAE different?**

![Power BI report: the ads each next tool opens, and the share of ads for each tool in the UAE and in the world](images/report-next-tool.png)

| Tool | UAE | World |
|---|---|---|
| SQL | 55.8% | 58.4% |
| Excel | 46.1% | 42.3% |
| Python | 34.4% | 35.9% |
| Tableau | 32.8% | 29.1% |
| Power BI | 30.7% | 25.3% |
| R | 21.5% | 18.5% |

Of the ten most wanted tools, Power BI is the one where the UAE is furthest above the world.

**3. Do Dubai and Abu Dhabi ask for the same?**

![Power BI report: share of ads for each tool in Dubai and in Abu Dhabi](images/report-emirates.png)

For SQL and Python, yes. Power BI is in 33% of the 820 ads in Dubai and in 23% of the 187 in Abu Dhabi. With so few ads in Abu Dhabi, the real difference can be anywhere from 3 to 17 points. For the same reason I would not read much into R being the best next tool there: it opens 16 ads and Power BI 13.

## Method

1. One ad names many tools and one tool is in many ads, so a table with one line per ad and tool stands between them. In Power BI it is the bridge of the star schema.
2. Four names were merged with another one, such as `powerbi` with `power bi` and T-SQL with SQL.
3. I left out Go and Flow. Business Analyst ads name them as often as Data Analyst ads do, so they are mostly the ordinary words "go" and "flow".
4. Job boards post the same ad again for every emirate. The same company, country, title and tools count once: 1,757 ads became 1,268.
5. For each ad I count the tools that are missing. None missing: the ad is covered. One missing: that tool alone opens it. In SQL this is one `GROUP BY`, without trying every tool in turn.
6. SQL and pandas agree on all 120,523 ads, line by line. The Power BI measures give the same results.

## Limits

- The ads are from 2023. The market may have moved since.
- They are what Google's job search showed, which is a part of the market.
- 844 of the 2,601 ads name no tool and are left out. That does not mean they ask for none.
- Few employers expect every tool on their list, so the share of ads somebody can apply for is higher than the share covered.
- My rule for repeated ads moves the numbers but not the message. With every repeat kept, Power BI takes the share from 21% to 28%. With one ad per title and tools, whichever company posted it, from 15% to 22%.
- Only 8 of the 2,601 ads give a salary, so I could not ask which tool pays more.

## How to run it

1. Get the CSV files from the [SQL course](https://www.lukebarousse.com/sql) and put them in `C:\jobs`.
2. Run [`sql/01_setup.sql`](sql/01_setup.sql) in SQL Server Management Studio, then [`02_tool_share.sql`](sql/02_tool_share.sql) and [`03_next_tool.sql`](sql/03_next_tool.sql).
3. Open `powerbi/UAE Data Analyst Tools.pbip` in Power BI Desktop, set the parameter `FolderPath` to your copy of the `data` folder, and refresh.
4. `python check.py C:\jobs` calculates everything again and writes the files in `data`. It needs Python with pandas and statsmodels.

---

**Author:** Khaled Hamed ([LinkedIn](https://www.linkedin.com/in/khaled--hamed/))
