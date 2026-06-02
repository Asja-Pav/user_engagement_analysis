# User Accounts & Email Engagement Analysis

## Project Overview
A data analytics and visualization project utilizing an optimized BigQuery SQL script and an interactive Looker Studio dashboard to aggregate, track, and compare international user engagement, account creation, and email activity.

**[View Live Interactive Dashboard](https://datastudio.google.com/reporting/fe5d76c3-737d-4964-8676-005760cb2d61)** 

---

## Dashboard Interface & Interactivity

The visual layout prioritizes analytical clarity, using a unified, professional color palette to optimize data scannability. To demonstrate the dashboard's interactive filtering capabilities, the previews below showcase two distinct states:

### 1. Default State: Global Market Overview
When the report is opened, it displays aggregated macro-metrics across all active regions, processing over 21,300 accounts and 255 million sent messages to provide an executive summary of overall platform performance.

![Global Performance Overview](screenshots/01_global_dashboard.png)

### 2. Interactive State: Local Market Drill-Down (Example: France)
The geo-spatial map acts as a live dashboard-wide filter. Clicking on a specific region (such as France) instantly triggers a full-page recalculation, allowing regional managers to isolate local KPIs (5th in account rank, 6th in email volume) and evaluate hyper-local weekly trends.

![Filtered Performance - France](screenshots/02_filtered_dashboard.png)

---

## SQL Architecture & Data Transformation

The data transformation layers are built within Google BigQuery (`scripts/user_engagement_query.sql`), focusing on query performance, data integrity, and cloud cost optimization.

### Technical Query Architecture

#### 1. Decoupled Aggregations for Granularity Control
To process high-volume, recurring marketing events alongside unique user attributes without causing data multiplication, the query isolates independent tracking streams into parallel **Common Table Expressions (CTEs)**. Registrations (`account_metric`) and the multi-stage email marketing funnel (`emails_metrics`) are aggregated separately at the exact same granularity (`date + country + status`). This ensures absolute metric integrity before any tables are consolidated.

#### 2. Clean Timeline Alignment via Zero-Filled Unions
To safely merge distinct funnel stages with different time-series logic, such as aligning registration dates with varying email interaction offsets, the query implements a **Zero-Filled Union Pattern** (`UNION ALL`) using explicit numerical placeholders (`0 AS sent_msg`, etc.). This aligns disparate tracking streams without expanding table widths, while a final `SUM()` aggregation compresses the rows into a lean star-schema structure optimized for BI tools.

#### 3. Database Cost & Rendering Optimization
To maximize dashboard responsiveness and minimize Google Cloud scanning costs, the pipeline filters heavy data directly inside the cloud warehouse rather than on the UI side. This is achieved by pairing analytical window functions (`DENSE_RANK() OVER (...)`) with BigQuery's `QUALIFY` clause, which dynamically restricts the final output rows strictly to the Top 10 core markets.

---

## Business Logic & Actionable Insights

Looker Studio dashboard converts metrics into operational decisions. Globally, high volume smooths out acquisition trends, but filtering down to France (5th market with 553 accounts) uncovers daily volatility between 0 and 18 registrations. This local breakdown allows regional managers to schedule marketing campaigns strictly on peak-conversion days. 

Additionally, the marketing funnel chart shows a massive volume drop across 255 million sent messages, proving that the gap between delivery and site visits requires optimized email subject lines via A/B testing rather than expanding the mailing list budget. Finally, the daily registration chart acts as a system health check: the sudden drop to near-zero sign-ups immediately after January 30, 2021, flags a critical operational issue, such as a broken web form or tracking pipeline, allowing engineering teams to instantly locate and fix the technical bug.
