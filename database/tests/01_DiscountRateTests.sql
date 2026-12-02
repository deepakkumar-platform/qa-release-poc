EXEC tSQLt.NewTestClass 'DiscountRateTests';
GO
CREATE PROCEDURE DiscountRateTests.[test no discount below 100]
AS
BEGIN
    EXEC tSQLt.AssertEquals @Expected = 0.00, @Actual = dbo.fn_DiscountRate(99.99);
END;
GO
CREATE PROCEDURE DiscountRateTests.[test 5 percent from 100]
AS
BEGIN
    EXEC tSQLt.AssertEquals @Expected = 0.05, @Actual = dbo.fn_DiscountRate(100);
END;
GO
CREATE PROCEDURE DiscountRateTests.[test 10 percent from 500]
AS
BEGIN
    EXEC tSQLt.AssertEquals @Expected = 0.10, @Actual = dbo.fn_DiscountRate(500);
END;
GO
