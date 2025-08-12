SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[DeliveryPricingPlanHistory](
	[DeliveryPricingPlanHistoryId] [int] IDENTITY(1,1) NOT NULL,
	[DeliveryPricingPlanId] [int] NOT NULL,
	[Name] [nvarchar](50) NOT NULL,
	[Description] [nvarchar](1000) NULL,
	[CostPlusRate] [decimal](8, 5) NULL,
	[PackFilterType] [char](3) NULL,
	[StartUtcDateTime] [datetime2](2) NOT NULL,
	[EndUtcDateTime] [datetime2](2) NOT NULL,
	[ParentDeliveryPricingPlanId] [int] NULL,
 CONSTRAINT [PK_DeliveryPricingPlanHistory] PRIMARY KEY NONCLUSTERED 
(
	[DeliveryPricingPlanHistoryId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 100) ON [PRIMARY],
 CONSTRAINT [UQ_DeliveryPricingPlanHistory_Name_EndUtcDateTime] UNIQUE NONCLUSTERED 
(
	[Name] ASC,
	[EndUtcDateTime] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90) ON [PRIMARY]
) ON [PRIMARY]
GO
CREATE UNIQUE CLUSTERED INDEX [UX_DeliveryPricingPlanHistory_EndUtcDateTime_DeliveryPricingPlanId] ON [dbo].[DeliveryPricingPlanHistory]
(
	[EndUtcDateTime] ASC,
	[DeliveryPricingPlanId] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90) ON [PRIMARY]
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory]  WITH CHECK ADD  CONSTRAINT [FK_DeliveryPricingPlanHistory_DeliveryPricingPlanId] FOREIGN KEY([DeliveryPricingPlanId])
REFERENCES [dbo].[DeliveryPricingPlan] ([DeliveryPricingPlanId])
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory] CHECK CONSTRAINT [FK_DeliveryPricingPlanHistory_DeliveryPricingPlanId]
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory]  WITH CHECK ADD  CONSTRAINT [FK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId] FOREIGN KEY([ParentDeliveryPricingPlanId])
REFERENCES [dbo].[DeliveryPricingPlan] ([DeliveryPricingPlanId])
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory] CHECK CONSTRAINT [FK_DeliveryPricingPlanHistory_ParentDeliveryPricingPlanId]
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory]  WITH CHECK ADD  CONSTRAINT [CK_DeliveryPricingPlanHistory_CostPlusRate_ParentDeliveryPricingPlanId] CHECK  (([CostPlusRate] IS NOT NULL OR [ParentDeliveryPricingPlanId] IS NOT NULL))
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory] CHECK CONSTRAINT [CK_DeliveryPricingPlanHistory_CostPlusRate_ParentDeliveryPricingPlanId]
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory]  WITH CHECK ADD  CONSTRAINT [CK_DeliveryPricingPlanHistory_DeliveryPricingPlanId_ParentDeliveryPricingPlanId] CHECK  (([ParentDeliveryPricingPlanId] IS NULL OR [DeliveryPricingPlanId]<>[ParentDeliveryPricingPlanId]))
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory] CHECK CONSTRAINT [CK_DeliveryPricingPlanHistory_DeliveryPricingPlanId_ParentDeliveryPricingPlanId]
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory]  WITH CHECK ADD  CONSTRAINT [CK_DeliveryPricingPlanHistory_PackFilterType] CHECK  (([PackFilterType] IS NULL OR ([PackFilterType]='PRN' OR [PackFilterType]='OVR' OR [PackFilterType]='NEC' OR [PackFilterType]='ANY')))
GO
ALTER TABLE [dbo].[DeliveryPricingPlanHistory] CHECK CONSTRAINT [CK_DeliveryPricingPlanHistory_PackFilterType]
GO
