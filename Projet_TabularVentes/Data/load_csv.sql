BULK INSERT dbo.customers_dim
FROM 'C:\Users\OO\Desktop\ENSAM\S5\DataWarehouse\Projet\Data\customers_dim.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0a',
    TABLOCK
);

BULK INSERT dbo.date_dim
FROM 'C:\Users\OO\Desktop\ENSAM\S5\DataWarehouse\Projet\Data\date_dim.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0a',
    TABLOCK
);

BULK INSERT dbo.products_dim
FROM 'C:\Users\OO\Desktop\ENSAM\S5\DataWarehouse\Projet\Data\products_dim.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0a',
    TABLOCK
);

BULK INSERT dbo.store_dim
FROM 'C:\Users\OO\Desktop\ENSAM\S5\DataWarehouse\Projet\Data\store_dim.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0a',
    TABLOCK
);

BULK INSERT dbo.sales_fact
FROM 'C:\Users\OO\Desktop\ENSAM\S5\DataWarehouse\Projet\Data\sales_fact.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ';',
    ROWTERMINATOR = '0x0a',
    TABLOCK
);
GO