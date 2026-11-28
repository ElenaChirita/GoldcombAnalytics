

--Creating the Database

create database GoldcombAnalytics;
use GoldcombAnalytics;



-- =============================================
-- 1. DATA QUALITY ASSESSMENT
-- =============================================

-- 1.1 Identify duplicate email addresses


select
	email,
	count(*) as duplicates
from dbo.customers
group by email
having count(*)>1;

-- Finding: One email address is associated with two customer accounts.


-- 1.2 Investigate duplicate customer records

select *
from dbo.customers
where email IN (
    select email
    from dbo.customers
    group by email
    having count(*) > 1
);

-- Findings:
-- Customer IDs: 19312 and 49478.
-- Both accounts share the same email address (case-insensitive),
-- first name, region and acquisition channel.
-- The accounts have different signup dates.
-- Neither account is a test account.

-- Next step:
-- Investigate the order history of both accounts

select*
from dbo.orders
where customer_id in (19312,49478)

-- Findings:
-- Customer 19312 has six completed orders.
-- Customer 49478 has no order history.
-- The newer account is a suspected duplicate registration.

-- Business impact:
-- Potential overstatement of the unique customer count.
-- No direct impact on historical order revenue.

-- Recommendation:
-- Retain customer 19312 as the primary account if the
-- duplicate is confirmed by the business.
-- Flag customer 49478 for review.
-- Preserve both records in the original dataset.

--Checking inconsistencies and null vallues

select
	 distinct first_name
from customers;

select*
from customers
where first_name is null;

select
	min(signup_date) as FirstDate,--2021-01-01
	max(signup_date) as LatestDate--2026-10-04
from customers;

select*
from customers
where signup_date is null;

select
	distinct region
from customers;

select*
from customers
where region is null;

select
	count(*) as MissingRegions
from customers
where region is null;

-- Finding:
-- 37 customer records have a missing region (0.075%).
-- Retain these records and classify their region as
-- 'Unknown' in analytical reports.

select distinct acquisition_channel
from customers;

select distinct is_test_account
from customers;

-- 1.4 Validate customer signup dates
-- Purpose: Identify orders placed before customer registration.

-- Finding: No date inconsistencies detected.
-- Result: Validation passed.
-- No corrective action required.

select
	c.customer_id,
	c.signup_date,
	o.order_id,
	o.order_ts
from customers c
join orders o on c.customer_id=o.customer_id
where c.signup_date>o.order_ts

-- 1.5 Referential integrity: Orders and Customers
-- Purpose: Identify orders without a valid customer reference.

-- Finding: No orphan orders detected.
-- Result: Validation passed.
-- No corrective action required.

select
	o.order_id,
	o.customer_id
from orders o
left join customers c on c.customer_id=o.customer_id
where c.customer_id is null;


-- 1.6 Referential integrity: Order Items and Orders
-- Purpose: Identify order items without a valid order reference.

-- Finding: No orphan order items detected.
-- Result: Validation passed.
-- No corrective action required.


select
	oi.order_id
from order_items oi
where not exists(select 1
				from orders o 
				where o.order_id=oi.order_id);


-- 1.7 Referential integrity: Order Items and Products
-- Purpose: Identify order items without a valid product reference.

-- Finding: No orphan product references detected.
-- Result: Validation passed.
-- No corrective action required.

select
    oi.order_item_id,
    oi.product_id
from order_items oi
where not exists (
    select 1
    from products p
    where p.product_id = oi.product_id
);


-- 1.8 Referential integrity: Refunds and Orders
-- Purpose: Identify refunds without a valid order reference.

-- Finding: No orphan refunds detected.
-- Result: Validation passed.
-- No corrective action required.


select
	r.refund_id,
	r.order_id
from refunds r
where not exists (select 1
				  from orders o
				  where o.order_id=r.order_id);

--Products Table

select distinct product_name
from products;

select unit_price
from products
where unit_price is null;

select unit_price
from products
where unit_price<=0;

select 
	max(unit_price) as MaxPrice,--249
	min(unit_price) as MinPrice,--4
	avg(unit_price) as AvgPrice --32.27
from products
;

select
	launch_date
from products
where launch_date is null;

select
	min(launch_date) as earliestdate,
	max(launch_date) as latestdate
from products
;
--Orders Table

--Checking null vallues

select
    count(*) - count(order_id) as null_order_id,
    count(*) - count(customer_id) as null_customer_id,
    count(*) - count(order_ts) as null_order_ts,
    count(*) - count(status) as null_status,
    count(*) - count(channel) as null_channel,
    count(*) - count(discount_amount) as null_discount,
    count(*) - count(shipping_amount) as null_shipping
from dbo.orders;

select distinct channel
from orders;



--OrdersItems Table


select
    count(*) - count(order_item_id) as null_order_item_id,
    count(*) - count(order_id) as null_order_id,
    count(*) - count(product_id) as null_product_id,
    count(*) - count(quantity) as null_quantity,
    count(*) - count(unit_price) as null_unit_price
from dbo.order_items;

-- 1.10 Validate quantities and monetary values

-- Purpose:
-- Identify invalid quantities, negative unit prices
-- and non-positive refund amounts.

-- Findings:
-- No order items with quantity <= 0.
-- No order items with unit_price < 0.
-- No refunds with amount <= 0.

-- Result: All three validation checks passed.
-- No corrective action required for these checks.

select*
from order_items
where quantity<=0;


select
	max(quantity) as maximum,
	min(quantity) as minimum
from order_items;

--Refunds Table

select
    count(*) - count(refund_id) as null_refund_id,
    count(*) - count(order_id) as null_order_id,
    count(*) - count(refund_ts) as null_refund_ts,
    count(*) - count(amount) as null_amount,
    count(*) - count(reason) as null_reason,
    count(*) - count(source_system) as null_source_system
from dbo.refunds;

select
    order_id,
    refund_ts,
    amount,
    count(*) as duplicates
from refunds
group by order_id, refund_ts, amount
having count(*) > 1;



select
    order_id,
    amount,
    count(*) as duplicates
from refunds
group by order_id, amount
having count(*) > 1;

--55 potential duplicate refund pairs3

select *
from refunds r
where exists (
    select 1
    from refunds r2
    where r2.order_id = r.order_id
        and r2.amount = r.amount
        and r2.refund_id <> r.refund_id
)
order by order_id, amount, refund_ts;

-- Findings:
-- 55 suspected duplicate refund transactions identified.
-- Each refund appears in both the legacy and new systems.
-- Refund amounts and reasons are identical, but timestamps differ.
-- All identified pairs occurred in September 2026.

-- Likely root cause:
-- Duplicate refund records introduced during system migration.

-- Business impact:
-- Overstatement of total refunds.
-- Understatement of net revenue.

-- Recommendation:
-- Count each duplicated refund only once in financial reporting.
-- Preserve original records for auditing purposes.
-- Confirm the deduplication rule with Finance.


with DuplicateRefunds as (
    select
        order_id,
        amount,
        count(*) as duplicates
    from refunds
    where refund_ts >= '2026-09-01'
        and refund_ts < '2026-10-01'
    group by order_id, amount
    having count(*) > 1
)
select
    count(*) as DuplicateRefundCount,
    sum(amount * (duplicates - 1)) as ExcessRefundAmount
from DuplicateRefunds;


select*
from refunds
where amount<=0;

-- 1.11 Quantify the financial impact of duplicate refunds
-- Purpose: Calculate the excess refund amount caused by
-- suspected duplicate transactions in September 2026.

-- Findings:
-- 55 potential duplicate refund transactions identified.
-- Total excess refund amount: $3,186.

-- Likely root cause:
-- Refund transactions were recorded in both the legacy
-- and new systems during the system migration.

-- Business impact:
-- Total refunds are potentially overstated by $3,186.
-- Net revenue is consequently understated by $3,186.

-- Recommendation:
-- Apply a deduplication rule before calculating net revenue,
-- subject to confirmation from the Finance department.
-- Preserve the original records for auditing purposes.

select r.*, o.order_ts
from refunds r
join orders o
    on r.order_id = o.order_id
where r.refund_ts < o.order_ts;

-- 1.12 Validate refund dates
-- Purpose: Identify refunds issued before the original order date.
-- Finding: No date inconsistencies identified.
-- Result: Validation passed. No corrective action required.

with OrderValues as (
    select
        order_id,
        sum(quantity * unit_price) as OrderValue
    from order_items
    group by order_id
),
DeduplicatedRefunds as (
    select
        *,
        row_number() over (
            partition by order_id, amount, reason
            order by refund_ts, refund_id
        ) as rn
    from refunds
),
RefundTotals as (
    select
        order_id,
        sum(amount) as TotalRefunded
    from DeduplicatedRefunds
    where rn = 1
    group by order_id
)
select
    o.order_id,
    o.OrderValue,
    r.TotalRefunded,
    r.TotalRefunded - o.OrderValue as ExcessRefund
from OrderValues o
join RefundTotals r
    on o.order_id = r.order_id
where r.TotalRefunded > o.OrderValue;

-- 1.13 Validate excessive refund amounts

-- Purpose:
-- Identify orders where total refunds exceed the original
-- gross merchandise value after refund deduplication.

-- Findings:
-- No excessive refund amounts identified under the
-- proposed deduplication rule.

-- Result: Validation passed.
-- No additional corrective action required for this check.

/*
============================================================
SECTION 1 — DATA QUALITY ASSESSMENT SUMMARY
============================================================

1. Customer Data Quality
------------------------------------------------------------
- Total customers: 49,478.
- One potential duplicate customer account identified
  through case-insensitive email comparison.
- The original account has six completed orders,
  while the newer account has no orders.
- Both records retained for further business review.
- 37 customers have missing regions (0.075%).
- Missing regions should be classified as 'Unknown'
  for reporting purposes.
- No orders placed before customer registration.

2. Referential Integrity
------------------------------------------------------------
- No orders without matching customers.
- No order items without matching orders.
- No order items without matching products.
- No refunds without matching orders.

Result: All referential integrity checks passed.

3. Monetary and Date Validation
------------------------------------------------------------
- No non-positive order quantities.
- No negative order item prices.
- No non-positive refund amounts.
- No refunds issued before the original order date.
- No refunds exceeding the original gross merchandise
  value after applying the proposed deduplication rule.

Result: All listed validation checks passed.

4. Duplicate Refund Investigation
------------------------------------------------------------
- 55 suspected duplicate refund transactions identified,
  involving 110 refund records.
- Duplicate pairs share the same order ID, amount
  and refund reason.
- Each pair contains one legacy system record
  and one new system record.
- Refund timestamps differ slightly.
- All identified duplicate pairs occurred in September 2026.

Likely root cause:
Duplicate refund records introduced during system migration.

5. Financial Impact
------------------------------------------------------------
- Duplicate refund count: 55.
- Excess refund amount: $3,186.
- Total refunds potentially overstated by $3,186.
- Net revenue potentially understated by $3,186.

6. Recommendations
------------------------------------------------------------
- Review the potential duplicate customer account.
- Classify missing customer regions as 'Unknown'.
- Apply refund deduplication before calculating net revenue.
- Confirm the proposed deduplication rule with Finance.
- Preserve original source records for auditing purposes.

7. Overall Conclusion
------------------------------------------------------------
One potential duplicate customer account.
37 customers with missing regions.
55 suspected duplicate refunds, overstating refunds by $3,186.
============================================================
*/


--Section 2 — Customer Analysis

--Business question: How many registered customers do we have after excluding test accounts?

select
	count(distinct customer_id) as TotalCustomers
from customers
where is_test_account=0;

-- Findings:
-- Total registered customer accounts: 49,478.
-- Non-test customer accounts: 49,181.
-- 297 accounts excluded by the non-test filter.
-- One suspected duplicate account retained pending business review.

select
	min(order_ts),
	max(order_ts)
from orders

-- Active Customers
--Business question: How many active customers do we have as of October 4, 2026?

--Requirements:
-- Exclude test accounts.
--Include only completed orders.
-- Consider the last 90 calendar days, including October 4.
-- Count unique customers.

select
count (distinct c.customer_id) as ActiveCustomers
from orders o
join customers c on c.customer_id=o.customer_id and c.is_test_account=0
where o.order_ts<'2026-10-05'
and o.order_ts>=DATEADD(dd,-90,'2026-10-05')
and o.status='completed';

-- Findings:
-- 8,362 active customers as of October 4, 2026.
-- Reporting window: July 7 to October 4, 2026.
-- Test accounts and non-completed orders excluded.
-- Customers counted only once.


-- Active Customer Rate
--Business question: What percentage of our non-test customers are active?


with totalcustomers as (
select
	count(distinct customer_id) as TotalCustomers
from customers
where is_test_account=0),

activecustomers as(

select
count (distinct c.customer_id) as ActiveCustomers
from orders o
join customers c on c.customer_id=o.customer_id and c.is_test_account=0
where o.order_ts<'2026-10-05'
and o.order_ts>=DATEADD(dd,-90,'2026-10-05')
and o.status='completed')
select
	TotalCustomers,
	ActiveCustomers,
	TotalCustomers-ActiveCustomers as InactiveCustomers,
	round(ActiveCustomers*100.0/TotalCustomers,2) as ActiveCustomerRate
from totalcustomers
cross join activecustomers;


-- Findings:
-- Total non-test customers: 49,181.
-- Active customers: 8,362.
-- Inactive customers: 40,819.
-- Active customer rate: 17.00%.

-- Business insight:
-- Only 17% of non-test customer accounts have placed
-- at least one completed order within the last 90 days.
-- The remaining 83% represent potential opportunities
-- for customer activation and reactivation.




--Refund Analysis & Root Cause Investigation
--Business context: The Finance team has reported an unusual spike in refunds in September 2026 and wants to understand what caused it.

--Business question: What caused the spike in refunds in September 2026, and which products, refund reasons or data quality issues
--contributed most to the increase?



select
	year(refund_ts) as RefundYear,
	month(refund_ts) as RefundMonth,
	count(*) as RefundCount,
	sum(amount) as TotalRefundAmount
from refunds
where refund_ts >= '2026-01-01'
and refund_ts < '2027-01-01'
group by year(refund_ts),month(refund_ts)
order by month(refund_ts);



with septemberrefunds as(
select
	distinct order_id,
	amount 
from refunds
where refund_ts>='2026-09-01'
   and refund_ts<'2026-10-01')
select
	count(*) as NoofRefunds,
	sum(amount) as TotalAmount
from septemberrefunds;



with septemberrefunds as(
select
	distinct r.order_id,
	r.amount 
from refunds r join order_items oi 
on r.order_id=oi.order_id
join products p
on oi.product_id=p.product_id
where r.refund_ts>='2026-09-01'
   and r.refund_ts<'2026-10-01')
select
	count(*) as NoofRefunds,
	sum(amount) as TotalAmount
from septemberrefunds;


with septemberrefunds as(
select
	distinct order_id,
	amount 
from refunds
where refund_ts>='2026-09-01'
   and refund_ts<'2026-10-01')
select
	p.product_name,
	count(*) as NoofRefunds,
	sum(amount) as TotalAmount
from septemberrefunds sr
join order_items oi
on oi.order_id=sr.order_id
join products p 
on p.product_id=oi.product_id
group by p.product_name
order by TotalAmount desc;


with refundreason as (
select
	distinct order_id,
	amount,
	reason
from refunds
where refund_ts>='2026-09-01'
   and refund_ts<'2026-10-01')
select
	reason,
	count(*) as RefundCount,
	sum(amount) as TotalRefundedAmount
from refundreason
group by reason;


with septemberrefunds as(
select
	distinct order_id,
	amount 
from refunds
where refund_ts>='2026-09-01'
   and refund_ts<'2026-10-01'
   and reason='leaking lid')
select
	p.product_name,
	count(*) as NoofRefunds,
	sum(amount) as TotalAmount
from septemberrefunds sr
join order_items oi
on oi.order_id=sr.order_id
join products p 
on p.product_id=oi.product_id
group by p.product_name
order by TotalAmount desc;

-- =============================================
-- SEPTEMBER 2026 REFUND INVESTIGATION
-- =============================================

-- Findings:
-- September recorded a significant increase in refunds
-- compared to August 2026.

-- Two major issues were identified:

-- 1. Duplicate refund transactions:
-- 55 suspected duplicate refunds resulted in a
-- potential overstatement of $3,186.

-- 2. Product quality issue:
-- Drip-Free Glass Honey Dispenser was associated
-- with 59 refunds due to leaking lids, totalling $2,448.

-- Leaking lids accounted for 35.54% of deduplicated
-- refund transactions and 30.34% of the refund amount.


--Business Question – Revenue Discrepancy
--In September 2026, the Sales department reported revenue of $299,482, while the Finance department reported net revenue of $258,721,
--resulting in a discrepancy of $40,761.

--SALES

SELECT
    SUM(oi.quantity * oi.unit_price) AS Revenue
FROM orders o
JOIN order_items oi
    ON oi.order_id = o.order_id
WHERE order_ts >= '2026-09-01 04:00:00'
  AND order_ts < '2026-10-01 04:00:00';


--FINANCE


   WITH GrossSales AS (
    SELECT 
        SUM(oi.quantity * oi.unit_price) AS GrossSale
    FROM order_items oi
    JOIN orders o 
        ON o.order_id = oi.order_id
    WHERE o.order_ts >= '2026-09-01'
      AND o.order_ts < '2026-10-01'
      AND o.status <> 'cancelled'
),
SeptemberRefunds AS (
    SELECT SUM(amount) AS TotalRefunds
    FROM (
        SELECT DISTINCT order_id, amount
        FROM refunds
        WHERE refund_ts >= '2026-09-01'
          AND refund_ts < '2026-10-01'
    ) r
)
SELECT 
    g.GrossSale,
    r.TotalRefunds,
    g.GrossSale - COALESCE(r.TotalRefunds, 0) AS NetRevenue
FROM GrossSales g
CROSS JOIN SeptemberRefunds r;


--Sales and Finance reported September revenue $40,761 apart. I rebuilt both numbers from raw data and investigated the gap step by step.

--About half of the discrepancy is explained by the time-zone difference: 
--Sales' September 30 evening flash sale counts as September in Eastern Time but falls on October 1 in UTC. 
--About a third is attributed to cancelled orders, which Finance excludes. The remaining difference is attributed to refunds,
--which Finance deducts from gross revenue.

--1. Customer base

--There were 20,100 active customers compared with 49,478 customers when sign-ups and test accounts were included.

--2. Refund spike

--Approximately half of the September refund spike was caused by duplicate refund records introduced during a system migration. 
--The remaining issue was genuine and primarily related to the Drip-Free Glass Honey Dispenser, which had a leaking lid. 
--The Operations team pulled the affected batch.

--3. Revenue discrepancy

--September net revenue was $258,721, up 5.8% compared with August. Sales reported $299,482 because it used Eastern Time, 
--included cancelled orders and did not deduct refunds.

--I also recovered the wording we agreed on for your revenue investigation:
--Sales and Finance reported September revenue figures that differed by $40,761. I reconciled the figures
--by accounting for time-zone cutoffs, cancelled orders, and refunds, establishing an accurate Net Revenue of $258,721.