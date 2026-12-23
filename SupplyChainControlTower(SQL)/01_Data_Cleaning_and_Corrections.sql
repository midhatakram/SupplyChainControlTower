/*
    SUPPLY CHAIN CONTROL TOWER - REVIEWED SQL SCRIPT
    Source: project 4 (1).sql

    Prerequisites:
      - The three raw source tables must already be imported into dbo:
          dbo.retail_store_inventory
          dbo.dataco_supply_chain_raw
          dbo.inventory_supply_chain_raw
      - Run this script in SQL Server Management Studio with SQLCMD mode OFF.

    Safety:
      - Existing raw data is not dropped or overwritten.
      - Existing clean tables are reused and never dropped; DataCo validation flags are refreshed from the raw fields.
      - Missing clean tables are created and loaded; raw/clean row counts are checked.
      - Existing DimDate and ScenarioParameters rows are preserved; missing dates/parameters
        are inserted only when absent.

    Important metric definitions:
      - DataCo BenefitPerOrder / OrderProfitPerOrder are order-grain values repeated on item rows.
        Profit totals are therefore calculated once per OrderId.
      - Procurement TotalOrderValue is purchase-order value, not verified cash paid.
      - Retail Estimated_Sales_Value_Before_Discount is an estimate, not reported revenue.
*/

IF DB_ID(N'SupplyChainControlTower') IS NULL
    EXEC(N'CREATE DATABASE SupplyChainControlTower;');
GO

USE SupplyChainControlTower;
GO

SELECT COUNT(*) AS Total_Rows
FROM dbo.retail_store_inventory;

SELECT TOP 10 *
FROM dbo.retail_store_inventory;

SELECT
    COUNT(*) AS Total_Rows,
    COUNT(DISTINCT Date) AS Unique_Dates,
    COUNT(DISTINCT Store_ID) AS Unique_Stores,
    COUNT(DISTINCT Product_ID) AS Unique_Products,
    COUNT(DISTINCT Category) AS Unique_Categories,
    COUNT(DISTINCT Region) AS Unique_Regions
FROM dbo.retail_store_inventory;

SELECT
    MIN(TRY_CONVERT(date, Date)) AS Min_Date,
    MAX(TRY_CONVERT(date, Date)) AS Max_Date
FROM dbo.retail_store_inventory;

SELECT
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Date)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Date,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Store_ID)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Store_ID,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Product_ID)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Product_ID,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Category)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Category,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Region)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Region,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Inventory_Level)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Inventory_Level,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Units_Sold)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Units_Sold,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Units_Ordered)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Units_Ordered,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Demand_Forecast)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Demand_Forecast,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Price)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Price,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Discount)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Discount,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Weather_Condition)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Weather_Condition,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Holiday_Promotion)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Holiday_Promotion,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Competitor_Pricing)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Competitor_Pricing,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Seasonality)), '') IS NULL THEN 1 ELSE 0 END) AS Missing_Seasonality
FROM dbo.retail_store_inventory;

SELECT
    COUNT(*) AS Invalid_Store_ID
FROM dbo.retail_store_inventory
WHERE TRY_CONVERT(int, Store_ID) IS NULL
AND NULLIF(LTRIM(RTRIM(Store_ID)), '') IS NOT NULL;

SELECT DISTINCT Store_ID
FROM dbo.retail_store_inventory
ORDER BY Store_ID;

SELECT DISTINCT Product_ID
FROM dbo.retail_store_inventory
ORDER BY Product_ID;

SELECT
    Date,
    Store_ID,
    Product_ID,
    COUNT(*) AS Row_Count
FROM dbo.retail_store_inventory
GROUP BY
    Date,
    Store_ID,
    Product_ID
HAVING COUNT(*) > 1;

SELECT TOP 20
    Date,
    Store_ID,
    Product_ID,
    Category,
    Region,
    Inventory_Level,
    Units_Sold,
    Units_Ordered,
    Demand_Forecast,
    Price,
    Discount,
    Weather_Condition,
    Holiday_Promotion,
    Competitor_Pricing,
    Seasonality
FROM dbo.retail_store_inventory;

SELECT
    SUM(CASE WHEN TRY_CONVERT(int, Inventory_Level) IS NULL
              AND NULLIF(LTRIM(RTRIM(Inventory_Level)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Inventory_Level,

    SUM(CASE WHEN TRY_CONVERT(int, Units_Sold) IS NULL
              AND NULLIF(LTRIM(RTRIM(Units_Sold)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Units_Sold,

    SUM(CASE WHEN TRY_CONVERT(int, Units_Ordered) IS NULL
              AND NULLIF(LTRIM(RTRIM(Units_Ordered)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Units_Ordered,

    SUM(CASE WHEN TRY_CONVERT(decimal(12,2), Demand_Forecast) IS NULL
              AND NULLIF(LTRIM(RTRIM(Demand_Forecast)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Demand_Forecast,

    SUM(CASE WHEN TRY_CONVERT(decimal(12,2), Price) IS NULL
              AND NULLIF(LTRIM(RTRIM(Price)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Price,

    SUM(CASE WHEN TRY_CONVERT(decimal(5,2), Discount) IS NULL
              AND NULLIF(LTRIM(RTRIM(Discount)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Discount,

    SUM(CASE WHEN TRY_CONVERT(bit, Holiday_Promotion) IS NULL
              AND NULLIF(LTRIM(RTRIM(Holiday_Promotion)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Holiday_Promotion,

    SUM(CASE WHEN TRY_CONVERT(decimal(12,2), Competitor_Pricing) IS NULL
              AND NULLIF(LTRIM(RTRIM(Competitor_Pricing)), '') IS NOT NULL
             THEN 1 ELSE 0 END) AS Invalid_Competitor_Pricing

FROM dbo.retail_store_inventory;

SELECT
    v.Column_Name,
    MIN(v.Numeric_Value) AS Min_Value,
    MAX(v.Numeric_Value) AS Max_Value,

    SUM(CASE
        WHEN v.Numeric_Value < 0 THEN 1
        ELSE 0
    END) AS Negative_Rows,

    SUM(CASE
        WHEN v.Numeric_Value = 0 THEN 1
        ELSE 0
    END) AS Zero_Rows,

    SUM(CASE
        WHEN v.Numeric_Value IS NULL
         AND NULLIF(LTRIM(RTRIM(v.Raw_Value)), '') IS NOT NULL
        THEN 1
        ELSE 0
    END) AS Conversion_Failures

FROM dbo.retail_store_inventory AS r

CROSS APPLY (
    VALUES
        ('Inventory_Level', r.Inventory_Level,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Inventory_Level)), ''))),

        ('Units_Sold', r.Units_Sold,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Units_Sold)), ''))),

        ('Units_Ordered', r.Units_Ordered,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Units_Ordered)), ''))),

        ('Demand_Forecast', r.Demand_Forecast,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Demand_Forecast)), ''))),

        ('Price', r.Price,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Price)), ''))),

        ('Discount', r.Discount,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Discount)), ''))),

        ('Holiday_Promotion', r.Holiday_Promotion,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Holiday_Promotion)), ''))),

        ('Competitor_Pricing', r.Competitor_Pricing,
            TRY_CONVERT(decimal(18,2), NULLIF(LTRIM(RTRIM(r.Competitor_Pricing)), '')))
) AS v(Column_Name, Raw_Value, Numeric_Value)

GROUP BY v.Column_Name
ORDER BY v.Column_Name;

-- A. Does each product belong to one category?
SELECT
    Product_ID,
    COUNT(DISTINCT Category) AS Category_Count
FROM dbo.retail_store_inventory
GROUP BY Product_ID
HAVING COUNT(DISTINCT Category) > 1;


-- B. Does each store belong to one region?
SELECT
    Store_ID,
    COUNT(DISTINCT Region) AS Region_Count
FROM dbo.retail_store_inventory
GROUP BY Store_ID
HAVING COUNT(DISTINCT Region) > 1;


-- C. Does each store/date combination have one weather value?
SELECT
    [Date],
    Store_ID,
    COUNT(DISTINCT Weather_Condition) AS Weather_Count
FROM dbo.retail_store_inventory
GROUP BY [Date], Store_ID
HAVING COUNT(DISTINCT Weather_Condition) > 1;


-- D. Check the promotion flag's actual values.
SELECT
    Holiday_Promotion,
    COUNT(*) AS Row_Count
FROM dbo.retail_store_inventory
GROUP BY Holiday_Promotion
ORDER BY Holiday_Promotion;


-- E. Check the seasonality values.
SELECT
    Seasonality,
    COUNT(*) AS Row_Count
FROM dbo.retail_store_inventory
GROUP BY Seasonality
ORDER BY Seasonality;

SELECT
    Store_ID,
    Product_ID,
    COUNT(*) AS Negative_Forecast_Rows,
    MIN(
        TRY_CONVERT(DECIMAL(12,2), Demand_Forecast)
    ) AS Most_Negative_Forecast,
    MAX(
        TRY_CONVERT(DECIMAL(12,2), Demand_Forecast)
    ) AS Highest_Negative_Forecast
FROM dbo.retail_store_inventory
WHERE TRY_CONVERT(DECIMAL(12,2), Demand_Forecast) < 0
GROUP BY
    Store_ID,
    Product_ID
ORDER BY
    Negative_Forecast_Rows DESC,
    Store_ID,
    Product_ID;

SELECT
    COUNT(*) AS Total_Rows,

    SUM(
        CASE
            WHEN TRY_CONVERT(
                date,
                NULLIF(LTRIM(RTRIM([Date])), '')
            ) IS NULL
            THEN 1 ELSE 0
        END
    ) AS Invalid_Date_Rows,

    SUM(
        CASE
            WHEN NULLIF(LTRIM(RTRIM(Store_ID)), '') IS NULL
              OR LTRIM(RTRIM(Store_ID))
                    NOT LIKE 'S[0-9][0-9][0-9]'
            THEN 1 ELSE 0
        END
    ) AS Invalid_Store_ID_Format,

    SUM(
        CASE
            WHEN NULLIF(LTRIM(RTRIM(Product_ID)), '') IS NULL
              OR LTRIM(RTRIM(Product_ID))
                    NOT LIKE 'P[0-9][0-9][0-9][0-9]'
            THEN 1 ELSE 0
        END
    ) AS Invalid_Product_ID_Format

FROM dbo.retail_store_inventory;

SELECT
    SUM(
        CASE
            WHEN TRY_CONVERT(DECIMAL(18,4), Inventory_Level) IS NULL
              OR TRY_CONVERT(DECIMAL(18,4), Inventory_Level)
                    <> FLOOR(TRY_CONVERT(DECIMAL(18,4), Inventory_Level))
            THEN 1 ELSE 0
        END
    ) AS NonInteger_Inventory,

    SUM(
        CASE
            WHEN TRY_CONVERT(DECIMAL(18,4), Units_Sold) IS NULL
              OR TRY_CONVERT(DECIMAL(18,4), Units_Sold)
                    <> FLOOR(TRY_CONVERT(DECIMAL(18,4), Units_Sold))
            THEN 1 ELSE 0
        END
    ) AS NonInteger_Units_Sold,

    SUM(
        CASE
            WHEN TRY_CONVERT(DECIMAL(18,4), Units_Ordered) IS NULL
              OR TRY_CONVERT(DECIMAL(18,4), Units_Ordered)
                    <> FLOOR(TRY_CONVERT(DECIMAL(18,4), Units_Ordered))
            THEN 1 ELSE 0
        END
    ) AS NonInteger_Units_Ordered
FROM dbo.retail_store_inventory;

-- Create the clean schema if it does not already exist.
IF SCHEMA_ID(N'clean') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA clean AUTHORIZATION dbo;');
END;

-- Create the table only if it does not already exist.
IF OBJECT_ID(N'clean.retail_store_inventory', N'U') IS NULL
BEGIN
    CREATE TABLE clean.retail_store_inventory
    (
        [Date]                   DATE          NOT NULL,
        Store_ID                 VARCHAR(10)   NOT NULL,
        Product_ID               VARCHAR(10)   NOT NULL,
        Category                 NVARCHAR(50)  NOT NULL,
        Region                   NVARCHAR(50)  NOT NULL,
        Inventory_Level          INT           NOT NULL,
        Units_Sold               INT           NOT NULL,
        Units_Ordered            INT           NOT NULL,

        Demand_Forecast_Original DECIMAL(10,2) NOT NULL,
        Demand_Forecast          DECIMAL(10,2) NULL,
        Forecast_Quality_Flag    VARCHAR(30)   NOT NULL,

        Price                    DECIMAL(10,2) NOT NULL,
        Discount                 DECIMAL(5,2)  NOT NULL,
        Weather_Condition        NVARCHAR(50)  NOT NULL,
        Holiday_Promotion        BIT           NOT NULL,
        Competitor_Pricing       DECIMAL(10,2) NOT NULL,
        Seasonality              NVARCHAR(50)  NOT NULL,

        CONSTRAINT PK_clean_retail_store_inventory
            PRIMARY KEY CLUSTERED
            ([Date], Store_ID, Product_ID)
    );

    PRINT 'Clean table created successfully.';
END
ELSE
BEGIN
    PRINT 'Clean table already exists. It was not recreated.';
END;

IF NOT EXISTS (
    SELECT 1
    FROM clean.retail_store_inventory
)
BEGIN
    INSERT INTO clean.retail_store_inventory
    (
        [Date],
        Store_ID,
        Product_ID,
        Category,
        Region,
        Inventory_Level,
        Units_Sold,
        Units_Ordered,
        Demand_Forecast_Original,
        Demand_Forecast,
        Forecast_Quality_Flag,
        Price,
        Discount,
        Weather_Condition,
        Holiday_Promotion,
        Competitor_Pricing,
        Seasonality
    )
    SELECT
        TRY_CONVERT(
            DATE,
            NULLIF(LTRIM(RTRIM(r.[Date])), ''),
            23
        ),

        LTRIM(RTRIM(r.Store_ID)),
        LTRIM(RTRIM(r.Product_ID)),
        LTRIM(RTRIM(r.Category)),
        LTRIM(RTRIM(r.Region)),

        TRY_CONVERT(INT, r.Inventory_Level),
        TRY_CONVERT(INT, r.Units_Sold),
        TRY_CONVERT(INT, r.Units_Ordered),

        f.Original_Forecast,

        CASE
            WHEN f.Original_Forecast < 0 THEN NULL
            ELSE f.Original_Forecast
        END,

        CASE
            WHEN f.Original_Forecast < 0
                THEN 'Invalid - Negative'
            ELSE 'Valid'
        END,

        TRY_CONVERT(DECIMAL(10,2), r.Price),
        TRY_CONVERT(DECIMAL(5,2), r.Discount),
        LTRIM(RTRIM(r.Weather_Condition)),
        TRY_CONVERT(BIT, r.Holiday_Promotion),
        TRY_CONVERT(DECIMAL(10,2), r.Competitor_Pricing),
        LTRIM(RTRIM(r.Seasonality))

    FROM dbo.retail_store_inventory AS r

    CROSS APPLY
    (
        VALUES
        (
            TRY_CONVERT(
                DECIMAL(10,2),
                NULLIF(LTRIM(RTRIM(r.Demand_Forecast)), '')
            )
        )
    ) AS f(Original_Forecast);

    PRINT 'Data loaded into the clean table.';
END
ELSE
BEGIN
    PRINT 'Destination already contains rows. Insert skipped.';
END;

SELECT
    (SELECT COUNT(*)
     FROM dbo.retail_store_inventory) AS Raw_Rows,

    COUNT(*) AS Clean_Rows,

    SUM(CASE
        WHEN Forecast_Quality_Flag = 'Invalid - Negative'
        THEN 1 ELSE 0
    END) AS Negative_Forecast_Flags,

    SUM(CASE
        WHEN Demand_Forecast IS NULL
        THEN 1 ELSE 0
    END) AS Null_Validated_Forecasts,

    SUM(CASE
        WHEN Demand_Forecast_Original < 0
        THEN 1 ELSE 0
    END) AS Original_Negative_Forecasts

FROM clean.retail_store_inventory;

SELECT
    'Products assigned multiple categories' AS Quality_Check,
    COUNT(*) AS Affected_Groups
FROM
(
    SELECT Product_ID
    FROM clean.retail_store_inventory
    GROUP BY Product_ID
    HAVING COUNT(DISTINCT Category) > 1
) AS ProductIssues

UNION ALL

SELECT
    'Stores assigned multiple regions',
    COUNT(*)
FROM
(
    SELECT Store_ID
    FROM clean.retail_store_inventory
    GROUP BY Store_ID
    HAVING COUNT(DISTINCT Region) > 1
) AS StoreIssues

UNION ALL

SELECT
    'Store-date groups with multiple weather values',
    COUNT(*)
FROM
(
    SELECT [Date], Store_ID
    FROM clean.retail_store_inventory
    GROUP BY [Date], Store_ID
    HAVING COUNT(DISTINCT Weather_Condition) > 1
) AS WeatherIssues

UNION ALL

SELECT
    'Dates with multiple seasonality values',
    COUNT(*)
FROM
(
    SELECT [Date]
    FROM clean.retail_store_inventory
    GROUP BY [Date]
    HAVING COUNT(DISTINCT Seasonality) > 1
) AS SeasonIssues;

IF SCHEMA_ID(N'analytics') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA analytics AUTHORIZATION dbo;');
END;
GO
CREATE OR ALTER VIEW analytics.vw_RetailInventory
AS
SELECT
    [Date],
    Store_ID,
    Product_ID,

    -- Calendar attributes derived from the actual date
    YEAR([Date]) AS Calendar_Year,
    DATEPART(QUARTER, [Date]) AS Calendar_Quarter,
    MONTH([Date]) AS Calendar_Month_Number,

    -- Inventory and demand measures
    Inventory_Level,
    Units_Sold,
    Units_Ordered,

    -- Original and validated forecasts
    Demand_Forecast_Original,
    Demand_Forecast AS Demand_Forecast_Validated,
    Forecast_Quality_Flag,

    -- Pricing and promotion fields
    Price,
    Discount,
    Holiday_Promotion,
    Competitor_Pricing,

    -- Derived estimate; not actual reported company revenue
    CAST(
        Units_Sold * Price
        AS DECIMAL(18,2)
    ) AS Estimated_Sales_Value_Before_Discount

FROM clean.retail_store_inventory;

SELECT COUNT(*) AS Analytics_Rows
FROM analytics.vw_RetailInventory;

SELECT TOP 10 *
FROM analytics.vw_RetailInventory
ORDER BY [Date], Store_ID, Product_ID;

SELECT
    COUNT(*) AS Total_Rows,

    SUM(CASE
        WHEN Inventory_Level < 0 THEN 1 ELSE 0
    END) AS Negative_Inventory,

    SUM(CASE
        WHEN Units_Sold < 0 THEN 1 ELSE 0
    END) AS Negative_Units_Sold,

    SUM(CASE
        WHEN Units_Ordered < 0 THEN 1 ELSE 0
    END) AS Negative_Units_Ordered,

    SUM(CASE
        WHEN Price <= 0 THEN 1 ELSE 0
    END) AS Nonpositive_Price,

    SUM(CASE
        WHEN Competitor_Pricing <= 0 THEN 1 ELSE 0
    END) AS Nonpositive_Competitor_Price,

    SUM(CASE
        WHEN Discount < 0 OR Discount > 100
        THEN 1 ELSE 0
    END) AS Discount_Out_Of_Range,

    SUM(CASE
        WHEN Units_Sold > Inventory_Level
        THEN 1 ELSE 0
    END) AS Sales_Exceed_Inventory_Level,

    SUM(CASE
        WHEN Forecast_Quality_Flag = 'Invalid - Negative'
        THEN 1 ELSE 0
    END) AS Negative_Forecast_Flags

FROM clean.retail_store_inventory;

SELECT
    COUNT(*) AS Valid_Forecast_Rows,

    CAST(
        AVG(
            ABS(
                Demand_Forecast - Units_Sold
            )
        )
        AS DECIMAL(12,2)
    ) AS Mean_Absolute_Error_Units,

    CAST(
        100.0 * SUM(
            ABS(Demand_Forecast - Units_Sold)
        )
        / NULLIF(SUM(Units_Sold), 0)
        AS DECIMAL(10,2)
    ) AS Weighted_Absolute_Percentage_Error,

    CAST(
        100.0 * SUM(
            Demand_Forecast - Units_Sold
        )
        / NULLIF(SUM(Units_Sold), 0)
        AS DECIMAL(10,2)
    ) AS Forecast_Bias_Percent,

    SUM(
        CASE
            WHEN Demand_Forecast > Units_Sold THEN 1
            ELSE 0
        END
    ) AS Overforecast_Rows,

    SUM(
        CASE
            WHEN Demand_Forecast < Units_Sold THEN 1
            ELSE 0
        END
    ) AS Underforecast_Rows

FROM clean.retail_store_inventory
WHERE Forecast_Quality_Flag = 'Valid'
  AND Demand_Forecast IS NOT NULL;
----------------------------------------------------------------------------------------
-- 1. Confirm the raw table exists
SELECT
    DB_NAME() AS CurrentDatabase,
    OBJECT_ID('dbo.dataco_supply_chain_raw', 'U') AS TableObjectID;

-- 2. Check the total number of imported rows
SELECT
    COUNT_BIG(*) AS TotalRows
FROM dbo.dataco_supply_chain_raw;

-- 3. Check the imported column names and data types
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE,
    ORDINAL_POSITION
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'dataco_supply_chain_raw'
ORDER BY ORDINAL_POSITION;

-- 4. Inspect a sample of imported records
SELECT TOP (10) *
FROM dbo.dataco_supply_chain_raw;


DECLARE @sql NVARCHAR(MAX);

SELECT @sql =
    STRING_AGG(
        CAST(
            'SELECT N''' + REPLACE(name, '''', '''''') +
            ''' AS ColumnName,
              COUNT_BIG(*) AS TotalRows,
              SUM(CASE
                    WHEN NULLIF(LTRIM(RTRIM(' + QUOTENAME(name) + ')), N'''') IS NULL
                    THEN CONVERT(BIGINT, 1)
                    ELSE CONVERT(BIGINT, 0)
                  END) AS MissingOrBlankRows
             FROM dbo.dataco_supply_chain_raw'
            AS NVARCHAR(MAX)
        ),
        ' UNION ALL '
    ) WITHIN GROUP (ORDER BY column_id)
FROM sys.columns
WHERE object_id = OBJECT_ID('dbo.dataco_supply_chain_raw');

IF @sql IS NULL
BEGIN
    THROW 50001, 'Table dbo.dataco_supply_chain_raw was not found.', 1;
END;

SET @sql = N'
SELECT
    ColumnName,
    TotalRows,
    MissingOrBlankRows,
    TotalRows - MissingOrBlankRows AS NonMissingRows,
    CAST(
        100.0 * MissingOrBlankRows / NULLIF(TotalRows, 0)
        AS DECIMAL(6,2)
    ) AS MissingPercentage
FROM (' + @sql + N') AS MissingProfile
ORDER BY MissingOrBlankRows DESC, ColumnName;';

EXEC sys.sp_executesql @sql;

-- CHECK 1: Overall record and key counts
SELECT
    COUNT_BIG(*) AS TotalRows,
    COUNT(DISTINCT NULLIF(
        LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Item_Id))), N''
    )) AS DistinctOrderItemIDs,
    COUNT(DISTINCT NULLIF(
        LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Id))), N''
    )) AS DistinctOrderIDs,
    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(
            CONVERT(NVARCHAR(100), Order_Item_Id)
        )), N'') IS NULL THEN 1 ELSE 0
    END) AS MissingOrderItemIDs,
    SUM(CASE
        WHEN TRY_CONVERT(BIGINT, Order_Item_Id) IS NULL THEN 1 ELSE 0
    END) AS InvalidNumericOrderItemIDs
FROM dbo.dataco_supply_chain_raw;

-- CHECK 2: Find duplicate Order_Item_Id values
SELECT TOP (20)
    LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Item_Id)))
        AS Order_Item_Id,
    COUNT_BIG(*) AS Occurrences
FROM dbo.dataco_supply_chain_raw
WHERE NULLIF(
    LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Item_Id))), N''
) IS NOT NULL
GROUP BY LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Item_Id)))
HAVING COUNT_BIG(*) > 1
ORDER BY COUNT_BIG(*) DESC;

-- CHECK 3: Check Order_Id repetition
SELECT TOP (10)
    LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Id))) AS Order_Id,
    COUNT_BIG(*) AS OrderItemRows
FROM dbo.dataco_supply_chain_raw
GROUP BY LTRIM(RTRIM(CONVERT(NVARCHAR(100), Order_Id)))
ORDER BY COUNT_BIG(*) DESC;

;WITH Parsed AS
(
    SELECT
        TRY_CONVERT(
            DATETIME2(0),
            NULLIF(LTRIM(RTRIM(order_date_DateOrders)), N''),
            101
        ) AS OrderDate,

        TRY_CONVERT(
            DATETIME2(0),
            NULLIF(LTRIM(RTRIM(shipping_date_DateOrders)), N''),
            101
        ) AS ShippingDate,

        TRY_CONVERT(
            INT,
            NULLIF(LTRIM(RTRIM(Days_for_shipping_real)), N'')
        ) AS ActualShippingDays,

        TRY_CONVERT(
            INT,
            NULLIF(LTRIM(RTRIM(Days_for_shipment_scheduled)), N'')
        ) AS ScheduledShippingDays

    FROM dbo.dataco_supply_chain_raw
)
SELECT
    COUNT_BIG(*) AS TotalRows,

    SUM(CASE WHEN OrderDate IS NULL
             THEN 1 ELSE 0 END) AS InvalidOrderDates,

    SUM(CASE WHEN ShippingDate IS NULL
             THEN 1 ELSE 0 END) AS InvalidShippingDates,

    MIN(OrderDate) AS EarliestOrderDate,
    MAX(OrderDate) AS LatestOrderDate,

    SUM(CASE WHEN OrderDate IS NOT NULL
                  AND ShippingDate IS NOT NULL
                  AND ShippingDate < OrderDate
             THEN 1 ELSE 0 END) AS ShippingBeforeOrderRows,

    SUM(CASE WHEN ActualShippingDays IS NULL
             THEN 1 ELSE 0 END) AS InvalidActualShippingDays,

    SUM(CASE WHEN ScheduledShippingDays IS NULL
             THEN 1 ELSE 0 END) AS InvalidScheduledShippingDays,

    SUM(CASE WHEN ActualShippingDays < 0
             THEN 1 ELSE 0 END) AS NegativeActualShippingDays,

    SUM(CASE WHEN ScheduledShippingDays < 0
             THEN 1 ELSE 0 END) AS NegativeScheduledShippingDays,

    SUM(CASE
        WHEN OrderDate IS NOT NULL
         AND ShippingDate IS NOT NULL
         AND ActualShippingDays IS NOT NULL
         AND DATEDIFF(DAY, OrderDate, ShippingDate)
             <> ActualShippingDays
        THEN 1 ELSE 0
    END) AS DateVsActualDaysMismatchRows

FROM Parsed;

DECLARE @NumericColumns TABLE
(
    ColumnName SYSNAME NOT NULL,
    TargetType NVARCHAR(50) NOT NULL
);

INSERT INTO @NumericColumns (ColumnName, TargetType)
VALUES
('Days_for_shipping_real', 'INT'),
('Days_for_shipment_scheduled', 'INT'),
('Benefit_per_order', 'DECIMAL(19,6)'),
('Sales_per_customer', 'DECIMAL(19,6)'),
('Late_delivery_risk', 'INT'),
('Category_Id', 'BIGINT'),
('Customer_Id', 'BIGINT'),
('Department_Id', 'BIGINT'),
('Latitude', 'DECIMAL(18,8)'),
('Longitude', 'DECIMAL(18,8)'),
('Order_Customer_Id', 'BIGINT'),
('Order_Id', 'BIGINT'),
('Order_Item_Cardprod_Id', 'BIGINT'),
('Order_Item_Discount', 'DECIMAL(19,6)'),
('Order_Item_Discount_Rate', 'DECIMAL(19,6)'),
('Order_Item_Id', 'BIGINT'),
('Order_Item_Product_Price', 'DECIMAL(19,6)'),
('Order_Item_Profit_Ratio', 'DECIMAL(19,6)'),
('Order_Item_Quantity', 'INT'),
('Sales', 'DECIMAL(19,6)'),
('Order_Item_Total', 'DECIMAL(19,6)'),
('Order_Profit_Per_Order', 'DECIMAL(19,6)'),
('Product_Card_Id', 'BIGINT'),
('Product_Category_Id', 'BIGINT'),
('Product_Price', 'DECIMAL(19,6)'),
('Product_Status', 'INT');


DECLARE @sqlNumericAudit NVARCHAR(MAX);

SELECT @sqlNumericAudit =
    STRING_AGG(
        CAST(
            'SELECT N''' + REPLACE(ColumnName, '''', '''''') +
            ''' AS ColumnName,
              COUNT_BIG(*) AS TotalRows,
              SUM(CONVERT(BIGINT, CASE
                  WHEN NULLIF(LTRIM(RTRIM(' + QUOTENAME(ColumnName) +
                  ')), N'''') IS NULL THEN 1 ELSE 0 END))
                  AS MissingOrBlankRows,
              SUM(CONVERT(BIGINT, CASE
                  WHEN NULLIF(LTRIM(RTRIM(' + QUOTENAME(ColumnName) +
                  ')), N'''') IS NOT NULL
                   AND TRY_CONVERT(' + TargetType + ', NULLIF(
                       LTRIM(RTRIM(' + QUOTENAME(ColumnName) + ')),
                       N''''
                   )) IS NULL
                  THEN 1 ELSE 0 END))
                  AS ConversionFailures
              FROM dbo.dataco_supply_chain_raw'
            AS NVARCHAR(MAX)
        ),
        ' UNION ALL '
    )
FROM @NumericColumns;

SET @sqlNumericAudit = N'
SELECT *
FROM (' + @sqlNumericAudit + N') AS NumericAudit
ORDER BY ConversionFailures DESC, MissingOrBlankRows DESC, ColumnName;';

EXEC sys.sp_executesql @sqlNumericAudit;


;WITH P AS
(
    SELECT
        TRY_CONVERT(INT, Days_for_shipping_real) AS ActualDays,
        TRY_CONVERT(INT, Days_for_shipment_scheduled) AS ScheduledDays,
        TRY_CONVERT(DECIMAL(19,6), Late_delivery_risk) AS LateRisk,
        TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount) AS DiscountAmount,
        TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount_Rate) AS DiscountRate,
        TRY_CONVERT(DECIMAL(19,6), Order_Item_Product_Price) AS ItemPrice,
        TRY_CONVERT(INT, Order_Item_Quantity) AS Quantity,
        TRY_CONVERT(DECIMAL(19,6), Sales) AS SalesAmount,
        TRY_CONVERT(DECIMAL(19,6), Order_Item_Total) AS ItemTotal,
        TRY_CONVERT(DECIMAL(19,6), Product_Price) AS ProductPrice,
        TRY_CONVERT(DECIMAL(19,6), Latitude) AS Lat,
        TRY_CONVERT(DECIMAL(19,6), Longitude) AS Lon,
        TRY_CONVERT(BIGINT, Customer_Id) AS CustomerID,
        TRY_CONVERT(BIGINT, Order_Customer_Id) AS OrderCustomerID,
        TRY_CONVERT(BIGINT, Category_Id) AS CategoryID,
        TRY_CONVERT(BIGINT, Product_Category_Id) AS ProductCategoryID,
        TRY_CONVERT(BIGINT, Order_Item_Cardprod_Id) AS ItemProductID,
        TRY_CONVERT(BIGINT, Product_Card_Id) AS ProductCardID,
        TRY_CONVERT(DECIMAL(19,6), Benefit_per_order) AS Benefit,
        TRY_CONVERT(DECIMAL(19,6), Order_Profit_Per_Order) AS OrderProfit
    FROM dbo.dataco_supply_chain_raw
)
SELECT
    COUNT_BIG(*) AS TotalRows,

    SUM(CASE
        WHEN LateRisk IS NULL OR LateRisk NOT IN (0,1)
        THEN 1 ELSE 0 END) AS InvalidLateRiskRows,

    SUM(CASE WHEN LateRisk = 0 THEN 1 ELSE 0 END) AS LateRisk0Rows,
    SUM(CASE WHEN LateRisk = 1 THEN 1 ELSE 0 END) AS LateRisk1Rows,

    SUM(CASE
        WHEN Quantity IS NULL OR Quantity <= 0
        THEN 1 ELSE 0 END) AS InvalidQuantityRows,

    SUM(CASE
        WHEN ItemPrice IS NULL OR ItemPrice <= 0
        THEN 1 ELSE 0 END) AS InvalidItemPriceRows,

    SUM(CASE
        WHEN ProductPrice IS NULL OR ProductPrice <= 0
        THEN 1 ELSE 0 END) AS InvalidProductPriceRows,

    SUM(CASE
        WHEN SalesAmount IS NULL OR SalesAmount <= 0
        THEN 1 ELSE 0 END) AS InvalidSalesRows,

    SUM(CASE
        WHEN ItemTotal IS NULL OR ItemTotal <= 0
        THEN 1 ELSE 0 END) AS InvalidItemTotalRows,

    SUM(CASE
        WHEN DiscountAmount IS NULL OR DiscountAmount < 0
        THEN 1 ELSE 0 END) AS InvalidDiscountAmountRows,

    SUM(CASE
        WHEN DiscountRate IS NULL
          OR DiscountRate < 0
          OR DiscountRate > 1
        THEN 1 ELSE 0 END) AS InvalidDiscountRateRows,

    SUM(CASE
        WHEN DiscountAmount > SalesAmount
        THEN 1 ELSE 0 END) AS DiscountExceedsSalesRows,

    SUM(CASE
        WHEN Lat IS NULL OR Lat < -90 OR Lat > 90
          OR Lon IS NULL OR Lon < -180 OR Lon > 180
        THEN 1 ELSE 0 END) AS InvalidCoordinateRows,

    SUM(CASE
        WHEN CustomerID <> OrderCustomerID
        THEN 1 ELSE 0 END) AS CustomerIDMismatchRows,

    SUM(CASE
        WHEN CategoryID <> ProductCategoryID
        THEN 1 ELSE 0 END) AS CategoryIDMismatchRows,

    SUM(CASE
        WHEN ItemProductID <> ProductCardID
        THEN 1 ELSE 0 END) AS ProductIDMismatchRows,

    SUM(CASE
        WHEN ABS(SalesAmount - (ItemPrice * Quantity)) > 0.05
        THEN 1 ELSE 0 END) AS SalesCalculationMismatchRows,

    SUM(CASE
        WHEN ABS(ItemTotal - (SalesAmount - DiscountAmount)) > 0.05
        THEN 1 ELSE 0 END) AS ItemTotalCalculationMismatchRows,

    SUM(CASE
        WHEN ABS(DiscountAmount - (SalesAmount * DiscountRate)) > 0.05
        THEN 1 ELSE 0 END) AS DiscountRateCalculationMismatchRows,

    SUM(CASE
        WHEN ActualDays > ScheduledDays AND LateRisk <> 1
          OR ActualDays <= ScheduledDays AND LateRisk <> 0
        THEN 1 ELSE 0 END) AS RiskVsShippingDifferenceRows,

    SUM(CASE
        WHEN ABS(Benefit - OrderProfit) > 0.05
        THEN 1 ELSE 0 END) AS BenefitProfitDifferenceRows

FROM P;

-- CHECK A: Inspect discount-rate calculation differences
SELECT TOP (20)
    Order_Item_Id,
    Order_Id,
    Order_Item_Product_Price,
    Order_Item_Quantity,
    Sales,
    Order_Item_Discount,
    Order_Item_Discount_Rate,
    Order_Item_Total,

    TRY_CONVERT(DECIMAL(19,6), Sales)
      * TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount_Rate)
        AS CalculatedDiscount,

    ABS(
        TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount)
        -
        (
            TRY_CONVERT(DECIMAL(19,6), Sales)
            * TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount_Rate)
        )
    ) AS DiscountDifference

FROM dbo.dataco_supply_chain_raw
WHERE ABS(
    TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount)
    -
    (
        TRY_CONVERT(DECIMAL(19,6), Sales)
        * TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount_Rate)
    )
) > 0.05
ORDER BY DiscountDifference DESC;

-- CHECK B: Inspect shipping-risk differences
SELECT TOP (20)
    Order_Item_Id,
    Order_Id,
    Delivery_Status,
    Days_for_shipping_real AS ActualShippingDays,
    Days_for_shipment_scheduled AS ScheduledShippingDays,
    Late_delivery_risk AS LateDeliveryRisk,

    CASE
        WHEN TRY_CONVERT(INT, Days_for_shipping_real)
           > TRY_CONVERT(INT, Days_for_shipment_scheduled)
        THEN 'Actual days exceed scheduled days'
        ELSE 'Actual days do not exceed scheduled days'
    END AS ShippingComparison

FROM dbo.dataco_supply_chain_raw
WHERE
    (
        TRY_CONVERT(INT, Days_for_shipping_real)
          > TRY_CONVERT(INT, Days_for_shipment_scheduled)
        AND TRY_CONVERT(INT, Late_delivery_risk) <> 1
    )
    OR
    (
        TRY_CONVERT(INT, Days_for_shipping_real)
          <= TRY_CONVERT(INT, Days_for_shipment_scheduled)
        AND TRY_CONVERT(INT, Late_delivery_risk) <> 0
    )
ORDER BY
    ABS(
        TRY_CONVERT(INT, Days_for_shipping_real)
        - TRY_CONVERT(INT, Days_for_shipment_scheduled)
    ) DESC;


-- CHECK A: Which statuses contain shipping-risk discrepancies?
;WITH ShippingAudit AS
(
    SELECT
        Delivery_Status,
        Order_Status,
        TRY_CONVERT(INT, Days_for_shipping_real) AS ActualDays,
        TRY_CONVERT(INT, Days_for_shipment_scheduled) AS ScheduledDays,
        TRY_CONVERT(INT, Late_delivery_risk) AS LateRisk
    FROM dbo.dataco_supply_chain_raw
)
SELECT
    Delivery_Status,
    Order_Status,
    COUNT_BIG(*) AS TotalRows,
    SUM(CASE
        WHEN (ActualDays > ScheduledDays AND LateRisk <> 1)
          OR (ActualDays <= ScheduledDays AND LateRisk <> 0)
        THEN 1 ELSE 0
    END) AS ShippingRuleMismatchRows
FROM ShippingAudit
GROUP BY Delivery_Status, Order_Status
HAVING SUM(CASE
        WHEN (ActualDays > ScheduledDays AND LateRisk <> 1)
          OR (ActualDays <= ScheduledDays AND LateRisk <> 0)
        THEN 1 ELSE 0
    END) > 0
ORDER BY ShippingRuleMismatchRows DESC;

-- CHECK B: Summarize source vs calculated discount percentages
;WITH DiscountAudit AS
(
    SELECT
        CAST(ROUND(
            100.0 * TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount_Rate),
            2
        ) AS DECIMAL(8,2)) AS SourceDiscountPct,

        CAST(ROUND(
            100.0 * TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount)
            / NULLIF(TRY_CONVERT(DECIMAL(19,6), Sales), 0),
            2
        ) AS DECIMAL(8,2)) AS CalculatedDiscountPct

    FROM dbo.dataco_supply_chain_raw
    WHERE ABS(
        TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount)
        -
        (
            TRY_CONVERT(DECIMAL(19,6), Sales)
            * TRY_CONVERT(DECIMAL(19,6), Order_Item_Discount_Rate)
        )
    ) > 0.05
)
SELECT TOP (20)
    SourceDiscountPct,
    CalculatedDiscountPct,
    COUNT_BIG(*) AS AffectedRows
FROM DiscountAudit
GROUP BY SourceDiscountPct, CalculatedDiscountPct
ORDER BY AffectedRows DESC;

-- CHECK A: Distinct categorical values and their record counts
SELECT
    C.FieldName,
    C.FieldValue,
    C.RecordCount
FROM
(
    SELECT
        N'Type' AS FieldName,
        COALESCE(NULLIF(LTRIM(RTRIM([Type])), N''), N'[BLANK]') AS FieldValue,
        COUNT_BIG(*) AS RecordCount
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM([Type])), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Delivery_Status',
        COALESCE(NULLIF(LTRIM(RTRIM(Delivery_Status)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Delivery_Status)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Order_Status',
        COALESCE(NULLIF(LTRIM(RTRIM(Order_Status)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Order_Status)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Shipping_Mode',
        COALESCE(NULLIF(LTRIM(RTRIM(Shipping_Mode)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Shipping_Mode)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Market',
        COALESCE(NULLIF(LTRIM(RTRIM(Market)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Market)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Customer_Segment',
        COALESCE(NULLIF(LTRIM(RTRIM(Customer_Segment)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Customer_Segment)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Product_Status',
        COALESCE(NULLIF(LTRIM(RTRIM(Product_Status)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Product_Status)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Category_Name',
        COALESCE(NULLIF(LTRIM(RTRIM(Category_Name)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Category_Name)), N''), N'[BLANK]')

    UNION ALL

    SELECT N'Department_Name',
        COALESCE(NULLIF(LTRIM(RTRIM(Department_Name)), N''), N'[BLANK]'),
        COUNT_BIG(*)
    FROM dbo.dataco_supply_chain_raw
    GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(Department_Name)), N''), N'[BLANK]')
) AS C
ORDER BY C.FieldName, C.RecordCount DESC;

-- CHECK B: Numeric ranges and distinct values
SELECT
    V.Metric,
    MIN(V.NumericValue) AS MinimumValue,
    MAX(V.NumericValue) AS MaximumValue,
    COUNT_BIG(*) AS TotalRows,
    COUNT(DISTINCT V.NumericValue) AS DistinctValues
FROM dbo.dataco_supply_chain_raw AS R
CROSS APPLY
(
    VALUES
      (N'Benefit_per_order', TRY_CONVERT(DECIMAL(19,6), R.Benefit_per_order)),
      (N'Sales_per_customer', TRY_CONVERT(DECIMAL(19,6), R.Sales_per_customer)),
      (N'Order_Item_Discount', TRY_CONVERT(DECIMAL(19,6), R.Order_Item_Discount)),
      (N'Order_Item_Discount_Rate', TRY_CONVERT(DECIMAL(19,6), R.Order_Item_Discount_Rate)),
      (N'Order_Item_Profit_Ratio', TRY_CONVERT(DECIMAL(19,6), R.Order_Item_Profit_Ratio)),
      (N'Order_Item_Quantity', TRY_CONVERT(DECIMAL(19,6), R.Order_Item_Quantity)),
      (N'Sales', TRY_CONVERT(DECIMAL(19,6), R.Sales)),
      (N'Order_Item_Total', TRY_CONVERT(DECIMAL(19,6), R.Order_Item_Total)),
      (N'Order_Profit_Per_Order', TRY_CONVERT(DECIMAL(19,6), R.Order_Profit_Per_Order)),
      (N'Product_Price', TRY_CONVERT(DECIMAL(19,6), R.Product_Price)),
      (N'Order_Item_Product_Price', TRY_CONVERT(DECIMAL(19,6), R.Order_Item_Product_Price)),
      (N'Days_for_shipping_real', TRY_CONVERT(DECIMAL(19,6), R.Days_for_shipping_real)),
      (N'Days_for_shipment_scheduled', TRY_CONVERT(DECIMAL(19,6), R.Days_for_shipment_scheduled))
) AS V(Metric, NumericValue)
GROUP BY V.Metric
ORDER BY V.Metric;

SELECT
    c.column_id AS ColumnNumber,
    c.name AS ColumnName,
    t.name AS DataType,
    c.max_length AS MaxLength,
    c.is_nullable AS AllowsNulls
FROM sys.columns AS c
INNER JOIN sys.types AS t
    ON c.user_type_id = t.user_type_id
WHERE c.object_id = OBJECT_ID(N'dbo.dataco_supply_chain_raw')
ORDER BY c.column_id;

-- Create the clean schema if it does not already exist.
IF SCHEMA_ID(N'clean') IS NULL
    EXEC(N'CREATE SCHEMA clean;');

-- Create and load the DataCo clean table only when it does not already exist.
IF OBJECT_ID(N'clean.dataco_supply_chain', N'U') IS NULL
BEGIN
BEGIN TRY
    BEGIN TRANSACTION;

    -- 1. Create the typed clean table.
    CREATE TABLE clean.dataco_supply_chain
    (
        OrderItemId BIGINT NULL,
        OrderId BIGINT NULL,

        OrderDate DATETIME2(0) NULL,
        ShippingDate DATETIME2(0) NULL,

        PaymentType NVARCHAR(30) NULL,
        ShippingMode NVARCHAR(50) NULL,
        DeliveryStatus NVARCHAR(50) NULL,
        OrderStatus NVARCHAR(50) NULL,

        ActualShippingDays INT NULL,
        ScheduledShippingDays INT NULL,
        LateDeliveryRisk TINYINT NULL,

        Market NVARCHAR(50) NULL,
        OrderRegion NVARCHAR(100) NULL,
        OrderCountry NVARCHAR(100) NULL,
        CustomerSegment NVARCHAR(50) NULL,

        CategoryId BIGINT NULL,
        CategoryName NVARCHAR(150) NULL,
        DepartmentId BIGINT NULL,
        DepartmentName NVARCHAR(150) NULL,

        OrderItemCardprodId BIGINT NULL,
        ProductCardId BIGINT NULL,
        ProductCategoryId BIGINT NULL,
        ProductName NVARCHAR(500) NULL,

        ProductPrice DECIMAL(19,6) NULL,
        Sales DECIMAL(19,6) NULL,
        SalesPerCustomer DECIMAL(19,6) NULL,
        OrderItemProductPrice DECIMAL(19,6) NULL,

        OrderItemDiscount DECIMAL(19,6) NULL,
        SourceDiscountRate DECIMAL(19,6) NULL,
        OrderItemQuantity INT NULL,
        OrderItemTotal DECIMAL(19,6) NULL,

        OrderItemProfitRatio DECIMAL(19,6) NULL,
        OrderProfitPerOrder DECIMAL(19,6) NULL,
        BenefitPerOrder DECIMAL(19,6) NULL
    );

    -- 2. Load typed and trimmed data from the raw table.
    INSERT INTO clean.dataco_supply_chain
    (
        OrderItemId,
        OrderId,
        OrderDate,
        ShippingDate,
        PaymentType,
        ShippingMode,
        DeliveryStatus,
        OrderStatus,
        ActualShippingDays,
        ScheduledShippingDays,
        LateDeliveryRisk,
        Market,
        OrderRegion,
        OrderCountry,
        CustomerSegment,
        CategoryId,
        CategoryName,
        DepartmentId,
        DepartmentName,
        OrderItemCardprodId,
        ProductCardId,
        ProductCategoryId,
        ProductName,
        ProductPrice,
        Sales,
        SalesPerCustomer,
        OrderItemProductPrice,
        OrderItemDiscount,
        SourceDiscountRate,
        OrderItemQuantity,
        OrderItemTotal,
        OrderItemProfitRatio,
        OrderProfitPerOrder,
        BenefitPerOrder
    )
    SELECT
        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Order_Item_Id)), N'')),
        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Order_Id)), N'')),

        TRY_CONVERT(DATETIME2(0),
            NULLIF(LTRIM(RTRIM(order_date_DateOrders)), N''), 101),

        TRY_CONVERT(DATETIME2(0),
            NULLIF(LTRIM(RTRIM(shipping_date_DateOrders)), N''), 101),

        NULLIF(LTRIM(RTRIM([Type])), N''),
        NULLIF(LTRIM(RTRIM(Shipping_Mode)), N''),
        NULLIF(LTRIM(RTRIM(Delivery_Status)), N''),
        NULLIF(LTRIM(RTRIM(Order_Status)), N''),

        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Days_for_shipping_real)), N'')),
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Days_for_shipment_scheduled)), N'')),
        TRY_CONVERT(TINYINT, NULLIF(LTRIM(RTRIM(Late_delivery_risk)), N'')),

        NULLIF(LTRIM(RTRIM(Market)), N''),
        NULLIF(LTRIM(RTRIM(Order_Region)), N''),
        NULLIF(LTRIM(RTRIM(Order_Country)), N''),
        NULLIF(LTRIM(RTRIM(Customer_Segment)), N''),

        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Category_Id)), N'')),
        NULLIF(LTRIM(RTRIM(Category_Name)), N''),
        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Department_Id)), N'')),
        NULLIF(LTRIM(RTRIM(Department_Name)), N''),

        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Order_Item_Cardprod_Id)), N'')),
        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Product_Card_Id)), N'')),
        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(Product_Category_Id)), N'')),
        NULLIF(LTRIM(RTRIM(Product_Name)), N''),

        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Product_Price)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Sales)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Sales_per_customer)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Order_Item_Product_Price)), N'')),

        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Order_Item_Discount)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Order_Item_Discount_Rate)), N'')),
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Order_Item_Quantity)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Order_Item_Total)), N'')),

        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Order_Item_Profit_Ratio)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Order_Profit_Per_Order)), N'')),
        TRY_CONVERT(DECIMAL(19,6), NULLIF(LTRIM(RTRIM(Benefit_per_order)), N''))

    FROM dbo.dataco_supply_chain_raw;

    -- 3. Confirm that no source rows were lost.
    DECLARE @RawRows BIGINT =
        (SELECT COUNT_BIG(*) FROM dbo.dataco_supply_chain_raw);

    DECLARE @CleanRows BIGINT =
        (SELECT COUNT_BIG(*) FROM clean.dataco_supply_chain);

    IF @RawRows <> @CleanRows
    BEGIN
        ;THROW 50002,
            'Raw and clean row counts do not match. Transaction rolled back.',
            1;
    END;

    COMMIT TRANSACTION;

    -- 4. Display the load summary.
    SELECT
        @RawRows AS RawRows,
        @CleanRows AS CleanRows,
        @CleanRows - @RawRows AS RowDifference,
        N'Load successful' AS LoadStatus;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
END;

-- Reused clean tables are also checked against the raw source.
IF (SELECT COUNT_BIG(*) FROM clean.dataco_supply_chain)
   <> (SELECT COUNT_BIG(*) FROM dbo.dataco_supply_chain_raw)
BEGIN
    ;THROW 50004,
        'Raw and clean DataCo row counts do not match. Review the clean table before continuing.',
        1;
END;

;WITH DuplicateItemIds AS
(
    SELECT OrderItemId
    FROM clean.dataco_supply_chain
    WHERE OrderItemId IS NOT NULL
    GROUP BY OrderItemId
    HAVING COUNT_BIG(*) > 1
)
SELECT
    COUNT_BIG(*) AS TotalRows,

    COUNT(OrderItemId) AS NonNullItemIds,

    COUNT(DISTINCT OrderItemId) AS DistinctItemIds,

    (SELECT COUNT_BIG(*) FROM DuplicateItemIds)
        AS DuplicateItemIdGroups,

    SUM(CASE WHEN OrderDate IS NULL THEN 1 ELSE 0 END)
        AS MissingOrderDates,

    SUM(CASE WHEN ShippingDate IS NULL THEN 1 ELSE 0 END)
        AS MissingShippingDates,

    SUM(CASE WHEN OrderId IS NULL THEN 1 ELSE 0 END)
        AS MissingOrderIds,

    SUM(CASE WHEN ActualShippingDays IS NULL THEN 1 ELSE 0 END)
        AS MissingActualShippingDays,

    SUM(CASE WHEN ScheduledShippingDays IS NULL THEN 1 ELSE 0 END)
        AS MissingScheduledShippingDays,

    SUM(CASE
        WHEN LateDeliveryRisk IS NULL OR LateDeliveryRisk NOT IN (0, 1)
        THEN 1 ELSE 0
    END) AS InvalidLateDeliveryRisk,

    SUM(CASE
        WHEN ShippingDate < OrderDate
        THEN 1 ELSE 0
    END) AS ShippingBeforeOrder,

    SUM(CASE
        WHEN DATEDIFF(DAY, OrderDate, ShippingDate) <> ActualShippingDays
        THEN 1 ELSE 0
    END) AS ShippingDaysMismatch

FROM clean.dataco_supply_chain;

IF EXISTS
(
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'clean.dataco_supply_chain')
      AND name = N'OrderItemId'
      AND is_nullable = 1
)
BEGIN
    ALTER TABLE clean.dataco_supply_chain
    ALTER COLUMN OrderItemId BIGINT NOT NULL;
END;

-- Verify the column's nullability
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'clean'
  AND TABLE_NAME = 'dataco_supply_chain'
  AND COLUMN_NAME = 'OrderItemId';

IF NOT EXISTS
(
    SELECT 1
    FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'clean.dataco_supply_chain')
      AND type = 'PK'
)
BEGIN
    ALTER TABLE clean.dataco_supply_chain
    ADD CONSTRAINT PK_dataco_supply_chain
    PRIMARY KEY CLUSTERED (OrderItemId);
END;

-- Verify primary key creation
SELECT
    name AS PrimaryKeyName,
    type_desc AS KeyType
FROM sys.key_constraints
WHERE parent_object_id =
      OBJECT_ID(N'clean.dataco_supply_chain')
  AND type = 'PK';


SELECT
    COUNT_BIG(*) AS TotalRows,

    SUM(CASE
        WHEN DeliveryStatus = N'Shipping canceled'
        THEN 1 ELSE 0
    END) AS CanceledShipmentRows,

    SUM(CASE
        WHEN Sales <> 0
         AND ABS(
             SourceDiscountRate -
             (OrderItemDiscount / NULLIF(Sales, 0))
         ) > 0.0001
        THEN 1 ELSE 0
    END) AS DiscountRateMismatchRows,

    SUM(CASE
        WHEN LateDeliveryRisk IS NOT NULL
         AND ActualShippingDays IS NOT NULL
         AND ScheduledShippingDays IS NOT NULL
         AND LateDeliveryRisk <>
             CASE
                 WHEN ActualShippingDays > ScheduledShippingDays
                 THEN 1 ELSE 0
             END
        THEN 1 ELSE 0
    END) AS ShippingRiskMismatchRows,

    SUM(CASE
        WHEN DeliveryStatus = N'Shipping canceled'
         AND LateDeliveryRisk IS NOT NULL
         AND ActualShippingDays IS NOT NULL
         AND ScheduledShippingDays IS NOT NULL
         AND LateDeliveryRisk <>
             CASE
                 WHEN ActualShippingDays > ScheduledShippingDays
                 THEN 1 ELSE 0
             END
        THEN 1 ELSE 0
    END) AS CanceledShipmentRiskMismatchRows

FROM clean.dataco_supply_chain;
GO

USE SupplyChainControlTower;
GO

SELECT
    COUNT_BIG(*) AS TotalRows,

    -- Current calculation: discount divided by sales
    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount / NULLIF(Sales, 0))) > 0.0001
        THEN 1 ELSE 0
    END) AS Mismatch_DiscountOverSales,

    -- Alternative calculation: discount divided by product price
    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount / NULLIF(OrderItemProductPrice, 0))) > 0.0001
        THEN 1 ELSE 0
    END) AS Mismatch_DiscountOverProductPrice,

    -- Alternative calculation: discount divided by price times quantity
    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount /
              NULLIF(OrderItemProductPrice * OrderItemQuantity, 0))) > 0.0001
        THEN 1 ELSE 0
    END) AS Mismatch_DiscountOverPriceQuantity,

    -- Check whether a different tolerance explains the earlier count
    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount / NULLIF(Sales, 0))) > 0.005
        THEN 1 ELSE 0
    END) AS Mismatch_Sales_Tolerance_005,

    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount / NULLIF(Sales, 0))) > 0.001
        THEN 1 ELSE 0
    END) AS Mismatch_Sales_Tolerance_001,

    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount / NULLIF(Sales, 0))) > 0.0005
        THEN 1 ELSE 0
    END) AS Mismatch_Sales_Tolerance_0005,

    SUM(CASE
        WHEN ABS(SourceDiscountRate -
             (OrderItemDiscount / NULLIF(OrderItemTotal, 0))) > 0.0001
        THEN 1 ELSE 0
    END) AS Mismatch_DiscountOverItemTotal

FROM clean.dataco_supply_chain;

WITH Comparison AS
(
    SELECT
        C.OrderItemId,

        ABS(
            P.SourceRate -
            (P.DiscountAmount / NULLIF(P.SalesAmount, 0))
        ) AS RawDifference,

        ABS(
            C.SourceDiscountRate -
            (C.OrderItemDiscount / NULLIF(C.Sales, 0))
        ) AS CleanDifference

    FROM dbo.dataco_supply_chain_raw AS Src

    INNER JOIN clean.dataco_supply_chain AS C
        ON TRY_CONVERT(BIGINT, Src.Order_Item_Id) = C.OrderItemId

    CROSS APPLY
    (
        SELECT
            TRY_CONVERT(DECIMAL(19,9), Src.Order_Item_Discount)
                AS DiscountAmount,

            TRY_CONVERT(DECIMAL(19,9), Src.Sales)
                AS SalesAmount,

            TRY_CONVERT(DECIMAL(19,9), Src.Order_Item_Discount_Rate)
                AS SourceRate
    ) AS P
)

SELECT
    COUNT_BIG(*) AS ComparedRows,

    SUM(CASE WHEN RawDifference > 0.001
        THEN 1 ELSE 0 END) AS RawMismatch_001,

    SUM(CASE WHEN CleanDifference > 0.001
        THEN 1 ELSE 0 END) AS CleanMismatch_001,

    SUM(CASE WHEN RawDifference > 0.0001
        THEN 1 ELSE 0 END) AS RawMismatch_0001,

    SUM(CASE WHEN CleanDifference > 0.0001
        THEN 1 ELSE 0 END) AS CleanMismatch_0001,

    SUM(CASE
        WHEN (RawDifference > 0.001 AND CleanDifference <= 0.001)
          OR (RawDifference <= 0.001 AND CleanDifference > 0.001)
        THEN 1 ELSE 0
    END) AS ClassificationDifferences

FROM Comparison;


IF COL_LENGTH(N'clean.dataco_supply_chain', N'DiscountRateMismatchFlag') IS NULL
    ALTER TABLE clean.dataco_supply_chain ADD DiscountRateMismatchFlag BIT NULL;

IF COL_LENGTH(N'clean.dataco_supply_chain', N'ShippingRiskMismatchFlag') IS NULL
    ALTER TABLE clean.dataco_supply_chain ADD ShippingRiskMismatchFlag BIT NULL;

IF COL_LENGTH(N'clean.dataco_supply_chain', N'CanceledShipmentFlag') IS NULL
    ALTER TABLE clean.dataco_supply_chain ADD CanceledShipmentFlag BIT NULL;

UPDATE clean.dataco_supply_chain
SET
    DiscountRateMismatchFlag =
        CASE
            WHEN ABS(
                SourceDiscountRate -
                (OrderItemDiscount / NULLIF(Sales, 0))
            ) > 0.005
            THEN 1 ELSE 0
        END,

    ShippingRiskMismatchFlag =
        CASE
            WHEN LateDeliveryRisk <>
                CASE
                    WHEN ActualShippingDays > ScheduledShippingDays
                    THEN 1 ELSE 0
                END
            THEN 1 ELSE 0
        END,

    CanceledShipmentFlag =
        CASE
            WHEN DeliveryStatus = N'Shipping canceled'
            THEN 1 ELSE 0
        END;

SELECT
    COUNT_BIG(*) AS TotalRows,

    SUM(CAST(DiscountRateMismatchFlag AS BIGINT))
        AS DiscountMismatchRows,

    SUM(CAST(ShippingRiskMismatchFlag AS BIGINT))
        AS ShippingRiskMismatchRows,

    SUM(CAST(CanceledShipmentFlag AS BIGINT))
        AS CanceledShipmentRows,

    SUM(CASE
        WHEN ShippingRiskMismatchFlag = 1
         AND CanceledShipmentFlag = 1
        THEN 1 ELSE 0
    END) AS CanceledRiskMismatchRows

FROM clean.dataco_supply_chain;

SELECT
    c.column_id AS ColumnNumber,
    c.name AS ColumnName,
    t.name AS DataType,
    c.is_nullable AS IsNullable
FROM sys.columns AS c
INNER JOIN sys.types AS t
    ON c.user_type_id = t.user_type_id
WHERE c.object_id =
    OBJECT_ID(N'clean.dataco_supply_chain')
ORDER BY c.column_id;

-- Verify primary key
SELECT
    kc.name AS PrimaryKeyName,
    col.name AS KeyColumn,
    i.type_desc AS IndexType
FROM sys.key_constraints AS kc
INNER JOIN sys.indexes AS i
    ON kc.parent_object_id = i.object_id
   AND kc.unique_index_id = i.index_id
INNER JOIN sys.index_columns AS ic
    ON i.object_id = ic.object_id
   AND i.index_id = ic.index_id
INNER JOIN sys.columns AS col
    ON ic.object_id = col.object_id
   AND ic.column_id = col.column_id
WHERE kc.parent_object_id =
    OBJECT_ID(N'clean.dataco_supply_chain')
  AND kc.type = 'PK';

IF SCHEMA_ID(N'analytics') IS NULL
    EXEC(N'CREATE SCHEMA analytics;');

SELECT
    name AS SchemaName
FROM sys.schemas
WHERE name = N'analytics';

SELECT
    COUNT(*) AS TotalRows,
    SUM(CASE
        WHEN ABS(
            SourceDiscountRate -
            (OrderItemDiscount / NULLIF(Sales, 0))
        ) > 0.005
        THEN 1 ELSE 0
    END) AS MismatchAbove005
FROM clean.dataco_supply_chain;

SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE WHEN DiscountRateMismatchFlag = 1
        THEN 1 ELSE 0 END) AS DiscountRateMismatches,

    SUM(CASE WHEN ShippingRiskMismatchFlag = 1
        THEN 1 ELSE 0 END) AS ShippingRiskMismatches,

    SUM(CASE WHEN CanceledShipmentFlag = 1
        THEN 1 ELSE 0 END) AS CanceledShipments

FROM clean.dataco_supply_chain;

GO

CREATE OR ALTER VIEW analytics.vw_DataCoOrders
AS
SELECT
    OrderItemId,
    OrderId,
    OrderDate,
    ShippingDate,

    YEAR(OrderDate) AS OrderYear,
    DATEPART(QUARTER, OrderDate) AS OrderQuarter,
    MONTH(OrderDate) AS OrderMonth,

    PaymentType,
    ShippingMode,
    DeliveryStatus,
    OrderStatus,
    Market,
    OrderRegion,
    OrderCountry,
    CustomerSegment,
    CategoryName,
    DepartmentName,
    ProductCardId,
    ProductName,

    ActualShippingDays,
    ScheduledShippingDays,

CASE
    WHEN CanceledShipmentFlag = 1 THEN NULL
    ELSE ActualShippingDays - ScheduledShippingDays
END AS DeliveryDelayDays,

    CASE
        WHEN CanceledShipmentFlag = 1 THEN NULL
        WHEN ActualShippingDays IS NULL
          OR ScheduledShippingDays IS NULL THEN NULL
        WHEN ActualShippingDays > ScheduledShippingDays THEN 1
        ELSE 0
    END AS IsLateDelivery,

    CASE
        WHEN OrderStatus = 'SUSPECTED_FRAUD' THEN 1
        ELSE 0
    END AS IsSuspectedFraud,
    ProductPrice,
    OrderItemProductPrice,
    OrderItemQuantity,
    OrderItemDiscount,
    Sales,
    OrderItemTotal,
    OrderItemProfitRatio,
    BenefitPerOrder,

    SourceDiscountRate,
    OrderItemDiscount / NULLIF(Sales, 0) AS EffectiveDiscountRate,

    CanceledShipmentFlag,
    ShippingRiskMismatchFlag,
    DiscountRateMismatchFlag

FROM clean.dataco_supply_chain;
SELECT COUNT(*) AS ViewRows
FROM analytics.vw_DataCoOrders;
SELECT
    (SELECT COUNT(*) FROM clean.dataco_supply_chain) AS CleanRows,
    (SELECT COUNT(*) FROM analytics.vw_DataCoOrders) AS ViewRows;
SELECT
    DeliveryStatus,
    IsLateDelivery,
    COUNT(*) AS Rows_
FROM analytics.vw_DataCoOrders
GROUP BY DeliveryStatus, IsLateDelivery
ORDER BY DeliveryStatus, IsLateDelivery;

-- These checks protect the order-grain aggregations used in profitability and Action Center views.
IF EXISTS
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT BenefitPerOrder) > 1
)
BEGIN
    ;THROW 50006,
        'BenefitPerOrder varies within at least one OrderId. Review order-profit grain before using order-level profitability summaries.',
        1;
END;

IF EXISTS
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT ShippingMode) > 1
)
BEGIN
    ;THROW 50007,
        'ShippingMode varies within at least one OrderId. Review the order-level ShippingMode aggregation.',
        1;
END;

IF EXISTS
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT CanceledShipmentFlag) > 1
)
BEGIN
    ;THROW 50008,
        'CanceledShipmentFlag varies within at least one OrderId. Review order-level cancellation aggregation.',
        1;
END;

IF EXISTS
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT IsLateDelivery) > 1
)
BEGIN
    ;THROW 50009,
        'IsLateDelivery varies within at least one OrderId. Review order-level delivery aggregation.',
        1;
END;

IF EXISTS
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT OrderStatus) > 1
)
BEGIN
    ;THROW 50010,
        'OrderStatus varies within at least one OrderId. Review order-level status aggregation.',
        1;
END;
------------------------------------------------------------------
select count(*) from dbo.inventory_supply_chain_raw;

-- CHECK 1: column names and data types
SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'inventory_supply_chain_raw'
ORDER BY ORDINAL_POSITION;

-- CHECK 2: total rows and unique PO IDs
SELECT
    COUNT(*) AS Total_Rows,
    COUNT(DISTINCT purchase_order_id) AS Unique_PO_IDs
FROM dbo.inventory_supply_chain_raw;

-- CHECK 3: blank values in every column
SELECT
    SUM(CASE WHEN purchase_order_id IS NULL OR LTRIM(RTRIM(purchase_order_id)) = '' THEN 1 ELSE 0 END) AS Blank_PO_ID,
    SUM(CASE WHEN ordered_at IS NULL OR LTRIM(RTRIM(ordered_at)) = '' THEN 1 ELSE 0 END) AS Blank_Ordered_At,
    SUM(CASE WHEN expected_at IS NULL OR LTRIM(RTRIM(expected_at)) = '' THEN 1 ELSE 0 END) AS Blank_Expected_At,
    SUM(CASE WHEN received_at IS NULL OR LTRIM(RTRIM(received_at)) = '' THEN 1 ELSE 0 END) AS Blank_Received_At,
    SUM(CASE WHEN [status] IS NULL OR LTRIM(RTRIM([status])) = '' THEN 1 ELSE 0 END) AS Blank_Status,
    SUM(CASE WHEN supplier_id IS NULL OR LTRIM(RTRIM(supplier_id)) = '' THEN 1 ELSE 0 END) AS Blank_Supplier_ID,
    SUM(CASE WHEN supplier_country IS NULL OR LTRIM(RTRIM(supplier_country)) = '' THEN 1 ELSE 0 END) AS Blank_Supplier_Country,
    SUM(CASE WHEN warehouse_id IS NULL OR LTRIM(RTRIM(warehouse_id)) = '' THEN 1 ELSE 0 END) AS Blank_Warehouse_ID,
    SUM(CASE WHEN warehouse_region IS NULL OR LTRIM(RTRIM(warehouse_region)) = '' THEN 1 ELSE 0 END) AS Blank_Warehouse_Region,
    SUM(CASE WHEN line_count IS NULL OR LTRIM(RTRIM(line_count)) = '' THEN 1 ELSE 0 END) AS Blank_Line_Count,
    SUM(CASE WHEN quantity_ordered IS NULL OR LTRIM(RTRIM(quantity_ordered)) = '' THEN 1 ELSE 0 END) AS Blank_Qty_Ordered,
    SUM(CASE WHEN quantity_received IS NULL OR LTRIM(RTRIM(quantity_received)) = '' THEN 1 ELSE 0 END) AS Blank_Qty_Received,
    SUM(CASE WHEN order_value IS NULL OR LTRIM(RTRIM(order_value)) = '' THEN 1 ELSE 0 END) AS Blank_Order_Value
FROM dbo.inventory_supply_chain_raw;

-- CHECK 4: date ranges, and dates that SQL Server cannot read
SELECT
    MIN(TRY_CONVERT(DATE, ordered_at))  AS First_Ordered,
    MAX(TRY_CONVERT(DATE, ordered_at))  AS Last_Ordered,
    MIN(TRY_CONVERT(DATE, expected_at)) AS First_Expected,
    MAX(TRY_CONVERT(DATE, expected_at)) AS Last_Expected,
    MIN(TRY_CONVERT(DATE, received_at)) AS First_Received,
    MAX(TRY_CONVERT(DATE, received_at)) AS Last_Received,
    SUM(CASE WHEN TRY_CONVERT(DATE, ordered_at)  IS NULL THEN 1 ELSE 0 END) AS Unreadable_Ordered,
    SUM(CASE WHEN TRY_CONVERT(DATE, expected_at) IS NULL THEN 1 ELSE 0 END) AS Unreadable_Expected,
    SUM(CASE WHEN TRY_CONVERT(DATE, received_at) IS NULL THEN 1 ELSE 0 END) AS Unreadable_Received
FROM dbo.inventory_supply_chain_raw;


-- CHECK 5: date logic (dates must not go backwards)
SELECT
    SUM(CASE WHEN TRY_CONVERT(DATE, expected_at) < TRY_CONVERT(DATE, ordered_at) THEN 1 ELSE 0 END) AS Expected_Before_Ordered,
    SUM(CASE WHEN TRY_CONVERT(DATE, received_at) < TRY_CONVERT(DATE, ordered_at) THEN 1 ELSE 0 END) AS Received_Before_Ordered
FROM dbo.inventory_supply_chain_raw;


-- CHECK 6: numbers that cannot be converted
SELECT
    SUM(CASE WHEN TRY_CONVERT(INT, line_count) IS NULL THEN 1 ELSE 0 END) AS Bad_Line_Count,
    SUM(CASE WHEN TRY_CONVERT(INT, quantity_ordered) IS NULL THEN 1 ELSE 0 END) AS Bad_Qty_Ordered,
    SUM(CASE WHEN TRY_CONVERT(INT, quantity_received) IS NULL THEN 1 ELSE 0 END) AS Bad_Qty_Received,
    SUM(CASE WHEN TRY_CONVERT(DECIMAL(18,2), order_value) IS NULL THEN 1 ELSE 0 END) AS Bad_Order_Value
FROM dbo.inventory_supply_chain_raw;

-- CHECK 7: number ranges (smallest and largest values)
SELECT
    MIN(TRY_CONVERT(INT, line_count)) AS Min_Lines,
    MAX(TRY_CONVERT(INT, line_count)) AS Max_Lines,
    MIN(TRY_CONVERT(INT, quantity_ordered)) AS Min_Qty_Ordered,
    MAX(TRY_CONVERT(INT, quantity_ordered)) AS Max_Qty_Ordered,
    MIN(TRY_CONVERT(INT, quantity_received)) AS Min_Qty_Received,
    MAX(TRY_CONVERT(INT, quantity_received)) AS Max_Qty_Received,
    MIN(TRY_CONVERT(DECIMAL(18,2), order_value)) AS Min_Order_Value,
    MAX(TRY_CONVERT(DECIMAL(18,2), order_value)) AS Max_Order_Value
FROM dbo.inventory_supply_chain_raw;

-- CHECK 8: does each status match its quantities?
SELECT
    [status],
    COUNT(*) AS Total_Orders,
    SUM(CASE WHEN TRY_CONVERT(INT, quantity_received) = TRY_CONVERT(INT, quantity_ordered) THEN 1 ELSE 0 END) AS Fully_Received,
    SUM(CASE WHEN TRY_CONVERT(INT, quantity_received) = 0 THEN 1 ELSE 0 END) AS Nothing_Received,
    SUM(CASE WHEN TRY_CONVERT(INT, quantity_received) > 0
              AND TRY_CONVERT(INT, quantity_received) < TRY_CONVERT(INT, quantity_ordered) THEN 1 ELSE 0 END) AS Partly_Received
FROM dbo.inventory_supply_chain_raw
GROUP BY [status];

-- CHECK 9: how many suppliers, warehouses, regions, countries
SELECT
    COUNT(DISTINCT supplier_id) AS Suppliers,
    COUNT(DISTINCT supplier_country) AS Countries,
    COUNT(DISTINCT warehouse_id) AS Warehouses,
    COUNT(DISTINCT warehouse_region) AS Regions
FROM dbo.inventory_supply_chain_raw;

-- CHECK 10a: any supplier linked to more than one country?
SELECT supplier_id, COUNT(DISTINCT supplier_country) AS Country_Count
FROM dbo.inventory_supply_chain_raw
GROUP BY supplier_id
HAVING COUNT(DISTINCT supplier_country) > 1;

-- CHECK 10b: any warehouse linked to more than one region?
SELECT warehouse_id, COUNT(DISTINCT warehouse_region) AS Region_Count
FROM dbo.inventory_supply_chain_raw
GROUP BY warehouse_id
HAVING COUNT(DISTINCT warehouse_region) > 1;
-- Expected: no rows returned

IF OBJECT_ID(N'clean.inventory_supply_chain', N'U') IS NULL
BEGIN
    CREATE TABLE clean.inventory_supply_chain
    (
        PurchaseOrderId   VARCHAR(20)   NOT NULL,
        OrderedDate       DATE          NOT NULL,
        ExpectedDate      DATE          NOT NULL,
        ReceivedDate      DATE          NULL,
        OrderStatus       VARCHAR(20)   NOT NULL,
        SupplierId        VARCHAR(20)   NOT NULL,
        SupplierCountry   VARCHAR(5)    NOT NULL,
        WarehouseId       VARCHAR(10)   NOT NULL,
        WarehouseRegion   VARCHAR(30)   NOT NULL,
        LineCount         INT           NOT NULL,
        QuantityOrdered   INT           NOT NULL,
        QuantityReceived  INT           NOT NULL,
        OrderValue        DECIMAL(18,2) NOT NULL,

        CONSTRAINT PK_clean_inventory_supply_chain
            PRIMARY KEY CLUSTERED (PurchaseOrderId)
    );
END;

IF NOT EXISTS (SELECT 1 FROM clean.inventory_supply_chain)
BEGIN
    INSERT INTO clean.inventory_supply_chain
    (
        PurchaseOrderId, OrderedDate, ExpectedDate, ReceivedDate,
        OrderStatus, SupplierId, SupplierCountry, WarehouseId, WarehouseRegion,
        LineCount, QuantityOrdered, QuantityReceived, OrderValue
    )
    SELECT
        LTRIM(RTRIM(purchase_order_id)),
        TRY_CONVERT(DATE, LTRIM(RTRIM(ordered_at)), 23),
        TRY_CONVERT(DATE, LTRIM(RTRIM(expected_at)), 23),
        TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(received_at)), ''), 23),
        LOWER(LTRIM(RTRIM([status]))),
        LTRIM(RTRIM(supplier_id)),
        LTRIM(RTRIM(supplier_country)),
        LTRIM(RTRIM(warehouse_id)),
        LTRIM(RTRIM(warehouse_region)),
        TRY_CONVERT(INT, line_count),
        TRY_CONVERT(INT, quantity_ordered),
        TRY_CONVERT(INT, quantity_received),
        TRY_CONVERT(DECIMAL(18,2), order_value)
    FROM dbo.inventory_supply_chain_raw;
END;

IF (SELECT COUNT_BIG(*) FROM clean.inventory_supply_chain)
   <> (SELECT COUNT_BIG(*) FROM dbo.inventory_supply_chain_raw)
BEGIN
    ;THROW 50003,
        'Raw and clean inventory procurement row counts do not match. Review the clean table before continuing.',
        1;
END;

SELECT
    COUNT(*) AS Clean_Rows,
    SUM(CASE WHEN ReceivedDate IS NULL THEN 1 ELSE 0 END) AS Blank_Received_Dates,
    SUM(OrderValue) AS Total_Order_Value,
    SUM(QuantityOrdered) AS Total_Qty_Ordered,
    SUM(QuantityReceived) AS Total_Qty_Received,
    SUM(LineCount) AS Total_Lines
FROM clean.inventory_supply_chain;

SELECT OrderStatus, COUNT(*) AS Orders
FROM clean.inventory_supply_chain
GROUP BY OrderStatus
ORDER BY Orders DESC;

GO

CREATE OR ALTER VIEW analytics.vw_InventorySupplyChain
AS
SELECT
    PurchaseOrderId,
    OrderedDate,
    ExpectedDate,
    ReceivedDate,
    OrderStatus,
    SupplierId,
    SupplierCountry,
    WarehouseId,
    WarehouseRegion,
    LineCount,
    QuantityOrdered,
    QuantityReceived,
    OrderValue,

    YEAR(OrderedDate) AS OrderYear,
    DATEPART(QUARTER, OrderedDate) AS OrderQuarter,
    MONTH(OrderedDate) AS OrderMonth,

    DATEDIFF(DAY, OrderedDate, ExpectedDate) AS PlannedLeadTimeDays,

    CASE
        WHEN ReceivedDate IS NOT NULL
        THEN DATEDIFF(DAY, OrderedDate, ReceivedDate)
    END AS ActualLeadTimeDays,

    CASE
        WHEN ReceivedDate IS NOT NULL
        THEN DATEDIFF(DAY, ExpectedDate, ReceivedDate)
    END AS DelayDays,

    CASE
        WHEN ReceivedDate IS NULL THEN NULL
        WHEN ReceivedDate > ExpectedDate THEN 1
        ELSE 0
    END AS IsLate,

    CASE
        WHEN OrderStatus IN ('received', 'partial')
        THEN CAST(100.0 * QuantityReceived / NULLIF(QuantityOrdered, 0) AS DECIMAL(6,2))
    END AS FillRatePercent,

    CASE
        WHEN OrderStatus IN ('received', 'partial')
        THEN QuantityOrdered - QuantityReceived
    END AS ShortfallQuantity,

    CASE
        WHEN OrderStatus NOT IN ('received', 'partial') THEN NULL
        WHEN ReceivedDate <= ExpectedDate
             AND QuantityReceived = QuantityOrdered THEN 1
        ELSE 0
    END AS IsOnTimeInFull
FROM clean.inventory_supply_chain;

SELECT
    COUNT(*) AS View_Rows,
    COUNT(ActualLeadTimeDays) AS Received_Orders,
    CAST(AVG(ActualLeadTimeDays * 1.0) AS DECIMAL(6,2)) AS Avg_Lead_Time_Days,
    CAST(AVG(DelayDays * 1.0) AS DECIMAL(6,2)) AS Avg_Delay_Days,
    CAST(100.0 * SUM(IsLate) / COUNT(IsLate) AS DECIMAL(5,2)) AS Late_Percent,
    CAST(100.0 * SUM(IsOnTimeInFull) / COUNT(IsOnTimeInFull) AS DECIMAL(5,2)) AS OTIF_Percent
FROM analytics.vw_InventorySupplyChain;


SELECT
    COUNT(*) AS View_Rows,
    COUNT(DISTINCT OrderId) AS Distinct_Orders,
    SUM(CAST(CanceledShipmentFlag AS INT)) AS Canceled_Rows,
    SUM(IsSuspectedFraud) AS Fraud_Item_Rows,
    COUNT(IsLateDelivery) AS Delivered_Rows,
    SUM(IsLateDelivery) AS Late_Rows,
    CAST(100.0 * SUM(IsLateDelivery) / COUNT(IsLateDelivery) AS DECIMAL(5,2)) AS Late_Percent,
    CAST(AVG(CASE WHEN CanceledShipmentFlag = 0 THEN ActualShippingDays * 1.0 END) AS DECIMAL(5,2)) AS Avg_Actual_Days,
    CAST(AVG(DeliveryDelayDays * 1.0) AS DECIMAL(5,2)) AS Avg_Delay_Days,
    SUM(Sales) AS Total_Sales,
    SUM(OrderItemTotal) AS Total_Net_Sales
FROM analytics.vw_DataCoOrders;

GO

CREATE OR ALTER VIEW analytics.vw_SupplierScorecard
AS
SELECT
    SupplierId,
    SupplierCountry,

    COUNT(*) AS TotalOrders,
    COUNT(ActualLeadTimeDays) AS OrdersWithReceiptDate,
    SUM(CASE WHEN OrderStatus = 'cancelled' THEN 1 ELSE 0 END) AS CancelledOrders,
    SUM(CASE WHEN OrderStatus = 'open' THEN 1 ELSE 0 END) AS OpenOrders,
    SUM(OrderValue) AS TotalOrderValue,

SUM(CASE
    WHEN OrderStatus = 'received'
    THEN OrderValue
    ELSE 0
END) AS FullyReceivedOrderValue,

    CAST(AVG(PlannedLeadTimeDays * 1.0) AS DECIMAL(6,2)) AS AvgPlannedLeadTimeDays,
    CAST(AVG(ActualLeadTimeDays * 1.0) AS DECIMAL(6,2)) AS AvgActualLeadTimeDays,
    CAST(STDEV(ActualLeadTimeDays) AS DECIMAL(6,2)) AS LeadTimeStdDevDays,
    CAST(AVG(DelayDays * 1.0) AS DECIMAL(6,2)) AS AvgDelayDays,

    CAST(100.0 * SUM(IsLate) / COUNT(IsLate) AS DECIMAL(5,2)) AS LatePercent,
    CAST(100.0 * SUM(IsOnTimeInFull) / COUNT(IsOnTimeInFull) AS DECIMAL(5,2)) AS OTIFPercent,
    CAST(AVG(FillRatePercent) AS DECIMAL(5,2)) AS AvgFillRatePercent,
    CAST(100.0 * SUM(CASE WHEN OrderStatus = 'cancelled' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS CancellationPercent

FROM analytics.vw_InventorySupplyChain
GROUP BY SupplierId, SupplierCountry;

SELECT
    COUNT(*) AS Supplier_Rows,
    SUM(TotalOrders) AS Total_Orders,
    SUM(OrdersWithReceiptDate) AS Orders_With_Receipt_Date,
    SUM(TotalOrderValue) AS Total_Order_Value,
    MIN(AvgActualLeadTimeDays) AS Min_Avg_Lead_Time,
    MAX(AvgActualLeadTimeDays) AS Max_Avg_Lead_Time,
    MIN(LatePercent) AS Min_Late_Percent,
    MAX(LatePercent) AS Max_Late_Percent
FROM analytics.vw_SupplierScorecard;

GO

CREATE OR ALTER VIEW analytics.vw_RetailStoreProductSummary
AS
SELECT
    Store_ID,
    Product_ID,

    COUNT(*) AS DaysObserved,
    CAST(AVG(Inventory_Level * 1.0) AS DECIMAL(10,2)) AS AvgInventoryLevel,
    CAST(AVG(Units_Sold * 1.0) AS DECIMAL(10,2)) AS AvgDailyUnitsSold,
    CAST(STDEV(Units_Sold) AS DECIMAL(10,2)) AS StdDevDailyUnitsSold,
    CAST(STDEV(Units_Sold) / AVG(Units_Sold * 1.0) AS DECIMAL(6,3)) AS DemandCV,

    CASE
        WHEN STDEV(Units_Sold) / AVG(Units_Sold * 1.0) <= 0.5 THEN 'X'
        WHEN STDEV(Units_Sold) / AVG(Units_Sold * 1.0) <= 1.0 THEN 'Y'
        ELSE 'Z'
    END AS DemandVariabilityClass,

    CAST(AVG(Inventory_Level * 1.0) / AVG(Units_Sold * 1.0) AS DECIMAL(6,2)) AS InventoryCoverageDays,

    CAST(100.0 * SUM(CASE WHEN Units_Sold >= 0.9 * Inventory_Level THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5,2)) AS NearStockoutDayPercent,

    SUM(Estimated_Sales_Value_Before_Discount) AS EstimatedSalesValue,

    CAST(100.0 * SUM(CASE WHEN Demand_Forecast_Validated IS NOT NULL
                          THEN ABS(Demand_Forecast_Validated - Units_Sold) END)
         / SUM(CASE WHEN Demand_Forecast_Validated IS NOT NULL
                    THEN Units_Sold END) AS DECIMAL(6,2)) AS ForecastWAPEPercent

FROM analytics.vw_RetailInventory
GROUP BY Store_ID, Product_ID;

SELECT
    COUNT(*) AS Summary_Rows,
    SUM(DaysObserved) AS Total_Days,
    SUM(EstimatedSalesValue) AS Total_Sales_Value,
    MIN(InventoryCoverageDays) AS Min_Coverage_Days,
    MAX(InventoryCoverageDays) AS Max_Coverage_Days,
    MIN(DemandCV) AS Min_CV,
    MAX(DemandCV) AS Max_CV,
    AVG(NearStockoutDayPercent) AS Avg_Near_Stockout_Percent,
    SUM(CASE WHEN DemandVariabilityClass = 'Y' THEN 1 ELSE 0 END) AS Class_Y_Rows
FROM analytics.vw_RetailStoreProductSummary;
-------------------------------------------------------------------------------------- ANALYSIS----------------------------------------------------
SELECT
    ShippingMode,
    COUNT(*) AS DeliveredItems,
    CAST(AVG(ScheduledShippingDays * 1.0) AS DECIMAL(4,2)) AS AvgPromisedDays,
    CAST(AVG(ActualShippingDays * 1.0) AS DECIMAL(4,2)) AS AvgActualDays,
    CAST(AVG(DeliveryDelayDays * 1.0) AS DECIMAL(4,2)) AS AvgDelayDays,
    SUM(IsLateDelivery) AS LateItems,
    CAST(100.0 * SUM(IsLateDelivery) / COUNT(*) AS DECIMAL(5,2)) AS LatePercent
FROM analytics.vw_DataCoOrders
WHERE CanceledShipmentFlag = 0
GROUP BY ShippingMode
ORDER BY LatePercent DESC;

SELECT
    ShippingMode,
    ScheduledShippingDays AS PromisedDays,
    ActualShippingDays AS ActualDays,
    COUNT(*) AS Items
FROM analytics.vw_DataCoOrders
WHERE CanceledShipmentFlag = 0
GROUP BY ShippingMode, ScheduledShippingDays, ActualShippingDays
ORDER BY ShippingMode, ActualShippingDays;

SELECT
    ShippingMode,
    Market,
    COUNT(*) AS DeliveredItems,
    CAST(100.0 * SUM(IsLateDelivery) / COUNT(*) AS DECIMAL(5,2)) AS LatePercent
FROM analytics.vw_DataCoOrders
WHERE CanceledShipmentFlag = 0
GROUP BY ShippingMode, Market
ORDER BY ShippingMode, Market;

SELECT
    ShippingMode,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_0_Days,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_1_Day,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 2 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_2_Days,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 3 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_3_Days,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 4 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_4_Days,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 5 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_5_Days,
    CAST(100.0 * SUM(CASE WHEN ActualShippingDays > 6 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_If_Promise_6_Days
FROM analytics.vw_DataCoOrders
WHERE CanceledShipmentFlag = 0
GROUP BY ShippingMode
ORDER BY ShippingMode;

;WITH DataCoOrderLevel AS
(
    SELECT
        OrderId,
        MAX(ShippingMode) AS ShippingMode,
        MAX(CAST(CanceledShipmentFlag AS INT)) AS CanceledShipmentFlag,
        MAX(IsLateDelivery) AS IsLateDelivery,
        SUM(OrderItemTotal) AS NetSales,
        MAX(BenefitPerOrder) AS OrderProfit
    FROM analytics.vw_DataCoOrders
    GROUP BY OrderId
)
SELECT
    ShippingMode,
    COUNT(*) AS Orders,
    SUM(NetSales) AS NetSales,
    SUM(CASE WHEN IsLateDelivery = 1 THEN NetSales ELSE 0 END) AS NetSalesOnLateOrders,
    CAST(100.0 * SUM(CASE WHEN IsLateDelivery = 1 THEN NetSales ELSE 0 END)
         / NULLIF(SUM(NetSales), 0) AS DECIMAL(5,2)) AS LateSalesSharePercent,
    SUM(OrderProfit) AS OrderProfit,
    SUM(CASE WHEN IsLateDelivery = 1 THEN OrderProfit ELSE 0 END) AS ProfitOnLateOrders,
    CAST(AVG(CASE WHEN IsLateDelivery = 1 THEN OrderProfit END) AS DECIMAL(8,2)) AS AvgOrderProfit_LateOrders,
    CAST(AVG(CASE WHEN IsLateDelivery = 0 THEN OrderProfit END) AS DECIMAL(8,2)) AS AvgOrderProfit_OnTimeOrders
FROM DataCoOrderLevel
WHERE CanceledShipmentFlag = 0
GROUP BY ShippingMode
ORDER BY NetSalesOnLateOrders DESC;

SELECT
    PaymentType,
    COUNT(*) AS Items,
    SUM(CAST(CanceledShipmentFlag AS INT)) AS CanceledShipmentItems,
    SUM(IsSuspectedFraud) AS SuspectedFraudItems,
    SUM(CASE WHEN OrderStatus = 'CANCELED' THEN 1 ELSE 0 END) AS NormalCancellationItems,
    CAST(100.0 * SUM(CAST(CanceledShipmentFlag AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS CanceledPercent,
    CAST(100.0 * SUM(IsSuspectedFraud) / COUNT(*) AS DECIMAL(5,2)) AS FraudPercent,
    SUM(CASE WHEN CanceledShipmentFlag = 1 THEN OrderItemTotal ELSE 0 END) AS NetSalesCanceled
FROM analytics.vw_DataCoOrders
GROUP BY PaymentType
ORDER BY CanceledPercent DESC, Items DESC;

SELECT
    Market,
    COUNT(*) AS TransferItems,
    CAST(100.0 * SUM(CAST(CanceledShipmentFlag AS INT)) / COUNT(*) AS DECIMAL(5,2)) AS CanceledPercent,
    CAST(100.0 * SUM(IsSuspectedFraud) / COUNT(*) AS DECIMAL(5,2)) AS FraudPercent
FROM analytics.vw_DataCoOrders
WHERE PaymentType = 'TRANSFER'
GROUP BY Market
ORDER BY Market;

;WITH DataCoOrderLevel AS
(
    SELECT
        OrderId,
        MAX(CAST(CanceledShipmentFlag AS INT)) AS CanceledShipmentFlag,
        SUM(OrderItemTotal) AS NetSales,
        MAX(BenefitPerOrder) AS OrderProfit
    FROM analytics.vw_DataCoOrders
    GROUP BY OrderId
)
SELECT
    CASE WHEN OrderProfit < 0 THEN 'Loss-making orders' ELSE 'Profitable orders' END AS OrderProfitType,
    COUNT(*) AS Orders,
    CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(5,2)) AS OrderSharePercent,
    SUM(NetSales) AS NetSales,
    SUM(OrderProfit) AS OrderProfit
FROM DataCoOrderLevel
WHERE CanceledShipmentFlag = 0
GROUP BY CASE WHEN OrderProfit < 0 THEN 'Loss-making orders' ELSE 'Profitable orders' END
ORDER BY Orders DESC;

SELECT
    DiscountBand,
    COUNT(*) AS Items,
    SUM(OrderItemTotal) AS NetSales,
    SUM(OrderItemDiscount) AS TotalDiscountAmount,
    CAST(AVG(SourceDiscountRate) AS DECIMAL(7,4)) AS AvgSourceDiscountRate,
    CAST(100.0 * SUM(OrderItemDiscount) / NULLIF(SUM(Sales), 0) AS DECIMAL(6,2)) AS EffectiveDiscountPercent,
    CAST(AVG(OrderItemProfitRatio) AS DECIMAL(6,3)) AS AvgItemProfitRatio
FROM
(
    SELECT
        CASE
            WHEN SourceDiscountRate = 0 THEN '0%'
            WHEN SourceDiscountRate <= 0.05 THEN '0-5%'
            WHEN SourceDiscountRate <= 0.10 THEN '5-10%'
            WHEN SourceDiscountRate <= 0.15 THEN '10-15%'
            WHEN SourceDiscountRate <= 0.20 THEN '15-20%'
            ELSE '20%+'
        END AS DiscountBand,
        SourceDiscountRate,
        OrderItemTotal,
        OrderItemDiscount,
        Sales,
        OrderItemProfitRatio
    FROM clean.dataco_supply_chain
    WHERE CanceledShipmentFlag = 0
) AS Banded
GROUP BY DiscountBand
ORDER BY MIN(SourceDiscountRate);
-----------------------Inventory & Supply Chain data-------------------
SELECT
    DelayDays,
    COUNT(*) AS Orders
FROM analytics.vw_InventorySupplyChain
WHERE DelayDays IS NOT NULL
GROUP BY DelayDays
ORDER BY DelayDays;

SELECT
    CAST(100.0 * SUM(CASE WHEN DelayDays > 0  THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_0,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 2  THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_2,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 4  THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_4,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 6  THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_6,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 8  THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_8,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 10 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_10,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 12 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_12,
    CAST(100.0 * SUM(CASE WHEN DelayDays > 14 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS Late_Buffer_14
FROM analytics.vw_InventorySupplyChain
WHERE DelayDays IS NOT NULL;

SELECT
    SupplierCountry,
    COUNT(*) AS ReceivedOrders,
    CAST(AVG(PlannedLeadTimeDays * 1.0) AS DECIMAL(5,2)) AS AvgPlannedDays,
    CAST(AVG(ActualLeadTimeDays * 1.0) AS DECIMAL(5,2)) AS AvgActualDays,
    CAST(AVG(DelayDays * 1.0) AS DECIMAL(5,2)) AS AvgDelayDays,
    CAST(100.0 * SUM(IsLate) / COUNT(*) AS DECIMAL(5,2)) AS LatePercent
FROM analytics.vw_InventorySupplyChain
WHERE ActualLeadTimeDays IS NOT NULL
GROUP BY SupplierCountry
ORDER BY SupplierCountry;

SELECT
    WarehouseRegion,
    COUNT(*) AS ReceivedOrders,
    CAST(AVG(ActualLeadTimeDays * 1.0) AS DECIMAL(5,2)) AS AvgActualDays,
    CAST(AVG(DelayDays * 1.0) AS DECIMAL(5,2)) AS AvgDelayDays,
    CAST(100.0 * SUM(IsLate) / COUNT(*) AS DECIMAL(5,2)) AS LatePercent
FROM analytics.vw_InventorySupplyChain
WHERE ActualLeadTimeDays IS NOT NULL
GROUP BY WarehouseRegion
ORDER BY WarehouseRegion;

SELECT
    OrderStatus,
    COUNT(*) AS Orders,
    SUM(OrderValue) AS OrderValue,
    SUM(QuantityOrdered) AS UnitsOrdered,
    SUM(QuantityReceived) AS UnitsReceived
FROM analytics.vw_InventorySupplyChain
GROUP BY OrderStatus
ORDER BY OrderValue DESC;

SELECT
    SUM(OrderValue) AS TotalOrderValue,
    SUM(CASE WHEN IsLate = 1 THEN OrderValue ELSE 0 END) AS ValueOfLateOrders,
    CAST(100.0 * SUM(CASE WHEN IsLate = 1 THEN OrderValue ELSE 0 END)
         / SUM(CASE WHEN IsLate IS NOT NULL THEN OrderValue ELSE 0 END) AS DECIMAL(5,2)) AS LatePercentOfReceivedValue,
    SUM(CASE WHEN OrderStatus = 'partial'
             THEN OrderValue * (QuantityOrdered - QuantityReceived) / QuantityOrdered
             ELSE 0 END) AS PartialShortfallValue,
    SUM(CASE WHEN OrderStatus = 'cancelled' THEN OrderValue ELSE 0 END) AS CancelledValue,
    SUM(CASE WHEN OrderStatus = 'open' THEN OrderValue ELSE 0 END) AS OpenOrderValue
FROM analytics.vw_InventorySupplyChain;

GO

CREATE OR ALTER VIEW analytics.vw_SupplierPriority
AS
SELECT
    SupplierId,
    SupplierCountry,
    TotalOrders,
    TotalOrderValue,
    AvgActualLeadTimeDays,

    CAST(100.0 * TotalOrderValue / SUM(TotalOrderValue) OVER () AS DECIMAL(6,3)) AS TotalOrderValueSharePercent,
    CAST(PERCENT_RANK() OVER (ORDER BY TotalOrderValue) AS DECIMAL(5,3)) AS OrderValuePercentile,
    CAST(PERCENT_RANK() OVER (ORDER BY AvgActualLeadTimeDays) AS DECIMAL(5,3)) AS LeadTimePercentile,

    CAST(100.0
         * PERCENT_RANK() OVER (ORDER BY TotalOrderValue)
         * PERCENT_RANK() OVER (ORDER BY AvgActualLeadTimeDays) AS DECIMAL(5,1)) AS PriorityScore
FROM analytics.vw_SupplierScorecard;

SELECT TOP 10
    SupplierId,
    SupplierCountry,
    TotalOrders,
    TotalOrderValue,
    AvgActualLeadTimeDays,
    PriorityScore
FROM analytics.vw_SupplierPriority
ORDER BY PriorityScore DESC;

SELECT
    COUNT(*) AS Suppliers,
    MAX(TotalOrderValueSharePercent) AS LargestSupplierOrderValueSharePercent,
    SUM(CASE WHEN PriorityScore >= 70 THEN 1 ELSE 0 END) AS Score70Plus,
    SUM(CASE WHEN PriorityScore >= 50 THEN 1 ELSE 0 END) AS Score50Plus,
    SUM(CASE WHEN AvgActualLeadTimeDays > 40 THEN 1 ELSE 0 END) AS SuppliersOver40Days,
    CAST(SUM(CASE WHEN AvgActualLeadTimeDays > 40 THEN TotalOrderValueSharePercent ELSE 0 END) AS DECIMAL(6,2)) AS OrderValueShareOver40Days
FROM analytics.vw_SupplierPriority;

SELECT
    SellThroughBand,
    COUNT(*) AS StoreProductDays,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS SharePercent
FROM
(
    SELECT
        CASE
            WHEN Units_Sold = 0 THEN 1
            ELSE CAST(CEILING(10.0 * Units_Sold / Inventory_Level) AS INT)
        END AS SellThroughBand
    FROM analytics.vw_RetailInventory
) AS Banded
GROUP BY SellThroughBand
ORDER BY SellThroughBand;

SELECT
    ForecastGroup,
    COUNT(*) AS StoreProductDays,
    CAST(AVG(Demand_Forecast_Validated) AS DECIMAL(8,1)) AS AvgForecast,
    CAST(AVG(Units_Sold * 1.0) AS DECIMAL(8,1)) AS AvgUnitsSold,
    CAST(AVG(Units_Ordered * 1.0) AS DECIMAL(8,1)) AS AvgUnitsOrdered,
    CAST(AVG(Units_Ordered * 1.0) / AVG(Units_Sold * 1.0) AS DECIMAL(6,2)) AS OrdersPerUnitSold
FROM
(
    SELECT
        NTILE(5) OVER (ORDER BY Demand_Forecast_Validated) AS ForecastGroup,
        Demand_Forecast_Validated,
        Units_Sold,
        Units_Ordered
    FROM analytics.vw_RetailInventory
    WHERE Demand_Forecast_Validated IS NOT NULL
) AS Grouped
GROUP BY ForecastGroup
ORDER BY ForecastGroup;

DECLARE @ExcessCoverDays DECIMAL(4,1) = 4;
DECLARE @AnnualHoldingRate DECIMAL(4,3) = 0.25;

SELECT
    SUM(CASE WHEN UnmetValue > 0 THEN 1 ELSE 0 END) AS ShortageDays,
    CAST(SUM(UnmetValue) AS DECIMAL(18,2)) AS EstimatedUnmetDemandValue,
    SUM(CASE WHEN ExcessValue > 0 THEN 1 ELSE 0 END) AS ExcessStockDays,
    CAST(SUM(ExcessValue) / COUNT(DISTINCT [Date]) AS DECIMAL(18,2)) AS AvgExcessInventoryValue,
    CAST(SUM(ExcessValue) / COUNT(DISTINCT [Date]) * @AnnualHoldingRate AS DECIMAL(18,2)) AS EstimatedAnnualHoldingCost
FROM
(
    SELECT
        [Date],
        CASE
            WHEN Demand_Forecast_Validated > Inventory_Level
            THEN (Demand_Forecast_Validated - Inventory_Level) * Price
            ELSE 0
        END AS UnmetValue,
        CASE
            WHEN Inventory_Level > @ExcessCoverDays * Demand_Forecast_Validated
            THEN (Inventory_Level - @ExcessCoverDays * Demand_Forecast_Validated) * Price
            ELSE 0
        END AS ExcessValue
    FROM analytics.vw_RetailInventory
    WHERE Demand_Forecast_Validated > 0
) AS RowLevel;

GO

CREATE OR ALTER VIEW analytics.vw_ActionCenterIssues
AS
WITH DataCoOrderLevel AS
(
    SELECT
        OrderId,
        MAX(CAST(CanceledShipmentFlag AS INT)) AS CanceledShipmentFlag,
        MAX(CAST(IsSuspectedFraud AS INT)) AS IsSuspectedFraud,
        MAX(IsLateDelivery) AS IsLateDelivery,
        SUM(OrderItemTotal) AS OrderNetSales,
        MAX(BenefitPerOrder) AS OrderProfit
    FROM analytics.vw_DataCoOrders
    GROUP BY OrderId
),
IssueRows AS
(
    SELECT
        'DataCo' AS Module,
        'Late deliveries' AS Issue,
        'Promised delivery days do not match actual delivery times, by shipping mode' AS RootCause,
        'Reset promised days for First and Second Class and cut Standard Class variability' AS RecommendedAction,
        'High' AS EvidenceConfidence,
        CAST(SUM(CASE WHEN IsLateDelivery = 1 THEN OrderNetSales ELSE 0 END) AS DECIMAL(18,2)) AS ExposureValue,
        CAST(100.0 * SUM(CASE WHEN IsLateDelivery = 1 THEN OrderNetSales ELSE 0 END)
             / NULLIF(SUM(OrderNetSales), 0) AS DECIMAL(5,2)) AS ExposurePercent,
        CAST(100.0 * SUM(IsLateDelivery) / NULLIF(COUNT(IsLateDelivery), 0) AS DECIMAL(5,2)) AS PrevalencePercent
    FROM DataCoOrderLevel
    WHERE CanceledShipmentFlag = 0

    UNION ALL

    SELECT
        'DataCo',
        'Cancelled and fraud shipments',
        'Cancellation and suspected-fraud patterns should be reviewed by payment type',
        'Validate payment-type risk patterns and strengthen fraud screening where supported by the data',
        'Medium',
        CAST(SUM(CASE WHEN CanceledShipmentFlag = 1 OR IsSuspectedFraud = 1
                      THEN OrderNetSales ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN CanceledShipmentFlag = 1 OR IsSuspectedFraud = 1
                              THEN OrderNetSales ELSE 0 END)
             / NULLIF(SUM(OrderNetSales), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN CanceledShipmentFlag = 1 OR IsSuspectedFraud = 1
                              THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM DataCoOrderLevel

    UNION ALL

    SELECT
        'DataCo',
        'Loss-making orders',
        'Not explained by any tested factor; product cost data is missing',
        'Collect product cost and freight data, then investigate the loss-making orders',
        'Low',
        CAST(-SUM(CASE WHEN OrderProfit < 0 THEN OrderProfit ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * -SUM(CASE WHEN OrderProfit < 0 THEN OrderProfit ELSE 0 END)
             / NULLIF(SUM(OrderNetSales), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN OrderProfit < 0 THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM DataCoOrderLevel
    WHERE CanceledShipmentFlag = 0

    UNION ALL

    SELECT
        'DataCo',
        'Discounts',
        'Discounts reduce item net sales; the available fields do not establish a causal profit impact',
        'Review the discount policy and test discount changes against sales volume and item-level margin data',
        'Medium',
        CAST(SUM(OrderItemDiscount) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(OrderItemDiscount) / NULLIF(SUM(Sales), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN OrderItemDiscount > 0 THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_DataCoOrders
    WHERE CanceledShipmentFlag = 0

    UNION ALL

    SELECT
        'Procurement',
        'Late purchase orders',
        'Expected dates carry no buffer; deliveries range from 3 days early to 14 days late',
        'Add a delivery buffer to expected dates; 10 days cuts late orders from 78% to 22%',
        'High',
        CAST(SUM(CASE WHEN IsLate = 1 THEN OrderValue ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN IsLate = 1 THEN OrderValue ELSE 0 END)
             / NULLIF(SUM(OrderValue), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(IsLate) / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_InventorySupplyChain
    WHERE IsLate IS NOT NULL

    UNION ALL

    SELECT
        'Procurement',
        'Partial deliveries (shortfall)',
        'No supplier, country, warehouse or order-size driver found',
        'Track partial deliveries by supplier over time and agree minimum fill rates',
        'Low',
        CAST(SUM(CASE WHEN OrderStatus = 'partial'
                      THEN OrderValue * (QuantityOrdered - QuantityReceived) / NULLIF(QuantityOrdered, 0)
                      ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN OrderStatus = 'partial'
                              THEN OrderValue * (QuantityOrdered - QuantityReceived) / NULLIF(QuantityOrdered, 0)
                              ELSE 0 END) / NULLIF(SUM(OrderValue), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN OrderStatus = 'partial' THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_InventorySupplyChain

    UNION ALL

    SELECT
        'Procurement',
        'Cancelled purchase orders',
        'No supplier, country, warehouse or order-size driver found',
        'Record cancellation reasons in the data and review them by supplier',
        'Low',
        CAST(SUM(CASE WHEN OrderStatus = 'cancelled' THEN OrderValue ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN OrderStatus = 'cancelled' THEN OrderValue ELSE 0 END)
             / NULLIF(SUM(OrderValue), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN OrderStatus = 'cancelled' THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_InventorySupplyChain

    UNION ALL

    SELECT
        'Procurement',
        'Long lead-time suppliers (over 40 days)',
        'Suppliers with long baseline lead times tie up money and stock for longer',
        'Negotiate shorter lead times or add backup suppliers for the top priority suppliers',
        'Medium',
        CAST(SUM(CASE WHEN AvgActualLeadTimeDays > 40 THEN TotalOrderValue ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN AvgActualLeadTimeDays > 40 THEN TotalOrderValue ELSE 0 END)
             / NULLIF(SUM(TotalOrderValue), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN AvgActualLeadTimeDays > 40 THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_SupplierPriority

    UNION ALL

    SELECT
        'Retail',
        'Ordered below forecast demand',
        'Order quantity ignores forecast demand (about 110 units whatever the forecast)',
        'Set orders from the forecast: forecast x target cover days plus safety stock',
        'Medium',
        CAST(SUM(CASE WHEN Units_Ordered < Demand_Forecast_Validated
                      THEN (Demand_Forecast_Validated - Units_Ordered) * Price ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN Units_Ordered < Demand_Forecast_Validated
                              THEN (Demand_Forecast_Validated - Units_Ordered) * Price ELSE 0 END)
             / NULLIF(SUM(Demand_Forecast_Validated * Price), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN Units_Ordered < Demand_Forecast_Validated THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_RetailInventory
    WHERE Demand_Forecast_Validated > 0

    UNION ALL

    SELECT
        'Retail',
        'Excess stock (over 4 days of cover)',
        'Low-demand items are ordered far above what they sell',
        'Cut orders on low-demand items and review cover-day targets',
        'Low',
        CAST(SUM(CASE WHEN Inventory_Level > 4 * Demand_Forecast_Validated
                      THEN (Inventory_Level - 4 * Demand_Forecast_Validated) * Price ELSE 0 END)
             / NULLIF(COUNT(DISTINCT [Date]), 0) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN Inventory_Level > 4 * Demand_Forecast_Validated
                              THEN (Inventory_Level - 4 * Demand_Forecast_Validated) * Price ELSE 0 END)
             / NULLIF(SUM(Inventory_Level * Price), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN Inventory_Level > 4 * Demand_Forecast_Validated THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_RetailInventory
    WHERE Demand_Forecast_Validated > 0

    UNION ALL

    SELECT
        'Retail',
        'Unmet demand (forecast above stock)',
        'Forecast exceeds stock on a small share of days',
        'Monitor; forecast-based ordering should cover it',
        'Low',
        CAST(SUM(CASE WHEN Demand_Forecast_Validated > Inventory_Level
                      THEN (Demand_Forecast_Validated - Inventory_Level) * Price ELSE 0 END) AS DECIMAL(18,2)),
        CAST(100.0 * SUM(CASE WHEN Demand_Forecast_Validated > Inventory_Level
                              THEN (Demand_Forecast_Validated - Inventory_Level) * Price ELSE 0 END)
             / NULLIF(SUM(Estimated_Sales_Value_Before_Discount), 0) AS DECIMAL(5,2)),
        CAST(100.0 * SUM(CASE WHEN Demand_Forecast_Validated > Inventory_Level THEN 1 ELSE 0 END)
             / NULLIF(COUNT(*), 0) AS DECIMAL(5,2))
    FROM analytics.vw_RetailInventory
    WHERE Demand_Forecast_Validated > 0
)
SELECT
    Module,
    Issue,
    RootCause,
    RecommendedAction,
    EvidenceConfidence,
    ExposureValue,
    ExposurePercent,
    PrevalencePercent
FROM IssueRows;

GO

CREATE OR ALTER VIEW analytics.vw_ActionCenter
AS
SELECT
    Module,
    Issue,
    RootCause,
    RecommendedAction,
    EvidenceConfidence,
    ExposureValue,
    ExposurePercent,
    PrevalencePercent,
    ImpactScore,
    RiskScore,
    ImpactScore * RiskScore AS PriorityScore,
    CASE
        WHEN ImpactScore * RiskScore >= 20 THEN 'Critical'
        WHEN ImpactScore * RiskScore >= 12 THEN 'High'
        WHEN ImpactScore * RiskScore >= 6 THEN 'Medium'
        ELSE 'Low'
    END AS PriorityBand
FROM
(
    SELECT
        *,
        CASE
            WHEN ExposurePercent >= 50 THEN 5
            WHEN ExposurePercent >= 25 THEN 4
            WHEN ExposurePercent >= 10 THEN 3
            WHEN ExposurePercent >= 2 THEN 2
            ELSE 1
        END AS ImpactScore,
        CASE
            WHEN PrevalencePercent >= 50 THEN 5
            WHEN PrevalencePercent >= 25 THEN 4
            WHEN PrevalencePercent >= 10 THEN 3
            WHEN PrevalencePercent >= 2 THEN 2
            ELSE 1
        END AS RiskScore
    FROM analytics.vw_ActionCenterIssues
) AS Scored;

SELECT
    Module,
    Issue,
    ExposureValue,
    ExposurePercent,
    PrevalencePercent,
    ImpactScore,
    RiskScore,
    PriorityScore,
    PriorityBand,
    EvidenceConfidence
FROM analytics.vw_ActionCenter
ORDER BY PriorityScore DESC, ExposurePercent DESC;

GO

CREATE OR ALTER VIEW analytics.vw_DataQualityExceptions
AS
SELECT
    Source,
    CheckName,
    AffectedRows,
    TotalRows,
    CAST(100.0 * AffectedRows / TotalRows AS DECIMAL(6,2)) AS AffectedPercent,
    Treatment
FROM
(
    SELECT
        'Retail inventory' AS Source,
        'Negative demand forecast' AS CheckName,
        CAST(SUM(CASE WHEN Forecast_Quality_Flag = 'Invalid - Negative' THEN 1 ELSE 0 END) AS BIGINT) AS AffectedRows,
        CAST(COUNT(*) AS BIGINT) AS TotalRows,
        'Original kept; validated forecast set to NULL' AS Treatment
    FROM clean.retail_store_inventory

    UNION ALL

    SELECT
        'Retail inventory',
        'Products with more than one category',
        CAST((SELECT COUNT(*) FROM (SELECT Product_ID FROM clean.retail_store_inventory
                                    GROUP BY Product_ID HAVING COUNT(DISTINCT Category) > 1) AS Bad) AS BIGINT),
        CAST((SELECT COUNT(DISTINCT Product_ID) FROM clean.retail_store_inventory) AS BIGINT),
        'Category left out of the analytics view'

    UNION ALL

    SELECT
        'Retail inventory',
        'Stores with more than one region',
        CAST((SELECT COUNT(*) FROM (SELECT Store_ID FROM clean.retail_store_inventory
                                    GROUP BY Store_ID HAVING COUNT(DISTINCT Region) > 1) AS Bad) AS BIGINT),
        CAST((SELECT COUNT(DISTINCT Store_ID) FROM clean.retail_store_inventory) AS BIGINT),
        'Region left out of the analytics view'

    UNION ALL

    SELECT
        'Retail inventory',
        'Store-days with more than one weather value',
        CAST((SELECT COUNT(*) FROM (SELECT [Date], Store_ID FROM clean.retail_store_inventory
                                    GROUP BY [Date], Store_ID HAVING COUNT(DISTINCT Weather_Condition) > 1) AS Bad) AS BIGINT),
        CAST((SELECT COUNT(*) FROM (SELECT DISTINCT [Date], Store_ID FROM clean.retail_store_inventory) AS AllDays) AS BIGINT),
        'Weather left out of the analytics view'

    UNION ALL

    SELECT
        'Retail inventory',
        'Dates with more than one seasonality label',
        CAST((SELECT COUNT(*) FROM (SELECT [Date] FROM clean.retail_store_inventory
                                    GROUP BY [Date] HAVING COUNT(DISTINCT Seasonality) > 1) AS Bad) AS BIGINT),
        CAST((SELECT COUNT(DISTINCT [Date]) FROM clean.retail_store_inventory) AS BIGINT),
        'Calendar fields derived from the date instead'

    UNION ALL

    SELECT
        'DataCo',
        'Discount rate does not match discount amount',
        CAST(SUM(CAST(DiscountRateMismatchFlag AS INT)) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'Flagged; source values kept'
    FROM clean.dataco_supply_chain

    UNION ALL

    SELECT
        'DataCo',
        'Late-delivery risk does not match shipping days',
        CAST(SUM(CAST(ShippingRiskMismatchFlag AS INT)) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'Flagged; all are canceled shipments'
    FROM clean.dataco_supply_chain

    UNION ALL

    SELECT
        'DataCo',
        'Canceled shipments',
        CAST(SUM(CAST(CanceledShipmentFlag AS INT)) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'Excluded from late-delivery metrics; fraud shown separately'
    FROM clean.dataco_supply_chain

    UNION ALL

    SELECT
        'Inventory & Supply Chain',
        'Orders with no received date',
        CAST(SUM(CASE WHEN ReceivedDate IS NULL THEN 1 ELSE 0 END) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'Expected (cancelled and open orders); delivery metrics left blank'
    FROM clean.inventory_supply_chain

    UNION ALL

    SELECT
        'Inventory & Supply Chain',
        'Received date before order date',
        CAST(SUM(CASE WHEN ReceivedDate < OrderedDate THEN 1 ELSE 0 END) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'None found'
    FROM clean.inventory_supply_chain

    UNION ALL

    SELECT
        'Inventory & Supply Chain',
        'Received quantity above ordered quantity',
        CAST(SUM(CASE WHEN QuantityReceived > QuantityOrdered THEN 1 ELSE 0 END) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'None found'
    FROM clean.inventory_supply_chain

    UNION ALL

    SELECT
        'Inventory & Supply Chain',
        'Status received but quantity not full',
        CAST(SUM(CASE WHEN OrderStatus = 'received' AND QuantityReceived <> QuantityOrdered THEN 1 ELSE 0 END) AS BIGINT),
        CAST(COUNT(*) AS BIGINT),
        'None found'
    FROM clean.inventory_supply_chain
) AS Checks;

SELECT * FROM analytics.vw_DataQualityExceptions
ORDER BY Source, AffectedPercent DESC;

IF OBJECT_ID(N'analytics.DimDate', N'U') IS NULL
BEGIN
    CREATE TABLE analytics.DimDate
    (
        DateKey     INT         NOT NULL PRIMARY KEY,
        [Date]      DATE        NOT NULL,
        [Year]      INT         NOT NULL,
        [Quarter]   INT         NOT NULL,
        MonthNumber INT         NOT NULL,
        MonthName   VARCHAR(12) NOT NULL,
        YearMonth   CHAR(7)     NOT NULL,
        DayOfMonth  INT         NOT NULL,
        DayName     VARCHAR(12) NOT NULL,
        IsWeekend   BIT         NOT NULL
    );
END;
GO

;WITH Dates AS
(
    SELECT CAST('2015-01-01' AS DATE) AS D
    UNION ALL
    SELECT DATEADD(DAY, 1, D)
    FROM Dates
    WHERE D < '2025-12-31'
)
INSERT INTO analytics.DimDate
(
    DateKey, [Date], [Year], [Quarter], MonthNumber,
    MonthName, YearMonth, DayOfMonth, DayName, IsWeekend
)
SELECT
    CAST(CONVERT(CHAR(8), D, 112) AS INT),
    D,
    YEAR(D),
    DATEPART(QUARTER, D),
    MONTH(D),
    DATENAME(MONTH, D),
    LEFT(CONVERT(CHAR(10), D, 23), 7),
    DAY(D),
    DATENAME(WEEKDAY, D),
    CASE WHEN DATEDIFF(DAY, '2000-01-01', D) % 7 IN (0, 1) THEN 1 ELSE 0 END
FROM Dates
WHERE NOT EXISTS
(
    SELECT 1
    FROM analytics.DimDate AS ExistingDate
    WHERE ExistingDate.[Date] = Dates.D
)
OPTION (MAXRECURSION 0);
GO

CREATE OR ALTER VIEW analytics.DimSupplier
AS
SELECT DISTINCT SupplierId, SupplierCountry
FROM clean.inventory_supply_chain;
GO

CREATE OR ALTER VIEW analytics.DimWarehouse
AS
SELECT DISTINCT WarehouseId, WarehouseRegion
FROM clean.inventory_supply_chain;
GO

CREATE OR ALTER VIEW analytics.DimStore
AS
SELECT DISTINCT Store_ID
FROM clean.retail_store_inventory;
GO

CREATE OR ALTER VIEW analytics.DimRetailProduct
AS
SELECT DISTINCT Product_ID
FROM clean.retail_store_inventory;
GO

CREATE OR ALTER VIEW analytics.DimDataCoProduct
AS
SELECT DISTINCT ProductCardId, ProductName, CategoryName, DepartmentName
FROM clean.dataco_supply_chain;
GO

SELECT 'DimDate' AS Dimension, COUNT(*) AS RowsCount, COUNT(DISTINCT DateKey) AS UniqueKeys FROM analytics.DimDate
UNION ALL
SELECT 'DimSupplier', COUNT(*), COUNT(DISTINCT SupplierId) FROM analytics.DimSupplier
UNION ALL
SELECT 'DimWarehouse', COUNT(*), COUNT(DISTINCT WarehouseId) FROM analytics.DimWarehouse
UNION ALL
SELECT 'DimStore', COUNT(*), COUNT(DISTINCT Store_ID) FROM analytics.DimStore
UNION ALL
SELECT 'DimRetailProduct', COUNT(*), COUNT(DISTINCT Product_ID) FROM analytics.DimRetailProduct
UNION ALL
SELECT 'DimDataCoProduct', COUNT(*), COUNT(DISTINCT ProductCardId) FROM analytics.DimDataCoProduct;

SELECT 'Retail Date' AS DateColumn, COUNT(*) AS MissingFromDimDate
FROM analytics.vw_RetailInventory
WHERE [Date] NOT IN (SELECT [Date] FROM analytics.DimDate)
UNION ALL
SELECT 'PO OrderedDate', COUNT(*)
FROM analytics.vw_InventorySupplyChain
WHERE OrderedDate NOT IN (SELECT [Date] FROM analytics.DimDate)
UNION ALL
SELECT 'PO ExpectedDate', COUNT(*)
FROM analytics.vw_InventorySupplyChain
WHERE ExpectedDate NOT IN (SELECT [Date] FROM analytics.DimDate)
UNION ALL
SELECT 'PO ReceivedDate', COUNT(*)
FROM analytics.vw_InventorySupplyChain
WHERE ReceivedDate IS NOT NULL
  AND ReceivedDate NOT IN (SELECT [Date] FROM analytics.DimDate)
UNION ALL
SELECT 'DataCo OrderDate', COUNT(*)
FROM analytics.vw_DataCoOrders
WHERE CAST(OrderDate AS DATE) NOT IN (SELECT [Date] FROM analytics.DimDate)
UNION ALL
SELECT 'DataCo ShippingDate', COUNT(*)
FROM analytics.vw_DataCoOrders
WHERE CAST(ShippingDate AS DATE) NOT IN (SELECT [Date] FROM analytics.DimDate);

SELECT OrderCountry, COUNT(DISTINCT OrderRegion) AS Regions
FROM clean.dataco_supply_chain
GROUP BY OrderCountry
HAVING COUNT(DISTINCT OrderRegion) > 1;

IF OBJECT_ID(N'analytics.ScenarioParameters', N'U') IS NULL
BEGIN
    CREATE TABLE analytics.ScenarioParameters
    (
        ParameterName  VARCHAR(40)   NOT NULL PRIMARY KEY,
        ParameterValue DECIMAL(10,3) NOT NULL,
        Notes          VARCHAR(200)  NULL
    );
END;
GO

INSERT INTO analytics.ScenarioParameters (ParameterName, ParameterValue, Notes)
SELECT P.ParameterName, P.ParameterValue, P.Notes
FROM
(
    VALUES
        ('LeadTimeDays',  CAST(7 AS DECIMAL(10,3)), 'Assumed Retail replenishment lead time (not in the data)'),
        ('ServiceLevelZ', CAST(1.645 AS DECIMAL(10,3)), 'Z-score for the service level: 1.282 = 90%, 1.645 = 95%, 2.054 = 98%')
) AS P(ParameterName, ParameterValue, Notes)
WHERE NOT EXISTS
(
    SELECT 1
    FROM analytics.ScenarioParameters AS ExistingParameter
    WHERE ExistingParameter.ParameterName = P.ParameterName
);
GO

CREATE OR ALTER VIEW analytics.vw_RetailSafetyStock
AS
WITH StoreProductStats AS
(
    SELECT
        Store_ID,
        Product_ID,
        AVG(Units_Sold * 1.0) AS AvgDailyDemand,
        STDEV(Units_Sold) AS StdDevDailyDemand,
        AVG(Inventory_Level * 1.0) AS AvgInventory,
        SUM(Estimated_Sales_Value_Before_Discount) AS EstimatedSalesValue
    FROM analytics.vw_RetailInventory
    GROUP BY Store_ID, Product_ID
),
WithCumulative AS
(
    SELECT
        *,
        100.0 * SUM(EstimatedSalesValue) OVER (ORDER BY EstimatedSalesValue DESC, Store_ID, Product_ID ROWS UNBOUNDED PRECEDING)
              / SUM(EstimatedSalesValue) OVER () AS CumulativeSalesPercent
    FROM StoreProductStats
),
WithSafetyStock AS
(
    SELECT
        Store_ID,
        Product_ID,
        AvgDailyDemand,
        StdDevDailyDemand,
        AvgInventory,
        EstimatedSalesValue,
        CumulativeSalesPercent,
        LeadTimeDays,
        ServiceLevelZ * StdDevDailyDemand * SQRT(LeadTimeDays) AS SafetyStockRaw,
        AvgDailyDemand * LeadTimeDays
            + ServiceLevelZ * StdDevDailyDemand * SQRT(LeadTimeDays) AS ReorderPointRaw
    FROM WithCumulative
    CROSS JOIN
    (
        SELECT
            MAX(CASE WHEN ParameterName = 'LeadTimeDays'  THEN ParameterValue END) AS LeadTimeDays,
            MAX(CASE WHEN ParameterName = 'ServiceLevelZ' THEN ParameterValue END) AS ServiceLevelZ
        FROM analytics.ScenarioParameters
    ) AS Parameters
)
SELECT
    Store_ID,
    Product_ID,
    CAST(AvgDailyDemand AS DECIMAL(10,2)) AS AvgDailyDemand,
    CAST(StdDevDailyDemand AS DECIMAL(10,2)) AS StdDevDailyDemand,
    CAST(AvgInventory AS DECIMAL(10,2)) AS AvgInventory,
    CAST(EstimatedSalesValue AS DECIMAL(18,2)) AS EstimatedSalesValue,
    CAST(CumulativeSalesPercent AS DECIMAL(5,2)) AS CumulativeSalesPercent,
    CASE
        WHEN CumulativeSalesPercent <= 80 THEN 'A'
        WHEN CumulativeSalesPercent <= 95 THEN 'B'
        ELSE 'C'
    END AS ABCClass,
    LeadTimeDays,
    CAST(SafetyStockRaw AS DECIMAL(10,2)) AS SafetyStock,
    CAST(ReorderPointRaw AS DECIMAL(10,2)) AS ReorderPoint,
    CASE WHEN AvgInventory < ReorderPointRaw THEN 1 ELSE 0 END AS BelowReorderPoint
FROM WithSafetyStock;

SELECT
    COUNT(*) AS StoreProducts,
    SUM(CASE WHEN ABCClass = 'A' THEN 1 ELSE 0 END) AS ClassA,
    SUM(CASE WHEN ABCClass = 'B' THEN 1 ELSE 0 END) AS ClassB,
    SUM(CASE WHEN ABCClass = 'C' THEN 1 ELSE 0 END) AS ClassC,
    SUM(SafetyStock) AS TotalSafetyStock,
    SUM(ReorderPoint) AS TotalReorderPoint,
    SUM(AvgInventory) AS TotalAvgInventory,
    SUM(BelowReorderPoint) AS BelowReorderPoint
FROM analytics.vw_RetailSafetyStock;

SELECT TOP 3
    Store_ID, Product_ID, AvgDailyDemand, StdDevDailyDemand, AvgInventory,
    EstimatedSalesValue, CumulativeSalesPercent, ABCClass, SafetyStock, ReorderPoint
FROM analytics.vw_RetailSafetyStock
ORDER BY EstimatedSalesValue DESC;


-- CHECK 1: Raw vs clean row counts

SELECT
    'Retail Inventory' AS Dataset,
    (SELECT COUNT_BIG(*) FROM dbo.retail_store_inventory) AS RawRows,
    (SELECT COUNT_BIG(*) FROM clean.retail_store_inventory) AS CleanRows

UNION ALL

SELECT
    'DataCo',
    (SELECT COUNT_BIG(*) FROM dbo.dataco_supply_chain_raw),
    (SELECT COUNT_BIG(*) FROM clean.dataco_supply_chain)

UNION ALL

SELECT
    'Inventory Procurement',
    (SELECT COUNT_BIG(*) FROM dbo.inventory_supply_chain_raw),
    (SELECT COUNT_BIG(*) FROM clean.inventory_supply_chain);


IF EXISTS
(
    SELECT 1
    WHERE (SELECT COUNT_BIG(*) FROM dbo.retail_store_inventory)
          <> (SELECT COUNT_BIG(*) FROM clean.retail_store_inventory)
       OR (SELECT COUNT_BIG(*) FROM dbo.dataco_supply_chain_raw)
          <> (SELECT COUNT_BIG(*) FROM clean.dataco_supply_chain)
       OR (SELECT COUNT_BIG(*) FROM dbo.inventory_supply_chain_raw)
          <> (SELECT COUNT_BIG(*) FROM clean.inventory_supply_chain)
)
BEGIN
    ;THROW 50005,
        'At least one raw/clean dataset row count does not match. Review the cleaning sections before using the views.',
        1;
END;

-- CHECK 2: Procurement quantity and date consistency

SELECT
    OrderStatus,
    COUNT(*) AS TotalOrders,

    SUM(CASE WHEN QuantityOrdered <= 0
        THEN 1 ELSE 0 END) AS InvalidOrderedQuantity,

    SUM(CASE WHEN QuantityReceived < 0
        THEN 1 ELSE 0 END) AS NegativeReceivedQuantity,

    SUM(CASE WHEN QuantityReceived > QuantityOrdered
        THEN 1 ELSE 0 END) AS OverReceivedOrders,

    SUM(CASE WHEN ReceivedDate IS NULL
        THEN 1 ELSE 0 END) AS MissingReceivedDate,

    SUM(CASE
        WHEN OrderStatus = 'received'
         AND QuantityReceived <> QuantityOrdered
        THEN 1 ELSE 0
    END) AS ReceivedStatusQuantityMismatch

FROM clean.inventory_supply_chain
GROUP BY OrderStatus
ORDER BY OrderStatus;


-- CHECK 3: Retail zero-demand groups

SELECT
    COUNT(*) AS StoreProductGroups,

    SUM(CASE WHEN AvgDailyDemand = 0
        THEN 1 ELSE 0 END) AS ZeroAverageDemandGroups

FROM
(
    SELECT
        Store_ID,
        Product_ID,
        AVG(Units_Sold * 1.0) AS AvgDailyDemand
    FROM analytics.vw_RetailInventory
    GROUP BY Store_ID, Product_ID
) AS DemandCheck;


-- CHECK 4: DataCo product attribute consistency

SELECT COUNT(*) AS ProductIDsWithConflictingAttributes
FROM
(
    SELECT ProductCardId
    FROM clean.dataco_supply_chain
    GROUP BY ProductCardId
    HAVING COUNT(DISTINCT ProductName) > 1
        OR COUNT(DISTINCT CategoryName) > 1
        OR COUNT(DISTINCT DepartmentName) > 1
) AS ProductIssues;


-- CHECK 5: DataCo profit values repeated within orders

SELECT
    COUNT(*) AS MultiItemOrders,

    SUM(CASE
        WHEN DistinctBenefitValues = 1 THEN 1
        ELSE 0
    END) AS OrdersWithOneRepeatedBenefitValue,

    SUM(CASE
        WHEN DistinctBenefitValues > 1 THEN 1
        ELSE 0
    END) AS OrdersWithMultipleBenefitValues

FROM
(
    SELECT
        OrderId,
        COUNT_BIG(*) AS ItemRows,
        COUNT(DISTINCT BenefitPerOrder) AS DistinctBenefitValues
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT_BIG(*) > 1
) AS OrderProfitCheck;


-- CHECK 6: DataCo flag completeness

SELECT
    COUNT_BIG(*) AS TotalRows,

    SUM(CASE WHEN DiscountRateMismatchFlag IS NULL
        THEN 1 ELSE 0 END) AS MissingDiscountFlags,

    SUM(CASE WHEN ShippingRiskMismatchFlag IS NULL
        THEN 1 ELSE 0 END) AS MissingShippingFlags,

    SUM(CASE WHEN CanceledShipmentFlag IS NULL
        THEN 1 ELSE 0 END) AS MissingCancellationFlags

FROM clean.dataco_supply_chain;

SELECT TOP 20
    OrderId,
    OrderItemId,
    BenefitPerOrder,
    OrderProfitPerOrder,
    Sales,
    OrderItemQuantity,
    OrderItemProfitRatio
FROM clean.dataco_supply_chain
WHERE OrderId IN
(
    SELECT TOP 5 OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(*) > 1
    ORDER BY OrderId
)
ORDER BY OrderId, OrderItemId;
--
SELECT
    COUNT_BIG(*) AS TotalRows,
    SUM(CASE WHEN BenefitPerOrder = OrderProfitPerOrder THEN 1 ELSE 0 END) AS MatchingProfitRows,
    SUM(CASE WHEN BenefitPerOrder <> OrderProfitPerOrder THEN 1 ELSE 0 END) AS DifferentProfitRows,
    SUM(CASE WHEN BenefitPerOrder IS NULL OR OrderProfitPerOrder IS NULL THEN 1 ELSE 0 END) AS MissingProfitRows
FROM clean.dataco_supply_chain;

;WITH OrderLevelProfit AS
(
    SELECT
        OrderId,
        MAX(BenefitPerOrder) AS BenefitPerOrder,
        MAX(OrderProfitPerOrder) AS OrderProfitPerOrder
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
)
SELECT
    COUNT_BIG(*) AS DistinctOrders,
    SUM(BenefitPerOrder) AS TotalBenefitAtOrderGrain,
    SUM(OrderProfitPerOrder) AS TotalOrderProfitAtOrderGrain
FROM OrderLevelProfit;

-- Order-grain assumptions used by DataCo profit and delivery summaries.
SELECT
    COUNT(*) AS OrdersWithMultipleBenefitValues
FROM
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT BenefitPerOrder) > 1
) AS BenefitConflicts;

SELECT
    COUNT(*) AS OrdersWithMultipleShippingModes
FROM
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT ShippingMode) > 1
) AS ShippingModeConflicts;

SELECT
    COUNT(*) AS OrdersWithMultipleCancellationFlags
FROM
(
    SELECT OrderId
    FROM clean.dataco_supply_chain
    GROUP BY OrderId
    HAVING COUNT(DISTINCT CanceledShipmentFlag) > 1
) AS CancellationFlagConflicts;

SELECT
    AVG(CASE
        WHEN CanceledShipmentFlag = 0
        THEN ActualShippingDays * 1.0
    END) AS AvgActualShippingDays,

    AVG(CASE
        WHEN CanceledShipmentFlag = 0
        THEN ScheduledShippingDays * 1.0
    END) AS AvgScheduledShippingDays,

    AVG(CASE
        WHEN CanceledShipmentFlag = 0
        THEN DeliveryDelayDays * 1.0
    END) AS AvgDeliveryDelayDays
FROM analytics.vw_DataCoOrders;

SELECT
    COUNT_BIG(*) AS ViewRows,
    COUNT(DISTINCT PurchaseOrderId) AS DistinctPurchaseOrders,
    COUNT_BIG(*) - COUNT(DISTINCT PurchaseOrderId) AS ExtraRows
FROM analytics.vw_InventorySupplyChain;


SELECT
    OrderStatus,
    COUNT(*) AS OrderCount,
    COUNT(DISTINCT PurchaseOrderId) AS DistinctPurchaseOrders,
    SUM(OrderValue) AS TotalOrderValue
FROM analytics.vw_InventorySupplyChain
GROUP BY OrderStatus
ORDER BY OrderStatus;


SELECT
    PurchaseOrderId,
    COUNT(*) AS RowsPerPurchaseOrder
FROM analytics.vw_InventorySupplyChain
GROUP BY PurchaseOrderId
HAVING COUNT(*) > 1;
