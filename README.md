# GoldcombAnalytics – SQL Business Case Study

## Project Overview



A SQL 
business case study focused on customer analytics, data quality, refund investigation and revenue reconciliation.

The objective is to investigate business problems, identify root causes and translate raw data into actionable insights.

## Tools & SQL Skills

- Microsoft SQL Server & SSMS
- CTEs, JOINs, subqueries and EXISTS
- Aggregate functions and date filtering
- Data validation and duplicate detection
- Financial reconciliation

## 1. Data Quality Assessment

The initial investigation identified:

- One email address associated with two customer accounts.
- 37 customer records with missing regions.
- 55 suspected duplicate refund pairs associated with a system migration.

![Duplicate Customers](1_email_duplicate.png)

![Missing Regions](2_missing_regions.png)

![Duplicate Refunds](3.refunds_duplicate.png)

## 2. Customer Analysis

**Business question:** How many customers are genuinely active?

An active customer is defined as a non-test customer with at least one completed order within the previous 90 days.

| Metric | Result |
|---|---:|
| Total non-test customer accounts | 49,181 |
| Active customers | 8,362 |
| Inactive customers | 40,819 |
| Active customer rate | 17% |

![Customer Analysis](4_active_customers.png)

## 3. Refund Investigation

**Business question:** What caused the September 2026 refund spike?

Two contributing factors were identified:

- Suspected duplicate refunds introduced during a system migration.
- A product quality issue involving the Drip-Free Glass Honey Dispenser.

The product was associated with 77 refund entries worth $3,196, of which 59 were related to leaking lids.

![Refund Analysis](5_product_refund_analysis.png)

## 4. Revenue Reconciliation

**Business question:** Why did Sales and Finance report different September revenue figures?

| Revenue reconciliation | Amount |
|---|---:|
| Sales reported revenue | $299,482 |
| Time-zone adjustment | -$20,026 |
| Cancelled-order adjustment | -$12,667 |
| Deduplicated refunds | -$8,068 |
| **Finance net revenue** | **$258,721** |

Both reported revenue figures were reproduced using SQL. The $40,761 discrepancy reflects differences in reporting methodologies.

![Revenue Reconciliation](6_revenue_reconciliation.png)

## Business Recommendations

- Standardise customer activity definitions.
- Implement customer and refund deduplication controls.
- Investigate product quality issues.
- Align financial reporting rules and time zones across departments.

## SQL Script

[View the complete SQL analysis](GoldcombProject.sql)
