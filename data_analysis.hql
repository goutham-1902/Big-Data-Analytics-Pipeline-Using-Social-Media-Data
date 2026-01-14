USE bigdata_prj;

-- 0. Basic checks ---------------------------------------------------------

SELECT COUNT(*) AS total_rows FROM fb_users;

SELECT * FROM fb_users LIMIT 10;

DESCRIBE fb_users;


-- 1. Gender distribution --------------------------------------------------

SELECT
  gender,
  COUNT(*)                               AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2)   AS pct_users
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY gender, t.total
ORDER BY n_users DESC;


-- 2. Age group distribution ----------------------------------------------

SELECT
  age_group,
  COUNT(*)                               AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2)   AS pct_users,
  ROUND(AVG(friend_count), 2)           AS avg_friend_count,
  ROUND(AVG(engagement), 2)             AS avg_engagement
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY age_group, t.total
ORDER BY age_group;


-- 3. Device usage summary -------------------------------------------------

SELECT
  device,
  COUNT(*)                               AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2)   AS pct_users,
  ROUND(AVG(engagement), 2)             AS avg_engagement,
  ROUND(AVG(friend_count), 2)           AS avg_friend_count
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY device, t.total
ORDER BY n_users DESC;


-- 4. High engagement distribution ----------------------------------------

SELECT
  high_engagement,
  COUNT(*)                               AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2)   AS pct_users,
  ROUND(AVG(engagement), 2)              AS avg_engagement
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY high_engagement, t.total
ORDER BY high_engagement;


-- 5. Engagement by gender & age group ------------------------------------

SELECT
  gender,
  age_group,
  COUNT(*)                     AS n_users,
  ROUND(AVG(engagement), 2)    AS avg_engagement,
  ROUND(AVG(friend_count), 2)  AS avg_friend_count
FROM fb_users
GROUP BY gender, age_group
ORDER BY gender, age_group;


-- 6. Engagement by device & age group ------------------------------------

SELECT
  device,
  age_group,
  COUNT(*)                     AS n_users,
  ROUND(AVG(engagement), 2)    AS avg_engagement,
  ROUND(AVG(friend_count), 2)  AS avg_friend_count
FROM fb_users
GROUP BY device, age_group
ORDER BY device, age_group;


-- 7. Avg engagement vs age (per year) ------------------------------------

SELECT
  age,
  COUNT(*)                    AS n_users,
  ROUND(AVG(friend_count), 2) AS avg_friend_count,
  ROUND(AVG(engagement), 2)   AS avg_engagement
FROM fb_users
GROUP BY age
ORDER BY age;


-- 8. Top most engaged users ----------------------------------------------

SELECT
  userid,
  age,
  gender,
  device,
  friend_count,
  engagement,
  high_engagement
FROM fb_users
ORDER BY engagement DESC
LIMIT 20;