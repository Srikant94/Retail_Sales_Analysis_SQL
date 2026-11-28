# Retail Sales Analysis

A small SQL project on retail sales data, done in SQL Server. I took a dataset of about 2,000 transactions, cleaned it up, explored it a bit, and then worked through a set of business questions around category performance, customers, monthly trends and time of day.

All the queries are in `retail_sales_analysis.sql`.

---

## The data

Each row is one transaction. There are 2,000 of them, running from January 2022 to December 2023, with 155 customers and three product categories: Clothing, Beauty and Electronics.

| Column | What it is |
|---|---|
| transactions_id | unique id for each sale |
| sale_date, sale_time | when the sale happened |
| customer_id | who bought it |
| gender, age | customer details |
| category | Clothing / Beauty / Electronics |
| quantity | units sold |
| price_per_unit | price of one unit |
| cogs | cost of goods sold |
| total_sale | final sale amount |

---

## Setting it up

I created a database called `Retail_Sales_Analysis` and wrote the table definition myself rather than using the import wizard. That way I could pick the data types: `date` and `time` for the timestamp columns, `int` for ids, age and quantity, and `float` for the money columns, since cogs has values like 9.25.

The CSV was loaded with `BULK INSERT`, skipping the header row. A quick `count(*)` confirmed all 2,000 rows came through.

One small thing: the quantity column is spelled `quantiy` in the original file. I named it `quantity` in the table. Since `BULK INSERT` maps columns by position, not name, this didn't cause any issues.

---

## Cleaning

I checked every column for nulls. Instead of writing a separate query for each column, I used `count(*) - count(column)`, which gives the null count for all columns in one go.

What turned up:
- 10 rows with no age
- 3 rows missing quantity, price per unit, cogs and total sale (the same 3 rows)

13 rows out of 2,000 is under 1% of the data, so I removed them. That left **1,987 rows** for the analysis.

---

## First look at the data

Before getting into specific questions I ran a few basic checks:
- **1,987** transactions after cleaning
- **155** unique customers
- **3** categories
- Sales from **1 Jan 2022** to **31 Dec 2023**
- **908,230** in total revenue

---

## Business questions

**Q1. All sales made on 5 Nov 2022**
A simple filter on the date. There were 11 transactions that day.

**Q2. Clothing sales with quantity of 4 or more in November 2022**
My first attempt used `month(sale_date) = 11`, but that also pulls in November 2023. I switched to a date range (`>= '2022-11-01' and < '2022-12-01'`). That returns 17 transactions, against 26 when both years were included.

**Q3. Total sales and orders by category**

| Category | Orders | Revenue | Avg order value |
|---|---|---|---|
| Electronics | 678 | 311,445 | 459 |
| Clothing | 698 | 309,995 | 444 |
| Beauty | 611 | 286,790 | 469 |

Revenue is split fairly evenly. Clothing has the most orders, but Electronics edges it on revenue. Beauty has the fewest orders but the highest average order value.

**Q4. Average age of Beauty customers**
About **40.4 years**. One thing to watch here: `age` is an int column, and in SQL Server `avg()` on an int returns an int, so you'd get 40 without casting to decimal first.

**Q5. Transactions over 1,000**
306 transactions, roughly 15% of all sales.

**Q6. Transactions by gender in each category**

| Category | Female | Male |
|---|---|---|
| Beauty | 330 | 281 |
| Clothing | 347 | 351 |
| Electronics | 335 | 343 |

Pretty balanced overall. Beauty leans female; the other two are close to even.

**Q7. Average sale by month, and the best month each year**
I averaged total_sale for each month, then used `rank() over (partition by year ...)` to find the top month in each year.
- 2022: **July** (avg 541)
- 2023: **February** (avg 536)

**Q8. Top 5 customers by total spend**

| Customer | Total sales |
|---|---|
| 3 | 38,440 |
| 1 | 30,750 |
| 5 | 30,405 |
| 2 | 25,295 |
| 4 | 23,580 |

There's a clear drop after these five. The next highest customer is at 15,855.

**Q9. Unique customers per category**
Beauty 141, Clothing 149, Electronics 144. Nearly every customer shows up in every category.

**Q10. Customers who bought from all three categories**
The original wording of Q9 ("unique customers who purchased items from each category") could also mean this, so I solved it separately. I counted distinct categories per customer in a CTE and kept those with 3.
**128 of 155 customers**, about 83%, have bought from all three.

**Q11. Orders by shift**
I split the day into Morning (before 12), Afternoon (12 to 5:59 PM) and Evening (6 PM onwards) using `case` on the hour.

| Shift | Orders | Revenue |
|---|---|---|
| Evening | 1,062 | 475,940 |
| Morning | 548 | 256,410 |
| Afternoon | 377 | 175,880 |

Evening is the busiest shift by a wide margin, with more orders than the other two shifts combined.

---

## Takeaways

- No single category carries the business. Revenue is close to a three-way split.
- Customers aren't loyal to one category. Most of them buy across all three, so cross-selling and bundles would likely work well.
- A handful of customers spend far more than everyone else. Those five are worth looking after.
- Evenings drive most of the volume, which matters for staffing, stock and when to run promotions.

---

## How to run it

1. Open `retail_sales_analysis.sql` in SSMS.
2. Update the file path in the `bulk insert` statement to wherever you've saved the CSV.
3. Run it top to bottom.

**Tools:** SQL Server, SSMS
**Concepts used:** bulk insert, null handling, aggregations, `case`, date functions, CTEs, window functions (`rank`)
