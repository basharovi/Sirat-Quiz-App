/* =========================================================
   DeliveryPricingPlanHistory — Constraint Test Harness (Expanded)
   - One log row per test, grouped by RunId
   - Clear START/END separators & verdicts
   - No residue (each test wrapped in its own savepoint)
   - Param-safe dynamic SQL execution
   - Covers parent/top-level, child SameAsParent, child CostPlus,
     and ParentPlanPlus ($/%), plus pack-filter matrix and exclusivity
   ========================================================= */

------------------------------------------------------------
-- 0) Log table (create once; RunId groups each execution)
------------------------------------------------------------
IF OBJECT_ID('dbo.DPPH_TestLog','U') IS NULL
BEGIN
  CREATE TABLE dbo.DPPH_TestLog
  (
      TestRunId       INT IDENTITY(1,1) PRIMARY KEY,
      RunId           UNIQUEIDENTIFIER NOT NULL,
      TestName        NVARCHAR(200)    NOT NULL,
      ExpectedSuccess BIT              NOT NULL,
      ActualSuccess   BIT              NOT NULL,
      Outcome         AS (CASE WHEN ExpectedSuccess = ActualSuccess THEN 'OK' ELSE 'WRONG' END) PERSISTED,
      ErrorMessage    NVARCHAR(4000)   NULL,
      RunUtc          DATETIME2(2)     NOT NULL CONSTRAINT DF_DPPH_TestLog_RunUtc DEFAULT (SYSUTCDATETIME())
  );
END;
GO

------------------------------------------------------------
-- 1) Helper proc: run ONE test (wraps TX, prints & logs once)
------------------------------------------------------------
IF OBJECT_ID('dbo.usp_RunDPPHTest','P') IS NOT NULL
  DROP PROCEDURE dbo.usp_RunDPPHTest;
GO
CREATE PROCEDURE dbo.usp_RunDPPHTest
    @RunId           UNIQUEIDENTIFIER,
    @TestName        NVARCHAR(200),
    @Sql             NVARCHAR(MAX),      -- uses @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc
    @ExpectedSuccess BIT,
    @PlanIdParent    INT,
    @PlanIdChild     INT,
    @StartUtc        DATETIME2(2),
    @EndUtc          DATETIME2(2)
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @ActualSuccess BIT = 0;
  DECLARE @Err NVARCHAR(4000) = NULL;

  PRINT('----------------------------------------------------------------');
  PRINT(CONCAT('TEST START : ', @TestName));
  PRINT(CONCAT('EXPECTED   : ', CASE WHEN @ExpectedSuccess=1 THEN 'SUCCESS' ELSE 'FAILURE' END));

  BEGIN TRAN;
  SAVE TRAN T;

  BEGIN TRY
    EXEC sys.sp_executesql
      @Sql,
      N'@PlanIdParent INT, @PlanIdChild INT, @StartUtc DATETIME2(2), @EndUtc DATETIME2(2)',
      @PlanIdParent=@PlanIdParent, @PlanIdChild=@PlanIdChild, @StartUtc=@StartUtc, @EndUtc=@EndUtc;

    SET @ActualSuccess = 1;
    PRINT('ACTUAL     : SUCCESS');
    PRINT(CASE WHEN @ExpectedSuccess=1
               THEN 'VERDICT    : OK ✅'
               ELSE 'VERDICT    : WRONG ❌ (expected FAILURE)'
          END);
  END TRY
  BEGIN CATCH
    SET @Err = CONCAT('Error ', ERROR_NUMBER(), ' (', ERROR_SEVERITY(), '/', ERROR_STATE(), '): ',
                      ERROR_MESSAGE(), ' at ', ISNULL(ERROR_PROCEDURE(),'batch'), ' line ', ERROR_LINE());
    SET @ActualSuccess = 0;

    PRINT('ACTUAL     : FAILURE');
    PRINT('DETAILS    : ' + @Err);
    PRINT(CASE WHEN @ExpectedSuccess=0
               THEN 'VERDICT    : OK ✅ (failed as expected)'
               ELSE 'VERDICT    : WRONG ❌ (expected SUCCESS)'
          END);
  END CATCH

  ROLLBACK TRAN T;  -- always clean
  COMMIT  TRAN;

  INSERT dbo.DPPH_TestLog(RunId, TestName, ExpectedSuccess, ActualSuccess, ErrorMessage)
  VALUES (@RunId, @TestName, @ExpectedSuccess, @ActualSuccess, @Err);

  PRINT(CONCAT('TEST END   : ', @TestName));
  PRINT('----------------------------------------------------------------');
END
GO

------------------------------------------------------------
-- 2) Configure plan IDs for tests (SET REAL IDs)
------------------------------------------------------------
DECLARE @PlanIdParent INT = 1;   -- set to an existing parent plan id
DECLARE @PlanIdChild  INT = 2;   -- set to an existing child  plan id

-- Sanity: ensure they exist in DeliveryPricingPlan (avoid FK surprises)
IF NOT EXISTS (SELECT 1 FROM dbo.DeliveryPricingPlan WHERE DeliveryPricingPlanId=@PlanIdParent)
  RAISERROR('Parent plan id %d not found in DeliveryPricingPlan.', 16, 1, @PlanIdParent);
IF NOT EXISTS (SELECT 1 FROM dbo.DeliveryPricingPlan WHERE DeliveryPricingPlanId=@PlanIdChild)
  RAISERROR('Child plan id %d not found in DeliveryPricingPlan.', 16, 1, @PlanIdChild);

------------------------------------------------------------
-- 3) Unique RunId + shared time helpers (unique EndUtc per test)
------------------------------------------------------------
DECLARE @RunId UNIQUEIDENTIFIER = NEWID();
PRINT CONCAT('RUN ID     : ', @RunId);

DECLARE @t0 DATETIME2(2) = SYSUTCDATETIME();
DECLARE @step INT = 0;

DECLARE @MakeTime NVARCHAR(MAX) = N'
  DECLARE @step_local INT = @step_out + 1;
  SELECT @step_out = @step_local;
  SELECT @EndUtc   = DATEADD(SECOND, @step_local, @t0);
  SELECT @StartUtc = DATEADD(DAY,-1, @EndUtc);
';

------------------------------------------------------------
-- 4) Tests (expanded)
-- Legend of modes per your rules:
--  Parent (top-level): ParentDeliveryPricingPlanId IS NULL; (ParentPlus not possible)
--  SameAsParent (child): parent present; CostPlusRate NULL; ParentPlus* NULL
--  CostPlus (child): parent present; CostPlusRate NOT NULL; ParentPlus* NULL
--  ParentPlus $ (child): parent present; ParentPlusAmount NOT NULL; ParentPlusRate NULL
--  ParentPlus % (child): parent present; ParentPlusRate NOT NULL; ParentPlusAmount NULL
-- PackFilterType rules:
--  Parent: NULL | ANY | NEC | OVR   (no PRN)
--  SameAsParent (child): NULL | ANY | NEC | OVR | PRN
--  CostPlus (child):     NULL | ANY | NEC | OVR | PRN
--  ParentPlus (child):   NULL | OVR | PRN
------------------------------------------------------------

DECLARE @StartUtc DATETIME2(2), @EndUtc DATETIME2(2);

-- P1: ✅ Parent/top-level ANY (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'P1 Parent/top-level ANY (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdParent, CONCAT(''TEST-P1-'', CONVERT(varchar(36), NEWID())), 8.75000, ''ANY'',
     @StartUtc, @EndUtc, NULL, NULL, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- P2: ❌ Parent/top-level PRN (not allowed at parent)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'P2 Parent/top-level PRN (not allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdParent, CONCAT(''TEST-P2-'', CONVERT(varchar(36), NEWID())), 6.50000, ''PRN'',
     @StartUtc, @EndUtc, NULL, NULL, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- P3: ✅ Parent/top-level NULL PackFilterType (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'P3 Parent/top-level NULL PackFilterType (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdParent, CONCAT(''TEST-P3-'', CONVERT(varchar(36), NEWID())), 5.00000, NULL,
     @StartUtc, @EndUtc, NULL, NULL, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 1A: ✅ Child CostPlus ANY (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'1A Child CostPlus ANY (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-1A-'', CONVERT(varchar(36), NEWID())), 10.00000, ''ANY'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 1B: ✅ Child CostPlus PRN (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'1B Child CostPlus PRN (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-1B-'', CONVERT(varchar(36), NEWID())), 3.25000, ''PRN'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 1C: ❌ Child CostPlus + ParentPlusAmount together (exclusivity)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'1C Child CostPlus + ParentPlusAmount (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-1C-'', CONVERT(varchar(36), NEWID())), 4.00000, ''OVR'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, 1.00);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 2A: ✅ SameAsParent PRN (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'2A SameAsParent PRN (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-2A-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 2B: ❌ SameAsParent but MISSING parent (invalid)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'2B SameAsParent missing parent (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-2B-'', CONVERT(varchar(36), NEWID())), NULL, ''ANY'',
     @StartUtc, @EndUtc, NULL, NULL, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3A: ✅ ParentPlus $ OVR (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3A ParentPlus $ OVR (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3A-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, 2.00);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3B: ❌ ParentPlus $ ANY (not allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3B ParentPlus $ ANY (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3B-'', CONVERT(varchar(36), NEWID())), NULL, ''ANY'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, 1.00);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3C: ✅ ParentPlus % PRN (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3C ParentPlus % PRN (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3C-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
     @StartUtc, @EndUtc, @PlanIdParent, -5.00, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3D: ❌ ParentPlus % missing parent (invalid)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3D ParentPlus % missing parent (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3D-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
     @StartUtc, @EndUtc, NULL, -2.50, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3E: ❌ ParentPlus % and $ both set (exclusivity)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3E ParentPlus % + $ both set (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3E-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
     @StartUtc, @EndUtc, @PlanIdParent, 3.00, 1.00);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3F: ❌ ParentPlus % outside allowed bounds (e.g., 120.00)
--     (Only if you kept the -100..100 check; if not present, flip ExpectedSuccess to 1)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3F ParentPlus % > 100 (invalid if bounds enforced)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3F-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
     @StartUtc, @EndUtc, @PlanIdParent, 120.00, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 3G: ✅ ParentPlus % boundary -100.00 (allowed if bounds present)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'3G ParentPlus % at -100.00 (allowed if bounds present)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-3G-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
     @StartUtc, @EndUtc, @PlanIdParent, -100.00, NULL);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 4A: ❌ Parent cannot equal self (update case)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'4A Parent cannot equal self (invalid update)',N'
  DECLARE @Id INT;
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-4A-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
     DATEADD(DAY,-1, @EndUtc), @EndUtc, @PlanIdParent, NULL, NULL);
  SET @Id = SCOPE_IDENTITY();

  UPDATE dbo.DeliveryPricingPlanHistory
     SET ParentDeliveryPricingPlanId = DeliveryPricingPlanId
   WHERE DeliveryPricingPlanHistoryId = @Id;
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 4B: ❌ Unique (EndUtcDateTime, DeliveryPricingPlanId) violation
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'4B Unique (EndUtcDateTime, DeliveryPricingPlanId) violation',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-4B-A-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
     DATEADD(DAY,-1, @EndUtc), @EndUtc, @PlanIdParent, NULL, NULL);

  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-4B-B-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
     DATEADD(DAY,-1, @EndUtc), @EndUtc, @PlanIdParent, NULL, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 5A: ❌ Unknown PackFilterType value (base allow-list)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'5A PackFilterType = ''XXX'' (invalid anywhere)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-5A-'', CONVERT(varchar(36), NEWID())), NULL, ''XXX'',
     @StartUtc, @EndUtc, @PlanIdParent, NULL, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 5B: ✅ ParentPlus $ with NULL PackFilterType (allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'5B ParentPlus $ with NULL PackFilterType (allowed)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-5B-'', CONVERT(varchar(36), NEWID())), NULL, NULL,
     @StartUtc, @EndUtc, @PlanIdParent, NULL, 0.25);
',1,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 5C: ❌ ParentPlus set but CostPlusRate also set (invalid double-mode)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'5C ParentPlus + CostPlus together (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-5C-'', CONVERT(varchar(36), NEWID())), 1.00000, ''OVR'',
     @StartUtc, @EndUtc, @PlanIdParent, 2.00, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- 5D: ❌ ParentPlus % with ANY (not allowed)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,N'5D ParentPlus % with ANY (invalid)',N'
  INSERT dbo.DeliveryPricingPlanHistory
    (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
     ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
  VALUES
    (@PlanIdChild, CONCAT(''TEST-5D-'', CONVERT(varchar(36), NEWID())), NULL, ''ANY'',
     @StartUtc, @EndUtc, @PlanIdParent, 1.00, NULL);
',0,@PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

------------------------------------------------------------
-- 5) Summary for THIS run only
------------------------------------------------------------
SELECT RunId, TestName, ExpectedSuccess, ActualSuccess, Outcome, ErrorMessage, RunUtc
FROM dbo.DPPH_TestLog
WHERE RunId = @RunId
ORDER BY TestRunId;
