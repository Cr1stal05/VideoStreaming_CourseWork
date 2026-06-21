-- =====================================================
-- VIDEO STREAMING PLATFORM
-- OLTP DATABASE
-- FILE: 01_oltp.sql
-- PostgreSQL 18
-- =====================================================


-- Подключиться к БД video_streaming_oltp
-- \c video_streaming_oltp

-- =====================================================
-- USERS
-- =====================================================

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    country VARCHAR(100) NOT NULL,
    registration_date DATE NOT NULL
);

-- =====================================================
-- SUBSCRIPTION PLANS
-- =====================================================

CREATE TABLE subscription_plans (
    plan_id SERIAL PRIMARY KEY,
    plan_name VARCHAR(50) NOT NULL UNIQUE,
    price NUMERIC(10,2) NOT NULL,
    max_quality VARCHAR(20) NOT NULL
);

-- =====================================================
-- USER SUBSCRIPTIONS
-- =====================================================

CREATE TABLE user_subscriptions (
    subscription_id SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,

    start_date DATE NOT NULL,
    end_date DATE,

    status VARCHAR(20) NOT NULL,

    CONSTRAINT fk_subscription_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_subscription_plan
        FOREIGN KEY (plan_id)
        REFERENCES subscription_plans(plan_id)
);

-- =====================================================
-- CATEGORIES
-- =====================================================

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
);

-- =====================================================
-- VIDEOS
-- =====================================================

CREATE TABLE videos (
    video_id SERIAL PRIMARY KEY,

    category_id INTEGER NOT NULL,

    title VARCHAR(255) NOT NULL,
    description TEXT,
    duration_minutes INTEGER NOT NULL,
    creator_name VARCHAR(255) NOT NULL,
    upload_date DATE NOT NULL,

    CONSTRAINT fk_video_category
        FOREIGN KEY (category_id)
        REFERENCES categories(category_id)
);

-- =====================================================
-- VIDEO VIEWS
-- =====================================================

CREATE TABLE video_views (
    view_id SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,
    video_id INTEGER NOT NULL,

    watch_time_minutes INTEGER NOT NULL,
    view_date TIMESTAMP NOT NULL,

    CONSTRAINT fk_view_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_view_video
        FOREIGN KEY (video_id)
        REFERENCES videos(video_id)
);

-- =====================================================
-- RATINGS
-- =====================================================

CREATE TABLE ratings (
    rating_id SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,
    video_id INTEGER NOT NULL,

    rating INTEGER NOT NULL,

    rating_date DATE NOT NULL,

    CONSTRAINT chk_rating
        CHECK (rating BETWEEN 1 AND 5),

    CONSTRAINT fk_rating_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_rating_video
        FOREIGN KEY (video_id)
        REFERENCES videos(video_id)
);

-- =====================================================
-- COMMENTS
-- =====================================================

CREATE TABLE comments (
    comment_id SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,
    video_id INTEGER NOT NULL,

    comment_text TEXT NOT NULL,
    comment_date TIMESTAMP NOT NULL,

    CONSTRAINT fk_comment_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_comment_video
        FOREIGN KEY (video_id)
        REFERENCES videos(video_id)
);

-- =====================================================
-- PLAYLISTS
-- =====================================================

CREATE TABLE playlists (
    playlist_id SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,

    playlist_name VARCHAR(255) NOT NULL,
    created_date DATE NOT NULL,

    CONSTRAINT fk_playlist_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
);

-- =====================================================
-- PLAYLIST VIDEOS
-- =====================================================

CREATE TABLE playlist_videos (
    playlist_video_id SERIAL PRIMARY KEY,

    playlist_id INTEGER NOT NULL,
    video_id INTEGER NOT NULL,

    added_date DATE NOT NULL,

    CONSTRAINT fk_playlistvideo_playlist
        FOREIGN KEY (playlist_id)
        REFERENCES playlists(playlist_id),

    CONSTRAINT fk_playlistvideo_video
        FOREIGN KEY (video_id)
        REFERENCES videos(video_id)
);

-- =====================================================
-- DEVICES
-- =====================================================

CREATE TABLE devices (
    device_id SERIAL PRIMARY KEY,
    device_name VARCHAR(100) NOT NULL UNIQUE
);

-- =====================================================
-- USER DEVICES
-- =====================================================

CREATE TABLE user_devices (
    user_device_id SERIAL PRIMARY KEY,

    user_id INTEGER NOT NULL,
    device_id INTEGER NOT NULL,

    last_used TIMESTAMP NOT NULL,

    CONSTRAINT fk_userdevice_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    CONSTRAINT fk_userdevice_device
        FOREIGN KEY (device_id)
        REFERENCES devices(device_id)
);

-- =====================================================
-- INDEXES
-- =====================================================

CREATE INDEX idx_video_views_user
ON video_views(user_id);

CREATE INDEX idx_video_views_video
ON video_views(video_id);

CREATE INDEX idx_video_views_date
ON video_views(view_date);

CREATE INDEX idx_ratings_video
ON ratings(video_id);

CREATE INDEX idx_comments_video
ON comments(video_id);

CREATE INDEX idx_user_subscriptions_user
ON user_subscriptions(user_id);

CREATE INDEX idx_user_subscriptions_plan
ON user_subscriptions(plan_id);

-- =====================================================
-- CHECK
-- =====================================================

SELECT tablename
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;


--------------------------------------

-- =====================================================
-- VIDEO STREAMING PLATFORM
-- FILE: 02_load_csv.sql
-- LOAD CSV DATA TO OLTP
-- PostgreSQL 18
-- =====================================================

-- =====================================================
-- STAGING TABLES
-- =====================================================

DROP TABLE IF EXISTS stg_users CASCADE;
CREATE TABLE stg_users (
    username VARCHAR(100),
    email VARCHAR(255),
    country VARCHAR(100),
    registration_date DATE
);

DROP TABLE IF EXISTS stg_subscription_plans CASCADE;
CREATE TABLE stg_subscription_plans (
    plan_name VARCHAR(50),
    price NUMERIC(10,2),
    max_quality VARCHAR(20)
);

DROP TABLE IF EXISTS stg_user_subscriptions CASCADE;
CREATE TABLE stg_user_subscriptions (
    email VARCHAR(255),
    plan_name VARCHAR(50),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20)
);

DROP TABLE IF EXISTS stg_categories CASCADE;
CREATE TABLE stg_categories (
    category_name VARCHAR(100)
);

DROP TABLE IF EXISTS stg_videos CASCADE;
CREATE TABLE stg_videos (
    title VARCHAR(255),
    description TEXT,
    duration_minutes INTEGER,
    creator_name VARCHAR(255),
    upload_date DATE,
    category_name VARCHAR(100)
);

DROP TABLE IF EXISTS stg_video_views CASCADE;
CREATE TABLE stg_video_views (
    email VARCHAR(255),
    title VARCHAR(255),
    watch_time_minutes INTEGER,
    view_date TIMESTAMP
);

DROP TABLE IF EXISTS stg_ratings CASCADE;
CREATE TABLE stg_ratings (
    email VARCHAR(255),
    title VARCHAR(255),
    rating INTEGER,
    rating_date DATE
);

DROP TABLE IF EXISTS stg_comments CASCADE;
CREATE TABLE stg_comments (
    email VARCHAR(255),
    title VARCHAR(255),
    comment_text TEXT,
    comment_date TIMESTAMP
);

DROP TABLE IF EXISTS stg_playlists CASCADE;
CREATE TABLE stg_playlists (
    email VARCHAR(255),
    playlist_name VARCHAR(255),
    created_date DATE
);

DROP TABLE IF EXISTS stg_playlist_videos CASCADE;
CREATE TABLE stg_playlist_videos (
    playlist_name VARCHAR(255),
    title VARCHAR(255),
    added_date DATE
);

DROP TABLE IF EXISTS stg_devices CASCADE;
CREATE TABLE stg_devices (
    device_name VARCHAR(100)
);

DROP TABLE IF EXISTS stg_user_devices CASCADE;
CREATE TABLE stg_user_devices (
    email VARCHAR(255),
    device_name VARCHAR(100),
    last_used TIMESTAMP
);

-- =====================================================
-- LOAD CSV FILES
-- =====================================================

COPY stg_users
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\users.csv'
DELIMITER ','
CSV HEADER;

COPY stg_subscription_plans
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\subscription_plans.csv'
DELIMITER ','
CSV HEADER;

COPY stg_user_subscriptions
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\user_subscriptions.csv'
DELIMITER ','
CSV HEADER;

COPY stg_categories
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\categories.csv'
DELIMITER ','
CSV HEADER;

COPY stg_videos
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\videos.csv'
DELIMITER ','
CSV HEADER;

COPY stg_video_views
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\video_views.csv'
DELIMITER ','
CSV HEADER;

COPY stg_ratings
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\ratings.csv'
DELIMITER ','
CSV HEADER;

COPY stg_comments
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\comments.csv'
DELIMITER ','
CSV HEADER;

COPY stg_playlists
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\playlists.csv'
DELIMITER ','
CSV HEADER;

COPY stg_playlist_videos
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\playlist_videos.csv'
DELIMITER ','
CSV HEADER;

COPY stg_devices
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\devices.csv'
DELIMITER ','
CSV HEADER;

COPY stg_user_devices
FROM 'D:\study\SQL\VideoStreaming_CourseWork\CSV\user_devices.csv'
DELIMITER ','
CSV HEADER;

-- =====================================================
-- USERS
-- =====================================================

INSERT INTO users (
    username,
    email,
    country,
    registration_date
)
SELECT
    username,
    email,
    country,
    registration_date
FROM stg_users
ON CONFLICT (email)
DO NOTHING;

-- =====================================================
-- SUBSCRIPTION PLANS
-- =====================================================

INSERT INTO subscription_plans (
    plan_name,
    price,
    max_quality
)
SELECT
    plan_name,
    price,
    max_quality
FROM stg_subscription_plans
ON CONFLICT (plan_name)
DO NOTHING;

-- =====================================================
-- CATEGORIES
-- =====================================================

INSERT INTO categories (
    category_name
)
SELECT
    category_name
FROM stg_categories
ON CONFLICT (category_name)
DO NOTHING;

-- =====================================================
-- DEVICES
-- =====================================================

INSERT INTO devices (
    device_name
)
SELECT
    device_name
FROM stg_devices
ON CONFLICT (device_name)
DO NOTHING;

-- =====================================================
-- VIDEOS
-- =====================================================

INSERT INTO videos (
    category_id,
    title,
    description,
    duration_minutes,
    creator_name,
    upload_date
)
SELECT
    c.category_id,
    v.title,
    v.description,
    v.duration_minutes,
    v.creator_name,
    v.upload_date
FROM stg_videos v
JOIN categories c
    ON c.category_name = v.category_name;

-- =====================================================
-- USER SUBSCRIPTIONS
-- =====================================================

INSERT INTO user_subscriptions (
    user_id,
    plan_id,
    start_date,
    end_date,
    status
)
SELECT
    u.user_id,
    sp.plan_id,
    us.start_date,
    us.end_date,
    us.status
FROM stg_user_subscriptions us
JOIN users u
    ON u.email = us.email
JOIN subscription_plans sp
    ON sp.plan_name = us.plan_name;

-- =====================================================
-- VIDEO VIEWS
-- =====================================================

INSERT INTO video_views (
    user_id,
    video_id,
    watch_time_minutes,
    view_date
)
SELECT
    u.user_id,
    v.video_id,
    vv.watch_time_minutes,
    vv.view_date
FROM stg_video_views vv
JOIN users u
    ON u.email = vv.email
JOIN videos v
    ON v.title = vv.title;

-- =====================================================
-- RATINGS
-- =====================================================

INSERT INTO ratings (
    user_id,
    video_id,
    rating,
    rating_date
)
SELECT
    u.user_id,
    v.video_id,
    r.rating,
    r.rating_date
FROM stg_ratings r
JOIN users u
    ON u.email = r.email
JOIN videos v
    ON v.title = r.title;

-- =====================================================
-- COMMENTS
-- =====================================================

INSERT INTO comments (
    user_id,
    video_id,
    comment_text,
    comment_date
)
SELECT
    u.user_id,
    v.video_id,
    c.comment_text,
    c.comment_date
FROM stg_comments c
JOIN users u
    ON u.email = c.email
JOIN videos v
    ON v.title = c.title;

-- =====================================================
-- PLAYLISTS
-- =====================================================

INSERT INTO playlists (
    user_id,
    playlist_name,
    created_date
)
SELECT
    u.user_id,
    p.playlist_name,
    p.created_date
FROM stg_playlists p
JOIN users u
    ON u.email = p.email;

-- =====================================================
-- PLAYLIST VIDEOS
-- =====================================================

INSERT INTO playlist_videos (
    playlist_id,
    video_id,
    added_date
)
SELECT
    pl.playlist_id,
    v.video_id,
    pv.added_date
FROM stg_playlist_videos pv
JOIN playlists pl
    ON pl.playlist_name = pv.playlist_name
JOIN videos v
    ON v.title = pv.title;

-- =====================================================
-- USER DEVICES
-- =====================================================

INSERT INTO user_devices (
    user_id,
    device_id,
    last_used
)
SELECT
    u.user_id,
    d.device_id,
    ud.last_used
FROM stg_user_devices ud
JOIN users u
    ON u.email = ud.email
JOIN devices d
    ON d.device_name = ud.device_name;

-- =====================================================
-- VALIDATION
-- =====================================================

SELECT 'users', COUNT(*) FROM users
UNION ALL
SELECT 'subscription_plans', COUNT(*) FROM subscription_plans
UNION ALL
SELECT 'user_subscriptions', COUNT(*) FROM user_subscriptions
UNION ALL
SELECT 'categories', COUNT(*) FROM categories
UNION ALL
SELECT 'videos', COUNT(*) FROM videos
UNION ALL
SELECT 'video_views', COUNT(*) FROM video_views
UNION ALL
SELECT 'ratings', COUNT(*) FROM ratings
UNION ALL
SELECT 'comments', COUNT(*) FROM comments
UNION ALL
SELECT 'playlists', COUNT(*) FROM playlists
UNION ALL
SELECT 'playlist_videos', COUNT(*) FROM playlist_videos
UNION ALL
SELECT 'devices', COUNT(*) FROM devices
UNION ALL
SELECT 'user_devices', COUNT(*) FROM user_devices;

-----------------------------------------------------------------------------
--1
SELECT
    u.username,
    v.title,
    vv.watch_time_minutes
FROM video_views vv
JOIN users u
    ON vv.user_id = u.user_id
JOIN videos v
    ON vv.video_id = v.video_id;

--2
SELECT
    u.username,
    sp.plan_name,
    us.status
FROM user_subscriptions us
JOIN users u
    ON us.user_id = u.user_id
JOIN subscription_plans sp
    ON us.plan_id = sp.plan_id;

--3
SELECT
    v.title,
    AVG(r.rating) AS average_rating
FROM ratings r
JOIN videos v
    ON r.video_id = v.video_id
GROUP BY v.title;
	