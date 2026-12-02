EXEC tSQLt.NewTestClass 'DiscountRateTests';
GO
CREATE PROCEDURE DiscountRateTests.[test no discount below 100]
AS
BEGIN
    DECLARE @a DECIMAL(4,2) = dbo.fn_DiscountRate(99.99);
    EXEC tSQLt.AssertEquals @Expected = 0.00, @Actual = @a;
END;
GO
CREATE PROCEDURE DiscountRateTests.[test 5 percent from 100]
AS
BEGIN
    DECLARE @a DECIMAL(4,2) = dbo.fn_DiscountRate(100);
    EXEC tSQLt.AssertEquals @Expected = 0.05, @Actual = @a;
END;
GO
CREATE PROCEDURE DiscountRateTests.[test 10 percent from 500]
AS
BEGIN
    DECLARE @a DECIMAL(4,2) = dbo.fn_DiscountRate(500);
    EXEC tSQLt.AssertEquals @Expected = 0.10, @Actual = @a;
END;
GO
