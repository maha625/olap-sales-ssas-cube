IF DB_ID(N'VentesDW') IS NULL
    CREATE DATABASE VentesDW;
GO

USE VentesDW;
GO

IF OBJECT_ID(N'dbo.sales_fact', N'U') IS NOT NULL DROP TABLE dbo.sales_fact;
IF OBJECT_ID(N'dbo.customers_dim', N'U') IS NOT NULL DROP TABLE dbo.customers_dim;
IF OBJECT_ID(N'dbo.date_dim', N'U') IS NOT NULL DROP TABLE dbo.date_dim;
IF OBJECT_ID(N'dbo.products_dim', N'U') IS NOT NULL DROP TABLE dbo.products_dim;
IF OBJECT_ID(N'dbo.store_dim', N'U') IS NOT NULL DROP TABLE dbo.store_dim;
GO

CREATE TABLE dbo.customers_dim (
    customer_id INT PRIMARY KEY,
    name NVARCHAR(200),
    gender NVARCHAR(50),
    age INT
);

CREATE TABLE dbo.date_dim (
    date_id INT PRIMARY KEY,
    full_date DATE,
    day INT,
    month INT,
    year INT,
    quarter INT
);

CREATE TABLE dbo.products_dim (
    product_id INT PRIMARY KEY,
    product_name NVARCHAR(200),
    category NVARCHAR(100),
    brand NVARCHAR(100)
);

CREATE TABLE dbo.store_dim (
    store_id INT PRIMARY KEY,
    store_name NVARCHAR(200),
    day NVARCHAR(50),
    city NVARCHAR(100),
    state NVARCHAR(100)
);

CREATE TABLE dbo.sales_fact (
    sale_id INT PRIMARY KEY,
    product_id INT,
    customer_id INT,
    date_id INT,
    store_id INT,
    quantity INT,
    unit_price DECIMAL(18, 2),
    total_amount DECIMAL(18, 2)
);
GO