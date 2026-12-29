-- STEP 1. Schemas (run each line alone)
CREATE SCHEMA dw;
CREATE SCHEMA sec;

-- STEP 2. Tables of the star schema and the load log
CREATE TABLE dw.dim_customer (customer_key bigint NOT NULL, customer_id bigint NOT NULL, customer_name varchar(100),
    email varchar(150), city varchar(50), state varchar(50), valid_from datetime2(6), valid_to datetime2(6), is_current bit);
CREATE TABLE dw.dim_product (product_key bigint NOT NULL, product_name varchar(100), category varchar(50), cost_price decimal(10,2));
CREATE TABLE dw.dim_date (date_key int NOT NULL, full_date date, year int, month int, month_name varchar(12));
CREATE TABLE dw.fact_sales (order_id bigint NOT NULL, date_key int, customer_key bigint, product_key bigint, status varchar(20),
    quantity int, sales_amount decimal(18,2), margin_amount decimal(18,2), modified_at datetime2(6));
CREATE TABLE dw.load_log (load_time datetime2(6), watermark datetime2(6), rows_changed bigint, status varchar(20));

-- STEP 3. Keys help the optimiser and Power BI. Fabric does not enforce them.
ALTER TABLE dw.dim_customer ADD CONSTRAINT pk_customer PRIMARY KEY NONCLUSTERED (customer_key) NOT ENFORCED;
ALTER TABLE dw.dim_product  ADD CONSTRAINT pk_product  PRIMARY KEY NONCLUSTERED (product_key) NOT ENFORCED;
ALTER TABLE dw.dim_date     ADD CONSTRAINT pk_date     PRIMARY KEY NONCLUSTERED (date_key) NOT ENFORCED;

-- STEP 4. One procedure loads everything in one transaction
CREATE OR ALTER PROCEDURE dw.usp_load_sales
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @old_wm datetime2(6), @new_wm datetime2(6), @rows bigint;
    SELECT @old_wm = COALESCE(MAX(watermark), '1900-01-01') FROM dw.load_log WHERE status = 'Succeeded';
    SELECT @new_wm = COALESCE(MAX(modified_at), @old_wm) FROM LH_Retail.gold.fact_sales;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dw.dim_customer;
        INSERT INTO dw.dim_customer
        SELECT customer_key, customer_id, customer_name, email, city, state, valid_from, valid_to, is_current
        FROM LH_Retail.gold.dim_customer;

        DELETE FROM dw.dim_product;
        INSERT INTO dw.dim_product
        SELECT product_key, product_name, category, cost_price FROM LH_Retail.gold.dim_product;

        DELETE FROM dw.dim_date;
        INSERT INTO dw.dim_date
        SELECT date_key, full_date, year, month, month_name FROM LH_Retail.gold.dim_date;

        MERGE dw.fact_sales AS t
        USING (SELECT order_id, date_key, customer_key, product_key, status, quantity, sales_amount, margin_amount, modified_at
               FROM LH_Retail.gold.fact_sales WHERE modified_at > @old_wm) AS s
        ON t.order_id = s.order_id
        WHEN MATCHED THEN UPDATE SET date_key = s.date_key, customer_key = s.customer_key, product_key = s.product_key,
            status = s.status, quantity = s.quantity, sales_amount = s.sales_amount,
            margin_amount = s.margin_amount, modified_at = s.modified_at
        WHEN NOT MATCHED THEN INSERT
            (order_id, date_key, customer_key, product_key, status, quantity, sales_amount, margin_amount, modified_at)
            VALUES (s.order_id, s.date_key, s.customer_key, s.product_key, s.status, s.quantity, s.sales_amount,
                    s.margin_amount, s.modified_at);
        SET @rows = @@ROWCOUNT;

        INSERT INTO dw.load_log VALUES (SYSUTCDATETIME(), @new_wm, @rows, 'Succeeded');
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;

-- STEP 5. Run it and check
EXEC dw.usp_load_sales;
SELECT * FROM dw.load_log ORDER BY load_time;

-- STEP 6. View for reports
CREATE OR ALTER VIEW dw.v_sales AS
SELECT d.full_date, d.month_name, p.category, p.product_name, c.customer_name, c.email, c.city, c.state,
       f.order_id, f.status, f.quantity, f.sales_amount, f.margin_amount
FROM dw.fact_sales f
JOIN dw.dim_date d     ON d.date_key = f.date_key
JOIN dw.dim_product p  ON p.product_key = f.product_key
JOIN dw.dim_customer c ON c.customer_key = f.customer_key;

-- STEP 7. Business question: net sales by category
SELECT category, SUM(sales_amount) AS net_sales, SUM(margin_amount) AS margin
FROM dw.v_sales WHERE status <> 'Returned'
GROUP BY category ORDER BY net_sales DESC;
