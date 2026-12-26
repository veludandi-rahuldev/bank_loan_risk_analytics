/*
===============================================================================
Bonze Quality Checks
===============================================================================
Script Purpose:
    This script performs various quality checks for data consistency, accuracy,
    and standardization across the 'bronze' layer. It includes checks for:
    - Null or duplicate primary keys.
    - Unwanted spaces in string fields.
    - Data standardization and consistency checks.
    - Invalid data checks.
	- Referential Integrity.

Usage Notes:
    - Run these checks after data loaded in Bronze Layer.
    - Investigate and resolve any discrepancies found during the checks.

Author: Rahuldev Veludandi
===============================================================================
*/


--========================================================================
-- Total rows imported for each table 
--========================================================================

/* 
Expectation:
"account"	4500
"card"	892
"client"	5369
"disp"	5369
"district"	77
"loan"	682
"order_info"	6471
"trans"	1056320
*/

SELECT 'account' AS table_name, COUNT(*) AS row_count FROM bronze.account 
UNION ALL 
SELECT 'card', COUNT(*) FROM bronze.card
UNION ALL 
SELECT 'client', COUNT(*) FROM bronze.client
UNION ALL 
SELECT 'disp', COUNT(*) FROM bronze.disp
UNION ALL 
SELECT 'district', COUNT(*) FROM bronze.district
UNION ALL 
SELECT 'loan', COUNT(*) FROM bronze.loan
UNION ALL 
SELECT 'order_info', COUNT(*) FROM bronze.order_info
UNION ALL 
SELECT 'trans', COUNT(*) FROM bronze.trans;


--========================================================================
-- Evaluating Tables & Structures
--========================================================================

SELECT * FROM bronze.account;

SELECT * FROM bronze.card;

SELECT * FROM bronze.client;

SELECT * FROM bronze.disp;

SELECT * FROM bronze.district;

SELECT * FROM bronze.loan;

SELECT * FROM bronze.order_info;

SELECT * FROM bronze.trans;


--========================================================================
-- 1. Checking bronze.account quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation : None

SELECT TRIM(account_id), COUNT(*) AS cnt
FROM bronze.account
GROUP BY TRIM(account_id)
HAVING COUNT(*) > 1 OR TRIM(account_id) IS NULL OR TRIM(account_id) = '';



-- 2. Frequency categories
/*
Expectation:
"POPLATEK PO OBRATU"
"POPLATEK TYDNE"
"POPLATEK MESICNE"
*/

SELECT DISTINCT TRIM(frequency)
FROM bronze.account;



-- 3. Checking date length uniformity
-- Expectation: None

SELECT TRIM(account_id), date
FROM bronze.account
WHERE LENGTH(TRIM(date)) <> 6;


-- 4. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
bronze.account
WHERE account_id IS NULL OR district_id IS NULL OR date IS NULL OR
	  TRIM(account_id) = '' OR TRIM(district_id) = '' OR TRIM(date) = '' ;


--5. FK referential integrity check
-- Expectation: None

SELECT district_id
FROM bronze.account a
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.district d
	WHERE TRIM(d.a1) = TRIM(a.district_id)
);




--========================================================================
-- 2. Checking bronze.card quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT card_id, COUNT(*) AS cnt
FROM bronze.card
GROUP BY card_id
HAVING COUNT(*) > 1 OR card_id IS NULL OR TRIM(card_id) = '';


-- 2. Frequency categories
/*
Expectation:
"classic"
"junior"
"gold"
*/

SELECT DISTINCT TRIM(type)
FROM bronze.card;


-- 3. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
bronze.card
WHERE card_id IS NULL OR disp_id IS NULL OR type IS NULL OR issued IS NULL OR
	  TRIM(card_id) = '' OR TRIM(disp_id) = '' OR TRIM(type) = '' OR TRIM(issued) = '' ;


-- 4. FK referential integrity check
-- Expectation: None

SELECT disp_id
FROM bronze.card c
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.disp d
	WHERE TRIM(d.disp_id) = TRIM(c.disp_id)
);


--========================================================================
-- 3. Checking bronze.client quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT client_id, COUNT(*) AS cnt
FROM bronze.client
GROUP BY client_id
HAVING COUNT(*) > 1 OR client_id IS NULL OR TRIM(client_id) = '';


--2. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
bronze.client
WHERE client_id IS NULL OR birth_number IS NULL OR district_id IS NULL OR
	  TRIM(client_id) = '' OR TRIM(birth_number) = '' OR TRIM(district_id) = '' ;


-- 3. Checking string lenght uniformity of birth_number column
-- Expectation: None
SELECT * FROM 
bronze.client
WHERE LENGTH(TRIM(birth_number)) <> 6;



--========================================================================
-- 4. Checking bronze.disp quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT disp_id, COUNT(*) AS cnt
FROM bronze.disp
GROUP BY disp_id
HAVING COUNT(*) > 1 OR disp_id IS NULL OR TRIM(disp_id) = '';


--2. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
bronze.disp
WHERE disp_id IS NULL OR client_id IS NULL OR account_id IS NULL OR type IS NULL OR
	  TRIM(disp_id) = '' OR TRIM(client_id) = '' OR TRIM(account_id) = '' OR TRIM(type) = '';


-- 3. Checking FK referential integrity & orphan records in bronze.disp

-- bronze.client ---> bronze.disp
-- Expectation: None

SELECT disp_id
FROM bronze.disp d
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.client c
	WHERE TRIM(c.client_id) = TRIM(d.client_id)
);

-- bronze.account ---> bronze.disp
-- Expectation: None

SELECT disp_id
FROM bronze.disp d
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.account a
	WHERE TRIM(a.account_id) = TRIM(d.account_id)
);



--========================================================================
-- 5. Checking bronze.district quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT TRIM(a1), COUNT(*) AS cnt
FROM bronze.district
GROUP BY TRIM(a1)
HAVING COUNT(*) > 1 OR TRIM(a1) IS NULL OR TRIM(a1) = '';


-- 2. Cheking in important columns for nulls, empty values (represented by '?' for this table in this dataset) 
-- -- Expectation: a1 = 69 and its remaining details

SELECT * FROM 
bronze.district
WHERE a10 IS NULL OR a11 IS NULL OR a12 IS NULL OR a13 IS NULL OR a14 IS NULL OR a15 IS NULL OR 
      TRIM(a10) = '?' OR TRIM(a11) = '?' OR TRIM(a12) = '?' OR TRIM(a13) = '?' OR TRIM(a14) = '?' OR TRIM(a15) = '?' OR
	  TRIM(a10) = '' OR TRIM(a11) = '' OR TRIM(a12) = '' OR TRIM(a13) = '' OR TRIM(a14) = '' OR TRIM(a15) = '' ;


--========================================================================
-- 6. Checking bronze.loan quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT loan_id, COUNT(*) AS cnt
FROM bronze.loan
GROUP BY loan_id
HAVING COUNT(*) > 1 OR loan_id IS NULL OR TRIM(loan_id) = '';


-- 2. Cheking for nulls 
-- Expectation: None

SELECT * FROM bronze.loan
WHERE loan_id IS NULL OR account_id IS NULL OR date IS NULL OR 
      amount IS NULL OR duration IS NULL OR payments IS NULL OR status IS NULL OR 
	  TRIM(loan_id) = '' OR TRIM(account_id) = '' OR TRIM(date) = '' OR TRIM(amount) = '' OR
	  TRIM(duration) = '' OR TRIM(payments) = '' OR TRIM(status) = '' ;



-- 3. Checking FK referential integrity & orphan records in bronze.disp

-- bronze.client ---> bronze.disp
-- Expectation: None

SELECT loan_id
FROM bronze.loan l
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.account a
	WHERE TRIM(a.account_id) = TRIM(l.account_id)
);


--========================================================================
-- 7. Checking bronze.order_info quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT TRIM(order_id), COUNT(*) AS cnt
FROM bronze.order_info
GROUP BY TRIM(order_id)
HAVING COUNT(*) > 1 OR TRIM(order_id) IS NULL OR TRIM(order_id) = '';


--2.  cheking for nulls 

-- All columns except k_symbol 
-- Expectation: None

SELECT * FROM bronze.order_info
WHERE order_id IS NULL OR account_id IS NULL OR bank_to IS NULL OR 
      amount IS NULL OR 
	  TRIM(order_id) = '' OR TRIM(account_id) = '' OR TRIM(bank_to) = '' OR TRIM(amount) = '' ;

-- k_symbol
-- Expectation: several orders have null/empty k_symbols

SELECT * FROM bronze.order_info
WHERE k_symbol IS NULL OR TRIM(k_symbol) = '';


-- 3. k_symbol categories
/*
"POJISTNE"
"LEASING"
"SIPO"
"UVER"
" "
*/

SELECT DISTINCT k_symbol
FROM bronze.order_info;


-- 4. Checking FK referential integrity & orphan records in bronze.disp

-- bronze.account ---> bronze.order_info
-- Expectation: None

SELECT order_id
FROM bronze.order_info o
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.account a
	WHERE TRIM(a.account_id) = TRIM(o.account_id)
);


--========================================================================
-- 8. Checking bronze.trans quality
--========================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT TRIM(trans_id), COUNT(*) AS cnt
FROM bronze.trans
GROUP BY TRIM(trans_id)
HAVING COUNT(*) > 1 OR TRIM(trans_id) IS NULL OR TRIM(trans_id) = '';


-- 2. cheking for nulls & empty values

-- For text columns
-- Expectation: Several nulls & empty values expected

SELECT * 
FROM bronze.trans
WHERE account_id IS NULL OR date IS NULL OR type IS NULL OR operation IS NULL OR     
	  TRIM(account_id) = '' OR TRIM(date) = '' OR TRIM(type) = '' OR TRIM(operation) = '' ;

-- For number columns
-- Expectation: None

SELECT * 
FROM bronze.trans
WHERE amount IS NULL OR balance IS NULL OR 
      TRIM(amount) = '' OR TRIM(balance) = '' OR
	  TRIM(amount) = '?' OR TRIM(balance) = '?';


-- 3. type & operation & k_symbol categories

-- 3.1

/*
Expectation:
"PRIJEM"
"VYBER"
"VYDAJ"
*/

SELECT DISTINCT type 
FROM bronze.trans;


--3.2

/*
Expectation:
"PREVOD NA UCET"
"PREVOD Z UCTU"
"VKLAD"
"VYBER"
"VYBER KARTOU"
*/

SELECT DISTINCT operation
FROM bronze.trans;

3.3

/*
Expectation:
" "
"DUCHOD"
"POJISTNE"
"SANKC. UROK"
"SIPO"
"SLUZBY"
"UROK"
"UVER"
null
*/

SELECT DISTINCT k_symbol
FROM bronze.trans;



-- 4. fk referential integrity

-- bronze.account ---> bronze.trans
-- Expectation: None

SELECT trans_id
FROM bronze.trans t
WHERE NOT EXISTS(
	SELECT 1 
	FROM bronze.account a
	WHERE TRIM(a.account_id) = TRIM(t.account_id)
);