use ipl;
-- Objective Questions

-- Q1
SELECT 
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE,
    COLUMN_KEY
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Ball_by_Ball';

-- Q2
SELECT 
    t.Team_Name,
    s.Season_Year,
    SUM(b.Runs_Scored) AS batsman_runs,
    COALESCE(ext.extra_runs, 0) AS extra_runs,
    SUM(b.Runs_Scored) + COALESCE(ext.extra_runs, 0) AS total_runs
FROM Ball_by_Ball b
JOIN Matches m 
    ON b.Match_Id = m.Match_Id
JOIN Season s 
    ON m.Season_Id = s.Season_Id
JOIN Team t 
    ON b.Team_Batting = t.Team_Id
LEFT JOIN (
    SELECT 
        b2.Team_Batting,
        m2.Season_Id,
        SUM(er.Extra_Runs) AS extra_runs
    FROM Extra_Runs er
    JOIN Ball_by_Ball b2
        ON er.Match_Id = b2.Match_Id
       AND er.Over_Id = b2.Over_Id
       AND er.Ball_Id = b2.Ball_Id
       AND er.Innings_No = b2.Innings_No
    JOIN Matches m2 
        ON b2.Match_Id = m2.Match_Id
    GROUP BY b2.Team_Batting, m2.Season_Id
) ext
    ON ext.Team_Batting = b.Team_Batting
   AND ext.Season_Id = m.Season_Id
WHERE t.Team_Name = 'Royal Challengers Bangalore'
  AND s.Season_Year = (
      SELECT MIN(s2.Season_Year)
      FROM Ball_by_Ball b3
      JOIN Matches m3 ON b3.Match_Id = m3.Match_Id
      JOIN Season s2 ON m3.Season_Id = s2.Season_Id
      JOIN Team t2 ON b3.Team_Batting = t2.Team_Id
      WHERE t2.Team_Name = 'Royal Challengers Bangalore'
  )
GROUP BY t.Team_Name, s.Season_Year, ext.extra_runs;

-- Q3
SELECT COUNT(DISTINCT p.Player_Id) AS Players_Above_25_In_2014
FROM Player       p
JOIN Player_Match pm ON p.Player_Id = pm.Player_Id
JOIN Matches      m  ON pm.Match_Id = m.Match_Id
JOIN Season       s  ON m.Season_Id = s.Season_Id
WHERE s.Season_Year = 2014
  AND TIMESTAMPDIFF(YEAR, p.DOB, m.Match_Date) > 25;
  
-- Q4
SELECT COUNT(*) AS RCB_Wins_2013
FROM Matches  m
JOIN Season   s ON m.Season_Id    = s.Season_Id
JOIN Team     t ON m.Match_Winner = t.Team_Id
WHERE t.Team_Name   = 'Royal Challengers Bangalore'
  AND s.Season_Year = 2013;
  
-- Q5
SELECT 
    p.Player_Name,
    SUM(b.Runs_Scored) AS Total_Runs,
    COUNT(b.Ball_Id) AS Balls_Faced,
    ROUND((SUM(b.Runs_Scored) / COUNT(b.Ball_Id)) * 100, 2) AS Strike_Rate
FROM Ball_by_Ball b
JOIN Player p 
    ON b.Striker = p.Player_Id
JOIN Matches m 
    ON b.Match_Id = m.Match_Id
JOIN (
    SELECT Season_Id
    FROM Season
    ORDER BY Season_Year DESC
    LIMIT 4
) last_4
    ON m.Season_Id = last_4.Season_Id
GROUP BY p.Player_Id, p.Player_Name
HAVING Balls_Faced >= 60
ORDER BY Strike_Rate DESC
LIMIT 10;

-- Q6
SELECT p.Player_Name,
       SUM(b.Runs_Scored) AS Total_Runs,
       COUNT(DISTINCT b.Match_Id) AS Matches_Played,
       ROUND(SUM(b.Runs_Scored) / COUNT(DISTINCT b.Match_Id), 2) AS Avg_Runs_Per_Match
FROM Ball_by_Ball b
JOIN Player p ON b.Striker = p.Player_Id
GROUP BY p.Player_Id, p.Player_Name
ORDER BY Avg_Runs_Per_Match DESC;

-- Q7
SELECT p.Player_Name,
       COUNT(wt.Player_Out) AS Total_Wickets,
       COUNT(DISTINCT b.Match_Id) AS Matches_Bowled,
       ROUND(COUNT(wt.Player_Out) / COUNT(DISTINCT b.Match_Id), 2) AS Avg_Wickets
FROM Ball_by_Ball b
JOIN Player p ON b.Bowler = p.Player_Id
LEFT JOIN Wicket_Taken wt
       ON b.Match_Id=wt.Match_Id AND b.Over_Id=wt.Over_Id
      AND b.Ball_Id=wt.Ball_Id  AND b.Innings_No=wt.Innings_No
GROUP BY  p.Player_Id, p.Player_Name
ORDER BY  Avg_Wickets DESC;

-- Q8
WITH BatStats AS (
    SELECT b.Striker AS Player_Id,
           ROUND(SUM(b.Runs_Scored)/COUNT(DISTINCT b.Match_Id),2) AS Avg_Runs
    FROM Ball_by_Ball b GROUP BY b.Striker
),
BowlStats AS (
    SELECT b.Bowler AS Player_Id,
           ROUND(COUNT(wt.Player_Out)/COUNT(DISTINCT b.Match_Id),2) AS Avg_Wickets
    FROM Ball_by_Ball b
    LEFT JOIN Wicket_Taken wt ON b.Match_Id=wt.Match_Id AND b.Over_Id=wt.Over_Id
                           AND b.Ball_Id=wt.Ball_Id  AND b.Innings_No=wt.Innings_No
    GROUP BY b.Bowler
),
Thresholds AS (
    SELECT AVG(bs.Avg_Runs) AS Thresh_Runs, AVG(bw.Avg_Wickets) AS Thresh_Wickets
    FROM BatStats bs JOIN BowlStats bw ON bs.Player_Id = bw.Player_Id
)
SELECT p.Player_Name, bat.Avg_Runs, bow.Avg_Wickets
FROM BatStats bat
JOIN BowlStats bow ON bat.Player_Id = bow.Player_Id
JOIN Player    p   ON bat.Player_Id = p.Player_Id
CROSS JOIN Thresholds th
WHERE bat.Avg_Runs > th.Thresh_Runs AND bow.Avg_Wickets > th.Thresh_Wickets
ORDER BY bat.Avg_Runs DESC;

-- Q9
DROP TABLE IF EXISTS rcb_record;
CREATE TABLE rcb_record AS
SELECT v.Venue_Name,
       COUNT(*) AS Total_Matches,
       SUM(CASE WHEN m.Match_Winner  = t.Team_Id THEN 1 ELSE 0 END)  AS Wins,
       SUM(CASE WHEN m.Match_Winner <> t.Team_Id
                AND  m.Match_Winner IS NOT NULL THEN 1 ELSE 0 END)  AS Losses,
       SUM(CASE WHEN m.Match_Winner IS NULL    THEN 1 ELSE 0 END)  AS No_Result
FROM Matches m
JOIN Team  t ON (m.Team_1 = t.Team_Id OR m.Team_2 = t.Team_Id)
JOIN Venue v ON  m.Venue_Id = v.Venue_Id
WHERE t.Team_Name = 'Royal Challengers Bangalore'
GROUP BY v.Venue_Id, v.Venue_Name
ORDER BY Wins DESC;

SELECT * FROM rcb_record;

-- Q10
SELECT 
    bs.Bowling_Skill,
    COUNT(wt.Player_Out) AS Total_Wickets,
    COUNT(DISTINCT b.Bowler) AS Bowlers_Count,
    ROUND(COUNT(wt.Player_Out) / COUNT(DISTINCT b.Bowler), 2) AS Avg_Wickets_Per_Bowler
FROM Ball_by_Ball b
JOIN Player p 
    ON b.Bowler = p.Player_Id
JOIN Bowling_Style bs 
    ON p.Bowling_Skill = bs.Bowling_Id
JOIN Wicket_Taken wt
    ON b.Match_Id = wt.Match_Id
   AND b.Over_Id = wt.Over_Id
   AND b.Ball_Id = wt.Ball_Id
   AND b.Innings_No = wt.Innings_No
GROUP BY bs.Bowling_Skill
ORDER BY Total_Wickets DESC;
-- Q11 
WITH TeamRuns AS (
    SELECT t.Team_Name, s.Season_Year, SUM(b.Runs_Scored) AS Season_Runs
    FROM Ball_by_Ball b
    JOIN Matches m ON b.Match_Id=m.Match_Id
    JOIN Season  s ON m.Season_Id=s.Season_Id
    JOIN Team    t ON b.Team_Batting=t.Team_Id
    GROUP BY t.Team_Id, t.Team_Name, s.Season_Id, s.Season_Year
),
TeamWickets AS (
    SELECT t.Team_Name, s.Season_Year, COUNT(wt.Player_Out) AS Season_Wickets
    FROM Ball_by_Ball b
    JOIN Matches m ON b.Match_Id=m.Match_Id
    JOIN Season  s ON m.Season_Id=s.Season_Id
    JOIN Team    t ON b.Team_Bowling=t.Team_Id
    LEFT JOIN Wicket_Taken wt ON b.Match_Id=wt.Match_Id AND b.Over_Id=wt.Over_Id
                           AND b.Ball_Id=wt.Ball_Id  AND b.Innings_No=wt.Innings_No
    GROUP BY t.Team_Id, t.Team_Name, s.Season_Id, s.Season_Year
),
Combined AS (
    SELECT r.Team_Name, r.Season_Year, r.Season_Runs,
           COALESCE(w.Season_Wickets,0)                                    AS Season_Wickets,
           LAG(r.Season_Runs)    OVER (PARTITION BY r.Team_Name ORDER BY r.Season_Year) AS Prev_Runs,
           LAG(COALESCE(w.Season_Wickets,0)) OVER (PARTITION BY r.Team_Name ORDER BY r.Season_Year) AS Prev_Wkts
    FROM TeamRuns r LEFT JOIN TeamWickets w
         ON r.Team_Name=w.Team_Name AND r.Season_Year=w.Season_Year
)
SELECT Team_Name, Season_Year, Season_Runs, Season_Wickets,
       CASE
           WHEN Prev_Runs IS NULL                                     THEN 'Baseline Season'
           WHEN Season_Runs > Prev_Runs AND Season_Wickets > Prev_Wkts THEN 'Improved (Both)'
           WHEN Season_Runs > Prev_Runs AND Season_Wickets < Prev_Wkts THEN 'Better Bat / Weaker Bowl'
           WHEN Season_Runs < Prev_Runs AND Season_Wickets > Prev_Wkts THEN 'Weaker Bat / Better Bowl'
           WHEN Season_Runs < Prev_Runs AND Season_Wickets < Prev_Wkts THEN 'Declined (Both)'
           ELSE 'Unchanged'
       END AS Performance_Status
FROM Combined
ORDER BY Team_Name, Season_Year;

-- Q12
-- Win % batting first vs chasing
SELECT t.Team_Name,
       CASE WHEN td.Toss_Name='bat' AND m.Toss_Winner=t.Team_Id
              OR td.Toss_Name='field' AND m.Toss_Winner<>t.Team_Id
            THEN 'Batting First' ELSE 'Chasing' END  AS Innings_Role,
       ROUND(100.0 * SUM(CASE WHEN m.Match_Winner=t.Team_Id THEN 1 ELSE 0 END)
                   / COUNT(*), 2) AS Win_Pct
FROM Matches m
JOIN Team  t  ON (m.Team_1=t.Team_Id OR m.Team_2=t.Team_Id)
JOIN Toss_Decision  td ON  m.Toss_Decide=td.Toss_Id
GROUP BY t.Team_Id, t.Team_Name, Innings_Role;

-- Dot-ball % per bowler (pressure-building ability)
SELECT p.Player_Name,
       ROUND(100.0 * SUM(CASE WHEN b.Runs_Scored=0 THEN 1 ELSE 0 END)
                   / COUNT(b.Ball_Id), 2) AS Dot_Ball_Pct
FROM Ball_by_Ball b JOIN Player p ON b.Bowler = p.Player_Id
GROUP BY p.Player_Id, p.Player_Name HAVING COUNT(b.Ball_Id) >= 60
ORDER BY Dot_Ball_Pct DESC;

-- Q13
-- SELECT p.Player_Name, v.Venue_Name,
--        COUNT(DISTINCT b.Match_Id) AS Matches_At_Venue,
--        COUNT(wt.Player_Out) AS Total_Wickets,
--        ROUND(COUNT(wt.Player_Out)*1.0 / COUNT(DISTINCT b.Match_Id), 2)  AS Avg_Wickets,
--        RANK() OVER (
--            PARTITION BY v.Venue_Id
--            ORDER BY COUNT(wt.Player_Out)*1.0 / COUNT(DISTINCT b.Match_Id) DESC
--        ) AS Venue_Rank
-- FROM Ball_by_Ball  b
-- JOIN Player        p  ON b.Bowler    = p.Player_Id
-- JOIN Matches       m  ON b.Match_Id  = m.Match_Id
-- JOIN Venue         v  ON m.Venue_Id  = v.Venue_Id
-- LEFT JOIN Wicket_Taken wt
--        ON b.Match_Id=wt.Match_Id AND b.Over_Id=wt.Over_Id
--       AND b.Ball_Id=wt.Ball_Id  AND b.Innings_No=wt.Innings_No
-- GROUP BY  p.Player_Id, p.Player_Name, v.Venue_Id, v.Venue_Name
-- HAVING    Matches_At_Venue >= 2
-- ORDER BY  v.Venue_Name, Venue_Rank;

SELECT 
    Player_Name,Venue_Name,Matches_At_Venue,Total_Wickets,Avg_Wickets,Venue_Rank
FROM (
    SELECT 
        p.Player_Name,
        v.Venue_Name,
        COUNT(DISTINCT b.Match_Id) AS Matches_At_Venue,
        COUNT(wt.Player_Out) AS Total_Wickets,
        ROUND(COUNT(wt.Player_Out) / COUNT(DISTINCT b.Match_Id), 2) AS Avg_Wickets,
        RANK() OVER ( PARTITION BY v.Venue_Id ORDER BY COUNT(wt.Player_Out) / COUNT(DISTINCT b.Match_Id) DESC ) AS Venue_Rank
    FROM Ball_by_Ball b
    JOIN Player p ON b.Bowler = p.Player_Id
    JOIN Matches m ON b.Match_Id = m.Match_Id
    JOIN Venue v ON m.Venue_Id = v.Venue_Id
    LEFT JOIN Wicket_Taken wt ON b.Match_Id = wt.Match_Id AND b.Over_Id = wt.Over_Id AND b.Ball_Id = wt.Ball_Id AND b.Innings_No = wt.Innings_No
    GROUP BY p.Player_Id, p.Player_Name, v.Venue_Id, v.Venue_Name
    HAVING Matches_At_Venue >= 2
) ranked_bowlers
ORDER BY Venue_Name, Venue_Rank, Avg_Wickets DESC;

-- Q14
WITH PlayerSeasonRuns AS (
    SELECT b.Striker AS Player_Id, m.Season_Id, SUM(b.Runs_Scored) AS Season_Runs
    FROM Ball_by_Ball b JOIN Matches m ON b.Match_Id = m.Match_Id
    GROUP BY b.Striker, m.Season_Id
),
OverallAvg AS (
    SELECT AVG(Season_Runs) AS Avg_Season_Runs FROM PlayerSeasonRuns
),
Consistency AS (
    SELECT psr.Player_Id,
           COUNT(*) AS Seasons_Played,
           SUM(CASE WHEN psr.Season_Runs > oa.Avg_Season_Runs THEN 1 ELSE 0 END) AS Above_Avg_Seasons,
           ROUND(100.0 * SUM(CASE WHEN psr.Season_Runs > oa.Avg_Season_Runs THEN 1 ELSE 0 END)
                        / COUNT(*), 2) AS Consistency_Pct
    FROM PlayerSeasonRuns psr CROSS JOIN OverallAvg oa
    GROUP BY psr.Player_Id HAVING Seasons_Played >= 3
)
SELECT p.Player_Name, c.Seasons_Played, c.Above_Avg_Seasons, c.Consistency_Pct
FROM Consistency c JOIN Player p ON c.Player_Id = p.Player_Id
WHERE c.Consistency_Pct >= 70
ORDER BY c.Consistency_Pct DESC, c.Seasons_Played DESC;

-- Q15
WITH PlayerVenueStats AS (
    SELECT b.Striker AS Player_Id, m.Venue_Id,
           SUM(b.Runs_Scored)  AS Venue_Runs,
           COUNT(DISTINCT b.Match_Id) AS Matches_At_Venue,
           ROUND(SUM(b.Runs_Scored)*1.0/COUNT(DISTINCT b.Match_Id),2) AS Avg_At_Venue
    FROM Ball_by_Ball b JOIN Matches m ON b.Match_Id = m.Match_Id
    GROUP BY b.Striker, m.Venue_Id
),
OverallAvg AS (
    SELECT Striker AS Player_Id,
           ROUND(SUM(Runs_Scored)*1.0/COUNT(DISTINCT Match_Id),2) AS Overall_Avg
    FROM Ball_by_Ball GROUP BY Striker
)
SELECT p.Player_Name, v.Venue_Name,
       pvs.Matches_At_Venue, pvs.Avg_At_Venue, poa.Overall_Avg,
       ROUND(pvs.Avg_At_Venue - poa.Overall_Avg, 2)  AS Delta_vs_Overall,
       CASE
           WHEN pvs.Avg_At_Venue >= poa.Overall_Avg * 1.30 THEN 'Strong Venue'
           WHEN pvs.Avg_At_Venue <= poa.Overall_Avg * 0.70 THEN 'Weak Venue'
           ELSE 'Neutral'
       END  AS Venue_Suitability
FROM PlayerVenueStats pvs
JOIN OverallAvg poa ON pvs.Player_Id = poa.Player_Id
JOIN Player p ON pvs.Player_Id = p.Player_Id
JOIN Venue v ON pvs.Venue_Id  = v.Venue_Id
WHERE pvs.Matches_At_Venue >= 3
ORDER BY p.Player_Name, Delta_vs_Overall DESC;

-- Subjective Questions

-- Q1 
SELECT 
    v.Venue_Name,
    td.Toss_Name AS Toss_Decision,
    COUNT(*) AS Total_Matches,
    SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) AS Toss_Winner_Won,
    SUM(CASE WHEN m.Toss_Winner <> m.Match_Winner THEN 1 ELSE 0 END) AS Toss_Winner_Lost,
    ROUND(
        SUM(CASE WHEN m.Toss_Winner = m.Match_Winner THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 
        2
    ) AS Win_Percentage
FROM Matches m
JOIN Toss_Decision td 
    ON m.Toss_Decide = td.Toss_Id
JOIN Venue v 
    ON m.Venue_Id = v.Venue_Id
WHERE m.Match_Winner IS NOT NULL
GROUP BY v.Venue_Name, td.Toss_Name
ORDER BY Win_Percentage DESC;

-- Q2
SELECT 
    p.Player_Name,
    COALESCE(bat.Total_Runs, 0) AS Total_Runs,
    COALESCE(wik.Total_Wickets, 0) AS Total_Wickets,
    COALESCE(pm.Matches_Played, 0) AS Matches_Played,
    ROUND(COALESCE(bat.Total_Runs, 0) / NULLIF(pm.Matches_Played, 0), 2) AS Avg_Runs_Per_Match
FROM Player p
LEFT JOIN (
    SELECT 
        Striker AS Player_Id,
        SUM(Runs_Scored) AS Total_Runs
    FROM Ball_by_Ball
    GROUP BY Striker
) bat ON p.Player_Id = bat.Player_Id
LEFT JOIN (
    SELECT 
        Player_Id,
        COUNT(DISTINCT Match_Id) AS Matches_Played
    FROM Player_Match
    GROUP BY Player_Id
) pm ON p.Player_Id = pm.Player_Id
LEFT JOIN (
    SELECT 
        b.Bowler AS Player_Id,
        COUNT(*) AS Total_Wickets
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball b
      ON wt.Match_Id = b.Match_Id
     AND wt.Over_Id = b.Over_Id
     AND wt.Ball_Id = b.Ball_Id
     AND wt.Innings_No = b.Innings_No
    GROUP BY b.Bowler
) wik ON p.Player_Id = wik.Player_Id
WHERE COALESCE(pm.Matches_Played, 0) >= 10
ORDER BY Total_Runs DESC, Total_Wickets DESC
LIMIT 20;

-- Q3
SELECT 
    p.Player_Name,
    COALESCE(pm.Matches_Played, 0) AS Matches_Played,
    COALESCE(bat.Total_Runs, 0) AS Total_Runs,
    ROUND(COALESCE(bat.Total_Runs, 0) / NULLIF(pm.Matches_Played, 0), 2) AS Avg_Runs,
    COALESCE(wik.Total_Wickets, 0) AS Total_Wickets
FROM Player p
LEFT JOIN (
    SELECT 
        Player_Id,
        COUNT(DISTINCT Match_Id) AS Matches_Played
    FROM Player_Match
    GROUP BY Player_Id
) pm ON p.Player_Id = pm.Player_Id
LEFT JOIN (
    SELECT 
        Striker AS Player_Id,
        SUM(Runs_Scored) AS Total_Runs
    FROM Ball_by_Ball
    GROUP BY Striker
) bat ON p.Player_Id = bat.Player_Id
LEFT JOIN (
    SELECT 
        b.Bowler AS Player_Id,
        COUNT(*) AS Total_Wickets
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball b
      ON wt.Match_Id = b.Match_Id
     AND wt.Over_Id = b.Over_Id
     AND wt.Ball_Id = b.Ball_Id
     AND wt.Innings_No = b.Innings_No
    GROUP BY b.Bowler
) wik ON p.Player_Id = wik.Player_Id
ORDER BY Matches_Played DESC, Total_Runs DESC, Total_Wickets DESC;

-- Q4
-- Q4 Optimized: Versatile players contributing with bat and ball
SELECT 
    p.Player_Name,
    COALESCE(bat.Total_Runs, 0) AS Total_Runs,
    COALESCE(wik.Total_Wickets, 0) AS Total_Wickets
FROM Player p

LEFT JOIN (
    SELECT 
        Striker AS Player_Id,
        SUM(Runs_Scored) AS Total_Runs
    FROM Ball_by_Ball
    GROUP BY Striker
) bat 
    ON p.Player_Id = bat.Player_Id

LEFT JOIN (
    SELECT 
        b.Bowler AS Player_Id,
        COUNT(*) AS Total_Wickets
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball b
        ON wt.Match_IdD = b.Match_Id
       AND wt.Over_Id = b.Over_Id
       AND wt.Ball_Id = b.Ball_Id
       AND wt.Innings_No = b.Innings_No
    GROUP BY b.Bowler
) wik 
    ON p.Player_Id = wik.Player_Id

WHERE COALESCE(bat.Total_Runs, 0) > 500
  AND COALESCE(wik.Total_Wickets, 0) > 20
ORDER BY Total_Runs DESC, Total_Wickets DESC;

-- Q5
-- SELECT 
--     p.Player_Name,
--     COUNT(m.Man_of_the_Match) AS MOM_Awards,
--     COUNT(DISTINCT pm.Match_Id) AS Matches_Played,
--     ROUND(COUNT(m.Man_of_the_Match) * 100.0 / COUNT(DISTINCT pm.Match_Id), 2) AS Impact_Percentage
-- FROM Player p
-- JOIN Player_Match pm ON p.Player_Id = pm.Player_Id
-- LEFT JOIN Matches m ON p.Player_Id = m.Man_of_the_Match
-- GROUP BY p.Player_Id, p.Player_Name
-- HAVING Matches_Played >= 10
-- ORDER BY MOM_Awards DESC, Impact_Percentage DESC;

SELECT 
    p.Player_Name,
    COUNT(DISTINCT m.Match_Id) AS MOM_Awards,
    COUNT(DISTINCT pm.Match_Id) AS Matches_Played,
    ROUND(COUNT(DISTINCT m.Match_Id) * 100.0 / COUNT(DISTINCT pm.Match_Id), 2) AS Impact_Percentage
FROM Player p
JOIN Player_Match pm 
    ON p.Player_Id = pm.Player_Id
LEFT JOIN Matches m 
    ON p.Player_Id = m.Man_of_the_Match
GROUP BY p.Player_Id, p.Player_Name
HAVING Matches_Played >= 10
ORDER BY MOM_Awards DESC, Impact_Percentage DESC;
-- Q6
SELECT 
    p.Player_Name,
    COALESCE(role_data.Role_Desc, 'Unknown') AS Role_Desc,
    COALESCE(bat.Total_Runs, 0) AS Total_Runs,
    COALESCE(wik.Total_Wickets, 0) AS Total_Wickets,
    COALESCE(pm.Matches_Played, 0) AS Matches_Played
FROM Player p

LEFT JOIN (
    SELECT 
        Player_Id,
        COUNT(DISTINCT Match_Id) AS Matches_Played
    FROM Player_Match
    GROUP BY Player_Id
) pm 
    ON p.Player_Id = pm.Player_Id

LEFT JOIN (
    SELECT 
        pm.Player_Id,
        MAX(r.Role_Desc) AS Role_Desc
    FROM Player_Match pm
    JOIN Rolee r 
        ON pm.Role_Id = r.Role_Id
    GROUP BY pm.Player_Id
) role_data
    ON p.Player_Id = role_data.Player_Id

LEFT JOIN (
    SELECT 
        Striker AS Player_Id,
        SUM(Runs_Scored) AS Total_Runs
    FROM Ball_by_Ball
    GROUP BY Striker
) bat 
    ON p.Player_Id = bat.Player_Id

LEFT JOIN (
    SELECT 
        b.Bowler AS Player_Id,
        COUNT(*) AS Total_Wickets
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball b
        ON wt.Match_Id = b.Match_Id
       AND wt.Over_Id = b.Over_Id
       AND wt.Ball_Id = b.Ball_Id
       AND wt.Innings_No = b.Innings_No
    GROUP BY b.Bowler
) wik 
    ON p.Player_Id = wik.Player_Id

WHERE COALESCE(pm.Matches_Played, 0) >= 10
ORDER BY Total_Runs DESC, Total_Wickets DESC
LIMIT 30;

-- Q7
SELECT 
    v.Venue_Name,
    s.Season_Year,
    SUM(b.Runs_Scored) + COALESCE(SUM(er.Extra_Runs), 0) AS Total_Runs,
    COUNT(DISTINCT m.Match_Id) AS Matches_Played,
    ROUND(
        (SUM(b.Runs_Scored) + COALESCE(SUM(er.Extra_Runs), 0)) / COUNT(DISTINCT m.Match_Id), 2
    ) AS Avg_Runs_Per_Match
FROM Ball_by_Ball b
JOIN Matches m ON b.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
JOIN Venue v ON m.Venue_Id = v.Venue_Id
LEFT JOIN Extra_Runs er
    ON b.Match_Id = er.Match_Id
   AND b.Over_Id = er.Over_Id
   AND b.Ball_Id = er.Ball_Id
   AND b.Innings_No = er.Innings_No
GROUP BY v.Venue_Name, s.Season_Year
ORDER BY Avg_Runs_Per_Match DESC;

-- Q8
SELECT 
    v.Venue_Name,
    COUNT(*) AS RCB_Matches,
    SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS RCB_Wins,
    ROUND(SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Win_Percentage
FROM Matches m
JOIN Venue v ON m.Venue_Id = v.Venue_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY v.Venue_Name
ORDER BY Win_Percentage DESC;

-- Q9
SELECT 
    s.Season_Year,
    COUNT(*) AS Matches_Played,
    SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS Wins,
    COUNT(*) - SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS Losses,
    ROUND(SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS Win_Percentage
FROM Matches m
JOIN Season s ON m.Season_Id = s.Season_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- Q10
SELECT 
    s.Season_Year,
    t.Team_Name,
    COUNT(DISTINCT m.Match_Id) AS Matches_Played,
    SUM(CASE WHEN m.Match_Winner = t.Team_Id THEN 1 ELSE 0 END) AS Wins,
    ROUND(SUM(CASE WHEN m.Match_Winner = t.Team_Id THEN 1 ELSE 0 END) * 100.0 / COUNT(DISTINCT m.Match_Id), 2) AS Win_Percentage
FROM Team t
JOIN Matches m ON t.Team_Id = m.Team_1 OR t.Team_Id = m.Team_2
JOIN Season s ON m.Season_Id = s.Season_Id
GROUP BY s.Season_Year, t.Team_Name
ORDER BY s.Season_Year, Win_Percentage DESC;

-- Q11
SET SQL_SAFE_UPDATES = 0;
UPDATE team
SET Team_Name = 'Delhi_Daredevils'
WHERE Team_Name= 'Delhi_Capitals';
SELECT * from team;



