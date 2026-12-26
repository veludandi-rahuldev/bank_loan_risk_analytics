/*
=========================================================================================
Purpose of this code is to create the database and schemas in DBMS - for a
Data warehouse with Medallion Architecture for this porject (Bank Loan Risk Analytics)

Author:
Rahuldev Veludandi
=========================================================================================
*/

--=============================================
--Creating the Database
--=============================================

CREATE DATABASE banking_db;


--=============================================
--Creating Bronze Schema & 8 Tables
--=============================================

CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;











