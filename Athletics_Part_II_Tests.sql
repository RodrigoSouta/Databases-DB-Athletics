/*==============================================================*/
/* OPTIONAL TEST SCRIPT - not part of the deliverable            */
/*                                                              */
/* Order:                                                       */
/*   1. Athletics_SQL__Project_Solution.sql  (fresh, empty DB)   */
/*   2. Athletics_Part_II_Solution.sql                           */
/*   3. this file                                                */
/*                                                              */
/* Assumes empty tables, so identities start at 1 (persons 1-7,  */
/* events 1-8). Registrations are always looked up by            */
/* edition/athlete/discipline, because rows rejected by the Q5   */
/* trigger use up identity values.                               */
/* "EXPECTED:" comments say what each step should produce.       */
/*==============================================================*/

SET NOCOUNT ON;
GO

/*------------------------------------------------------------*/
/* Reference data                                             */
/*------------------------------------------------------------*/
INSERT INTO COUNTRIES (COUNTRYCODE, COUNTRYNAME) VALUES
   ('POR', 'Portugal'), ('USA', 'United States'), ('KEN', 'Kenya');

INSERT INTO CITIES (COUNTRYCODE, CITYNAME) VALUES ('POR', 'Lisboa');   -- CITYID 1
INSERT INTO CITIES (COUNTRYCODE, CITYNAME) VALUES ('USA', 'Eugene');   -- CITYID 2

INSERT INTO STADIUMS (COUNTRYCODE, CITYID, STADIUMNAME, TYPE) VALUES ('POR', 1, 'Estadio Nacional', 'Outdoor'); -- 1
INSERT INTO STADIUMS (COUNTRYCODE, CITYID, STADIUMNAME, TYPE) VALUES ('USA', 2, 'Hayward Field',    'Outdoor'); -- 2

INSERT INTO COMPETITIONS (COMPETITIONNAME) VALUES ('World Championships'); -- 1

INSERT INTO EDITIONS (COMPETITIONID, STADIUMID, YEAR) VALUES (1, 1, 2024); -- EDITIONID 1
INSERT INTO EDITIONS (COMPETITIONID, STADIUMID, YEAR) VALUES (1, 2, 2025); -- EDITIONID 2

INSERT INTO DISCIPLINES (DISCIPLINENAME) VALUES ('100m'); -- 1
INSERT INTO DISCIPLINES (DISCIPLINENAME) VALUES ('400m'); -- 2

INSERT INTO CATEGORIES (AGEGROUP, SEX) VALUES ('Senior', 'Men');   -- 1
INSERT INTO CATEGORIES (AGEGROUP, SEX) VALUES ('Senior', 'Woman'); -- 2

INSERT INTO DISCIPLINE_CATEGORIES (CATEGORYID, DISCIPLINESID) VALUES
   (1, 1),  -- 100m Men
   (2, 1),  -- 100m Woman
   (1, 2),  -- 400m Men
   (2, 2);  -- 400m Woman (never gets a record -> tests the LEFT JOIN in the view)

INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('POR', 'Joao Costa',  '1998-03-10'); -- 1
INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('USA', 'Mike Brown',  '1997-07-22'); -- 2 (athlete AND coach)
INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('KEN', 'Kofi Mensah', '1999-01-05'); -- 3
INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('POR', 'Ana Silva',   '2000-11-30'); -- 4
INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('POR', 'Rita Gomes',  '2001-05-14'); -- 5
INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('POR', 'Pedro Reis',  '1970-02-02'); -- 6 coach
INSERT INTO PERSONS (COUNTRYCODE, PERSONNAME, DATE_OF_BIRTH) VALUES ('USA', 'Sam Lee',     '1968-09-09'); -- 7 coach

INSERT INTO ATHLETES (PERSONID, WEIGHT__KG_, HEIGHT__CM_, SEX) VALUES
   (1, 75, 182, 'Men'), (2, 80, 188, 'Men'), (3, 70, 178, 'Men'),
   (4, 58, 168, 'Woman'), (5, 60, 170, 'Woman');

INSERT INTO COACHES (PERSONID) VALUES (2), (6), (7);
GO

/*------------------------------------------------------------*/
/* Q4 - TRAINED_BY                                            */
/*------------------------------------------------------------*/
PRINT '=== Q4: batch insert, 1 invalid row (2 coached by 2) ===';
INSERT INTO TRAINED_BY (ATHLETEID, COACHID, STARTDATE, ENDDATE) VALUES
   (1, 6, '2020-01-01', NULL),
   (2, 2, '2020-01-01', NULL),   -- invalid
   (3, 7, '2021-01-01', NULL),
   (4, 2, '2022-01-01', NULL);
-- EXPECTED: message "1 of 4 row(s) rejected"; athletes 1, 3, 4 are kept
SELECT * FROM TRAINED_BY;

PRINT '=== Q4: mixed batch update ===';
UPDATE TRAINED_BY
   SET ATHLETEID = 2
 WHERE ATHLETEID IN (1, 4);
-- (1 coached by 6) -> (2 coached by 6): valid
-- (4 coached by 2) -> (2 coached by 2): invalid
-- EXPECTED: "1 of 2 row(s) not updated"; the coach-6 row becomes athlete 2,
--           the coach-2 row stays athlete 4
SELECT * FROM TRAINED_BY;

PRINT '=== Q4: single invalid insert ===';
INSERT INTO TRAINED_BY (ATHLETEID, COACHID, STARTDATE) VALUES (2, 2, '2023-01-01');
-- EXPECTED: severity 16 message, no new row
GO

/*------------------------------------------------------------*/
/* Q5 - ATHLETES_DISCIPLINES_REGISTRATION                     */
/*------------------------------------------------------------*/
PRINT '=== Q5: valid registrations (both editions) ===';
INSERT INTO ATHLETES_DISCIPLINES_REGISTRATION (EDITIONID, ATHLETEID, CATEGORYID, DISCIPLINESID)
SELECT ed, ath, cat, disc FROM (VALUES
   (1, 1, 1, 1), (1, 2, 1, 1), (1, 3, 1, 1),     -- 2024 100m Men
   (1, 4, 2, 1), (1, 5, 2, 1),                   -- 2024 100m Woman
   (1, 2, 1, 2), (1, 3, 1, 2),                   -- 2024 400m Men
   (2, 1, 1, 1), (2, 2, 1, 1), (2, 3, 1, 1),     -- 2025 100m Men
   (2, 4, 2, 1), (2, 5, 2, 1),                   -- 2025 100m Woman
   (2, 2, 1, 2), (2, 3, 1, 2)                    -- 2025 400m Men
) v(ed, ath, cat, disc);

PRINT '=== Q5: mixed batch insert (Ana Silva in a Men category) ===';
INSERT INTO ATHLETES_DISCIPLINES_REGISTRATION (EDITIONID, ATHLETEID, CATEGORYID, DISCIPLINESID) VALUES
   (1, 1, 1, 2),   -- valid: Joao Costa, 400m Men 2024
   (1, 4, 1, 2);   -- invalid
-- EXPECTED: "1 of 2 row(s) rejected"
SELECT * FROM ATHLETES_DISCIPLINES_REGISTRATION WHERE DISCIPLINESID = 2 AND EDITIONID = 1;

PRINT '=== Q5: mixed batch update (move 2 athletes to the Woman category) ===';
UPDATE ATHLETES_DISCIPLINES_REGISTRATION
   SET CATEGORYID = 2
 WHERE EDITIONID = 2 AND DISCIPLINESID = 1 AND ATHLETEID IN (1, 4);
-- EXPECTED: Ana Silva's row was already Woman -> valid;
--           Joao Costa's row is invalid -> "1 of 2 row(s) not updated"
SELECT r.*, a.SEX AS ATHLETE_SEX, c.SEX AS CATEGORY_SEX
FROM ATHLETES_DISCIPLINES_REGISTRATION r
     JOIN ATHLETES a   ON a.PERSONID = r.ATHLETEID
     JOIN CATEGORIES c ON c.CATEGORYID = r.CATEGORYID
WHERE r.EDITIONID = 2 AND r.DISCIPLINESID = 1;
GO

/*------------------------------------------------------------*/
/* Events                                                     */
/*------------------------------------------------------------*/
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (1, 1, 1, 'Heat',  '2024-08-01 10:00'); -- 1
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (1, 1, 1, 'Final', '2024-08-02 20:00'); -- 2
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (1, 2, 1, 'Final', '2024-08-02 21:00'); -- 3
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (1, 1, 2, 'Final', '2024-08-03 20:00'); -- 4
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (2, 1, 1, 'Final', '2025-08-10 20:00'); -- 5
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (2, 2, 1, 'Final', '2025-08-10 21:00'); -- 6
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (2, 1, 2, 'Final', '2025-08-11 20:00'); -- 7
INSERT INTO EVENTS (EDITIONID, CATEGORYID, DISCIPLINESID, STAGE, DATE) VALUES (1, 1, 2, 'Heat',  '2024-08-02 09:00'); -- 8
GO

/*------------------------------------------------------------*/
/* Q6 - EVENT__PARTICIPANTS                                   */
/*------------------------------------------------------------*/
PRINT '=== Q6: valid participants (looked up by edition/athlete/discipline) ===';
INSERT INTO EVENT__PARTICIPANTS (EVENTID, REGISTRATIONID, LANENUMBER, TIMEMARK, FINISHINGPOSITION, BIBNUMBER)
SELECT v.ev, r.REGISTRATIONID, v.lane, CAST(v.tm AS time), NULL, v.bib
FROM (VALUES
   -- ev, ed, ath, disc, lane, time,           bib
   (1, 1, 1, 1, 3, '00:00:09.95', 101),
   (1, 1, 2, 1, 4, '00:00:09.90', 102),
   (1, 1, 3, 1, 5, '00:00:09.95', 103),
   (2, 1, 1, 1, 3, '00:00:09.80', 101),
   (2, 1, 2, 1, 4, '00:00:09.85', 102),
   (2, 1, 3, 1, 5, '00:00:09.85', 103),
   (3, 1, 4, 1, 4, '00:00:10.90', 201),
   (3, 1, 5, 1, 5, '00:00:10.85', 202),
   (4, 1, 2, 2, 4, '00:00:44.10', 102),
   (4, 1, 3, 2, 5, '00:00:43.90', 103),
   (5, 2, 1, 1, 3, '00:00:09.80', 301),
   (5, 2, 2, 1, 4, '00:00:09.90', 302),
   (5, 2, 3, 1, 5, '00:00:09.80', 303),
   (6, 2, 4, 1, 4, '00:00:10.70', 401),
   (6, 2, 5, 1, 5, '00:00:10.80', 402),
   (7, 2, 2, 2, 4, '00:00:44.00', 302),
   (7, 2, 3, 2, 5, '00:00:44.50', 303)
) v(ev, ed, ath, disc, lane, tm, bib)
JOIN ATHLETES_DISCIPLINES_REGISTRATION r
     ON r.EDITIONID = v.ed AND r.ATHLETEID = v.ath AND r.DISCIPLINESID = v.disc;
-- EXPECTED: 17 rows, no message

PRINT '=== Q6: mixed batch insert into event 4 (400m Men 2024) ===';
INSERT INTO EVENT__PARTICIPANTS (EVENTID, REGISTRATIONID, LANENUMBER)
SELECT 4, r.REGISTRATIONID, 6
FROM ATHLETES_DISCIPLINES_REGISTRATION r
WHERE (r.EDITIONID = 1 AND r.ATHLETEID = 1 AND r.DISCIPLINESID = 2)    -- valid
   OR (r.EDITIONID = 1 AND r.ATHLETEID = 4 AND r.DISCIPLINESID = 1);   -- invalid (100m Woman)
-- EXPECTED: "1 of 2 row(s) rejected"
SELECT * FROM EVENT__PARTICIPANTS WHERE EVENTID = 4;

PRINT '=== Q6: mixed batch update changing the key ===';
-- Joao (400m 2024) -> event 8 (400m Men heat 2024): valid
-- Mike (400m 2024) -> event 3 (100m Woman):         invalid
UPDATE ep
   SET EVENTID = CASE WHEN r.ATHLETEID = 1 THEN 8 ELSE 3 END
FROM EVENT__PARTICIPANTS ep
     JOIN ATHLETES_DISCIPLINES_REGISTRATION r ON r.REGISTRATIONID = ep.REGISTRATIONID
WHERE ep.EVENTID = 4 AND r.ATHLETEID IN (1, 2);
-- EXPECTED: "1 of 2 row(s) not updated"; Joao moves to event 8, Mike stays in event 4
SELECT * FROM EVENT__PARTICIPANTS WHERE EVENTID IN (3, 4, 8) ORDER BY EVENTID, REGISTRATIONID;

PRINT '=== Q6: invalid single update (2024 registration into a 2025 event) ===';
UPDATE ep SET EVENTID = 7
FROM EVENT__PARTICIPANTS ep
     JOIN ATHLETES_DISCIPLINES_REGISTRATION r ON r.REGISTRATIONID = ep.REGISTRATIONID
WHERE ep.EVENTID = 8 AND r.ATHLETEID = 1;
-- EXPECTED: severity 16 message, row unchanged
GO

/*------------------------------------------------------------*/
/* Q2 - Finishing positions                                   */
/*------------------------------------------------------------*/
PRINT '=== Q2 ===';
EXEC SP_UPDATE_FINISHING_POSITIONS;
-- EXPECTED: 17 rows updated (Joao in event 8 has no TimeMark and is not touched)
--   event 1: 9.90 -> 1, 9.95 -> 2, 9.95 -> 2
--   event 2: 9.80 -> 1, 9.85 -> 2, 9.85 -> 2
--   event 5: 9.80 -> 1, 9.80 -> 1, 9.90 -> 3
SELECT EVENTID, REGISTRATIONID, TIMEMARK, FINISHINGPOSITION
FROM EVENT__PARTICIPANTS ORDER BY EVENTID, FINISHINGPOSITION;
GO

/*------------------------------------------------------------*/
/* Q3 - World records                                         */
/*------------------------------------------------------------*/
PRINT '=== Q3: initial world records (Note 1) ===';
INSERT INTO WORLD_RECORDS (EVENTID, REGISTRATIONID, ISCURRENT)
SELECT v.ev, r.REGISTRATIONID, 1
FROM (VALUES
   (1, 1, 2, 1),   -- 100m Men:   Mike Brown 9.90 (event 1)
   (3, 1, 5, 1),   -- 100m Woman: Rita Gomes 10.85 (event 3)
   (4, 1, 3, 2)    -- 400m Men:   Kofi Mensah 43.90 (event 4)
) v(ev, ed, ath, disc)
JOIN ATHLETES_DISCIPLINES_REGISTRATION r
     ON r.EDITIONID = v.ed AND r.ATHLETEID = v.ath AND r.DISCIPLINESID = v.disc;

EXEC SP_UPDATE_WORLD_RECORDS;
-- EXPECTED: broken = 2, equalled = 1, first records = 0
--   100m Men:   event 2 9.80 breaks 9.90 (Joao); event 5 9.80 equals -> Joao + Kofi added
--   100m Woman: event 6 10.70 breaks 10.85 (Ana)
--   400m Men:   event 7 44.00 is worse -> nothing
SELECT wr.*, ep.TIMEMARK, e.DATE, e.CATEGORYID, e.DISCIPLINESID
FROM WORLD_RECORDS wr
     JOIN EVENT__PARTICIPANTS ep ON ep.EVENTID = wr.EVENTID AND ep.REGISTRATIONID = wr.REGISTRATIONID
     JOIN EVENTS e ON e.EVENTID = wr.EVENTID
ORDER BY e.DISCIPLINESID, e.CATEGORYID, e.DATE;

PRINT '=== Q3: run again (must change nothing) ===';
EXEC SP_UPDATE_WORLD_RECORDS;
-- EXPECTED: broken = 0, equalled = 0, first records = 0
GO

/*------------------------------------------------------------*/
/* Q1 - View                                                  */
/*------------------------------------------------------------*/
PRINT '=== Q1 ===';
SELECT * FROM VW_WORLD_RECORDS_SUMMARY ORDER BY DISCIPLINE_NAME, CATEGORY_NAME;
-- EXPECTED:
--   100m | Senior - Men   | 1 | 00:00:09.80 | Joao Costa, Kofi Mensah
--   100m | Senior - Woman | 1 | 00:00:10.70 | Ana Silva
--   400m | Senior - Men   | 0 | 00:00:43.90 | Kofi Mensah
--   400m | Senior - Woman | 0 | NULL        | NULL
GO
