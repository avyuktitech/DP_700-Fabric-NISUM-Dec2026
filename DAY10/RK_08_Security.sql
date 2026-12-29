-- STEP 1. Who can see which state? 'ALL' means every state.
-- The account that runs the load MUST have 'ALL'. Otherwise the load cannot see (or replace) all rows.
CREATE TABLE sec.user_state (user_name varchar(200) NOT NULL, state varchar(50) NOT NULL);
INSERT INTO sec.user_state VALUES ('user25@shrestanitech.com', 'ALL'), ('user13@shrestanitech.com', 'Karnataka');

-- STEP 2. Row-level security: rule function
CREATE FUNCTION sec.fn_state_filter (@state AS varchar(50))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN SELECT 1 AS allowed
       FROM sec.user_state u
       WHERE u.user_name = USER_NAME() AND (u.state = @state OR u.state = 'ALL');

-- STEP 3. Row-level security: switch it on
CREATE SECURITY POLICY sec.customer_policy
ADD FILTER PREDICATE sec.fn_state_filter(state) ON dw.dim_customer
WITH (STATE = ON);

-- STEP 4. Dynamic data masking on the email
ALTER TABLE dw.dim_customer ALTER COLUMN email ADD MASKED WITH (FUNCTION = 'email()');

-- STEP 5. Object and column security: user13 gets the report view, without the margin column
GRANT SELECT ON dw.v_sales (full_date, month_name, category, product_name, customer_name, email, city, state,
    order_id, status, quantity, sales_amount) TO [user13@shrestanitech.com];

-- STEP 6. Test: sign in as user13 and run these one at a time
SELECT state, COUNT(*) AS orders_seen FROM dw.v_sales GROUP BY state;     -- only Karnataka
SELECT TOP 5 customer_name, email FROM dw.v_sales;                        -- email is masked
SELECT SUM(margin_amount) FROM dw.v_sales;                                -- permission error
SELECT COUNT(*) FROM dw.fact_sales;                                       -- permission error
