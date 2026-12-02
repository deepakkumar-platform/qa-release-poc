CREATE PROCEDURE dbo.usp_CreateOrder
    @CustomerName NVARCHAR(100),
    @Subtotal DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;
    IF @Subtotal < 0 THROW 50001, 'Subtotal cannot be negative', 1;

    DECLARE @Total DECIMAL(10,2) = ROUND(@Subtotal * (1 - dbo.fn_DiscountRate(@Subtotal)), 2);

    INSERT dbo.Orders (CustomerName, Subtotal, Total) VALUES (@CustomerName, @Subtotal, @Total);

    SELECT Id, CustomerName, Subtotal, Total, CreatedAt FROM dbo.Orders WHERE Id = SCOPE_IDENTITY();
END
