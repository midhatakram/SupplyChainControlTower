# Supply Chain Control Tower
### End-to-End Supply Chain Analytics | SQL Server | Power BI

An end-to-end data analytics project designed to transform retail inventory, procurement, supplier, and delivery data into actionable business insights through SQL Server and Power BI.

The Supply Chain Control Tower provides an integrated view of operational performance, inventory risks, procurement efficiency, supplier reliability, delivery outcomes, and data quality exceptions.

## Project Overview

Supply chain operations involve multiple interconnected business processes. Poor inventory visibility, delayed deliveries, supplier inefficiencies, and data inconsistencies can affect operational performance and business profitability.

This project addresses these challenges by building a centralized analytics solution using SQL Server for data preparation and analytical modeling, and Power BI for interactive reporting and decision support.

## Business Objectives

- Analyze inventory levels, demand patterns, and stock coverage.
- Identify potential inventory and replenishment risks.
- Evaluate delivery performance and shipment outcomes.
- Monitor procurement spend and purchase order status.
- Assess supplier reliability and lead-time performance.
- Identify data quality issues and operational exceptions.
- Prioritize business issues based on financial exposure and severity.

## Technology Stack

| Technology | Purpose |
|---|---|
| SQL Server | Data storage, transformation, validation, and analytical views |
| T-SQL | Joins, aggregations, CTEs, window functions, and business logic |
| Power BI Desktop | Interactive dashboards and visual analytics |
| DAX | KPI calculations and analytical measures |
| Power Query | Data preparation and transformation |
| GitHub | Version control and project documentation |

## Data Sources

The project combines two datasets:

**1. Retail Store Inventory Forecasting Dataset**

Used for inventory, demand, sales, store, product, and replenishment analysis.

**2. DataCo SMART SUPPLY CHAIN Dataset**

Used for order, shipment, delivery, product, customer, and operational performance analysis.

The project also develops procurement and supplier analytics from the available purchase-order data.

*Dataset ownership, source links, and applicable licenses should be documented in the repository before redistribution.*

## Project Architecture

1. **Data Ingestion:** Import source datasets into SQL Server.
2. **Data Preparation:** Standardize fields and prepare analytical data.
3. **Data Quality:** Identify missing values, inconsistencies, duplicate records, and invalid values.
4. **SQL Analytics:** Build analytical views and business-level calculations.
5. **Data Modeling:** Connect analytical tables and dimensions in Power BI.
6. **Dashboard Development:** Create six interactive report pages.
7. **Business Insights:** Highlight operational risks and recommended actions.

## Power BI Dashboard

The report contains six analytical pages and 89 visuals.

### 1. Executive Overview
Provides a consolidated view of supply chain performance, key KPIs, and priority business issues.

### 2. Retail Inventory Analysis
Examines inventory position, store-product performance, demand patterns, and stock-related risks.

### 3. Forecasting & Replenishment
Analyzes demand variability, inventory coverage, safety stock, and replenishment requirements.

### 4. Delivery & Profitability Analysis
Evaluates delivery outcomes, shipment delays, cancellations, and profitability-related risks.

### 5. Procurement & Supplier Performance
Monitors purchase orders, procurement spend, supplier performance, lead times, and delivery reliability.

### 6. Action Center & Data Quality
Consolidates business exceptions, root causes, recommended actions, financial exposure, and data quality findings.

## Key Analytical Results

The following are results from the current project implementation:

| Metric | Result |
|---|---:|
| Retail inventory records | 73,100 |
| DataCo supply chain records | 180,519 |
| Purchase orders analyzed | 18,000 |
| Suppliers analyzed | 250 |
| Procurement spend | $7.01 billion |
| Average actual lead time | 37.02 days |
| Late purchase orders | 77.72% |
| OTIF performance | 20.49% |
| Action Center issues | 11 |
| Data quality checks | 12 |

*These metrics reflect the current dataset and project calculation definitions, not independently verified industry benchmarks.*

## Data Quality & Validation

The project includes dedicated data quality checks to identify and document issues.

Examples include:

- Negative demand and forecast values.
- Missing source attributes.
- Inconsistent product and store classifications.
- Delivery-risk classification mismatches.
- Discount calculation inconsistencies.
- Exceptions affecting analytical reliability.

Data quality exceptions are documented with affected records, total records, percentages, and treatment decisions.

## SQL Skills Demonstrated

- Data profiling and validation.
- Joins and aggregations.
- Common Table Expressions (CTEs).
- Window functions.
- Conditional business logic.
- Analytical views.
- Inventory and supplier performance calculations.
- Data quality exception analysis.

## Power BI Skills Demonstrated

- Interactive multi-page dashboard development.
- KPI cards and scorecards.
- DAX measures.
- Drill-down and filtering.
- Operational performance analysis.
- Inventory and procurement reporting.
- Supplier scorecards.
- Business exception monitoring.

## Repository Structure

- `SQL/` — SQL scripts for database preparation, transformations, analytics, and validation.
- `PowerBI/` — Power BI project source files and theme.
- `Screenshots/` — Dashboard page previews.
- `Documentation/` — Data dictionary, data quality documentation, and business insights.

## How to Explore the Project

1. Review the SQL scripts in execution order.
2. Read the data quality and business insights documentation.
3. Open the Power BI project using Power BI Desktop.
4. Review the six dashboard pages.
5. Explore the filters, KPIs, charts, and analytical tables.

**Note:** Update database connection settings and data source paths to match your local environment before refreshing the report.

## Business Value

The Supply Chain Control Tower demonstrates how multiple operational datasets can be transformed into a centralized analytical solution.

It helps decision-makers:

- Identify operational bottlenecks.
- Monitor inventory and replenishment risks.
- Evaluate supplier and procurement performance.
- Understand delivery-related issues.
- Prioritize exceptions requiring attention.
- Improve visibility into data quality.

## Author

**Midhat Akram**


