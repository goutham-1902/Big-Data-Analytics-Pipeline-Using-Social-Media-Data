USE bigdata_prj;

INSERT OVERWRITE DIRECTORY '/PBDM_Prj/outputs/gender_distribution'
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
SELECT
  gender,
  COUNT(*) AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2) AS pct_users
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY gender, t.total;

INSERT OVERWRITE DIRECTORY '/PBDM_Prj/outputs/age_group_summary'
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
SELECT
  age_group,
  COUNT(*) AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2) AS pct_users,
  ROUND(AVG(friend_count), 2) AS avg_friend_count,
  ROUND(AVG(engagement), 2) AS avg_engagement
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY age_group, t.total;

INSERT OVERWRITE DIRECTORY '/PBDM_Prj/outputs/device_summary'
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
SELECT
  device,
  COUNT(*) AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2) AS pct_users,
  ROUND(AVG(engagement), 2) AS avg_engagement,
  ROUND(AVG(friend_count), 2) AS avg_friend_count
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY device, t.total;

INSERT OVERWRITE DIRECTORY '/PBDM_Prj/outputs/high_engagement_distribution'
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
SELECT
  high_engagement,
  COUNT(*) AS n_users,
  ROUND(100.0 * COUNT(*) / t.total, 2) AS pct_users,
  ROUND(AVG(engagement), 2) AS avg_engagement
FROM fb_users
CROSS JOIN (SELECT COUNT(*) AS total FROM fb_users) t
GROUP BY high_engagement, t.total;

INSERT OVERWRITE DIRECTORY '/PBDM_Prj/outputs/ml_training_data'
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
SELECT
  age,
  gender,
  device,
  tenure,
  friend_count,
  friendships_initiated,
  high_engagement
FROM fb_users;
