/*
===============================================================================
Silver Quality Checks
===============================================================================
Script Purpose:
    This script performs various quality checks for data consistency, accuracy,
    and standardization across the 'silver' layer. It includes checks for:
    - Null or duplicate primary keys.
    - Unwanted spaces in string fields.
    - Data standardization and consistency checks.
    - Invalid data checks (numbers & dates).
	- Referential Integrity.

Usage Notes:
    - Run these checks after data loaded in Silver Layer.
    - Investigate and resolve any discrepancies found during the checks.

Author: Rahuldev Veludandi
===============================================================================
*/


--====================================================================
-- 1. Checking silver.account quality
--====================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT account_id, COUNT(*) AS cnt
FROM silver.account
GROUP BY account_id
HAVING COUNT(*) > 1 OR account_id IS NULL ;


-- 2. Frequency categories
-- Expectation: None

SELECT DISTINCT statement_freq
FROM silver.account;


-- 3. Checking date length uniformity
-- Expectation: None

SELECT account_id, account_open_date
FROM silver.account
WHERE LENGTH(TRIM(account_open_date::TEXT)) <> 10;


-- 4. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
silver.account
WHERE account_id IS NULL OR district_id IS NULL OR account_open_date IS NULL ;


-- 5. FK referential integrity check
-- Expectation: None 

SELECT district_id
FROM silver.account a
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.district d
	WHERE d.district_id = a.district_id
);


--====================================================================
-- 2. Checking silver.card quality
--====================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT card_id, COUNT(*) AS cnt
FROM silver.card
GROUP BY card_id
HAVING COUNT(*) > 1 OR card_id IS NULL ;


-- 2. Frequency categories
/*
-- Expectation: 
"Junior"
"Classic"
"Gold"
*/

SELECT DISTINCT card_type
FROM silver.card;


-- 3. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
silver.card
WHERE card_id IS NULL OR disp_id IS NULL OR card_type IS NULL OR issued_date IS NULL ;


--4. FK referential integrity check
-- Expectation: None

SELECT disp_id
FROM silver.card c
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.disp d
	WHERE d.disp_id = c.disp_id
);


--====================================================================
-- 3. Checking silver.client quality
--====================================================================


-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT client_id, COUNT(*) AS cnt
FROM silver.client
GROUP BY client_id
HAVING COUNT(*) > 1 OR client_id IS NULL;


-- 2. Cheking for nulls 
-- Expectation: None

SELECT * FROM 
silver.client
WHERE client_id IS NULL OR birth_date IS NULL OR district_id IS NULL;
	 

-- 3. Checking string lenght uniformity of birth_number column
-- Expectation: None

SELECT * 
FROM silver.client
WHERE LENGTH(TRIM(birth_date :: TEXT)) <> 10;



--====================================================================
-- 4. Checking silver.disp quality
--====================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT disp_id, COUNT(*) AS cnt
FROM silver.disp
GROUP BY disp_id
HAVING COUNT(*) > 1 OR disp_id IS NULL;


--2.  cheking for nulls 
-- Expectation: None

SELECT * FROM 
silver.disp
WHERE disp_id IS NULL OR client_id IS NULL OR account_id IS NULL OR TRIM(disp_type) = '';


-- 3. Checking FK referential integrity & orphan records in bronze.disp

-- silver.client ---> silver.disp
-- Expectation: None

SELECT disp_id
FROM silver.disp d
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.client c
	WHERE c.client_id = d.client_id
);

-- silver.account ---> silver.disp
-- Expectation: None

SELECT disp_id
FROM silver.disp d
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.account a
	WHERE a.account_id = d.account_id
);



--====================================================================
-- 5. Checking silver.district quality
--====================================================================


-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT district_id, COUNT(*) AS cnt
FROM silver.district
GROUP BY district_id
HAVING COUNT(*) > 1 OR district_id IS NULL ;


-- 2. Cheking in important columns for nulls, empty values (represented by '?' for this table in this dataset) 
-- Expectation: '?' replaced with nulls

SELECT * FROM 
silver.district
WHERE district_id = 69;



--====================================================================
-- 6. Checking silver.loan quality
--====================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT loan_id, COUNT(*) AS cnt
FROM silver.loan
GROUP BY loan_id
HAVING COUNT(*) > 1 OR loan_id IS NULL ;


-- 2. Cheking for nulls 
-- Expectation: None
SELECT * FROM silver.loan
WHERE loan_id IS NULL OR account_id IS NULL OR loan_date IS NULL OR 
      loan_amount IS NULL OR duration_months IS NULL OR monthly_payment IS NULL OR 
	  status_code IS NULL OR TRIM(status_code) = '' ;
	  

-- 3. Checking records with invalid numbers or anomalies
-- Expectation: None

SELECT * 
FROM silver.loan 
WHERE duration_months < 0 OR loan_amount < 0 OR monthly_payment < 0
	  OR monthly_payment > loan_amount OR loan_amount <> duration_months * monthly_payment;


-- 3. Checking FK referential integrity & orphan records in bronze.disp

-- silver.account ---> silver.loan
-- Expectation: None

SELECT loan_id
FROM silver.loan l
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.account a
	WHERE a.account_id = l.account_id
);


--====================================================================
-- 7. Checking bronze.order_info quality
--====================================================================

-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT order_id, COUNT(*) AS cnt
FROM silver.order_info
GROUP BY order_id
HAVING COUNT(*) > 1 OR order_id IS NULL;


--2. Cheking for nulls 

-- All columns except k_symbol 
-- Expectation: None

SELECT * FROM silver.order_info
WHERE order_id IS NULL OR account_id IS NULL OR bank_to IS NULL OR account_to IS NULL OR
      order_amount IS NULL OR 
	  TRIM(bank_to) = '' OR TRIM(account_to) = '' ;


-- k_symbol
-- Expectation: Several nulls for k_symbol_raw expected & it doesn't affect our analysis

SELECT * FROM silver.order_info
WHERE k_symbol_raw IS NULL OR TRIM(k_symbol_raw) = '';



-- 3. k_symbol categories
/*
Expectation:
"LEASING"	"Leasing"
"UVER"	    "Loan Payment"
"POJISTNE"	"Insurance Payment"
 null     	"Unknown"
"SIPO"	    "Household Payment"
*/

SELECT DISTINCT k_symbol_raw, order_purpose
FROM silver.order_info;


-- 4. Checking FK referential integrity & orphan records in bronze.disp

-- silver.account ---> silver.order_info
-- Expectation: None

SELECT order_id
FROM silver.order_info o
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.account a
	WHERE a.account_id = o.account_id
);

--====================================================================
-- 8. Checking silver.trans quality
--====================================================================


-- 1. Checking for duplicate PKs, null & empty PKs
-- Expectation: None

SELECT trans_id, COUNT(*) AS cnt
FROM silver.trans
GROUP BY trans_id
HAVING COUNT(*) > 1 OR trans_id IS NULL ;


-- 2. cheking for nulls & empty values

-- For text columns
-- Expectation: None

SELECT * 
FROM silver.trans
WHERE account_id IS NULL OR trans_date IS NULL OR trans_direction IS NULL OR operation_desc IS NULL OR     
	  TRIM(trans_direction) = '' OR TRIM(operation_desc) = '' ;

-- Expectation: Several nulls expected

SELECT * 
FROM silver.trans
WHERE k_symbol_desc IS NULL OR partner_bank IS NULL OR partner_account IS NULL OR     
	  TRIM(k_symbol_desc) = '' OR TRIM(partner_bank) = '' OR TRIM(partner_account) = '';

	  
-- for number columns
-- Expectation: None

SELECT * 
FROM silver.trans
WHERE amount IS NULL OR balance_after IS NULL;



-- 3. type & operation & k_symbol categories
--3.1

/*
Expectation:
"Inflow"
"Outflow"
*/

SELECT DISTINCT trans_direction 
FROM silver.trans;


--3.2
/*
Expectation:
"Collection from Another Bank"
"Credit Card Withdrawal"
"Credit in Cash"
"Remittance to Another Bank"
"Unknown"
"Withdrawal in Cash"
*/

SELECT DISTINCT operation_desc
FROM silver.trans;


--3.3
/*
Expectation:
"Household"
"Insurance Payment"
"Interest Credited"
"Loan Payment"
"Old-Age Pension"
"Sanction Interest (Negative Balance)"
"Statement Payment"
"Unknown"
*/

SELECT DISTINCT k_symbol_desc
FROM silver.trans;


-- 4. Fk referential integrity

-- silver.account ---> silver.trans
-- Expectation: None

SELECT trans_id
FROM silver.trans t
WHERE NOT EXISTS(
	SELECT 1 
	FROM silver.account a
	WHERE a.account_id = t.account_id
);


-- 5. Checking for invalid or suspicious numbers

-- 5.1
-- Expectation: None

SELECT * 
FROM silver.trans
WHERE amount < 0; -- amount cannot be less than 0


-- 5.2
-- Expectation: several records expected

SELECT * 
FROM silver.trans
WHERE balance_after < 0; -- balance can be less than 0 due to overdraft facility

