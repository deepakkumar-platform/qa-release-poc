CREATE FUNCTION dbo.fn_DiscountRate (@Subtotal DECIMAL(10,2))
RETURNS DECIMAL(4,2)
AS
BEGIN
    RETURN CASE
        WHEN @Subtotal >= 500 THEN 0.10
        WHEN @Subtotal >= 100 THEN 0.05
        ELSE 0.00
    END;
END
