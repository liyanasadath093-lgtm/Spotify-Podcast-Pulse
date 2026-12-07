WITH clean_users AS (
    SELECT
        User_ID,
        Variant,
        CASE UPPER(TRIM(Region))
            WHEN 'NORTH AMERICA' THEN 'North America'
            WHEN 'EUROPE' THEN 'Europe'
            WHEN 'LATAM' THEN 'LATAM'
            WHEN 'APAC' THEN 'APAC'
            WHEN 'MEA' THEN 'MEA'
        END AS Region,
        Premium_Status,
        Account_Age_Days
    FROM users_experiment_map
),
deduped_activity AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY User_ID, Date
               ORDER BY Date
           ) AS rn
    FROM daily_user_activity
),
clean_activity AS (
    SELECT
        User_ID,
        Date,
        Podcast_Minutes_Listened AS podcast_min,
        Music_Minutes_Listened AS music_min,
        Discovery_Feed_Clicks AS clicks,
        App_Crashes AS crashes
    FROM deduped_activity
    WHERE rn = 1
      AND (
          Podcast_Minutes_Listened IS NULL
          OR Podcast_Minutes_Listened <= 1440
      )
),
user_metrics AS (
    SELECT
        u.User_ID,
        u.Variant,
        u.Region,
        u.Premium_Status,
        u.Account_Age_Days,
        COALESCE(SUM(a.podcast_min), 0) / 14.0 AS avg_daily_podcast_min,
        COALESCE(SUM(a.music_min), 0) / 14.0 AS avg_daily_music_min,
        COALESCE(SUM(a.clicks), 0) / 14.0 AS avg_daily_clicks,
        COALESCE(SUM(a.crashes), 0) / 14.0 AS avg_daily_crashes,
        COUNT(a.Date) / 14.0 AS active_day_rate,
        COALESCE(
            SUM(CASE WHEN a.podcast_min > 0 THEN 1 ELSE 0 END),
            0
        ) AS podcast_days
    FROM clean_users u
    LEFT JOIN clean_activity a
        ON u.User_ID = a.User_ID
    GROUP BY
        u.User_ID,
        u.Variant,
        u.Region,
        u.Premium_Status,
        u.Account_Age_Days
)
SELECT * FROM user_metrics;
