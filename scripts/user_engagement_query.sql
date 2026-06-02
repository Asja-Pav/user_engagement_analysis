/*******************************************************************************
Project: User Accounts & Email Engagement Analysis
Description: Aggregates e-commerce data (account creations & email engagement) 
             by market, status, and date. Filters for Top 10 countries using 
             DENSE_RANK and QUALIFY.
Target BI: Looker Studio Dashboard
Dialect: Google BigQuery SQL
*******************************************************************************/

WITH
  -- Collect account-level dimensions and registration date.
  -- Used later to calculate both account and email metrics.
  accounts_info AS (
    SELECT
      s.date AS registration_date,
      sp.country,
      ac.send_interval,
      ac.is_verified,
      ac.is_unsubscribed,
      ac.id AS account_id
    FROM `DA.account` ac
    JOIN `DA.account_session` acs
      ON ac.id = acs.account_id
    JOIN `DA.session` s
      ON acs.ga_session_id = s.ga_session_id
    JOIN `DA.session_params` sp
      ON acs.ga_session_id = sp.ga_session_id
  ),
  -- Aggregate number of created accounts by
  -- registration date and account attributes.
  account_metric AS (
    SELECT
      registration_date,
      country,
      send_interval,
      is_verified,
      is_unsubscribed,
      COUNT(DISTINCT account_id) AS account_cnt
    FROM accounts_info
    GROUP BY
      registration_date,
      country,
      send_interval,
      is_verified,
      is_unsubscribed
  ),
  -- Calculate email activity metrics (sent, opened, visited).
  -- Email send date is derived from registration_date + sent_date offset.
  -- Metrics are aggregated using the same dimensions as account metrics.
  emails_metrics AS (
    SELECT
      DATE_ADD(registration_date, INTERVAL sent_date DAY) AS new_sent_date,
      country,
      send_interval,
      is_verified,
      is_unsubscribed,
      COUNT(DISTINCT ems.id_message) AS sent_msg,
      COUNT(DISTINCT emo.id_message) AS open_msg,
      COUNT(DISTINCT emv.id_message) AS visit_msg
    FROM
      `DA.email_sent` ems
    JOIN accounts_info aci
      ON ems.id_account = aci.account_id
    LEFT JOIN `DA.email_open` emo
      ON ems.id_message = emo.id_message
    LEFT JOIN `DA.email_visit` emv
      ON emo.id_message = emv.id_message
    GROUP BY
      DATE_ADD(registration_date, INTERVAL sent_date DAY),
      country,
      send_interval,
      is_verified,
      is_unsubscribed
  ),
  -- Merge account and email metrics into one structure
  -- to allow final aggregation across shared dimensions.
  metrics_union AS (
    SELECT
      registration_date AS `date`,


      country,
      send_interval,
      is_verified,
      is_unsubscribed,


      account_cnt,


      0 AS sent_msg,
      0 AS open_msg,
      0 AS visit_msg
    FROM account_metric am


    UNION ALL


    SELECT
      new_sent_date,


      country,
      send_interval,
      is_verified,
      is_unsubscribed,


      0 AS account_cnt,


      sent_msg,
      open_msg,
      visit_msg
    FROM emails_metrics
  ),
  -- Final aggregation of metrics after UNION
  -- to obtain complete metrics for each dimension combination.
  grouped_metrics AS (
    SELECT
      m_un.date,
      country,
      send_interval,
      is_verified,
      is_unsubscribed,
      SUM(account_cnt) AS account_cnt,
      SUM(sent_msg) AS sent_msg,
      SUM(open_msg) AS open_msg,
      SUM(visit_msg) AS visit_msg
    FROM metrics_union m_un
    GROUP BY
      m_un.date,
      country,
      send_interval,
      is_verified,
      is_unsubscribed
  ),
  -- Calculate total metrics by country
  -- used later for ranking countries.
  country_stat AS (
    SELECT
      country,
      SUM(account_cnt) AS total_country_account_cnt,
      SUM(sent_msg) AS total_country_sent_cnt
    FROM grouped_metrics m
    GROUP BY country
  ),
  -- Rank countries by total accounts and total emails sent.
  -- Only top 10 countries by either metric are kept.
  country_rank AS (
    SELECT
      country,
      total_country_account_cnt,
      total_country_sent_cnt,
      DENSE_RANK()
        OVER (ORDER BY total_country_account_cnt DESC)
        AS rank_total_country_account_cnt,
      DENSE_RANK()
        OVER (ORDER BY total_country_sent_cnt DESC)
        AS rank_total_country_sent_cnt
    FROM country_stat
    QUALIFY
      rank_total_country_account_cnt <= 10 OR rank_total_country_sent_cnt <= 10
  )
-- Join ranked country statistics to the detailed metrics.
SELECT
  m.date,
  m.country,
  m.send_interval,
  m.is_verified,
  m.is_unsubscribed,


  m.account_cnt,


  m.sent_msg,
  m.open_msg,
  m.visit_msg,


  cr.total_country_account_cnt,
  cr.total_country_sent_cnt,


  cr.rank_total_country_account_cnt,
  cr.rank_total_country_sent_cnt
 
FROM grouped_metrics m
JOIN country_rank cr
  ON m.country = cr.country
