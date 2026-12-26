/*
=================================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
=================================================================================
Script Purpose:
    This stored procedure performs the ETL (Extract, Transform, Load) process to
    populate the 'silver' schema tables from the 'bronze' schema.
    Actions Performed:
        - Truncates Silver tables.
        - Inserts transformed and cleansed data from Bronze into Silver tables.

Parameters:
    None.
      This stored procedure does not accept any parameters or return any values.

Usage Example:
    EXEC silver.load_silver_tables();

Author: Rahuldev Veludandi
=================================================================================
*/


--===============================================================================
-- 1. Creating the STORED PROCEDURE for silver load
--===============================================================================

DROP PROCEDURE IF EXISTS silver.load_silver_tables();

CREATE PROCEDURE silver.load_silver_tables()
LANGUAGE plpgsql
AS $$

DECLARE v_start_time TIMESTAMPTZ; 
        v_duration REAL;

BEGIN

			-- 1. load silver.district (In this table, empty values are represented by '?')
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.district: ';

				TRUNCATE TABLE silver.district;
				INSERT INTO silver.district
				SELECT
				    TRIM(a1)::INT,
				    TRIM(a2),
				    TRIM(a3),
				    NULLIF(TRIM(a4), '?')::INT,
				    NULLIF(TRIM(a5), '?')::INT,
				    NULLIF(TRIM(a6), '?')::INT,
				    NULLIF(TRIM(a7), '?')::INT,
				    NULLIF(TRIM(a8), '?')::INT,
				    NULLIF(TRIM(a9), '?')::INT,
				    NULLIF(TRIM(a10), '?')::REAL,
				    NULLIF(TRIM(a11), '?')::REAL,
				    NULLIF(TRIM(a12), '?')::REAL,
				    NULLIF(TRIM(a13), '?')::REAL,
				    NULLIF(TRIM(a14), '?')::INT,
				    NULLIF(TRIM(a15), '?')::INT,
				    NULLIF(TRIM(a16), '?')::INT
				FROM bronze.district;

				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));

				RAISE NOTICE 'silver.district loaded successfully in % seconds', v_duration;

				EXCEPTION WHEN OTHERS THEN 
				RAISE NOTICE 'Failed to load silver.district: %', SQLERRM;
	
			END;


			-- 2. load silver.account (YYMMDD -> 19YY-MM-DD)
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.account: ';

				TRUNCATE silver.account;
				INSERT INTO silver.account
				SELECT
				    TRIM(account_id)::INT,
				    TRIM(district_id)::INT,
				    CASE TRIM(frequency)
				        WHEN 'POPLATEK MESICNE' THEN 'Monthly'
				        WHEN 'POPLATEK TYDNE'  THEN 'Weekly'
				        WHEN 'POPLATEK PO OBRATU' THEN 'After Transaction'
				        ELSE 'n/a'
				    END,
				    TO_DATE('19' || LPAD(TRIM(date), 6, '0'), 'YYYYMMDD')
				FROM bronze.account;
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.account loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.account: %', SQLERRM;
					
		  	END;


			-- 3. load silver.client (decode gender & birth_date from YYMMDD / YYMM+50DD)
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.client: ';

				TRUNCATE silver.client;
				INSERT INTO silver.client
				SELECT
				    TRIM(client_id)::INT,
				    TRIM(birth_number),
				    TO_DATE(
				        '19' ||
				        SUBSTRING(LPAD(TRIM(birth_number), 6, '0'), 1, 2) ||
				        LPAD(
				            (
				                SUBSTRING(LPAD(TRIM(birth_number), 6, '0'), 3, 2)::INT
				                - CASE WHEN SUBSTRING(LPAD(TRIM(birth_number), 6, '0'), 3, 2)::INT > 50 THEN 50 ELSE 0 END
				            )::TEXT,
				            2,
				            '0'
				        ) ||
				        SUBSTRING(LPAD(TRIM(birth_number), 6, '0'), 5, 2), 
						'YYYYMMDD'
						),
				    CASE
				        WHEN SUBSTRING(LPAD(TRIM(birth_number), 6, '0'), 3, 2)::INT > 50 THEN 'F'
				        ELSE 'M'
				    END,
				    TRIM(district_id)::INT
				FROM bronze.client;
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.client loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.client: %', SQLERRM;
					
		  	END;


			-- 4. load silver.disp
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.disp: ';

				TRUNCATE silver.disp;
				INSERT INTO silver.disp
				SELECT
				    TRIM(disp_id)::INT,
				    TRIM(client_id)::INT,
				    TRIM(account_id)::INT,
				    INITCAP(TRIM(type))
				FROM bronze.disp;
				
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.disp loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.disp: %', SQLERRM;
					
		  	END;


			-- 5. load silver.card (some raw files append ' 00:00:00' to issued date)
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.card: ';

				TRUNCATE silver.card;
				INSERT INTO silver.card
				SELECT
				    TRIM(card_id)::INT,
				    TRIM(disp_id)::INT,
				    INITCAP(TRIM(type)),
				    TO_DATE('19' || LPAD(SPLIT_PART(TRIM(issued), ' ', 1), 6, '0'), 'YYYYMMDD')
				FROM bronze.card;
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.card loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.card: %', SQLERRM;
					
		  	END;


			-- 6. load silver.loan
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.loan: ';

				TRUNCATE silver.loan;
				INSERT INTO silver.loan
				SELECT
				    TRIM(loan_id)::INT,
				    TRIM(account_id)::INT,
				    TO_DATE('19' || LPAD(TRIM(date), 6, '0'), 'YYYYMMDD'),
				    TRIM(amount):: REAL,
				    TRIM(duration)::INT,
				    TRIM(payments):: REAL,
				    TRIM(status),
				    CASE TRIM(status)
				        WHEN 'A' THEN 'Finished - Paid'
				        WHEN 'B' THEN 'Finished - Unpaid'
				        WHEN 'C' THEN 'Running - OK'
				        WHEN 'D' THEN 'Running - In Debt'
				        ELSE 'n/a'
				    END,
				    CASE
				        WHEN TRIM(status) IN ('A', 'B') THEN 'Completed'
				        WHEN TRIM(status) IN ('C', 'D') THEN 'Running'
				        ELSE 'Unknown'
				    END
				FROM bronze.loan;
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.loan loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.loan: %', SQLERRM;
					
		  	END;



			-- 7. load silver.order_info
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.order_info: ';

				TRUNCATE silver.order_info;
				INSERT INTO silver.order_info
				SELECT
				    TRIM(order_id)::INT,
				    TRIM(account_id)::INT,
				    NULLIF(TRIM(bank_to), ''),
				    NULLIF(TRIM(account_to), ''),
				    NULLIF(TRIM(amount), '') :: REAL,
				    NULLIF(TRIM(k_symbol), ''),
				    CASE TRIM(k_symbol)
				        WHEN 'POJISTNE' THEN 'Insurance Payment'
				        WHEN 'SIPO'     THEN 'Household Payment'
				        WHEN 'LEASING'  THEN 'Leasing'
				        WHEN 'UVER'     THEN 'Loan Payment'
				        WHEN ''         THEN 'Unknown'
				    END
				FROM bronze.order_info;
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.order_info loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.order_info: %', SQLERRM;
					
		  	END;


			-- 8. load silver.trans
			BEGIN

				v_start_time := clock_timestamp();

				RAISE NOTICE 'Loading silver.trans: ';

				TRUNCATE silver.trans;
				INSERT INTO silver.trans
				SELECT
				    TRIM(trans_id)::BIGINT,
				    TRIM(account_id)::INT,
				    TO_DATE('19' || LPAD(TRIM(date), 6, '0'), 'YYYYMMDD'),
				    CASE TRIM(type)
				        WHEN 'PRIJEM' THEN 'Inflow'
				        WHEN 'VYDAJ'  THEN 'Outflow'
				        WHEN 'VYBER'  THEN 'Outflow'
				        ELSE NULLIF(TRIM(type), '')
				    END,
				    CASE TRIM(operation)
				        WHEN 'VYBER KARTOU'   THEN 'Credit Card Withdrawal'
				        WHEN 'VKLAD'          THEN 'Credit in Cash'
				        WHEN 'PREVOD Z UCTU'  THEN 'Collection from Another Bank'
				        WHEN 'VYBER'          THEN 'Withdrawal in Cash'
				        WHEN 'PREVOD NA UCET' THEN 'Remittance to Another Bank'
				        ELSE COALESCE(NULLIF(TRIM(operation), ''), 'Unknown')
				    END,
				    TRIM(amount) :: REAL,
				    TRIM(balance) :: REAL,
				    CASE TRIM(k_symbol)
				        WHEN 'POJISTNE'    THEN 'Insurance Payment'
				        WHEN 'SLUZBY'      THEN 'Statement Payment'
				        WHEN 'UROK'        THEN 'Interest Credited'
				        WHEN 'SANKC. UROK' THEN 'Sanction Interest (Negative Balance)'
				        WHEN 'SIPO'        THEN 'Household'
				        WHEN 'DUCHOD'      THEN 'Old-Age Pension'
				        WHEN 'UVER'        THEN 'Loan Payment'
				        ELSE COALESCE(NULLIF(TRIM(k_symbol), ''), 'Unknown')
				    END,
				    NULLIF(TRIM(bank), ''),
				    NULLIF(TRIM(account), '')
				FROM bronze.trans;
				
				v_duration := EXTRACT(EPOCH FROM (clock_timestamp() - v_start_time));
				
				RAISE NOTICE 'silver.trans loaded successfully in % seconds', v_duration;
				
			    EXCEPTION WHEN OTHERS THEN 
			    RAISE NOTICE 'Failed to load silver.trans: %', SQLERRM;
					
		  	END;


			-- The process finish statement
			 RAISE NOTICE 'Silver loading process finished!';

END;
		
$$;



--===========================================================
-- 2. Loading silver layer by calling the stored porcedure 
--===========================================================

CALL silver.load_silver_tables();
