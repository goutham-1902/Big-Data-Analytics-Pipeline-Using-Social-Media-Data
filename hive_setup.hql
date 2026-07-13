CREATE DATABASE IF NOT EXISTS bigdata_prj;
USE bigdata_prj;

DROP TABLE IF EXISTS fb_users;

CREATE TABLE fb_users (
  userid                 BIGINT,
  age                    INT,
  dob_day                INT,
  dob_year               INT,
  dob_month              INT,
  gender                 STRING,
  tenure                 INT,
  friend_count           BIGINT,
  friendships_initiated  BIGINT,
  likes                  BIGINT,
  likes_received         BIGINT,
  mobile_likes           BIGINT,
  mobile_likes_received  BIGINT,
  www_likes              BIGINT,
  www_likes_received     BIGINT,
  age_group              STRING,
  device                 STRING,
  engagement             BIGINT,
  high_engagement        INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
TBLPROPERTIES ("skip.header.line.count"="1");

LOAD DATA INPATH '/PBDM_Prj/Data/facebook_preprocessed.csv'
OVERWRITE INTO TABLE fb_users;

SELECT COUNT(*) AS loaded_rows FROM fb_users;
