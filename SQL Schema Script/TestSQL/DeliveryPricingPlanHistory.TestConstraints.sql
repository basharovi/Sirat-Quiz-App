/* =========================================================
   DeliveryPricingPlanHistory — Constraint Test Harness (Refactored)
   - One log row per test, grouped by RunId
   - Test names reference actual constraint names
   - Param-safe dynamic SQL; no residue (each test rolls back)
   ========================================================= */

------------------------------------------------------------
-- 0) Log table (create once)
------------------------------------------------------------
IF OBJECT_ID('dbo.DPPH_TestLog','U') IS NULL
BEGIN
  CREATE TABLE dbo.DPPH_TestLog
  (
      TestRunId       INT IDENTITY(1,1) PRIMARY KEY,
      RunId           UNIQUEIDENTIFIER NOT NULL,
      TestName        NVARCHAR(300)    NOT NULL,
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
    @TestName        NVARCHAR(300),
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
DECLARE @PlanIdParent INT = 1;   -- parent plan id
DECLARE @PlanIdChild  INT = 2;   -- child  plan id

IF NOT EXISTS (SELECT 1 FROM dbo.DeliveryPricingPlan WHERE DeliveryPricingPlanId=@PlanIdParent)
  RAISERROR('Parent plan id %d not found in DeliveryPricingPlan.', 16, 1, @PlanIdParent);
IF NOT EXISTS (SELECT 1 FROM dbo.DeliveryPricingPlan WHERE DeliveryPricingPlanId=@PlanIdChild)
  RAISERROR('Child plan id %d not found in DeliveryPricingPlan.', 16, 1, @PlanIdChild);

------------------------------------------------------------
-- 3) RunId + time helpers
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

DECLARE @StartUtc DATETIME2(2), @EndUtc DATETIME2(2);

------------------------------------------------------------
-- 4) TESTS — grouped by constraint they primarily exercise
-- Constraint names from your refactor:
--  CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount                      (exclusivity)
--  CK_DeliveryPricingPlanHistory_CostPlusRate_ParentPlusRate_ParentPlusAmount         (costplus ⇒ no parentplus)
--  CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusAmount
--  CK_DeliveryPricingPlanHistory_ParentPlusAmount_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate
--  CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate_ParentPlusAmount (top-level not all-null)
--  CK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId_PackFilterType           (parent PFT narrowing)
--  CK_DeliveryPricingPlanHistory_ParentPlusRate_ParentPlusAmount_PackFilterType       (parentplus PFT narrowing)
--  (Base allow-list CK_DeliveryPricingPlanHistory_PackFilterType is assumed present)
------------------------------------------------------------

-- === Top-level / parent pack filter (CK_..._ParentDeliveryPricingPlanId_PackFilterType) ===
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentDeliveryPricingPlanId_PackFilterType] Parent/top-level ANY (allowed)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdParent, CONCAT(''T-P1-'', CONVERT(varchar(36), NEWID())), 8.75000, ''ANY'',
       @StartUtc, @EndUtc, NULL, NULL, NULL);
  ', 1, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentDeliveryPricingPlanId_PackFilterType] Parent/top-level PRN (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdParent, CONCAT(''T-P2-'', CONVERT(varchar(36), NEWID())), 6.50000, ''PRN'',
       @StartUtc, @EndUtc, NULL, NULL, NULL);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- === CostPlus ⇒ no ParentPlus (CK_..._CostPlusRate_ParentPlusRate_ParentPlusAmount) ===
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_CostPlusRate_ParentPlusRate_ParentPlusAmount] Child CostPlus valid (ANY)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-1A-'', CONVERT(varchar(36), NEWID())), 10.00000, ''ANY'',
       @StartUtc, @EndUtc, @PlanIdParent, NULL, NULL);
  ', 1, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_CostPlusRate_ParentPlusRate_ParentPlusAmount] CostPlus + ParentPlusAmount (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-1C-'', CONVERT(varchar(36), NEWID())), 4.00000, ''OVR'',
       @StartUtc, @EndUtc, @PlanIdParent, NULL, 1.00);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- === ParentPlus implications (CK_..._ParentPlusRate_ParentDelivery... / ...ParentPlusAmount_ParentDelivery...) ===
-- % requires child; no CostPlus; $ null
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentPlusRate_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusAmount] ParentPlus % valid (PRN)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-3C-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
       @StartUtc, @EndUtc, @PlanIdParent, -5.00, NULL);
  ', 1, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- % with ANY (PFT narrowed by parentplus)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentPlusRate_ParentPlusAmount_PackFilterType] ParentPlus % + ANY (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-5D-'', CONVERT(varchar(36), NEWID())), NULL, ''ANY'',
       @StartUtc, @EndUtc, @PlanIdParent, 1.00, NULL);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- % and $ both set (exclusivity)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentPlusRate_ParentPlusAmount] ParentPlus % + $ both set (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-3E-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
       @StartUtc, @EndUtc, @PlanIdParent, 3.00, 1.00);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- $ requires child; no CostPlus; % null
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentPlusAmount_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate] ParentPlus $ valid (OVR)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-3A-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
       @StartUtc, @EndUtc, @PlanIdParent, NULL, 2.00);
  ', 1, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- $ with ANY (PFT narrowed by parentplus)
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentPlusRate_ParentPlusAmount_PackFilterType] ParentPlus $ + ANY (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-3B-'', CONVERT(varchar(36), NEWID())), NULL, ''ANY'',
       @StartUtc, @EndUtc, @PlanIdParent, NULL, 1.00);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- === SameAsParent (child, no knobs) accepts PRN per rule; missing parent invalid ===
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[SameAsParent] Child SameAsParent PRN (allowed)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-2A-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
       @StartUtc, @EndUtc, @PlanIdParent, NULL, NULL);
  ', 1, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[CK_ParentDeliveryPricingPlanId_CostPlusRate_ParentPlusRate_ParentPlusAmount] SameAsParent missing parent (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-2B-'', CONVERT(varchar(36), NEWID())), NULL, ''ANY'',
       @StartUtc, @EndUtc, NULL, NULL, NULL);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- === ParentPlus % "no bounds" (3F flipped to SUCCESS) ===
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[No bounds] ParentPlus % = 120.00 (allowed by design)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-3F-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
       @StartUtc, @EndUtc, @PlanIdParent, 120.00, NULL);
  ', 1, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- === Self-parent guard via your existing constraint (if present in DB) ===
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[Self-parent guard] ParentDeliveryPricingPlanId cannot equal DeliveryPricingPlanId (update invalid)',
  N'
    DECLARE @Id INT;
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-4A-'', CONVERT(varchar(36), NEWID())), NULL, ''OVR'',
       DATEADD(DAY,-1, @EndUtc), @EndUtc, @PlanIdParent, NULL, NULL);
    SET @Id = SCOPE_IDENTITY();

    UPDATE dbo.DeliveryPricingPlanHistory
       SET ParentDeliveryPricingPlanId = DeliveryPricingPlanId
     WHERE DeliveryPricingPlanHistoryId = @Id;
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

-- === Unique (EndUtcDateTime, DeliveryPricingPlanId) violation ===
EXEC sp_executesql @MakeTime, N'@step_out INT OUTPUT,@t0 DATETIME2(2),@EndUtc DATETIME2(2) OUTPUT,@StartUtc DATETIME2(2) OUTPUT',
                   @step OUTPUT,@t0,@EndUtc OUTPUT,@StartUtc OUTPUT;
EXEC dbo.usp_RunDPPHTest @RunId,
  N'[UX_EndUtc_PlanId] Duplicate key (invalid)',
  N'
    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-UX-A-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
       DATEADD(DAY,-1, @EndUtc), @EndUtc, @PlanIdParent, NULL, NULL);

    INSERT dbo.DeliveryPricingPlanHistory
      (DeliveryPricingPlanId,Name,CostPlusRate,PackFilterType,StartUtcDateTime,EndUtcDateTime,
       ParentDeliveryPricingPlanId,ParentPlusRate,ParentPlusAmount)
    VALUES
      (@PlanIdChild, CONCAT(''T-UX-B-'', CONVERT(varchar(36), NEWID())), NULL, ''PRN'',
       DATEADD(DAY,-1, @EndUtc), @EndUtc, @PlanIdParent, NULL, NULL);
  ', 0, @PlanIdParent,@PlanIdChild,@StartUtc,@EndUtc;

------------------------------------------------------------
-- 5) Summary for THIS run only
------------------------------------------------------------
SELECT TestName, ExpectedSuccess, ActualSuccess, Outcome, ErrorMessage, RunUtc
FROM dbo.DPPH_TestLog
WHERE RunId = @RunId
ORDER BY TestRunId;
