CREATE TABLE dbo.Orders
(
    Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerName NVARCHAR(100) NOT NULL,
    Subtotal     DECIMAL(10,2) NOT NULL CONSTRAINT CK_Orders_Subtotal CHECK (Subtotal >= 0),
    Total        DECIMAL(10,2) NOT NULL,
    CreatedAt    DATETIME2 NOT NULL CONSTRAINT DF_Orders_CreatedAt DEFAULT SYSUTCDATETIME()
);
