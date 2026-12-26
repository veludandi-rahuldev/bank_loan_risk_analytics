/*
=============================================================================================
Stored Procedure: Load Bronze Layer (Source -> Bronze)
=============================================================================================
Script Purpose:
    This stored procedure loads data into the 'bronze' schema from external CSV files.
    It performs the following actions:
    - Truncates the bronze tables before loading data.
    - Uses the TRUNCATE & INSERT commands to load data from csv Files to bronze tables.

Parameters: This stored procedure accepts the folder path of the csv files as the parameter.

Usage Example: EXEC bronze.load_bronze_tables('your folder path here');

Note: 
1. Change file path to the folder where you saved the datasets.
2. The codes work in postgresql. Alternatively - use import wizard in pgAdmin to load.
3. Adjust the code as suited for your DBMS.

Author: Rahuldev Veludandi
=============================================================================================
*/

--========================================================================
-- A. CREATING A STORED PROCEDURE
--========================================================================

DROP PROCEDURE IF EXISTS bronze.load_bronze_tables;

CREATE PROCEDURE bronze.load_bronze_tables(
    folder_path TEXT
)
LANGUAGE plpgsql
AS $$

-- 1. Declare variables
DECLARE
    v_table_name TEXT;
    v_file_name  TEXT;
    v_start_time TIMESTAMPTZ;
    v_duration    NUMERIC(10,3);

BEGIN

    -- 2. Go through each table and its corresponding CSV file
    FOR v_table_name, v_file_name IN

        SELECT *
        FROM (VALUES
            ('account',    'account.csv'),
            ('client',     'client.csv'),
            ('disp',       'disp.csv'),
            ('loan',       'loan.csv'),
            ('order_info', 'order.csv'),
            ('trans',      'trans.csv'),
            ('card',       'card.csv'),
            ('district',   'district.csv')
        ) AS file_list(table_name, file_name)

    LOOP

        -- 3. Start loading the current table
        BEGIN

            -- Record the starting time
            v_start_time := clock_timestamp();

            RAISE NOTICE 'Loading table: %', v_table_name;


            -- Step A: Remove existing records
            EXECUTE format(
                'TRUNCATE TABLE bronze.%I',
                v_table_name
            );


            -- Step B: Load fresh data from the corresponding CSV file
            EXECUTE format(
                'COPY bronze.%I
                 FROM %L
                 WITH (
                     FORMAT CSV,
                     HEADER TRUE,
                     DELIMITER '';''
                 )',
                v_table_name,
                folder_path || '\' || v_file_name
            );


            -- Step C: Calculate how long loading took
            v_duration := EXTRACT(
                EPOCH FROM (clock_timestamp() - v_start_time)
            );


            -- Display successful loading message
            RAISE NOTICE 'Successfully loaded % in % seconds',
                v_table_name, v_duration;


        -- 4. If an error occurs, display the error and continue
        EXCEPTION WHEN OTHERS THEN

            RAISE WARNING 'Failed to load %: %',
                v_table_name, SQLERRM;

        END;

    END LOOP;


    -- 5. Finish the loading process
    RAISE NOTICE 'Bronze loading process completed.';

END;
$$;




--========================================================================
-- B. LOADING INTO BRONZE LAYER - CALLING/EXECUTING THE STORED PROCEDURE
--========================================================================

CALL bronze.load_bronze_tables('C:\Users\RAHUL DEV\Desktop\Analyst Role\Projects\Project-BFSI\raw_data');

