-- Rebuild only the analytical views. Requires the clean tables and ScenarioParameters table to exist.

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
GO

SELECT 'vw_RetailInventory' AS ViewName, COUNT_BIG(*) AS TotalRows
FROM analytics.vw_RetailInventory

UNION ALL
SELECT 'vw_DataCoOrders', COUNT_BIG(*)
FROM analytics.vw_DataCoOrders

UNION ALL
SELECT 'vw_InventorySupplyChain', COUNT_BIG(*)
FROM analytics.vw_InventorySupplyChain

UNION ALL
SELECT 'vw_SupplierScorecard', COUNT_BIG(*)
FROM analytics.vw_SupplierScorecard

UNION ALL
SELECT 'vw_RetailStoreProductSummary', COUNT_BIG(*)
FROM analytics.vw_RetailStoreProductSummary

UNION ALL
SELECT 'vw_SupplierPriority', COUNT_BIG(*)
FROM analytics.vw_SupplierPriority

UNION ALL
SELECT 'vw_ActionCenterIssues', COUNT_BIG(*)
FROM analytics.vw_ActionCenterIssues

UNION ALL
SELECT 'vw_ActionCenter', COUNT_BIG(*)
FROM analytics.vw_ActionCenter

UNION ALL
SELECT 'vw_DataQualityExceptions', COUNT_BIG(*)
FROM analytics.vw_DataQualityExceptions

UNION ALL
SELECT 'vw_RetailSafetyStock', COUNT_BIG(*)
FROM analytics.vw_RetailSafetyStock;

-- 1. DataCo validation
SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT OrderId) AS DistinctOrders,
    SUM(CASE WHEN CanceledShipmentFlag = 1 THEN 1 ELSE 0 END) AS CancelledShipments,
    SUM(IsSuspectedFraud) AS FraudRows,
    COUNT(IsLateDelivery) AS EligibleDeliveryRows,
    SUM(IsLateDelivery) AS LateDeliveryRows,
    CAST(100.0 * SUM(IsLateDelivery) /
         NULLIF(COUNT(IsLateDelivery), 0) AS DECIMAL(6,2)) AS LateDeliveryPercent
FROM analytics.vw_DataCoOrders;


-- 2. Inventory procurement validation
SELECT
    OrderStatus,
    COUNT(*) AS TotalOrders,
    SUM(OrderValue) AS TotalOrderValue
FROM analytics.vw_InventorySupplyChain
GROUP BY OrderStatus
ORDER BY OrderStatus;


-- 3. Supplier scorecard validation
SELECT
    COUNT(*) AS Suppliers,
    SUM(TotalOrders) AS TotalOrders,
    SUM(OrdersWithReceiptDate) AS OrdersWithReceiptDate,
    SUM(TotalOrderValue) AS TotalOrderValue,
    SUM(FullyReceivedOrderValue) AS FullyReceivedOrderValue,
    MIN(LatePercent) AS MinLatePercent,
    MAX(LatePercent) AS MaxLatePercent,
    MIN(OTIFPercent) AS MinOTIFPercent,
    MAX(OTIFPercent) AS MaxOTIFPercent
FROM analytics.vw_SupplierScorecard;

SELECT
    DB_NAME() AS CurrentDatabase,
    name AS SupplierScorecardColumns
FROM sys.columns
WHERE object_id = OBJECT_ID(N'analytics.vw_SupplierScorecard')
ORDER BY column_id;

SELECT
    COUNT(*) AS Suppliers,
    SUM(TotalOrders) AS TotalOrders,
    SUM(ReceivedOrders) AS ReceivedOrders,
    SUM(TotalOrderValue) AS TotalOrderValue,
    SUM(ReceivedOrderValue) AS ReceivedOrderValue,
    MIN(LatePercent) AS MinLatePercent,
    MAX(LatePercent) AS MaxLatePercent,
    MIN(OTIFPercent) AS MinOTIFPercent,
    MAX(OTIFPercent) AS MaxOTIFPercent
FROM analytics.vw_SupplierScorecard;

SELECT
    'Inventory View' AS SourceName,
    SUM(OrderValue) AS TotalOrderValue
FROM analytics.vw_InventorySupplyChain

UNION ALL

SELECT
    'Supplier Scorecard',
    SUM(TotalOrderValue)
FROM analytics.vw_SupplierScorecard;

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT OrderId) AS DistinctOrders,
    SUM(CASE WHEN CanceledShipmentFlag = 1 THEN 1 ELSE 0 END) AS CancelledShipments,
    SUM(IsSuspectedFraud) AS FraudRows,
    COUNT(IsLateDelivery) AS EligibleDeliveryRows,
    SUM(IsLateDelivery) AS LateDeliveryRows,
    CAST(
        100.0 * SUM(IsLateDelivery) /
        NULLIF(COUNT(IsLateDelivery), 0)
        AS DECIMAL(6,2)
    ) AS LateDeliveryPercent
FROM analytics.vw_DataCoOrders;

SELECT
    OrderStatus,
    COUNT(*) AS TotalOrders,
    SUM(OrderValue) AS TotalOrderValue,
    SUM(QuantityOrdered) AS TotalQuantityOrdered,
    SUM(QuantityReceived) AS TotalQuantityReceived
FROM analytics.vw_InventorySupplyChain
GROUP BY OrderStatus
ORDER BY OrderStatus;

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT Store_ID) AS TotalStores,
    COUNT(DISTINCT Product_ID) AS TotalProducts,
    COUNT(DISTINCT [Date]) AS TotalDates,

    SUM(CASE
        WHEN Forecast_Quality_Flag = 'Invalid - Negative'
        THEN 1 ELSE 0
    END) AS InvalidForecastRows,

    SUM(CASE
        WHEN Demand_Forecast_Validated < 0
        THEN 1 ELSE 0
    END) AS NegativeForecastRows,

    SUM(CASE
        WHEN Inventory_Level < 0
        THEN 1 ELSE 0
    END) AS NegativeInventoryRows

FROM analytics.vw_RetailInventory;

-- 1. Safety stock KPI validation
SELECT
    COUNT(*) AS TotalStoreProductRows,

    SUM(CASE WHEN SafetyStock IS NULL
        THEN 1 ELSE 0 END) AS MissingSafetyStock,

    SUM(CASE WHEN ReorderPoint IS NULL
        THEN 1 ELSE 0 END) AS MissingReorderPoint,

    SUM(CASE WHEN SafetyStock < 0
        THEN 1 ELSE 0 END) AS NegativeSafetyStock,

    SUM(CASE WHEN ReorderPoint < 0
        THEN 1 ELSE 0 END) AS NegativeReorderPoint,

    SUM(BelowReorderPoint) AS ProductsBelowReorderPoint,

    MIN(SafetyStock) AS MinimumSafetyStock,
    MAX(SafetyStock) AS MaximumSafetyStock,

    MIN(ReorderPoint) AS MinimumReorderPoint,
    MAX(ReorderPoint) AS MaximumReorderPoint

FROM analytics.vw_RetailSafetyStock;


-- 2. ABC classification
SELECT
    ABCClass,
    COUNT(*) AS StoreProductCount,
    SUM(EstimatedSalesValue) AS EstimatedSalesValue
FROM analytics.vw_RetailSafetyStock
GROUP BY ABCClass
ORDER BY ABCClass;


-- 3. Scenario parameters
SELECT *
FROM analytics.ScenarioParameters;

SELECT
    Store_ID,
    Product_ID,
    AvgDailyDemand,
    AvgInventory,
    SafetyStock,
    ReorderPoint,
    BelowReorderPoint,
    CAST(AvgInventory - ReorderPoint AS DECIMAL(10,2))
        AS InventoryGap
FROM analytics.vw_RetailSafetyStock
ORDER BY InventoryGap ASC;

WITH LatestInventory AS
(
    SELECT
        Store_ID,
        Product_ID,
        [Date],
        Inventory_Level,
        ROW_NUMBER() OVER
        (
            PARTITION BY Store_ID, Product_ID
            ORDER BY [Date] DESC
        ) AS rn
    FROM analytics.vw_RetailInventory
)
SELECT
    S.Store_ID,
    S.Product_ID,
    L.[Date] AS LatestInventoryDate,
    L.Inventory_Level AS LatestInventory,
    S.AvgInventory,
    S.SafetyStock,
    S.ReorderPoint,

    CASE
        WHEN L.Inventory_Level <= S.ReorderPoint THEN 1
        ELSE 0
    END AS CurrentlyBelowReorderPoint

FROM analytics.vw_RetailSafetyStock S
JOIN LatestInventory L
    ON S.Store_ID = L.Store_ID
    AND S.Product_ID = L.Product_ID
    AND L.rn = 1
ORDER BY L.Inventory_Level - S.ReorderPoint;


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
LatestInventory AS
(
    SELECT
        Store_ID,
        Product_ID,
        Inventory_Level AS LatestInventory,
        [Date] AS LatestInventoryDate,
        ROW_NUMBER() OVER
        (
            PARTITION BY Store_ID, Product_ID
            ORDER BY [Date] DESC
        ) AS rn
    FROM analytics.vw_RetailInventory
),
WithCumulative AS
(
    SELECT
        *,
        100.0 * SUM(EstimatedSalesValue) OVER
        (
            ORDER BY EstimatedSalesValue DESC, Store_ID, Product_ID
            ROWS UNBOUNDED PRECEDING
        )
        / SUM(EstimatedSalesValue) OVER () AS CumulativeSalesPercent
    FROM StoreProductStats
),
WithSafetyStock AS
(
    SELECT
        C.*,
        L.LatestInventory,
        L.LatestInventoryDate,
        P.LeadTimeDays,
        P.ServiceLevelZ,
        P.ServiceLevelZ * C.StdDevDailyDemand
            * SQRT(P.LeadTimeDays) AS SafetyStockRaw,
        C.AvgDailyDemand * P.LeadTimeDays
            + P.ServiceLevelZ * C.StdDevDailyDemand
            * SQRT(P.LeadTimeDays) AS ReorderPointRaw
    FROM WithCumulative C
    INNER JOIN LatestInventory L
        ON C.Store_ID = L.Store_ID
       AND C.Product_ID = L.Product_ID
       AND L.rn = 1
    CROSS JOIN
    (
        SELECT
            MAX(CASE WHEN ParameterName = 'LeadTimeDays'
                     THEN ParameterValue END) AS LeadTimeDays,
            MAX(CASE WHEN ParameterName = 'ServiceLevelZ'
                     THEN ParameterValue END) AS ServiceLevelZ
        FROM analytics.ScenarioParameters
    ) P
)
SELECT
    Store_ID,
    Product_ID,
    CAST(AvgDailyDemand AS DECIMAL(10,2)) AS AvgDailyDemand,
    CAST(StdDevDailyDemand AS DECIMAL(10,2)) AS StdDevDailyDemand,
    CAST(AvgInventory AS DECIMAL(10,2)) AS AvgInventory,
    CAST(LatestInventory AS DECIMAL(10,2)) AS LatestInventory,
    LatestInventoryDate,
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
    CASE
        WHEN LatestInventory <= ReorderPointRaw THEN 1
        ELSE 0
    END AS BelowReorderPoint
FROM WithSafetyStock;



SELECT
    COUNT(*) AS TotalStoreProducts,
    SUM(BelowReorderPoint) AS BelowReorderPoint,
    SUM(CASE WHEN BelowReorderPoint = 0 THEN 1 ELSE 0 END)
        AS AtOrAboveReorderPoint,
    MIN(LatestInventoryDate) AS EarliestSnapshotDate,
    MAX(LatestInventoryDate) AS LatestSnapshotDate
FROM analytics.vw_RetailSafetyStock;


SELECT
    (SELECT COUNT(*)
     FROM analytics.vw_RetailStoreProductSummary)
        AS RetailSummaryRows,

    (SELECT COUNT(*)
     FROM analytics.vw_RetailSafetyStock)
        AS SafetyStockRows,

    (SELECT COUNT(DISTINCT Store_ID)
     FROM analytics.vw_RetailInventory)
        AS TotalStores,

    (SELECT COUNT(DISTINCT Product_ID)
     FROM analytics.vw_RetailInventory)
        AS TotalProducts;


SELECT
    ABCClass,
    COUNT(*) AS StoreProductCount,
    MIN(CumulativeSalesPercent) AS MinCumulativePercent,
    MAX(CumulativeSalesPercent) AS MaxCumulativePercent,
    SUM(EstimatedSalesValue) AS TotalSalesValue
FROM analytics.vw_RetailSafetyStock
GROUP BY ABCClass
ORDER BY ABCClass;


SELECT TOP 10 *
FROM analytics.vw_RetailStoreProductSummary
ORDER BY Store_ID, Product_ID;


SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'analytics'
  AND TABLE_NAME = 'vw_RetailStoreProductSummary'
ORDER BY ORDINAL_POSITION;


WITH Expected AS
(
    SELECT
        Store_ID,
        Product_ID,
        COUNT(*) AS DaysObserved,
        AVG(Inventory_Level * 1.0) AS AvgInventoryLevel,
        AVG(Units_Sold * 1.0) AS AvgDailyUnitsSold,
        STDEV(Units_Sold) AS StdDevDailyUnitsSold,
        SUM(Estimated_Sales_Value_Before_Discount) AS EstimatedSalesValue
    FROM analytics.vw_RetailInventory
    GROUP BY Store_ID, Product_ID
)
SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN S.DaysObserved <> E.DaysObserved
        THEN 1 ELSE 0
    END) AS DaysObservedMismatches,

    SUM(CASE
        WHEN ABS(S.AvgInventoryLevel - E.AvgInventoryLevel) > 0.02
        THEN 1 ELSE 0
    END) AS AvgInventoryMismatches,

    SUM(CASE
        WHEN ABS(S.AvgDailyUnitsSold - E.AvgDailyUnitsSold) > 0.02
        THEN 1 ELSE 0
    END) AS AvgDemandMismatches,

    SUM(CASE
        WHEN ABS(S.StdDevDailyUnitsSold - E.StdDevDailyUnitsSold) > 0.02
        THEN 1 ELSE 0
    END) AS StdDevMismatches,

    SUM(CASE
        WHEN ABS(S.EstimatedSalesValue - E.EstimatedSalesValue) > 0.02
        THEN 1 ELSE 0
    END) AS SalesValueMismatches

FROM analytics.vw_RetailStoreProductSummary S
JOIN Expected E
    ON S.Store_ID = E.Store_ID
   AND S.Product_ID = E.Product_ID;

 
EXEC sp_helptext
    'analytics.vw_RetailStoreProductSummary';

    
WITH Expected AS
(
    SELECT
        Store_ID,
        Product_ID,

        CAST(
            STDEV(Units_Sold) /
            AVG(Units_Sold * 1.0)
            AS DECIMAL(6,3)
        ) AS ExpectedDemandCV,

        CASE
            WHEN STDEV(Units_Sold) /
                 AVG(Units_Sold * 1.0) <= 0.5 THEN 'X'
            WHEN STDEV(Units_Sold) /
                 AVG(Units_Sold * 1.0) <= 1.0 THEN 'Y'
            ELSE 'Z'
        END AS ExpectedVariabilityClass,

        CAST(
            AVG(Inventory_Level * 1.0) /
            AVG(Units_Sold * 1.0)
            AS DECIMAL(6,2)
        ) AS ExpectedCoverageDays,

        CAST(
            100.0 *
            SUM(CASE
                WHEN Units_Sold >= 0.9 * Inventory_Level
                THEN 1 ELSE 0
            END) / COUNT(*)
            AS DECIMAL(5,2)
        ) AS ExpectedNearStockoutPercent,

        CAST(
            100.0 *
            SUM(CASE
                WHEN Demand_Forecast_Validated IS NOT NULL
                THEN ABS(Demand_Forecast_Validated - Units_Sold)
            END)
            /
            NULLIF(
                SUM(CASE
                    WHEN Demand_Forecast_Validated IS NOT NULL
                    THEN Units_Sold
                END), 0
            )
            AS DECIMAL(6,2)
        ) AS ExpectedForecastWAPE

    FROM analytics.vw_RetailInventory
    GROUP BY Store_ID, Product_ID
)
SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE WHEN
        ABS(S.DemandCV - E.ExpectedDemandCV) > 0.001
        THEN 1 ELSE 0 END) AS DemandCVMismatches,

    SUM(CASE WHEN
        S.DemandVariabilityClass <> E.ExpectedVariabilityClass
        THEN 1 ELSE 0 END) AS VariabilityClassMismatches,

    SUM(CASE WHEN
        ABS(S.InventoryCoverageDays - E.ExpectedCoverageDays) > 0.01
        THEN 1 ELSE 0 END) AS CoverageMismatches,

    SUM(CASE WHEN
        ABS(S.NearStockoutDayPercent - E.ExpectedNearStockoutPercent) > 0.01
        THEN 1 ELSE 0 END) AS NearStockoutMismatches,

    SUM(CASE
        WHEN S.ForecastWAPEPercent IS NULL
             AND E.ExpectedForecastWAPE IS NOT NULL THEN 1
        WHEN S.ForecastWAPEPercent IS NOT NULL
             AND E.ExpectedForecastWAPE IS NULL THEN 1
        WHEN ABS(S.ForecastWAPEPercent - E.ExpectedForecastWAPE) > 0.01
             THEN 1
        ELSE 0
    END) AS WAPEMismatches

FROM analytics.vw_RetailStoreProductSummary S
JOIN Expected E
    ON S.Store_ID = E.Store_ID
   AND S.Product_ID = E.Product_ID;

   SELECT
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'analytics'
  AND TABLE_NAME = 'vw_SupplierPriority'
ORDER BY ORDINAL_POSITION;
EXEC sp_helptext
    'analytics.vw_SupplierPriority';

    
WITH Expected AS
(
    SELECT
        SupplierId,
        SupplierCountry,
        TotalOrders,
        TotalOrderValue,
        AvgActualLeadTimeDays,

        CAST(
            100.0 * TotalOrderValue /
            SUM(TotalOrderValue) OVER ()
            AS DECIMAL(6,3)
        ) AS ExpectedSpendShare,

        CAST(
            PERCENT_RANK() OVER (ORDER BY TotalOrderValue)
            AS DECIMAL(5,3)
        ) AS ExpectedSpendPercentile,

        CAST(
            PERCENT_RANK() OVER (ORDER BY AvgActualLeadTimeDays)
            AS DECIMAL(5,3)
        ) AS ExpectedLeadTimePercentile,

        CAST(
            100.0 *
            PERCENT_RANK() OVER (ORDER BY TotalOrderValue) *
            PERCENT_RANK() OVER (ORDER BY AvgActualLeadTimeDays)
            AS DECIMAL(5,1)
        ) AS ExpectedPriorityScore

    FROM analytics.vw_SupplierScorecard
)
SELECT
    COUNT(*) AS TotalSuppliers,

    SUM(CASE WHEN
        ABS(P.SpendSharePercent - E.ExpectedSpendShare) > 0.001
        THEN 1 ELSE 0 END) AS SpendShareMismatches,

    SUM(CASE WHEN
        ABS(P.SpendPercentile - E.ExpectedSpendPercentile) > 0.001
        THEN 1 ELSE 0 END) AS SpendPercentileMismatches,

    SUM(CASE WHEN
        ABS(P.LeadTimePercentile - E.ExpectedLeadTimePercentile) > 0.001
        THEN 1 ELSE 0 END) AS LeadTimePercentileMismatches,

    SUM(CASE WHEN
        ABS(P.PriorityScore - E.ExpectedPriorityScore) > 0.1
        THEN 1 ELSE 0 END) AS PriorityScoreMismatches

FROM analytics.vw_SupplierPriority P
JOIN Expected E
    ON P.SupplierId = E.SupplierId;

    
SELECT
    (SELECT COUNT(*)
     FROM analytics.vw_SupplierPriority)
        AS PrioritySupplierCount,

    (SELECT COUNT(*)
     FROM analytics.vw_SupplierScorecard)
        AS ScorecardSupplierCount,

    (SELECT SUM(TotalOrders)
     FROM analytics.vw_SupplierPriority)
        AS PriorityTotalOrders,

    (SELECT SUM(TotalOrders)
     FROM analytics.vw_SupplierScorecard)
        AS ScorecardTotalOrders,

    (SELECT SUM(TotalOrderValue)
     FROM analytics.vw_SupplierPriority)
        AS PriorityTotalSpend,

    (SELECT SUM(TotalOrderValue)
     FROM analytics.vw_SupplierScorecard)
        AS ScorecardTotalSpend;

        EXEC sp_helptext
    'analytics.vw_SupplierScorecard';

    
WITH Expected AS
(
    SELECT
        SupplierId,
        SupplierCountry,

        COUNT(*) AS TotalOrders,
        COUNT(ActualLeadTimeDays) AS ReceivedOrders,

        SUM(CASE WHEN OrderStatus = 'cancelled'
                 THEN 1 ELSE 0 END) AS CancelledOrders,

        SUM(CASE WHEN OrderStatus = 'open'
                 THEN 1 ELSE 0 END) AS OpenOrders,

        SUM(OrderValue) AS TotalOrderValue,

        SUM(CASE WHEN OrderStatus = 'received'
                 THEN OrderValue ELSE 0 END) AS ReceivedOrderValue,

        CAST(AVG(PlannedLeadTimeDays * 1.0)
             AS DECIMAL(6,2)) AS AvgPlannedLeadTimeDays,

        CAST(AVG(ActualLeadTimeDays * 1.0)
             AS DECIMAL(6,2)) AS AvgActualLeadTimeDays,

        CAST(STDEV(ActualLeadTimeDays)
             AS DECIMAL(6,2)) AS LeadTimeStdDevDays,

        CAST(AVG(DelayDays * 1.0)
             AS DECIMAL(6,2)) AS AvgDelayDays,

        CAST(100.0 * SUM(IsLate) / NULLIF(COUNT(IsLate),0)
             AS DECIMAL(5,2)) AS LatePercent,

        CAST(100.0 * SUM(IsOnTimeInFull) /
             NULLIF(COUNT(IsOnTimeInFull),0)
             AS DECIMAL(5,2)) AS OTIFPercent,

        CAST(AVG(FillRatePercent)
             AS DECIMAL(5,2)) AS AvgFillRatePercent,

        CAST(100.0 *
             SUM(CASE WHEN OrderStatus = 'cancelled'
                      THEN 1 ELSE 0 END) / COUNT(*)
             AS DECIMAL(5,2)) AS CancellationPercent

    FROM analytics.vw_InventorySupplyChain
    GROUP BY SupplierId, SupplierCountry
)
SELECT
    COUNT(*) AS TotalSuppliers,

    SUM(CASE WHEN S.TotalOrders <> E.TotalOrders
             THEN 1 ELSE 0 END) AS OrderCountMismatches,

    SUM(CASE WHEN S.ReceivedOrders <> E.ReceivedOrders
             THEN 1 ELSE 0 END) AS ReceivedOrderMismatches,

    SUM(CASE WHEN S.CancelledOrders <> E.CancelledOrders
             THEN 1 ELSE 0 END) AS CancelledOrderMismatches,

    SUM(CASE WHEN S.OpenOrders <> E.OpenOrders
             THEN 1 ELSE 0 END) AS OpenOrderMismatches,

    SUM(CASE WHEN ABS(S.TotalOrderValue - E.TotalOrderValue) > 0.02
             THEN 1 ELSE 0 END) AS TotalValueMismatches,

    SUM(CASE WHEN ABS(S.ReceivedOrderValue - E.ReceivedOrderValue) > 0.02
             THEN 1 ELSE 0 END) AS ReceivedValueMismatches,

    SUM(CASE WHEN ABS(S.AvgPlannedLeadTimeDays - E.AvgPlannedLeadTimeDays) > 0.01
             THEN 1 ELSE 0 END) AS PlannedLeadTimeMismatches,

    SUM(CASE WHEN ABS(S.AvgActualLeadTimeDays - E.AvgActualLeadTimeDays) > 0.01
             THEN 1 ELSE 0 END) AS ActualLeadTimeMismatches,

    SUM(CASE WHEN ABS(S.LeadTimeStdDevDays - E.LeadTimeStdDevDays) > 0.01
             THEN 1 ELSE 0 END) AS LeadTimeStdDevMismatches,

    SUM(CASE WHEN ABS(S.AvgDelayDays - E.AvgDelayDays) > 0.01
             THEN 1 ELSE 0 END) AS DelayMismatches,

    SUM(CASE WHEN ABS(S.LatePercent - E.LatePercent) > 0.01
             THEN 1 ELSE 0 END) AS LatePercentMismatches,

    SUM(CASE WHEN ABS(S.OTIFPercent - E.OTIFPercent) > 0.01
             THEN 1 ELSE 0 END) AS OTIFMismatches,

    SUM(CASE WHEN ABS(S.AvgFillRatePercent - E.AvgFillRatePercent) > 0.01
             THEN 1 ELSE 0 END) AS FillRateMismatches,

    SUM(CASE WHEN ABS(S.CancellationPercent - E.CancellationPercent) > 0.01
             THEN 1 ELSE 0 END) AS CancellationPercentMismatches

FROM analytics.vw_SupplierScorecard S
JOIN Expected E
    ON S.SupplierId = E.SupplierId;

    EXEC sp_helptext
    'analytics.vw_ActionCenter';

    
WITH Expected AS
(
    SELECT
        Module,
        Issue,

        CASE
            WHEN ExposurePercent >= 50 THEN 5
            WHEN ExposurePercent >= 25 THEN 4
            WHEN ExposurePercent >= 10 THEN 3
            WHEN ExposurePercent >= 2 THEN 2
            ELSE 1
        END AS ExpectedImpactScore,

        CASE
            WHEN PrevalencePercent >= 50 THEN 5
            WHEN PrevalencePercent >= 25 THEN 4
            WHEN PrevalencePercent >= 10 THEN 3
            WHEN PrevalencePercent >= 2 THEN 2
            ELSE 1
        END AS ExpectedRiskScore

    FROM analytics.vw_ActionCenterIssues
),
Scored AS
(
    SELECT *,
        ExpectedImpactScore * ExpectedRiskScore
            AS ExpectedPriorityScore
    FROM Expected
)
SELECT
    COUNT(*) AS TotalIssues,

    SUM(CASE
        WHEN A.ImpactScore <> E.ExpectedImpactScore
        THEN 1 ELSE 0
    END) AS ImpactScoreMismatches,

    SUM(CASE
        WHEN A.RiskScore <> E.ExpectedRiskScore
        THEN 1 ELSE 0
    END) AS RiskScoreMismatches,

    SUM(CASE
        WHEN A.PriorityScore <> E.ExpectedPriorityScore
        THEN 1 ELSE 0
    END) AS PriorityScoreMismatches,

    SUM(CASE
        WHEN A.PriorityBand <>
            CASE
                WHEN E.ExpectedPriorityScore >= 20 THEN 'Critical'
                WHEN E.ExpectedPriorityScore >= 12 THEN 'High'
                WHEN E.ExpectedPriorityScore >= 6 THEN 'Medium'
                ELSE 'Low'
            END
        THEN 1 ELSE 0
    END) AS PriorityBandMismatches

FROM analytics.vw_ActionCenter A
JOIN Scored E
    ON A.Module = E.Module
   AND A.Issue = E.Issue;


   SELECT
    PriorityBand,
    COUNT(*) AS IssueCount,
    CAST(AVG(PriorityScore) AS DECIMAL(5,2)) AS AvgPriorityScore,
    MAX(PriorityScore) AS MaximumPriorityScore
FROM analytics.vw_ActionCenter
GROUP BY PriorityBand
ORDER BY
    CASE PriorityBand
        WHEN 'Critical' THEN 1
        WHEN 'High' THEN 2
        WHEN 'Medium' THEN 3
        WHEN 'Low' THEN 4
    END;

    SELECT *
FROM analytics.vw_ActionCenterIssues
ORDER BY Module, Issue;

SELECT *
FROM analytics.vw_DataQualityExceptions;

SELECT 'vw_RetailInventory' AS ViewName,
       COUNT(*) AS TotalRows
FROM analytics.vw_RetailInventory

UNION ALL
SELECT 'vw_DataCoOrders', COUNT(*)
FROM analytics.vw_DataCoOrders

UNION ALL
SELECT 'vw_InventorySupplyChain', COUNT(*)
FROM analytics.vw_InventorySupplyChain

UNION ALL
SELECT 'vw_SupplierScorecard', COUNT(*)
FROM analytics.vw_SupplierScorecard

UNION ALL
SELECT 'vw_RetailStoreProductSummary', COUNT(*)
FROM analytics.vw_RetailStoreProductSummary

UNION ALL
SELECT 'vw_SupplierPriority', COUNT(*)
FROM analytics.vw_SupplierPriority

UNION ALL
SELECT 'vw_ActionCenterIssues', COUNT(*)
FROM analytics.vw_ActionCenterIssues

UNION ALL
SELECT 'vw_ActionCenter', COUNT(*)
FROM analytics.vw_ActionCenter

UNION ALL
SELECT 'vw_DataQualityExceptions', COUNT(*)
FROM analytics.vw_DataQualityExceptions

UNION ALL
SELECT 'vw_RetailSafetyStock', COUNT(*)
FROM analytics.vw_RetailSafetyStock;