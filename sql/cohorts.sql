-- Group by the UTC Monday of assignment, so retries and refunds stay in the
-- customer's original cohort. Counts can be summed before computing rates.
-- Run funnel.sql first to create checkout_facts.
CREATE VIEW weekly_cohorts AS
SELECT DATE_TRUNC('week', assigned_at AT TIME ZONE 'UTC')::date AS cohort_week,
       variant, customer_segment, merchant_segment,
       COUNT(*) AS customers, SUM(submitted) AS submitted, SUM(converted) AS converted,
       SUM(auth_failed) AS auth_failed, SUM(retried) AS retried, SUM(refunded) AS refunds,
       SUM(1-converted) AS abandoned
FROM checkout_facts
GROUP BY 1,2,3,4;
