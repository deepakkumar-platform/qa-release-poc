EXEC tSQLt.NewTestClass 'CreateOrderTests';
GO
CREATE PROCEDURE CreateOrderTests.[test applies discount to total]
AS
BEGIN
    EXEC tSQLt.FakeTable 'dbo.Orders';
    EXEC dbo.usp_CreateOrder @CustomerName = N'Ada', @Subtotal = 600;
    DECLARE @t DECIMAL(10,2) = (SELECT Total FROM dbo.Orders WHERE CustomerName = N'Ada');
    EXEC tSQLt.AssertEquals @Expected = 540.00, @Actual = @t;
END;
GO
CREATE PROCEDURE CreateOrderTests.[test negative subtotal is rejected]
AS
BEGIN
    EXEC tSQLt.ExpectException @ExpectedMessage = 'Subtotal cannot be negative';
    EXEC dbo.usp_CreateOrder @CustomerName = N'Bob', @Subtotal = -5;
END;
GO
CREATE PROCEDURE CreateOrderTests.[test inserts exactly one row]
AS
BEGIN
    EXEC tSQLt.FakeTable 'dbo.Orders';
    EXEC dbo.usp_CreateOrder @CustomerName = N'Cy', @Subtotal = 10;
    DECLARE @n INT = (SELECT COUNT(*) FROM dbo.Orders);
    EXEC tSQLt.AssertEquals @Expected = 1, @Actual = @n;
END;
GO
