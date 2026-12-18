IF OBJECT_ID('VW_WORLD_RECORDS_SUMMARY', 'V') IS NOT NULL
   DROP VIEW VW_WORLD_RECORDS_SUMMARY
GO
IF OBJECT_ID('SP_UPDATE_FINISHING_POSITIONS', 'P') IS NOT NULL
   DROP PROCEDURE SP_UPDATE_FINISHING_POSITIONS
GO
IF OBJECT_ID('SP_UPDATE_WORLD_RECORDS', 'P') IS NOT NULL
   DROP PROCEDURE SP_UPDATE_WORLD_RECORDS
GO
IF OBJECT_ID('TRG_TRAINED_BY_INS', 'TR') IS NOT NULL
   DROP TRIGGER TRG_TRAINED_BY_INS
GO
IF OBJECT_ID('TRG_TRAINED_BY_UPD', 'TR') IS NOT NULL
   DROP TRIGGER TRG_TRAINED_BY_UPD
GO
IF OBJECT_ID('TRG_REGISTRATION_SEX_INS', 'TR') IS NOT NULL
   DROP TRIGGER TRG_REGISTRATION_SEX_INS
GO
IF OBJECT_ID('TRG_REGISTRATION_SEX_UPD', 'TR') IS NOT NULL
   DROP TRIGGER TRG_REGISTRATION_SEX_UPD
GO
IF OBJECT_ID('TRG_EVENT_PARTICIPANTS_INS', 'TR') IS NOT NULL
   DROP TRIGGER TRG_EVENT_PARTICIPANTS_INS
GO
IF OBJECT_ID('TRG_EVENT_PARTICIPANTS_UPD', 'TR') IS NOT NULL
   DROP TRIGGER TRG_EVENT_PARTICIPANTS_UPD
GO

-- Question 1
CREATE OR ALTER VIEW VW_WORLD_RECORDS_SUMMARY
AS
WITH WR AS (
   SELECT e.CATEGORYID,
          e.DISCIPLINESID,
          wr.EVENTID,
          wr.ISCURRENT,
          ep.TIMEMARK,
          e.[DATE]       AS EVENT_DATE,
          r.ATHLETEID,
          p.PERSONNAME
   FROM WORLD_RECORDS wr
        JOIN EVENT__PARTICIPANTS ep
             ON  ep.EVENTID        = wr.EVENTID
             AND ep.REGISTRATIONID = wr.REGISTRATIONID
        JOIN EVENTS e
             ON  e.EVENTID = wr.EVENTID
        JOIN ATHLETES_DISCIPLINES_REGISTRATION r
             ON  r.REGISTRATIONID = wr.REGISTRATIONID
        JOIN PERSONS p
             ON  p.PERSONID = r.ATHLETEID
   WHERE ep.TIMEMARK IS NOT NULL
),
BROKEN AS (
   SELECT w.CATEGORYID,
          w.DISCIPLINESID,
          COUNT(DISTINCT w.EVENTID) AS TIMES_BROKEN
   FROM WR w
   WHERE EXISTS (
            SELECT 1
            FROM WR prev
            WHERE prev.CATEGORYID    = w.CATEGORYID
              AND prev.DISCIPLINESID = w.DISCIPLINESID
              AND (prev.EVENT_DATE < w.EVENT_DATE
                   OR (prev.EVENT_DATE = w.EVENT_DATE AND prev.EVENTID < w.EVENTID))
         )
     AND w.TIMEMARK < (
            SELECT MIN(prev.TIMEMARK)
            FROM WR prev
            WHERE prev.CATEGORYID    = w.CATEGORYID
              AND prev.DISCIPLINESID = w.DISCIPLINESID
              AND (prev.EVENT_DATE < w.EVENT_DATE
                   OR (prev.EVENT_DATE = w.EVENT_DATE AND prev.EVENTID < w.EVENTID))
         )
   GROUP BY w.CATEGORYID, w.DISCIPLINESID
),
CUR AS (
   SELECT CATEGORYID,
          DISCIPLINESID,
          MIN(TIMEMARK) AS CURRENT_RECORD
   FROM WR
   WHERE ISCURRENT = 1
   GROUP BY CATEGORYID, DISCIPLINESID
),
HOLDERS AS (
   SELECT DISTINCT
          g.CATEGORYID,
          g.DISCIPLINESID,
          STUFF((
             SELECT ', ' + h.PERSONNAME
             FROM (
                SELECT DISTINCT
                       CATEGORYID,
                       DISCIPLINESID,
                       ATHLETEID,
                       PERSONNAME
                FROM WR
                WHERE ISCURRENT = 1
             ) h
             WHERE h.CATEGORYID    = g.CATEGORYID
               AND h.DISCIPLINESID = g.DISCIPLINESID
             ORDER BY h.PERSONNAME
             FOR XML PATH(''), TYPE
          ).value('./text()[1]', 'nvarchar(max)'), 1, 2, '') AS RECORD_HOLDERS
   FROM WR g
   WHERE g.ISCURRENT = 1
)
SELECT d.DISCIPLINENAME                               AS DISCIPLINE_NAME,
       ISNULL(c.AGEGROUP + ' - ', '') + c.SEX         AS CATEGORY_NAME,
       ISNULL(b.TIMES_BROKEN, 0)                      AS TIMES_BROKEN,
       cur.CURRENT_RECORD,
       h.RECORD_HOLDERS
FROM DISCIPLINE_CATEGORIES dc
     JOIN DISCIPLINES d
          ON  d.DISCIPLINESID = dc.DISCIPLINESID
     JOIN CATEGORIES c
          ON  c.CATEGORYID = dc.CATEGORYID
     LEFT JOIN BROKEN b
          ON  b.CATEGORYID    = dc.CATEGORYID
          AND b.DISCIPLINESID = dc.DISCIPLINESID
     LEFT JOIN CUR cur
          ON  cur.CATEGORYID    = dc.CATEGORYID
          AND cur.DISCIPLINESID = dc.DISCIPLINESID
     LEFT JOIN HOLDERS h
          ON  h.CATEGORYID    = dc.CATEGORYID
          AND h.DISCIPLINESID = dc.DISCIPLINESID;
GO

-- Question 2
CREATE OR ALTER PROCEDURE SP_UPDATE_FINISHING_POSITIONS
AS
BEGIN
   SET NOCOUNT ON;

   BEGIN TRY
      DECLARE @Updated int = 0;

      ;WITH RANKED AS (
         SELECT EVENTID,
                REGISTRATIONID,
                RANK() OVER (
                   PARTITION BY EVENTID
                   ORDER BY TIMEMARK ASC
                ) AS POS
         FROM EVENT__PARTICIPANTS
         WHERE TIMEMARK IS NOT NULL
      )
      UPDATE ep
         SET FINISHINGPOSITION = rk.POS
      FROM EVENT__PARTICIPANTS ep
           JOIN RANKED rk
                ON  rk.EVENTID        = ep.EVENTID
                AND rk.REGISTRATIONID = ep.REGISTRATIONID
      WHERE ep.TIMEMARK IS NOT NULL
        AND ep.FINISHINGPOSITION IS NULL;

      SET @Updated = @@ROWCOUNT;

      PRINT 'SP_UPDATE_FINISHING_POSITIONS: ' + CAST(@Updated AS varchar(10))
            + ' participant(s) updated.';
   END TRY
   BEGIN CATCH
      DECLARE @ErrMsg nvarchar(4000) = ERROR_MESSAGE();
      RAISERROR('SP_UPDATE_FINISHING_POSITIONS failed: %s', 16, 1, @ErrMsg);
   END CATCH
END;
GO

-- Question 3
CREATE OR ALTER PROCEDURE SP_UPDATE_WORLD_RECORDS
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @EventID        numeric(18,0),
           @EventDate      datetime,
           @CategoryID     numeric(18,0),
           @DisciplineID   numeric(18,0),
           @BestMark       time,
           @RecordMark     time,
           @RecordDate     datetime,
           @RecordEventID  numeric(18,0),
           @InsertRecord   bit,
           @Broken         int = 0,
           @Equalled       int = 0,
           @FirstRecords   int = 0,
           @ErrMsg         nvarchar(4000);

   BEGIN TRY
      BEGIN TRANSACTION;

      DECLARE event_cursor CURSOR LOCAL STATIC FORWARD_ONLY FOR
         SELECT e.EVENTID,
                e.[DATE],
                e.CATEGORYID,
                e.DISCIPLINESID,
                MIN(ep.TIMEMARK) AS BEST_MARK
         FROM EVENTS e
              JOIN EVENT__PARTICIPANTS ep
                   ON ep.EVENTID = e.EVENTID
         WHERE ep.TIMEMARK IS NOT NULL
         GROUP BY e.EVENTID, e.[DATE], e.CATEGORYID, e.DISCIPLINESID
         ORDER BY e.[DATE] ASC, e.EVENTID ASC;

      OPEN event_cursor;
      FETCH NEXT FROM event_cursor
         INTO @EventID, @EventDate, @CategoryID, @DisciplineID, @BestMark;

      WHILE @@FETCH_STATUS = 0
      BEGIN
         SELECT @RecordMark    = NULL,
                @RecordDate    = NULL,
                @RecordEventID = NULL,
                @InsertRecord  = 0;

         SELECT @RecordMark = MIN(ep.TIMEMARK)
         FROM WORLD_RECORDS wr
              JOIN EVENT__PARTICIPANTS ep
                   ON  ep.EVENTID        = wr.EVENTID
                   AND ep.REGISTRATIONID = wr.REGISTRATIONID
              JOIN EVENTS e
                   ON e.EVENTID = wr.EVENTID
         WHERE wr.ISCURRENT    = 1
           AND e.CATEGORYID    = @CategoryID
           AND e.DISCIPLINESID = @DisciplineID;

         SELECT TOP (1)
                @RecordDate    = e.[DATE],
                @RecordEventID = e.EVENTID
         FROM WORLD_RECORDS wr
              JOIN EVENTS e
                   ON e.EVENTID = wr.EVENTID
         WHERE wr.ISCURRENT    = 1
           AND e.CATEGORYID    = @CategoryID
           AND e.DISCIPLINESID = @DisciplineID
         ORDER BY e.[DATE] ASC, e.EVENTID ASC;

         IF @RecordMark IS NULL
         BEGIN
            SET @InsertRecord = 1;
            SET @FirstRecords = @FirstRecords + 1;
         END
         ELSE IF @EventDate > @RecordDate
              OR (@EventDate = @RecordDate AND @EventID > @RecordEventID)
         BEGIN
            IF @BestMark < @RecordMark
            BEGIN
               UPDATE wr
                  SET ISCURRENT = 0
               FROM WORLD_RECORDS wr
                    JOIN EVENTS e
                         ON e.EVENTID = wr.EVENTID
               WHERE wr.ISCURRENT    = 1
                 AND e.CATEGORYID    = @CategoryID
                 AND e.DISCIPLINESID = @DisciplineID;

               SET @InsertRecord = 1;
               SET @Broken = @Broken + 1;
            END
            ELSE IF @BestMark = @RecordMark
            BEGIN
               SET @InsertRecord = 1;
               SET @Equalled = @Equalled + 1;
            END
         END

         IF @InsertRecord = 1
         BEGIN
            INSERT INTO WORLD_RECORDS (EVENTID, REGISTRATIONID, ISCURRENT)
            SELECT ep.EVENTID,
                   ep.REGISTRATIONID,
                   1
            FROM EVENT__PARTICIPANTS ep
            WHERE ep.EVENTID  = @EventID
              AND ep.TIMEMARK = @BestMark
              AND NOT EXISTS (
                 SELECT 1
                 FROM WORLD_RECORDS x
                 WHERE x.EVENTID        = ep.EVENTID
                   AND x.REGISTRATIONID = ep.REGISTRATIONID
              );
         END

         FETCH NEXT FROM event_cursor
            INTO @EventID, @EventDate, @CategoryID, @DisciplineID, @BestMark;
      END

      CLOSE event_cursor;
      DEALLOCATE event_cursor;

      COMMIT TRANSACTION;

      PRINT 'SP_UPDATE_WORLD_RECORDS: records broken = ' + CAST(@Broken AS varchar(10))
            + ', records equalled = ' + CAST(@Equalled AS varchar(10))
            + ', first records created = ' + CAST(@FirstRecords AS varchar(10)) + '.';
   END TRY
   BEGIN CATCH
      IF CURSOR_STATUS('local', 'event_cursor') >= 0
         CLOSE event_cursor;

      IF CURSOR_STATUS('local', 'event_cursor') IN (0, 1)
         DEALLOCATE event_cursor;

      IF @@TRANCOUNT > 0
         ROLLBACK TRANSACTION;

      SET @ErrMsg = 'SP_UPDATE_WORLD_RECORDS failed: ' + ERROR_MESSAGE();
      RAISERROR(@ErrMsg, 16, 1);
   END CATCH
END;
GO

-- Question 4
CREATE OR ALTER TRIGGER TRG_TRAINED_BY_INS
ON TRAINED_BY
INSTEAD OF INSERT
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   SELECT @Rejected = COUNT(*)
   FROM inserted
   WHERE ATHLETEID = COACHID;

   INSERT INTO TRAINED_BY (ATHLETEID, COACHID, STARTDATE, ENDDATE)
   SELECT ATHLETEID, COACHID, STARTDATE, ENDDATE
   FROM inserted
   WHERE ATHLETEID IS NULL
      OR COACHID IS NULL
      OR ATHLETEID <> COACHID;

   IF @Rejected > 0
      RAISERROR('TRAINED_BY: %d of %d row(s) rejected - an athlete cannot be their own coach.',
                16, 1, @Rejected, @Total);
END;
GO

CREATE OR ALTER TRIGGER TRG_TRAINED_BY_UPD
ON TRAINED_BY
INSTEAD OF UPDATE
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   -- Match updated rows using HISTORYID (requires single-row or identifiable key mapping)
   SELECT @Rejected = COUNT(*)
   FROM inserted i
   WHERE i.ATHLETEID = i.COACHID;

   UPDATE tb
      SET ATHLETEID = i.ATHLETEID,
          COACHID   = i.COACHID,
          STARTDATE = i.STARTDATE,
          ENDDATE   = i.ENDDATE
   FROM TRAINED_BY tb
        JOIN inserted i
             ON i.HISTORYID = tb.HISTORYID
   WHERE i.ATHLETEID IS NULL
      OR i.COACHID IS NULL
      OR i.ATHLETEID <> i.COACHID;

   IF @Rejected > 0
      RAISERROR('TRAINED_BY: %d of %d row(s) rejected - an athlete cannot be their own coach.',
                16, 1, @Rejected, @Total);
END;
GO

-- Question 5
CREATE OR ALTER TRIGGER TRG_REGISTRATION_SEX_INS
ON ATHLETES_DISCIPLINES_REGISTRATION
INSTEAD OF INSERT
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   SELECT @Rejected = COUNT(*)
   FROM inserted i
        JOIN ATHLETES   a ON a.PERSONID   = i.ATHLETEID
        JOIN CATEGORIES c ON c.CATEGORYID = i.CATEGORYID
   WHERE a.SEX <> c.SEX;

   INSERT INTO ATHLETES_DISCIPLINES_REGISTRATION (EDITIONID, ATHLETEID, CATEGORYID, DISCIPLINESID)
   SELECT i.EDITIONID, i.ATHLETEID, i.CATEGORYID, i.DISCIPLINESID
   FROM inserted i
        LEFT JOIN ATHLETES   a ON a.PERSONID   = i.ATHLETEID
        LEFT JOIN CATEGORIES c ON c.CATEGORYID = i.CATEGORYID
   WHERE a.PERSONID IS NULL
      OR c.CATEGORYID IS NULL
      OR a.SEX = c.SEX;

   IF @Rejected > 0
      RAISERROR('ATHLETES_DISCIPLINES_REGISTRATION: %d of %d row(s) rejected - athlete sex differs from category sex.',
                16, 1, @Rejected, @Total);
END;
GO

CREATE OR ALTER TRIGGER TRG_REGISTRATION_SEX_UPD
ON ATHLETES_DISCIPLINES_REGISTRATION
AFTER UPDATE
AS
BEGIN
   SET NOCOUNT ON;

   IF TRIGGER_NESTLEVEL(@@PROCID) > 1 RETURN;

   DECLARE @Total int, @Rejected int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   DECLARE @Invalid TABLE (REGISTRATIONID numeric(18,0) NOT NULL);

   INSERT INTO @Invalid (REGISTRATIONID)
   SELECT DISTINCT i.REGISTRATIONID
   FROM inserted i
        JOIN ATHLETES   a ON a.PERSONID   = i.ATHLETEID
        JOIN CATEGORIES c ON c.CATEGORYID = i.CATEGORYID
   WHERE a.SEX <> c.SEX;

   SET @Rejected = @@ROWCOUNT;

   IF @Rejected > 0
   BEGIN
      UPDATE r
         SET EDITIONID     = d.EDITIONID,
             ATHLETEID     = d.ATHLETEID,
             CATEGORYID    = d.CATEGORYID,
             DISCIPLINESID = d.DISCIPLINESID
      FROM ATHLETES_DISCIPLINES_REGISTRATION r
           JOIN @Invalid x ON x.REGISTRATIONID = r.REGISTRATIONID
           JOIN deleted  d ON d.REGISTRATIONID = r.REGISTRATIONID;

      RAISERROR('ATHLETES_DISCIPLINES_REGISTRATION: %d of %d row(s) not updated - athlete sex differs from category sex.',
                16, 1, @Rejected, @Total);
   END
END;
GO

-- Question 6
CREATE OR ALTER TRIGGER TRG_EVENT_PARTICIPANTS_INS
ON EVENT__PARTICIPANTS
INSTEAD OF INSERT
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   SELECT @Rejected = COUNT(*)
   FROM inserted i
        JOIN EVENTS e
             ON e.EVENTID = i.EVENTID
        JOIN ATHLETES_DISCIPLINES_REGISTRATION r
             ON r.REGISTRATIONID = i.REGISTRATIONID
   WHERE r.EDITIONID     <> e.EDITIONID
      OR r.CATEGORYID    <> e.CATEGORYID
      OR r.DISCIPLINESID <> e.DISCIPLINESID;

   INSERT INTO EVENT__PARTICIPANTS
          (EVENTID, REGISTRATIONID, LANENUMBER, TIMEMARK, FINISHINGPOSITION, BIBNUMBER)
   SELECT i.EVENTID,
          i.REGISTRATIONID,
          i.LANENUMBER,
          i.TIMEMARK,
          i.FINISHINGPOSITION,
          i.BIBNUMBER
   FROM inserted i
        LEFT JOIN EVENTS e
             ON e.EVENTID = i.EVENTID
        LEFT JOIN ATHLETES_DISCIPLINES_REGISTRATION r
             ON r.REGISTRATIONID = i.REGISTRATIONID
   WHERE e.EVENTID IS NULL
      OR r.REGISTRATIONID IS NULL
      OR (    r.EDITIONID     = e.EDITIONID
          AND r.CATEGORYID    = e.CATEGORYID
          AND r.DISCIPLINESID = e.DISCIPLINESID);

   IF @Rejected > 0
      RAISERROR('EVENT__PARTICIPANTS: %d of %d row(s) rejected - registration edition/category/discipline differs from the event.',
                16, 1, @Rejected, @Total);
END;
GO

CREATE OR ALTER TRIGGER TRG_EVENT_PARTICIPANTS_UPD
ON EVENT__PARTICIPANTS
INSTEAD OF UPDATE
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   IF NOT UPDATE(EVENTID) AND NOT UPDATE(REGISTRATIONID)
   BEGIN
      UPDATE ep
         SET LANENUMBER        = i.LANENUMBER,
             TIMEMARK          = i.TIMEMARK,
             FINISHINGPOSITION = i.FINISHINGPOSITION,
             BIBNUMBER         = i.BIBNUMBER
      FROM EVENT__PARTICIPANTS ep
           JOIN inserted i
                ON  i.EVENTID        = ep.EVENTID
                AND i.REGISTRATIONID = ep.REGISTRATIONID;
      RETURN;
   END

   DECLARE @uE bit = 0, @uR bit = 0, @uL bit = 0, @uT bit = 0, @uF bit = 0, @uB bit = 0;
   IF UPDATE(EVENTID)           SET @uE = 1;
   IF UPDATE(REGISTRATIONID)    SET @uR = 1;
   IF UPDATE(LANENUMBER)        SET @uL = 1;
   IF UPDATE(TIMEMARK)          SET @uT = 1;
   IF UPDATE(FINISHINGPOSITION) SET @uF = 1;
   IF UPDATE(BIBNUMBER)         SET @uB = 1;

   DECLARE @Pairs TABLE (
      OLD_EVENTID        numeric(18,0) NOT NULL,
      OLD_REGISTRATIONID numeric(18,0) NOT NULL,
      EVENTID            numeric(18,0) NOT NULL,
      REGISTRATIONID     numeric(18,0) NOT NULL,
      LANENUMBER         smallint      NULL,
      TIMEMARK           time          NULL,
      FINISHINGPOSITION  smallint      NULL,
      BIBNUMBER          smallint      NULL,
      IS_VALID           bit           NOT NULL DEFAULT 0
   );

   ;WITH D AS (
      SELECT d.*,
             ROW_NUMBER() OVER (
                PARTITION BY CASE WHEN @uE = 0 THEN d.EVENTID           END,
                             CASE WHEN @uR = 0 THEN d.REGISTRATIONID    END,
                             CASE WHEN @uL = 0 THEN d.LANENUMBER        END,
                             CASE WHEN @uT = 0 THEN d.TIMEMARK          END,
                             CASE WHEN @uF = 0 THEN d.FINISHINGPOSITION END,
                             CASE WHEN @uB = 0 THEN d.BIBNUMBER         END
                ORDER BY d.EVENTID, d.REGISTRATIONID) AS RN
      FROM deleted d
   ),
   I AS (
      SELECT i.*,
             ROW_NUMBER() OVER (
                PARTITION BY CASE WHEN @uE = 0 THEN i.EVENTID           END,
                             CASE WHEN @uR = 0 THEN i.REGISTRATIONID    END,
                             CASE WHEN @uL = 0 THEN i.LANENUMBER        END,
                             CASE WHEN @uT = 0 THEN i.TIMEMARK          END,
                             CASE WHEN @uF = 0 THEN i.FINISHINGPOSITION END,
                             CASE WHEN @uB = 0 THEN i.BIBNUMBER         END
                ORDER BY i.EVENTID, i.REGISTRATIONID) AS RN
      FROM inserted i
   )
   INSERT INTO @Pairs (OLD_EVENTID, OLD_REGISTRATIONID, EVENTID, REGISTRATIONID,
                       LANENUMBER, TIMEMARK, FINISHINGPOSITION, BIBNUMBER)
   SELECT D.EVENTID,
          D.REGISTRATIONID,
          I.EVENTID,
          I.REGISTRATIONID,
          I.LANENUMBER,
          I.TIMEMARK,
          I.FINISHINGPOSITION,
          I.BIBNUMBER
   FROM D
        JOIN I
          ON  I.RN = D.RN
          AND (@uE = 1 OR I.EVENTID        = D.EVENTID)
          AND (@uR = 1 OR I.REGISTRATIONID = D.REGISTRATIONID)
          AND (@uL = 1 OR I.LANENUMBER        = D.LANENUMBER
                       OR (I.LANENUMBER        IS NULL AND D.LANENUMBER        IS NULL))
          AND (@uT = 1 OR I.TIMEMARK          = D.TIMEMARK
                       OR (I.TIMEMARK          IS NULL AND D.TIMEMARK          IS NULL))
          AND (@uF = 1 OR I.FINISHINGPOSITION = D.FINISHINGPOSITION
                       OR (I.FINISHINGPOSITION IS NULL AND D.FINISHINGPOSITION IS NULL))
          AND (@uB = 1 OR I.BIBNUMBER         = D.BIBNUMBER
                       OR (I.BIBNUMBER         IS NULL AND D.BIBNUMBER         IS NULL));

   UPDATE p
      SET IS_VALID = 1
   FROM @Pairs p
        LEFT JOIN EVENTS e
             ON e.EVENTID = p.EVENTID
        LEFT JOIN ATHLETES_DISCIPLINES_REGISTRATION r
             ON r.REGISTRATIONID = p.REGISTRATIONID
   WHERE e.EVENTID IS NULL
      OR r.REGISTRATIONID IS NULL
      OR (    r.EDITIONID     = e.EDITIONID
          AND r.CATEGORYID    = e.CATEGORYID
          AND r.DISCIPLINESID = e.DISCIPLINESID);

   SELECT @Rejected = COUNT(*)
   FROM inserted i
        JOIN EVENTS e
             ON e.EVENTID = i.EVENTID
        JOIN ATHLETES_DISCIPLINES_REGISTRATION r
             ON r.REGISTRATIONID = i.REGISTRATIONID
   WHERE r.EDITIONID     <> e.EDITIONID
      OR r.CATEGORYID    <> e.CATEGORYID
      OR r.DISCIPLINESID <> e.DISCIPLINESID;

   UPDATE ep
      SET EVENTID           = p.EVENTID,
          REGISTRATIONID    = p.REGISTRATIONID,
          LANENUMBER        = p.LANENUMBER,
          TIMEMARK          = p.TIMEMARK,
          FINISHINGPOSITION = p.FINISHINGPOSITION,
          BIBNUMBER         = p.BIBNUMBER
   FROM EVENT__PARTICIPANTS ep
        JOIN @Pairs p
             ON  p.OLD_EVENTID        = ep.EVENTID
             AND p.OLD_REGISTRATIONID = ep.REGISTRATIONID
   WHERE p.IS_VALID = 1;

   IF @Rejected > 0
      RAISERROR('EVENT__PARTICIPANTS: %d of %d row(s) not updated - registration edition/category/discipline differs from the event.',
                16, 1, @Rejected, @Total);
END;
GO