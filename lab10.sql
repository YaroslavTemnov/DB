
-- SETUP
DROP TABLE IF EXISTS accounts;
DROP TABLE IF EXISTS products;

CREATE TABLE accounts (
    id      SERIAL PRIMARY KEY,
    name    VARCHAR(100) NOT NULL,
    balance DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE products (
    id      SERIAL PRIMARY KEY,
    shop    VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price   DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
    ('Alice', 1000.00),
    ('Bob',    500.00),
    ('Wally',  750.00);

INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke',  2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

SELECT * FROM accounts ORDER BY id;
SELECT * FROM products ORDER BY id;


-- TASK 1
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
COMMIT;

SELECT * FROM accounts ORDER BY id;


-- TASK 2
BEGIN;
UPDATE accounts SET balance = balance - 500.00 WHERE name = 'Alice';
SELECT * FROM accounts WHERE name = 'Alice';
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Alice';


-- TASK 3
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
SAVEPOINT my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
ROLLBACK TO my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Wally';
COMMIT;

SELECT * FROM accounts ORDER BY id;


-- TASK 4
-- Scenario A: READ COMMITTED
-- [T1] BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T2] BEGIN;
-- [T2] DELETE FROM products WHERE shop = 'Joe''s Shop';
-- [T2] INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
-- [T2] COMMIT;
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T1] COMMIT;
--
-- Reset before Scenario B:
-- DELETE FROM products WHERE shop = 'Joe''s Shop';
-- INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Coke', 2.50), ('Joe''s Shop', 'Pepsi', 3.00);
--
-- Scenario B: SERIALIZABLE (same steps, different level)
-- [T1] BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T2] BEGIN;
-- [T2] DELETE FROM products WHERE shop = 'Joe''s Shop';
-- [T2] INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
-- [T2] COMMIT;
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T1] COMMIT;

DELETE FROM products;
INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke',  2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);


-- TASK 5
-- [T1] BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- [T1] SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
-- [T2] BEGIN;
-- [T2] INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Sprite', 4.00);
-- [T2] COMMIT;
-- [T1] SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
-- [T1] COMMIT;

DELETE FROM products WHERE product = 'Sprite';


-- TASK 6
INSERT INTO products (shop, product, price)
SELECT 'Joe''s Shop', 'Fanta', 3.50
WHERE NOT EXISTS (SELECT 1 FROM products WHERE product = 'Fanta');

-- [T1] BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T2] BEGIN;
-- [T2] UPDATE products SET price = 99.99 WHERE product = 'Fanta';
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T2] ROLLBACK;
-- [T1] SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- [T1] COMMIT;


-- RESET BEFORE EXERCISES
DELETE FROM products;
INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke',  2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

UPDATE accounts SET balance = 1000.00 WHERE name = 'Alice';
UPDATE accounts SET balance =  500.00 WHERE name = 'Bob';
UPDATE accounts SET balance =  750.00 WHERE name = 'Wally';


-- EXERCISE 1
BEGIN;

DO $$
DECLARE
    bal NUMERIC;
BEGIN
    SELECT balance INTO bal FROM accounts WHERE name = 'Bob' FOR UPDATE;

    IF bal IS NULL THEN
        RAISE EXCEPTION 'Account Bob not found';
    ELSIF bal < 200 THEN
        RAISE EXCEPTION 'Insufficient funds: balance = %', bal;
    END IF;

    UPDATE accounts SET balance = balance - 200 WHERE name = 'Bob';
    UPDATE accounts SET balance = balance + 200 WHERE name = 'Wally';
END $$;

COMMIT;

SELECT * FROM accounts ORDER BY id;


-- EXERCISE 2
BEGIN;
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Water', 1.00);
SAVEPOINT sp1;
UPDATE products SET price = 1.50 WHERE product = 'Water';
SAVEPOINT sp2;
DELETE FROM products WHERE product = 'Water';
ROLLBACK TO sp1;
COMMIT;

SELECT * FROM products ORDER BY id;


-- EXERCISE 3
UPDATE accounts SET balance = 900.00 WHERE name = 'Alice';

-- Repeat for each level: READ COMMITTED, REPEATABLE READ, SERIALIZABLE.
-- Reset before each run: UPDATE accounts SET balance = 900 WHERE name = 'Alice';
-- [T1] BEGIN TRANSACTION ISOLATION LEVEL <LEVEL>;
-- [T1] SELECT balance FROM accounts WHERE name = 'Alice';
-- [T2] BEGIN TRANSACTION ISOLATION LEVEL <LEVEL>;
-- [T2] SELECT balance FROM accounts WHERE name = 'Alice';
-- [T1] UPDATE accounts SET balance = balance - 700 WHERE name = 'Alice';
-- [T1] COMMIT;
-- [T2] UPDATE accounts SET balance = balance - 700 WHERE name = 'Alice';
-- [T2] COMMIT;  -- or ROLLBACK if a serialization error occurred
--
-- Safe version (any level):
-- BEGIN;
-- SELECT balance FROM accounts WHERE name = 'Alice' FOR UPDATE;
-- UPDATE accounts SET balance = balance - 700 WHERE name = 'Alice';
-- COMMIT;
--
-- Or enforce at schema level:
-- ALTER TABLE accounts ADD CONSTRAINT balance_nonneg CHECK (balance >= 0);

UPDATE accounts SET balance = 1000.00 WHERE name = 'Alice';


-- EXERCISE 4
DELETE FROM products;
INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke',  2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

-- Problem (no transactions):
-- [SALLY] SELECT MAX(price) FROM products WHERE shop = 'Joe''s Shop';
-- [JOE]   DELETE FROM products WHERE shop = 'Joe''s Shop';
-- [JOE]   INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
-- [SALLY] SELECT MIN(price) FROM products WHERE shop = 'Joe''s Shop';
--
-- Fix: Joe
-- BEGIN;
-- DELETE FROM products WHERE shop = 'Joe''s Shop';
-- INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
-- COMMIT;
--
-- Fix: Sally
-- BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- SELECT MAX(price) FROM products WHERE shop = 'Joe''s Shop';
-- SELECT MIN(price) FROM products WHERE shop = 'Joe''s Shop';
-- COMMIT;

-- 1. ACID with examples
-- 
-- Atomicity: a money transfer either fully happens or not at all.
-- Consistency: constraints (balance ≥ 0, foreign keys) always hold after a transaction.
-- Isolation: concurrent transactions don't see each other's intermediate states.
-- Durability: once committed, data survives a crash (thanks to the write-ahead log).
-- 
-- 2. COMMIT vs ROLLBACK
-- COMMIT makes all changes of the transaction permanent. ROLLBACK discards all changes made since the transaction began.
-- 
-- 3. SAVEPOINT instead of full ROLLBACK
-- When only part of the work failed and you want to keep the earlier successful steps, for example an optional operation inside a larger transaction.
-- 
-- 4. The four isolation levels
-- 
-- READ UNCOMMITTED: allows dirty reads, non-repeatable reads, and phantoms.
-- READ COMMITTED: allows non-repeatable reads and phantoms.
-- REPEATABLE READ: allows phantoms (not in PostgreSQL).
-- SERIALIZABLE: allows none of them.
-- 
-- Higher levels give stronger consistency but lower concurrency and performance.
-- 
-- 5. Dirty read
-- Reading uncommitted changes from another transaction. It is allowed by READ UNCOMMITTED.
-- 
-- 6. Non-repeatable read
-- A transaction reads the same row twice and gets different values because another transaction committed a change in between. Example: T1 reads Alice's balance as 900, T2 changes it to 800 and commits, and T1 reads again and gets 800.
-- 
-- 7. Phantom read
-- Re-running a query with the same condition returns new or missing rows because another transaction inserted or deleted matching rows. By the standard, only SERIALIZABLE prevents it (in PostgreSQL, REPEATABLE READ does too).
-- 
-- 8. READ COMMITTED over SERIALIZABLE in high traffic
-- READ COMMITTED takes fewer locks, rarely causes serialization failures or retries, and scales better. Many applications don't need a fully stable view throughout a transaction.
-- 
-- 9. Transactions and consistency under concurrency
-- Transactions group operations into atomic units and hide intermediate states from others. Concurrent operations therefore see the database either before or after a transaction, never half-done.
-- 
-- 10. Uncommitted changes after a crash
-- They are lost. During recovery from the log, transactions without a COMMIT record are rolled back.