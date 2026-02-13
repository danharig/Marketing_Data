--Staging Table
DROP TABLE IF EXISTS DBO.Marketing_Data;

 CREATE TABLE Marketing_Data (
 CID					VARCHAR(50)
,TID					VARCHAR(50)
,GENDER					VARCHAR(50) NULL
,[Age Group]		    VARCHAR(50) NULL
,[Purchase_Date]		VARCHAR(50)
,[Product_Category]		VARCHAR(50)
,[Discount_Availed]		VARCHAR(50)
,[Discount_Name]		VARCHAR(50)
,[Discount_Amount]		VARCHAR(50)
,[Gross_Amount]			VARCHAR(50)
,[Net_Amount]			VARCHAR(50)
,[Purchase_Method]		VARCHAR(50)
,[Location]				VARCHAR(50)
);



  BULK INSERT Marketing_Data
	FROM 'C:\Users\danha\Downloads\archive (8)\project1_df.csv'
	WITH (
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '\n',
    FIRSTROW = 2  -- Skip headers
);

DROP TABLE IF EXISTS fact_transactions;

CREATE TABLE fact_transactions
(
   CID				       INT,
   TID				       BIGINT,
   GENDER				   VARCHAR(10),
   [Age Group]		       VARCHAR(20),
   [Purchase_Date]	       DATE,
   [Product_Category]	   VARCHAR(100),
   [Discount_Availed]	   VARCHAR(20),
   [Discount_Name]	       VARCHAR(20),
   [Discount_Amount]	   DECIMAL(10,2),
   [Gross_Amount]		   DECIMAL(10,2),
   [Net_Amount]		       DECIMAL(10,2),
   [Purchase_Method]	   VARCHAR(20),
   [Location]			   VARCHAR(20),

);

INSERT INTO fact_transactions
(
    CID,
    TID,
    GENDER,
    [Age Group],
    [Purchase_Date],
    [Product_Category],
    [Discount_Availed],
    [Discount_Name],
    [Discount_Amount],
    [Gross_Amount],
    [Net_Amount],
    [Purchase_Method],
    [Location]
)
SELECT
    TRY_CAST(CID AS INT),
    TRY_CAST(TID AS BIGINT),
    GENDER,
    [Age Group],
    -- Handles multiple date formats safely
    TRY_CAST([Purchase_Date] AS DATE),
    [Product_Category],
    [Discount_Availed],
    [Discount_Name],
    TRY_CAST([Discount_Amount] AS DECIMAL(10,2)),
    TRY_CAST([Gross_Amount] AS DECIMAL(10,2)),
    TRY_CAST([Net_Amount] AS DECIMAL(10,2)),
    [Purchase_Method],
    [Location]
FROM Marketing_Data;


--LTV Table

DROP TABLE IF EXISTS  customer_ltv_summary;

WITH customer_base AS (
    SELECT
        CID,
        COUNT(*) AS total_orders,
        SUM(Net_Amount) AS lifetime_value,
        AVG(Net_Amount) AS avg_order_value,
        MIN(Purchase_Date) AS first_purchase_date,
        MAX(Purchase_Date) AS last_purchase_date,
        DATEDIFF(DAY, MIN(Purchase_Date), MAX(Purchase_Date)) AS lifespan_days_raw
    FROM Ecommerce.dbo.fact_transactions
    GROUP BY CID
)

SELECT
    CID,
    total_orders,
    lifetime_value,
    avg_order_value,
    first_purchase_date,
    last_purchase_date,

    -- Fix zero lifespan
    CASE WHEN lifespan_days_raw = 0 THEN 1 ELSE lifespan_days_raw END 
        AS customer_lifespan_days,

    -- Purchase frequency per year
    total_orders / 
        ((CASE WHEN lifespan_days_raw = 0 THEN 1 ELSE lifespan_days_raw END) / 365.0)
        AS avg_purchase_frequency_per_year,

    -- Projected 3-year LTV
    avg_order_value *
    (
        total_orders / 
        ((CASE WHEN lifespan_days_raw = 0 THEN 1 ELSE lifespan_days_raw END) / 365.0)
    ) *
    3.0 AS projected_ltv_3yr

FROM customer_base
WHERE lifespan_days_raw > 1;


--Segmentation Table
SELECT
    CID,
    lifetime_value,
    total_orders,
    
    CASE
        WHEN lifetime_value >= 1000 THEN 'High Value'
        WHEN lifetime_value >= 500 THEN 'Medium Value'
        ELSE 'Low Value'
    END AS customer_segment

--INTO customer_segments

FROM  Ecommerce.DBO.customer_ltv_summary;


--Discount Impact
SELECT
    Discount_Availed,
    COUNT(*) AS total_orders,
    SUM(Net_Amount) AS total_revenue,
    AVG(Net_Amount) AS avg_order_value
FROM Ecommerce.dbo.fact_transactions
GROUP BY Discount_Availed;


--Lifecycle Analysis

DROP TABLE IF EXISTS customer_lifecycle;
SELECT
    CID,
    MAX(Purchase_Date) AS last_purchase,
    DATEDIFF(DAY, MAX(Purchase_Date), GETDATE()) AS days_since_last_purchase,

    CASE
        WHEN DATEDIFF(YEAR, MAX(Purchase_Date), GETDATE()) <= 2 THEN 'Active'
        WHEN DATEDIFF(YEAR, MAX(Purchase_Date), GETDATE()) <= 3 THEN 'At Risk'
        ELSE 'Churned'
    END AS lifecycle_stage

INTO customer_lifecycle

FROM Ecommerce.dbo.fact_transactions
GROUP BY CID;

--Cohort Analysis

SELECT
    CID,
    MIN(Purchase_Date) AS first_purchase_date,
    FORMAT(MIN(Purchase_Date), 'yyyy-MM') AS cohort_month
INTO customer_cohorts
FROM fact_transactions
GROUP BY CID;

----------------------------------------
SELECT
    cohort_month,
    COUNT(*) AS customers,
    SUM(cls.lifetime_value) AS total_revenue,
    AVG(cls.lifetime_value) AS avg_ltv
FROM Ecommerce.DBO.customer_cohorts cc
JOIN Ecommerce.DBO.customer_ltv_summary cls
ON cc.CID = cls.CID
GROUP BY cohort_month
ORDER BY cohort_month DESC;

--Revenue by Segment
SELECT
    cs.customer_segment,
    COUNT(*) AS customers,
    SUM(cls.lifetime_value) AS total_revenue
FROM  Ecommerce.DBO.customer_segments cs
JOIN  Ecommerce.DBO.customer_ltv_summary cls
ON cs.CID = cls.CID
GROUP BY cs.customer_segment;

--View for Dashboard

CREATE VIEW vw_customer_analytics AS
SELECT
    ft.CID,
    ft.Purchase_Date,
    ft.Product_Category,
    ft.Net_Amount,
    cs.customer_segment,
    cl.lifecycle_stage
FROM  Ecommerce.DBO.fact_transactions ft
JOIN  Ecommerce.DBO.customer_segments cs
ON ft.CID = cs.CID
JOIN customer_lifecycle cl
ON ft.CID = cl.CID;



--High Level KPIs

SELECT SUM(Net_Amount) AS Total_Revenue
FROM fact_transactions;

SELECT COUNT(DISTINCT CID) AS Total_Customers
FROM fact_transactions;

SELECT AVG(lifetime_value) AS Average_LTV
FROM  Ecommerce.DBO.customer_ltv_summary;



--Procedure to refresh analytics

CREATE PROCEDURE sp_refresh_customer_analytics
AS
BEGIN

    DELETE FROM  Ecommerce.DBO.customer_ltv_summary;

    INSERT INTO  Ecommerce.DBO.customer_ltv_summary
    SELECT
        CID,
        COUNT(*),
        SUM(Net_Amount),
        AVG(Net_Amount),
        MIN(Purchase_Date),
        MAX(Purchase_Date),
        DATEDIFF(DAY, MIN(Purchase_Date), MAX(Purchase_Date))
    FROM fact_transactions
    GROUP BY CID;

END;