/*==============================================================*/
/* Databases I / Databases (2025-2026) - Final Project Part II   */
/* Individual running track events                               */
/*                                                              */
/* Run AFTER "Athletics_SQL__Project_Solution.sql" (creates the  */
/* tables), on the same database.                                */
/*                                                              */
/* Contents                                                     */
/*   Q1 - View   VW_WORLD_RECORDS_SUMMARY                        */
/*   Q2 - Proc   SP_UPDATE_FINISHING_POSITIONS                   */
/*   Q3 - Proc   SP_UPDATE_WORLD_RECORDS                         */
/*   Q4 - Trig   TRG_TRAINED_BY_INS / TRG_TRAINED_BY_UPD         */
/*   Q5 - Trig   TRG_REGISTRATION_SEX_INS / _UPD                 */
/*   Q6 - Trig   TRG_EVENT_PARTICIPANTS_INS / _UPD               */
/*                                                              */
/* Batch policy (all triggers): in a multi-row INSERT/UPDATE,    */
/* the valid rows are applied and only the invalid rows are      */
/* discarded. Nothing is rolled back. A message reports how many */
/* rows were rejected: severity 10 (informational) when some     */
/* rows went through, severity 16 when every row was rejected.   */
/* Neither severity rolls back the transaction.                  */
/*                                                              */
/* Requires SQL Server 2017+ (STRING_AGG in the Q1 view).        */
/*==============================================================*/


/*==============================================================*/
/* Drop objects if they already exist (makes the script re-run)  */
/*==============================================================*/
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


/*==============================================================*/
/* Q1 - View: world records per discipline-category              */
/*                                                              */
/* For every row in DISCIPLINE_CATEGORIES (LEFT JOINs, so pairs  */
/* without records still appear):                                */
/*   TIMES_BROKEN   - number of times the record was broken.     */
/*                    A record counts as a "break" when its mark */
/*                    is strictly better (lower) than the best   */
/*                    mark among all records of an earlier date. */
/*                    The first record has no earlier record, so */
/*                    it is not counted; an equal mark is not    */
/*                    strictly lower, so it is not counted.      */
/*                    Several holders tied in the same event     */
/*                    count as one break (COUNT DISTINCT event). */
/*   CURRENT_RECORD - TimeMark of the current record             */
/*                    (IsCurrent = 1).                           */
/*   RECORD_HOLDERS - name(s) of the current holder(s).          */
/*==============================================================*/
CREATE VIEW VW_WORLD_RECORDS_SUMMARY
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
),
BROKEN AS (
   SELECT w.CATEGORYID,
          w.DISCIPLINESID,
          COUNT(DISTINCT w.EVENTID) AS TIMES_BROKEN
   FROM WR w
   WHERE w.TIMEMARK < (SELECT MIN(prev.TIMEMARK)
                       FROM WR prev
                       WHERE prev.CATEGORYID    = w.CATEGORYID
                         AND prev.DISCIPLINESID = w.DISCIPLINESID
                         AND prev.EVENT_DATE    < w.EVENT_DATE)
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
   SELECT h.CATEGORYID,
          h.DISCIPLINESID,
          STRING_AGG(h.PERSONNAME, ', ') WITHIN GROUP (ORDER BY h.PERSONNAME) AS RECORD_HOLDERS
   FROM (SELECT DISTINCT CATEGORYID, DISCIPLINESID, ATHLETEID, PERSONNAME
         FROM WR
         WHERE ISCURRENT = 1) h
   GROUP BY h.CATEGORYID, h.DISCIPLINESID
)
SELECT d.DISCIPLINENAME                                       AS DISCIPLINE_NAME,
       ISNULL(c.AGEGROUP + ' - ', '') + c.SEX                 AS CATEGORY_NAME,
       ISNULL(b.TIMES_BROKEN, 0)                              AS TIMES_BROKEN,
       cur.CURRENT_RECORD,
       h.RECORD_HOLDERS
FROM DISCIPLINE_CATEGORIES dc
     JOIN DISCIPLINES d ON d.DISCIPLINESID = dc.DISCIPLINESID
     JOIN CATEGORIES  c ON c.CATEGORYID    = dc.CATEGORYID
     LEFT JOIN BROKEN  b   ON b.CATEGORYID   = dc.CATEGORYID AND b.DISCIPLINESID   = dc.DISCIPLINESID
     LEFT JOIN CUR     cur ON cur.CATEGORYID = dc.CATEGORYID AND cur.DISCIPLINESID = dc.DISCIPLINESID
     LEFT JOIN HOLDERS h   ON h.CATEGORYID   = dc.CATEGORYID AND h.DISCIPLINESID   = dc.DISCIPLINESID
GO


/*==============================================================*/
/* Q2 - Stored procedure: finishing positions                    */
/*                                                              */
/* Every participant with a TimeMark and no FinishingPosition    */
/* gets a position within their event. RANK() gives the best     */
/* (lowest) time position 1, and equal times share a position    */
/* with gaps after them (1, 2, 2, 4).                            */
/* The ranking covers every participant of the event that has a  */
/* TimeMark, so positions stay consistent with any that were     */
/* already filled in. Only the rows missing a position change.   */
/*==============================================================*/
CREATE PROCEDURE SP_UPDATE_FINISHING_POSITIONS
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Updated int;

   -- Counted first: the INSTEAD OF UPDATE trigger (Q6) runs during the UPDATE
   SELECT @Updated = COUNT(*)
   FROM EVENT__PARTICIPANTS
   WHERE TIMEMARK IS NOT NULL
     AND FINISHINGPOSITION IS NULL;

   ;WITH RANKED AS (
      SELECT EVENTID,
             REGISTRATIONID,
             RANK() OVER (PARTITION BY EVENTID ORDER BY TIMEMARK ASC) AS POS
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

   PRINT 'SP_UPDATE_FINISHING_POSITIONS: ' + CAST(@Updated AS varchar(10))
         + ' participant(s) updated.';
END
GO


/*==============================================================*/
/* Q3 - Stored procedure: populate / update WORLD_RECORDS        */
/*                                                              */
/* Events are processed in chronological order (Date, then       */
/* EventID to break ties). For each event that has at least one  */
/* TimeMark:                                                     */
/*   - read the current record(s) of the event's                 */
/*     discipline-category (IsCurrent = 1): mark, and the        */
/*     date/event of the most recent current record;             */
/*   - skip the event unless it took place after that record;    */
/*   - best mark better than the record -> IsCurrent = 0 on the  */
/*     current record(s) and insert the new record;              */
/*   - best mark equal to the record    -> insert a new current  */
/*     record and keep the existing one(s);                      */
/*   - worse mark                       -> nothing.              */
/* When several athletes share the best mark of the event, each  */
/* of them gets a record row.                                    */
/* Extra: if a discipline-category has no current record (Note 1 */
/* says this does not happen), the best mark of its first event  */
/* becomes the first record.                                     */
/* The procedure can be re-run safely: events already processed  */
/* are never newer than the current record, and the same         */
/* (EventID, RegistrationID) pair is never inserted twice.       */
/*==============================================================*/
CREATE PROCEDURE SP_UPDATE_WORLD_RECORDS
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
              JOIN EVENT__PARTICIPANTS ep ON ep.EVENTID = e.EVENTID
         WHERE ep.TIMEMARK IS NOT NULL
         GROUP BY e.EVENTID, e.[DATE], e.CATEGORYID, e.DISCIPLINESID
         ORDER BY e.[DATE], e.EVENTID;

      OPEN event_cursor;
      FETCH NEXT FROM event_cursor
         INTO @EventID, @EventDate, @CategoryID, @DisciplineID, @BestMark;

      WHILE @@FETCH_STATUS = 0
      BEGIN
         SELECT @RecordMark = NULL, @RecordDate = NULL, @RecordEventID = NULL,
                @InsertRecord = 0;

         -- Current record mark of this discipline-category
         SELECT @RecordMark = MIN(ep.TIMEMARK)
         FROM WORLD_RECORDS wr
              JOIN EVENT__PARTICIPANTS ep
                   ON  ep.EVENTID        = wr.EVENTID
                   AND ep.REGISTRATIONID = wr.REGISTRATIONID
              JOIN EVENTS e ON e.EVENTID = wr.EVENTID
         WHERE wr.ISCURRENT    = 1
           AND e.CATEGORYID    = @CategoryID
           AND e.DISCIPLINESID = @DisciplineID;

         -- Most recent event holding a current record
         SELECT TOP (1)
                @RecordDate    = e.[DATE],
                @RecordEventID = e.EVENTID
         FROM WORLD_RECORDS wr
              JOIN EVENTS e ON e.EVENTID = wr.EVENTID
         WHERE wr.ISCURRENT    = 1
           AND e.CATEGORYID    = @CategoryID
           AND e.DISCIPLINESID = @DisciplineID
         ORDER BY e.[DATE] DESC, e.EVENTID DESC;

         IF @RecordMark IS NULL
         BEGIN
            -- No current record yet: this event sets the first one
            SET @InsertRecord = 1;
            SET @FirstRecords = @FirstRecords + 1;
         END
         ELSE IF @EventDate > @RecordDate
              OR (@EventDate = @RecordDate AND @EventID > @RecordEventID)
         BEGIN
            IF @BestMark < @RecordMark
            BEGIN
               -- a) Better mark: retire the current record(s)
               UPDATE wr
                  SET ISCURRENT = 0
               FROM WORLD_RECORDS wr
                    JOIN EVENTS e ON e.EVENTID = wr.EVENTID
               WHERE wr.ISCURRENT    = 1
                 AND e.CATEGORYID    = @CategoryID
                 AND e.DISCIPLINESID = @DisciplineID;

               SET @InsertRecord = 1;
               SET @Broken = @Broken + 1;
            END
            ELSE IF @BestMark = @RecordMark
            BEGIN
               -- b) Equal mark: keep the existing record(s)
               SET @InsertRecord = 1;
               SET @Equalled = @Equalled + 1;
            END
         END

         IF @InsertRecord = 1
         BEGIN
            INSERT INTO WORLD_RECORDS (EVENTID, REGISTRATIONID, ISCURRENT)
            SELECT ep.EVENTID, ep.REGISTRATIONID, 1
            FROM EVENT__PARTICIPANTS ep
            WHERE ep.EVENTID  = @EventID
              AND ep.TIMEMARK = @BestMark
              AND NOT EXISTS (SELECT 1
                              FROM WORLD_RECORDS x
                              WHERE x.EVENTID        = ep.EVENTID
                                AND x.REGISTRATIONID = ep.REGISTRATIONID);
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
      BEGIN
         CLOSE event_cursor;
         DEALLOCATE event_cursor;
      END
      ELSE IF CURSOR_STATUS('local', 'event_cursor') = -1
         DEALLOCATE event_cursor;

      IF @@TRANCOUNT > 0
         ROLLBACK TRANSACTION;

      SET @ErrMsg = 'SP_UPDATE_WORLD_RECORDS failed: ' + ERROR_MESSAGE();
      RAISERROR(@ErrMsg, 16, 1);
   END CATCH
END
GO


/*==============================================================*/
/* Q4 - TRAINED_BY: an athlete cannot be their own coach         */
/*                                                              */
/* AFTER triggers. HISTORYID is an IDENTITY, so it cannot change */
/* in an UPDATE and the inserted/deleted rows match on it:       */
/*   INSERT -> delete only the invalid rows that were inserted;  */
/*   UPDATE -> restore only the invalid rows to their old values.*/
/* TRIGGER_NESTLEVEL guard: the restoring UPDATE does not fire   */
/* this trigger again, even with RECURSIVE_TRIGGERS ON.          */
/*==============================================================*/
CREATE TRIGGER TRG_TRAINED_BY_INS
ON TRAINED_BY
AFTER INSERT
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int, @Sev int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   SELECT @Rejected = COUNT(*) FROM inserted WHERE ATHLETEID = COACHID;

   IF @Rejected > 0
   BEGIN
      DELETE tb
      FROM TRAINED_BY tb
           JOIN inserted i ON i.HISTORYID = tb.HISTORYID
      WHERE i.ATHLETEID = i.COACHID;

      SET @Sev = CASE WHEN @Rejected = @Total THEN 16 ELSE 10 END;
      RAISERROR('TRAINED_BY: %d of %d row(s) rejected - an athlete cannot be their own coach.',
                @Sev, 1, @Rejected, @Total);
   END
END
GO

CREATE TRIGGER TRG_TRAINED_BY_UPD
ON TRAINED_BY
AFTER UPDATE
AS
BEGIN
   SET NOCOUNT ON;

   IF TRIGGER_NESTLEVEL(@@PROCID) > 1 RETURN;

   DECLARE @Total int, @Rejected int, @Sev int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   SELECT @Rejected = COUNT(*) FROM inserted WHERE ATHLETEID = COACHID;

   IF @Rejected > 0
   BEGIN
      UPDATE tb
         SET ATHLETEID = d.ATHLETEID,
             COACHID   = d.COACHID,
             STARTDATE = d.STARTDATE,
             ENDDATE   = d.ENDDATE
      FROM TRAINED_BY tb
           JOIN inserted i ON i.HISTORYID = tb.HISTORYID
           JOIN deleted  d ON d.HISTORYID = i.HISTORYID
      WHERE i.ATHLETEID = i.COACHID;

      SET @Sev = CASE WHEN @Rejected = @Total THEN 16 ELSE 10 END;
      RAISERROR('TRAINED_BY: %d of %d row(s) not updated - an athlete cannot be their own coach.',
                @Sev, 1, @Rejected, @Total);
   END
END
GO


/*==============================================================*/
/* Q5 - ATHLETES_DISCIPLINES_REGISTRATION:                       */
/*      athlete sex must equal category sex                      */
/*                                                              */
/* Same approach as Q4. REGISTRATIONID is an IDENTITY, so the    */
/* rows match on it. AFTER triggers also keep explicit           */
/* REGISTRATIONID values working under SET IDENTITY_INSERT ON.   */
/* The foreign keys have already been checked when these         */
/* triggers run, so the athlete and the category both exist.     */
/*==============================================================*/
CREATE TRIGGER TRG_REGISTRATION_SEX_INS
ON ATHLETES_DISCIPLINES_REGISTRATION
AFTER INSERT
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Rejected int, @Sev int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   DECLARE @Invalid TABLE (REGISTRATIONID numeric(18,0) PRIMARY KEY);

   INSERT INTO @Invalid (REGISTRATIONID)
   SELECT i.REGISTRATIONID
   FROM inserted i
        JOIN ATHLETES   a ON a.PERSONID   = i.ATHLETEID
        JOIN CATEGORIES c ON c.CATEGORYID = i.CATEGORYID
   WHERE a.SEX <> c.SEX;

   SET @Rejected = @@ROWCOUNT;

   IF @Rejected > 0
   BEGIN
      DELETE r
      FROM ATHLETES_DISCIPLINES_REGISTRATION r
           JOIN @Invalid x ON x.REGISTRATIONID = r.REGISTRATIONID;

      SET @Sev = CASE WHEN @Rejected = @Total THEN 16 ELSE 10 END;
      RAISERROR('ATHLETES_DISCIPLINES_REGISTRATION: %d of %d row(s) rejected - athlete sex differs from category sex.',
                @Sev, 1, @Rejected, @Total);
   END
END
GO

CREATE TRIGGER TRG_REGISTRATION_SEX_UPD
ON ATHLETES_DISCIPLINES_REGISTRATION
AFTER UPDATE
AS
BEGIN
   SET NOCOUNT ON;

   IF TRIGGER_NESTLEVEL(@@PROCID) > 1 RETURN;

   DECLARE @Total int, @Rejected int, @Sev int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   DECLARE @Invalid TABLE (REGISTRATIONID numeric(18,0) PRIMARY KEY);

   INSERT INTO @Invalid (REGISTRATIONID)
   SELECT i.REGISTRATIONID
   FROM inserted i
        JOIN ATHLETES   a ON a.PERSONID   = i.ATHLETEID
        JOIN CATEGORIES c ON c.CATEGORYID = i.CATEGORYID
   WHERE a.SEX <> c.SEX;

   SET @Rejected = @@ROWCOUNT;

   IF @Rejected > 0
   BEGIN
      -- Restore the invalid rows to their old values
      UPDATE r
         SET EDITIONID     = d.EDITIONID,
             ATHLETEID     = d.ATHLETEID,
             CATEGORYID    = d.CATEGORYID,
             DISCIPLINESID = d.DISCIPLINESID
      FROM ATHLETES_DISCIPLINES_REGISTRATION r
           JOIN @Invalid x ON x.REGISTRATIONID = r.REGISTRATIONID
           JOIN deleted  d ON d.REGISTRATIONID = r.REGISTRATIONID;

      SET @Sev = CASE WHEN @Rejected = @Total THEN 16 ELSE 10 END;
      RAISERROR('ATHLETES_DISCIPLINES_REGISTRATION: %d of %d row(s) not updated - athlete sex differs from category sex.',
                @Sev, 1, @Rejected, @Total);
   END
END
GO


/*==============================================================*/
/* Q6 - EVENT__PARTICIPANTS: the registration must have the same */
/*      edition, category and discipline as the event            */
/*                                                              */
/* INSTEAD OF triggers. The primary key (EVENTID,                */
/* REGISTRATIONID) is exactly what this rule checks, so an       */
/* UPDATE can change it, and inserted/deleted cannot simply be   */
/* matched on the key.                                           */
/*                                                              */
/* INSERT: only the consistent rows are inserted.                */
/*                                                              */
/* UPDATE: each new row (inserted) is paired with its old row    */
/* (deleted). The pair must agree on every column the statement  */
/* did not change, and ROW_NUMBER breaks the remaining ties. In  */
/* practice:                                                     */
/*  - SET EVENTID = ...        -> pairs on REGISTRATIONID (+...) */
/*  - SET REGISTRATIONID = ... -> pairs on EVENTID (+...)        */
/*  - key not changed          -> pairs on the primary key       */
/* The rule is checked only when EVENTID or REGISTRATIONID is    */
/* changed: if neither changes, the consistency cannot change.   */
/* Only the valid pairs are applied to the table.                */
/* Rows whose event or registration does not exist are also      */
/* rejected.                                                     */
/*==============================================================*/
CREATE TRIGGER TRG_EVENT_PARTICIPANTS_INS
ON EVENT__PARTICIPANTS
INSTEAD OF INSERT
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Accepted int, @Rejected int, @Sev int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   INSERT INTO EVENT__PARTICIPANTS
          (EVENTID, REGISTRATIONID, LANENUMBER, TIMEMARK, FINISHINGPOSITION, BIBNUMBER)
   SELECT i.EVENTID, i.REGISTRATIONID, i.LANENUMBER, i.TIMEMARK, i.FINISHINGPOSITION, i.BIBNUMBER
   FROM inserted i
        JOIN EVENTS e
             ON e.EVENTID = i.EVENTID
        JOIN ATHLETES_DISCIPLINES_REGISTRATION r
             ON r.REGISTRATIONID = i.REGISTRATIONID
   WHERE r.EDITIONID     = e.EDITIONID
     AND r.CATEGORYID    = e.CATEGORYID
     AND r.DISCIPLINESID = e.DISCIPLINESID;

   SET @Accepted = @@ROWCOUNT;
   SET @Rejected = @Total - @Accepted;

   IF @Rejected > 0
   BEGIN
      SET @Sev = CASE WHEN @Accepted = 0 THEN 16 ELSE 10 END;
      RAISERROR('EVENT__PARTICIPANTS: %d of %d row(s) rejected - registration edition/category/discipline differs from the event.',
                @Sev, 1, @Rejected, @Total);
   END
END
GO

CREATE TRIGGER TRG_EVENT_PARTICIPANTS_UPD
ON EVENT__PARTICIPANTS
INSTEAD OF UPDATE
AS
BEGIN
   SET NOCOUNT ON;

   DECLARE @Total int, @Accepted int, @Rejected int, @Sev int;

   SELECT @Total = COUNT(*) FROM inserted;
   IF @Total = 0 RETURN;

   -- Which columns appear in the SET clause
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

   -- Pair each old row with its new row (see header comment)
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
   SELECT D.EVENTID, D.REGISTRATIONID, I.EVENTID, I.REGISTRATIONID,
          I.LANENUMBER, I.TIMEMARK, I.FINISHINGPOSITION, I.BIBNUMBER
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

   IF @uE = 0 AND @uR = 0
   BEGIN
      -- Key unchanged: consistency cannot change, every row is valid
      UPDATE @Pairs SET IS_VALID = 1;

      UPDATE ep
         SET LANENUMBER        = p.LANENUMBER,
             TIMEMARK          = p.TIMEMARK,
             FINISHINGPOSITION = p.FINISHINGPOSITION,
             BIBNUMBER         = p.BIBNUMBER
      FROM EVENT__PARTICIPANTS ep
           JOIN @Pairs p
                ON  p.OLD_EVENTID        = ep.EVENTID
                AND p.OLD_REGISTRATIONID = ep.REGISTRATIONID
      WHERE p.IS_VALID = 1;

      SET @Accepted = @@ROWCOUNT;
   END
   ELSE
   BEGIN
      -- Key changed: validate the new (event, registration) pair
      UPDATE p
         SET IS_VALID = 1
      FROM @Pairs p
           JOIN EVENTS e
                ON e.EVENTID = p.EVENTID
           JOIN ATHLETES_DISCIPLINES_REGISTRATION r
                ON r.REGISTRATIONID = p.REGISTRATIONID
      WHERE r.EDITIONID     = e.EDITIONID
        AND r.CATEGORYID    = e.CATEGORYID
        AND r.DISCIPLINESID = e.DISCIPLINESID;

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

      SET @Accepted = @@ROWCOUNT;
   END

   SET @Rejected = @Total - @Accepted;

   IF @Rejected > 0
   BEGIN
      SET @Sev = CASE WHEN @Accepted = 0 THEN 16 ELSE 10 END;
      RAISERROR('EVENT__PARTICIPANTS: %d of %d row(s) not updated - registration edition/category/discipline differs from the event.',
                @Sev, 1, @Rejected, @Total);
   END
END
GO
