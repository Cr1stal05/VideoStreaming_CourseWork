-- =====================================================
-- VIDEO STREAMING PLATFORM
-- FILE: 03_dwh.sql
-- DATABASE: video_streaming_dwh
-- PostgreSQL 18
-- =====================================================

-- Подключиться к video_streaming_dwh
-- \c video_streaming_dwh

-- =====================================================
-- DIM_DATE
-- =====================================================
-- =====================================================
-- DROP TABLES
-- =====================================================

DROP TABLE IF EXISTS fact_subscriptions CASCADE;
DROP TABLE IF EXISTS fact_views CASCADE;

DROP TABLE IF EXISTS bridge_user_device CASCADE;

DROP TABLE IF EXISTS dim_user CASCADE;
DROP TABLE IF EXISTS dim_video CASCADE;
DROP TABLE IF EXISTS dim_category CASCADE;
DROP TABLE IF EXISTS dim_device CASCADE;
DROP TABLE IF EXISTS dim_subscription_plan CASCADE;
DROP TABLE IF EXISTS dim_date CASCADE;

CREATE TABLE dim_date (
    date_id SERIAL PRIMARY KEY,

    full_date DATE NOT NULL UNIQUE,

    day INTEGER NOT NULL,
    month INTEGER NOT NULL,
    month_name VARCHAR(20) NOT NULL,
    quarter INTEGER NOT NULL,
    year INTEGER NOT NULL
);

-- =====================================================
-- DIM_CATEGORY
-- =====================================================

CREATE TABLE dim_category (
    category_key SERIAL PRIMARY KEY,

    category_id INTEGER NOT NULL UNIQUE,
    category_name VARCHAR(100) NOT NULL
);

-- =====================================================
-- DIM_VIDEO
-- =====================================================

CREATE TABLE dim_video (
    video_key SERIAL PRIMARY KEY,

    video_id INTEGER NOT NULL UNIQUE,

    title VARCHAR(255) NOT NULL,
    creator_name VARCHAR(255) NOT NULL,

    duration_minutes INTEGER NOT NULL,

    category_key INTEGER NOT NULL,

    CONSTRAINT fk_dim_video_category
        FOREIGN KEY (category_key)
        REFERENCES dim_category(category_key)
);

-- =====================================================
-- DIM_SUBSCRIPTION_PLAN
-- =====================================================

CREATE TABLE dim_subscription_plan (
    plan_key SERIAL PRIMARY KEY,

    plan_id INTEGER NOT NULL UNIQUE,

    plan_name VARCHAR(50) NOT NULL,
    price NUMERIC(10,2) NOT NULL,
    max_quality VARCHAR(20) NOT NULL
);

-- =====================================================
-- DIM_DEVICE
-- =====================================================

CREATE TABLE dim_device (
    device_key SERIAL PRIMARY KEY,

    device_id INTEGER NOT NULL UNIQUE,

    device_name VARCHAR(100) NOT NULL
);

-- =====================================================
-- DIM_USER (SCD TYPE 2)
-- =====================================================

CREATE TABLE dim_user (
    user_key SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,

    username VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,

    country VARCHAR(100) NOT NULL,

    start_date DATE NOT NULL,
    end_date DATE,

    is_current BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE INDEX idx_dim_user_user_id
ON dim_user(user_id);

CREATE INDEX idx_dim_user_current
ON dim_user(is_current);

-- =====================================================
-- BRIDGE TABLE
-- USER <-> DEVICE
-- =====================================================

CREATE TABLE bridge_user_device (
    user_key INTEGER NOT NULL,
    device_key INTEGER NOT NULL,

    PRIMARY KEY (
        user_key,
        device_key
    ),

    CONSTRAINT fk_bridge_user
        FOREIGN KEY (user_key)
        REFERENCES dim_user(user_key),

    CONSTRAINT fk_bridge_device
        FOREIGN KEY (device_key)
        REFERENCES dim_device(device_key)
);

-- =====================================================
-- FACT_VIEWS
-- =====================================================

CREATE TABLE fact_views (

    fact_view_id BIGSERIAL PRIMARY KEY,

    date_id INTEGER NOT NULL,
    user_key INTEGER NOT NULL,
    video_key INTEGER NOT NULL,

    view_count INTEGER NOT NULL,
    total_watch_minutes INTEGER NOT NULL,

    CONSTRAINT fk_fact_views_date
        FOREIGN KEY (date_id)
        REFERENCES dim_date(date_id),

    CONSTRAINT fk_fact_views_user
        FOREIGN KEY (user_key)
        REFERENCES dim_user(user_key),

    CONSTRAINT fk_fact_views_video
        FOREIGN KEY (video_key)
        REFERENCES dim_video(video_key)
);

CREATE UNIQUE INDEX uq_fact_views
ON fact_views (
    date_id,
    user_key,
    video_key
);

-- =====================================================
-- FACT_SUBSCRIPTIONS
-- =====================================================

CREATE TABLE fact_subscriptions (

    fact_subscription_id BIGSERIAL PRIMARY KEY,

    date_id INTEGER NOT NULL,
    user_key INTEGER NOT NULL,
    plan_key INTEGER NOT NULL,

    subscription_count INTEGER NOT NULL,
    revenue NUMERIC(12,2) NOT NULL,

    CONSTRAINT fk_fact_sub_date
        FOREIGN KEY (date_id)
        REFERENCES dim_date(date_id),

    CONSTRAINT fk_fact_sub_user
        FOREIGN KEY (user_key)
        REFERENCES dim_user(user_key),

    CONSTRAINT fk_fact_sub_plan
        FOREIGN KEY (plan_key)
        REFERENCES dim_subscription_plan(plan_key)
);

CREATE UNIQUE INDEX uq_fact_subscriptions
ON fact_subscriptions (
    date_id,
    user_key,
    plan_key
);

-- =====================================================
-- PERFORMANCE INDEXES
-- =====================================================

CREATE INDEX idx_fact_views_date
ON fact_views(date_id);

CREATE INDEX idx_fact_views_video
ON fact_views(video_key);

CREATE INDEX idx_fact_views_user
ON fact_views(user_key);

CREATE INDEX idx_fact_subscriptions_date
ON fact_subscriptions(date_id);

CREATE INDEX idx_fact_subscriptions_plan
ON fact_subscriptions(plan_key);

CREATE INDEX idx_fact_subscriptions_user
ON fact_subscriptions(user_key);

-- =====================================================
-- CHECK TABLES
-- =====================================================

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;


----------------------------------------------------------------------------

-- =====================================================
-- VIDEO STREAMING PLATFORM
-- FILE: 04_etl.sql
-- ETL: OLTP -> DWH
-- PostgreSQL 18
-- =====================================================

-- Выполнять в БД:
-- video_streaming_dwh

-- =====================================================
-- FDW CONNECTION
-- =====================================================

CREATE EXTENSION IF NOT EXISTS postgres_fdw;

DROP SERVER IF EXISTS oltp_server CASCADE;

CREATE SERVER oltp_server
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (
host 'localhost',
dbname 'video_streaming_oltp',
port '5432'
);

CREATE USER MAPPING
FOR CURRENT_USER
SERVER oltp_server
OPTIONS (
user 'postgres',
password '0515'
);

DROP SCHEMA IF EXISTS oltp CASCADE;

CREATE SCHEMA oltp;

IMPORT FOREIGN SCHEMA public
FROM SERVER oltp_server
INTO oltp;

-- =====================================================
-- DIM_DATE
-- =====================================================

INSERT INTO dim_date (
full_date,
day,
month,
month_name,
quarter,
year
)
SELECT DISTINCT
DATE(view_date),
EXTRACT(DAY FROM view_date),
EXTRACT(MONTH FROM view_date),
TO_CHAR(view_date,'Month'),
EXTRACT(QUARTER FROM view_date),
EXTRACT(YEAR FROM view_date)
FROM oltp.video_views
ON CONFLICT(full_date)
DO NOTHING;

INSERT INTO dim_date (
full_date,
day,
month,
month_name,
quarter,
year
)
SELECT DISTINCT
start_date,
EXTRACT(DAY FROM start_date),
EXTRACT(MONTH FROM start_date),
TO_CHAR(start_date,'Month'),
EXTRACT(QUARTER FROM start_date),
EXTRACT(YEAR FROM start_date)
FROM oltp.user_subscriptions
ON CONFLICT(full_date)
DO NOTHING;

-- =====================================================
-- DIM_CATEGORY
-- =====================================================

INSERT INTO dim_category (
category_id,
category_name
)
SELECT
category_id,
category_name
FROM oltp.categories
ON CONFLICT(category_id)
DO NOTHING;

-- =====================================================
-- DIM_VIDEO
-- =====================================================

INSERT INTO dim_video (
video_id,
title,
creator_name,
duration_minutes,
category_key
)
SELECT
v.video_id,
v.title,
v.creator_name,
v.duration_minutes,
dc.category_key
FROM oltp.videos v
JOIN dim_category dc
ON dc.category_id = v.category_id
ON CONFLICT(video_id)
DO NOTHING;

-- =====================================================
-- DIM_SUBSCRIPTION_PLAN
-- =====================================================

INSERT INTO dim_subscription_plan (
plan_id,
plan_name,
price,
max_quality
)
SELECT
plan_id,
plan_name,
price,
max_quality
FROM oltp.subscription_plans
ON CONFLICT(plan_id)
DO NOTHING;

-- =====================================================
-- DIM_DEVICE
-- =====================================================

INSERT INTO dim_device (
device_id,
device_name
)
SELECT
device_id,
device_name
FROM oltp.devices
ON CONFLICT(device_id)
DO NOTHING;

-- =====================================================
-- SCD TYPE 2
-- DIM_USER
-- =====================================================

INSERT INTO dim_user (
user_id,
username,
email,
country,
start_date,
end_date,
is_current
)
SELECT
user_id,
username,
email,
country,
CURRENT_DATE,
NULL,
TRUE
FROM oltp.users u
WHERE NOT EXISTS (
SELECT 1
FROM dim_user du
WHERE du.user_id = u.user_id
);

UPDATE dim_user du
SET
end_date = CURRENT_DATE,
is_current = FALSE
FROM oltp.users u
WHERE du.user_id = u.user_id
AND du.is_current = TRUE
AND du.country <> u.country;

INSERT INTO dim_user (
user_id,
username,
email,
country,
start_date,
end_date,
is_current
)
SELECT
u.user_id,
u.username,
u.email,
u.country,
CURRENT_DATE,
NULL,
TRUE
FROM oltp.users u
WHERE NOT EXISTS (
SELECT 1
FROM dim_user du
WHERE du.user_id = u.user_id
AND du.country = u.country
AND du.is_current = TRUE
);

-- =====================================================
-- BRIDGE USER DEVICE
-- =====================================================

INSERT INTO bridge_user_device (
user_key,
device_key
)
SELECT DISTINCT
du.user_key,
dd.device_key
FROM oltp.user_devices ud
JOIN dim_user du
ON du.user_id = ud.user_id
AND du.is_current = TRUE
JOIN dim_device dd
ON dd.device_id = ud.device_id
ON CONFLICT(user_key, device_key)
DO NOTHING;

-- =====================================================
-- FACT_VIEWS
-- =====================================================

INSERT INTO fact_views (
date_id,
user_key,
video_key,
view_count,
total_watch_minutes
)
SELECT
dd.date_id,
du.user_key,
dv.video_key,


COUNT(vv.view_id),
SUM(vv.watch_time_minutes)


FROM oltp.video_views vv

JOIN dim_date dd
ON DATE(vv.view_date) = dd.full_date

JOIN dim_user du
ON du.user_id = vv.user_id
AND du.is_current = TRUE

JOIN dim_video dv
ON dv.video_id = vv.video_id

GROUP BY
dd.date_id,
du.user_key,
dv.video_key

ON CONFLICT (
date_id,
user_key,
video_key
)
DO NOTHING;

-- =====================================================
-- FACT_SUBSCRIPTIONS
-- =====================================================

INSERT INTO fact_subscriptions (
date_id,
user_key,
plan_key,
subscription_count,
revenue
)
SELECT
dd.date_id,
du.user_key,
dsp.plan_key,


COUNT(us.subscription_id),

SUM(dsp.price)


FROM oltp.user_subscriptions us

JOIN dim_date dd
ON us.start_date = dd.full_date

JOIN dim_user du
ON du.user_id = us.user_id
AND du.is_current = TRUE

JOIN dim_subscription_plan dsp
ON dsp.plan_id = us.plan_id

WHERE us.status = 'Active'

GROUP BY
dd.date_id,
du.user_key,
dsp.plan_key

ON CONFLICT (
date_id,
user_key,
plan_key
)
DO NOTHING;

-- =====================================================
-- VALIDATION
-- =====================================================

SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL
SELECT 'dim_category', COUNT(*) FROM dim_category
UNION ALL
SELECT 'dim_video', COUNT(*) FROM dim_video
UNION ALL
SELECT 'dim_subscription_plan', COUNT(*) FROM dim_subscription_plan
UNION ALL
SELECT 'dim_device', COUNT(*) FROM dim_device
UNION ALL
SELECT 'dim_user', COUNT(*) FROM dim_user
UNION ALL
SELECT 'bridge_user_device', COUNT(*) FROM bridge_user_device
UNION ALL
SELECT 'fact_views', COUNT(*) FROM fact_views
UNION ALL
SELECT 'fact_subscriptions', COUNT(*) FROM fact_subscriptions;

-- =====================================================
-- TEST QUERY 1
-- =====================================================

SELECT
d.full_date,
u.username,
v.title,
fv.view_count,
fv.total_watch_minutes
FROM fact_views fv
JOIN dim_date d
ON d.date_id = fv.date_id
JOIN dim_user u
ON u.user_key = fv.user_key
JOIN dim_video v
ON v.video_key = fv.video_key;

-- =====================================================
-- TEST QUERY 2
-- =====================================================

SELECT
p.plan_name,
SUM(f.revenue) AS total_revenue
FROM fact_subscriptions f
JOIN dim_subscription_plan p
ON p.plan_key = f.plan_key
GROUP BY p.plan_name
ORDER BY total_revenue DESC;

---------------------------------------------------------------------------

--1
SELECT
    c.category_name,
    SUM(f.total_watch_minutes) AS watch_minutes
FROM fact_views f
JOIN dim_video v
    ON f.video_key = v.video_key
JOIN dim_category c
    ON v.category_key = c.category_key
GROUP BY c.category_name;

--2
SELECT
    p.plan_name,
    SUM(f.revenue) AS revenue
FROM fact_subscriptions f
JOIN dim_subscription_plan p
    ON f.plan_key = p.plan_key
GROUP BY p.plan_name;

--3
SELECT
    u.country,
    SUM(f.view_count) AS views
FROM fact_views f
JOIN dim_user u
    ON f.user_key = u.user_key
GROUP BY u.country;