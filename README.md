# E-Commerce Customer Analytics & Lifetime Value

## Overview

This project demonstrates the development of a **SQL-based customer analytics solution** using e-commerce transaction data.

Raw marketing transaction data is cleaned and transformed into a structured fact table and several analytical datasets used to evaluate **customer lifetime value (LTV), customer segmentation, lifecycle status, discount performance, cohort behavior, and revenue trends**.

The project demonstrates how transactional data can be transformed into reusable business metrics and reporting structures using **SQL Server, T-SQL, analytical views, and stored procedures**.

---

## Project Objectives

The primary goals of the project are to:

- Clean and standardize raw transaction data
- Build a structured transaction fact table
- Calculate historical customer lifetime value
- Estimate future customer value
- Segment customers by value
- Identify active, at-risk, and churned customers
- Analyze discount performance
- Perform customer cohort analysis
- Create reusable reporting views
- Develop executive-level KPIs
- Automate analytics refresh logic with stored procedures

---

## Technology Stack

| Technology | Purpose |
| --- | --- |
| SQL Server | Relational database |
| T-SQL | Data transformation and analytics |
| SSMS | SQL development and database management |
| SQL Views | Reporting and analytics layer |
| Stored Procedures | Repeatable analytics refresh logic |
| Power BI | Dashboarding and visualization |

---

# Data Transformation

## Raw Data

The source dataset contains customer-level e-commerce transactions with fields including:

- Customer ID
- Transaction ID
- Gender
- Age Group
- Purchase Date
- Product Category
- Discount Information
- Discount Amount
- Gross Amount
- Net Amount
- Purchase Method
- Location

Raw data is initially loaded into the `Marketing_Data` staging table.

---

## Transaction Fact Table

A structured transaction table called:

```text
fact_transactions
```

is created from the raw marketing data.

The transformation process uses `TRY_CAST()` to safely convert source fields into appropriate SQL data types.

Examples include:

```sql
TRY_CAST(CID AS INT)
TRY_CAST(TID AS BIGINT)
TRY_CAST(Purchase_Date AS DATE)
TRY_CAST(Net_Amount AS DECIMAL(10,2))
```

Using `TRY_CAST()` prevents invalid source values from causing the entire transformation process to fail.

The resulting table provides a standardized transactional foundation for downstream customer analytics.

---

# Customer Lifetime Value

The `customer_ltv_summary` table aggregates transaction history to the customer level.

Metrics include:

- Total orders
- Historical lifetime value
- Average order value
- First purchase date
- Last purchase date
- Customer lifespan
- Estimated annual purchase frequency
- Projected three-year lifetime value

### Historical Lifetime Value

Historical LTV is calculated as:

```text
Lifetime Value = SUM(Net Amount)
```

for each customer.

### Average Order Value

```text
Average Order Value = Lifetime Value / Total Orders
```

### Purchase Frequency

Annualized purchase frequency is estimated using customer transaction history:

```text
Annual Purchase Frequency =
Total Orders / (Customer Lifespan Days / 365)
```

### Projected Three-Year LTV

The project also estimates future customer value:

```text
Projected 3-Year LTV =
Average Order Value
× Annual Purchase Frequency
× 3
```

This provides an analytical estimate of customer revenue potential based on historical purchasing behavior.

---

# Customer Segmentation

Customers are segmented according to historical lifetime value.

```sql
CASE
    WHEN lifetime_value >= 1000 THEN 'High Value'
    WHEN lifetime_value >= 500 THEN 'Medium Value'
    ELSE 'Low Value'
END
```

The resulting segments are:

| Segment | Lifetime Value |
| --- | ---: |
| High Value | $1,000+ |
| Medium Value | $500–$999.99 |
| Low Value | Below $500 |

This enables analysis of revenue concentration across different customer-value groups.

---

# Customer Lifecycle Analysis

The project calculates the most recent purchase date for each customer and uses recency to classify customers into lifecycle stages.

Lifecycle categories include:

- **Active**
- **At Risk**
- **Churned**

This provides a simple framework for identifying customers who may require retention or re-engagement strategies.

---

# Cohort Analysis

Customers are assigned to cohorts according to the month of their first purchase.

Example:

```text
Customer
   |
   v
First Purchase Date
   |
   v
Cohort Month
```

The cohort analysis evaluates:

- Number of customers
- Total cohort revenue
- Average customer LTV

This makes it possible to compare the long-term value of customers acquired during different periods.

---

# Discount Impact Analysis

The project analyzes whether discounted transactions differ from non-discounted transactions.

Metrics include:

- Total orders
- Total revenue
- Average order value

Results are grouped by whether a discount was applied.

This provides a foundation for evaluating whether promotional activity is associated with differences in order volume or customer spending.

---

# Revenue by Customer Segment

Customer segmentation is joined with LTV data to calculate:

- Customers per segment
- Total revenue per segment

This helps identify which customer groups contribute the greatest amount of revenue.

---

# Reporting View

A reusable SQL view is created for downstream analytics:

```text
vw_customer_analytics
```

The view combines transaction-level information with customer segmentation and lifecycle classifications.

It includes:

- Customer ID
- Purchase Date
- Product Category
- Net Amount
- Customer Segment
- Lifecycle Stage

The reporting architecture follows:

```text
Marketing_Data
      |
      v
fact_transactions
      |
      +------------------+
      |                  |
      v                  v
customer_ltv_summary   customer_lifecycle
      |
      v
customer_segments
      |
      +---------+
                |
                v
      vw_customer_analytics
                |
                v
             Power BI
```

This provides a simplified analytical layer for dashboard development.

---

# High-Level KPIs

The project calculates several executive-level customer metrics.

## Total Revenue

```sql
SELECT SUM(Net_Amount) AS Total_Revenue
FROM fact_transactions;
```

## Total Customers

```sql
SELECT COUNT(DISTINCT CID) AS Total_Customers
FROM fact_transactions;
```

## Average Customer Lifetime Value

```sql
SELECT AVG(lifetime_value) AS Average_LTV
FROM customer_ltv_summary;
```

These KPIs provide a high-level overview of customer and revenue performance.

---

# Analytics Refresh Procedure

A stored procedure is used to support repeatable refreshes of customer analytics:

```text
sp_refresh_customer_analytics
```

The procedure rebuilds customer-level LTV calculations from the underlying transaction data.

This demonstrates how analytical transformation logic can be encapsulated into reusable database processes instead of manually rerunning individual queries.

---

# Data Model

The project follows a simplified analytical structure:

```text
                 Marketing_Data
                       |
                       v
               fact_transactions
                       |
          +------------+------------+
          |                         |
          v                         v
 customer_ltv_summary       customer_lifecycle
          |
          v
 customer_segments
          |
          +------------+
                       |
                       v
             vw_customer_analytics
                       |
                       v
                    Power BI
```

---

# SQL Concepts Demonstrated

This project demonstrates practical use of:

- `CREATE TABLE`
- `INSERT INTO ... SELECT`
- `TRY_CAST`
- Common Table Expressions (CTEs)
- `GROUP BY`
- Aggregate functions
- `CASE` expressions
- `DATEDIFF`
- Date transformations
- Customer-level aggregations
- Table joins
- SQL views
- Stored procedures
- Fact-table design
- Customer segmentation
- Cohort analysis
- Lifetime-value modeling

---

# Business Questions Addressed

The analytical model can be used to answer questions such as:

- How much total revenue has the business generated?
- How many unique customers have purchased?
- What is the average customer lifetime value?
- Which customers generate the most revenue?
- What percentage of customers are high-value?
- Which customers are currently at risk of churn?
- How does customer value vary by acquisition cohort?
- How do discounted purchases compare with non-discounted purchases?
- Which customer segments generate the greatest share of revenue?
- What is the estimated future value of existing customers?

---

# Repository Structure

```text
ecommerce-customer-analytics/
|
|-- sql/
|   |-- data_cleaning.sql
|   |-- customer_ltv.sql
|   |-- customer_segmentation.sql
|   |-- lifecycle_analysis.sql
|   |-- cohort_analysis.sql
|   `-- reporting_views.sql
|
|-- powerbi/
|   `-- dashboard.pbix
|
|-- images/
|   `-- dashboard-screenshots.png
|
`-- README.md
```

> Repository structure can be adjusted to match the actual files included in the project.

---

# Potential Improvements

Future enhancements could include:

- RFM customer segmentation
- Cohort retention-rate calculations
- Product-category profitability analysis
- Customer churn prediction
- More advanced LTV modeling
- SQL indexes for query optimization
- Incremental analytics refreshes
- Automated ETL orchestration
- Data-quality validation
- Unit testing for SQL transformations

---

# Project Goal

The goal of this project is to demonstrate how raw e-commerce transaction data can be transformed into a **customer analytics and business intelligence solution using SQL**.

The project moves beyond basic querying by building reusable analytical tables, customer-level metrics, segmentation logic, cohort analysis, lifecycle classification, reporting views, and automated database procedures.

The resulting model converts transaction-level data into actionable insights about **customer value, retention, purchasing behavior, and revenue performance**.
