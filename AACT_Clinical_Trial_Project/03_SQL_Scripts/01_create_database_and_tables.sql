/* =====================================================================
   01_create_database_and_tables.sql
   Project : Clinical Trial Participant Retention Funnel (AACT)
   Purpose : Create database AACT_Funnel, staging tables (text) and typed tables
   Run in  : SSMS, connected to your SQL Server instance
   Needs   : SQL Server 2017+ (BULK INSERT ... FORMAT = 'CSV'); CREATE OR ALTER needs 2016 SP1+
   ===================================================================== */
IF DB_ID(N'AACT_Funnel') IS NULL
    CREATE DATABASE AACT_Funnel;
GO
USE AACT_Funnel;
GO
IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg');
GO

/* ---------- Staging tables: every column is text, nothing can fail on load ---------- */
DROP TABLE IF EXISTS stg.dim_reason_category;
DROP TABLE IF EXISTS stg.dim_reason_mapping;
DROP TABLE IF EXISTS stg.dim_trial;
DROP TABLE IF EXISTS stg.fact_group_flow;
DROP TABLE IF EXISTS stg.fact_dropout_reason;

CREATE TABLE stg.dim_reason_category (
    reason_category NVARCHAR(1000), reason_group NVARCHAR(1000), sort_order NVARCHAR(1000));

CREATE TABLE stg.dim_reason_mapping (
    reason_clean NVARCHAR(1000), reason_category NVARCHAR(1000), review_status NVARCHAR(1000),
    suggested_category NVARCHAR(1000), [rows] NVARCHAR(1000), reason_group NVARCHAR(1000));

CREATE TABLE stg.dim_trial (
    nct_id NVARCHAR(1000), overall_status NVARCHAR(1000), start_year NVARCHAR(1000), enrollment_num NVARCHAR(1000),
    match_source NVARCHAR(1000), has_type1_condition NVARCHAR(1000), units_flag NVARCHAR(1000),
    actual_duration NVARCHAR(1000), number_of_facilities NVARCHAR(1000), has_single_facility NVARCHAR(1000),
    has_us_facility NVARCHAR(1000), gender NVARCHAR(1000), adult NVARCHAR(1000), child NVARCHAR(1000),
    older_adult NVARCHAR(1000), healthy_volunteers NVARCHAR(1000), n_countries NVARCHAR(1000),
    is_multinational NVARCHAR(1000), phase_label NVARCHAR(1000), sponsor_class NVARCHAR(1000),
    sponsor_group NVARCHAR(1000), duration_band NVARCHAR(1000), enrollment_band NVARCHAR(1000), age_group NVARCHAR(1000));

CREATE TABLE stg.fact_group_flow (
    nct_id NVARCHAR(1000), group_id NVARCHAR(1000), group_title NVARCHAR(1000), arm_type_guess NVARCHAR(1000),
    started NVARCHAR(1000), completed NVARCHAR(1000), dropped NVARCHAR(1000), retention NVARCHAR(1000),
    reason_total NVARCHAR(1000), reason_status NVARCHAR(1000), reason_reported NVARCHAR(1000));

CREATE TABLE stg.fact_dropout_reason (
    nct_id NVARCHAR(1000), group_id NVARCHAR(1000), reason_clean NVARCHAR(1000), reason_category NVARCHAR(1000),
    reason_group NVARCHAR(1000), participants NVARCHAR(1000), source NVARCHAR(1000));
GO

/* ---------- Typed tables (dropped child-first) ---------- */
DROP TABLE IF EXISTS dbo.fact_dropout_reason;
DROP TABLE IF EXISTS dbo.fact_group_flow;
DROP TABLE IF EXISTS dbo.dim_trial;
DROP TABLE IF EXISTS dbo.dim_reason_mapping;
DROP TABLE IF EXISTS dbo.dim_reason_category;
GO

CREATE TABLE dbo.dim_reason_category (
    reason_category NVARCHAR(60)  NOT NULL CONSTRAINT PK_dim_reason_category PRIMARY KEY,
    reason_group    NVARCHAR(40)  NOT NULL,
    sort_order      TINYINT       NOT NULL
);

CREATE TABLE dbo.dim_reason_mapping (
    reason_clean       NVARCHAR(200) COLLATE Latin1_General_100_BIN2 NOT NULL CONSTRAINT PK_dim_reason_mapping PRIMARY KEY,
    reason_category    NVARCHAR(60)  NOT NULL CONSTRAINT FK_mapping_category REFERENCES dbo.dim_reason_category (reason_category),
    review_status      VARCHAR(30)   NOT NULL,
    suggested_category NVARCHAR(60)  NULL,
    raw_reason_rows    INT           NULL,      -- rows in the raw data incl. rows with a count of 0
    reason_group       NVARCHAR(40)  NOT NULL
);

CREATE TABLE dbo.dim_trial (
    nct_id               VARCHAR(11)   NOT NULL CONSTRAINT PK_dim_trial PRIMARY KEY,
    overall_status       VARCHAR(40)   NULL,
    start_year           SMALLINT      NULL,
    enrollment_num       INT           NULL,
    match_source         VARCHAR(20)   NULL,
    has_type1_condition  BIT           NULL,
    units_flag           BIT           NULL,
    actual_duration      DECIMAL(8,2)  NULL,     -- months
    number_of_facilities INT           NULL,
    has_single_facility  BIT           NULL,
    has_us_facility      BIT           NULL,
    gender               VARCHAR(10)   NULL,
    adult                BIT           NULL,
    child                BIT           NULL,
    older_adult          BIT           NULL,
    healthy_volunteers   BIT           NULL,
    n_countries          INT           NULL,
    is_multinational     BIT           NULL,
    phase_label          VARCHAR(20)   NOT NULL,
    sponsor_class        VARCHAR(20)   NOT NULL,
    sponsor_group        VARCHAR(30)   NOT NULL,
    duration_band        VARCHAR(20)   NOT NULL,
    enrollment_band      VARCHAR(20)   NULL,
    age_group            VARCHAR(30)   NOT NULL
);

CREATE TABLE dbo.fact_group_flow (
    nct_id          VARCHAR(11)   NOT NULL,
    group_id        BIGINT        NOT NULL,
    group_title     NVARCHAR(500) NULL,
    arm_type_guess  VARCHAR(20)   NOT NULL,      -- heuristic from the group title
    started         INT           NOT NULL,
    completed       INT           NOT NULL,
    dropped         INT           NOT NULL,
    retention       DECIMAL(9,6)  NOT NULL,
    reason_total    INT           NOT NULL,
    reason_status   VARCHAR(30)   NOT NULL,
    reason_reported BIT           NOT NULL,
    CONSTRAINT PK_fact_group_flow PRIMARY KEY (nct_id, group_id),
    CONSTRAINT FK_flow_trial FOREIGN KEY (nct_id) REFERENCES dbo.dim_trial (nct_id),
    CONSTRAINT CK_flow_retention CHECK (retention BETWEEN 0 AND 1),
    CONSTRAINT CK_flow_equation CHECK (started = completed + dropped)
);

CREATE TABLE dbo.fact_dropout_reason (
    reason_row_id   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_fact_dropout_reason PRIMARY KEY,
    nct_id          VARCHAR(11)   NOT NULL,
    group_id        BIGINT        NOT NULL,
    reason_clean    NVARCHAR(200) COLLATE Latin1_General_100_BIN2 NOT NULL,
    reason_category NVARCHAR(60)  NOT NULL CONSTRAINT FK_reason_category REFERENCES dbo.dim_reason_category (reason_category),
    reason_group    NVARCHAR(40)  NOT NULL,
    participants    INT           NOT NULL CONSTRAINT CK_reason_participants CHECK (participants > 0),
    source          VARCHAR(10)   NOT NULL,      -- reported / derived
    CONSTRAINT FK_reason_group FOREIGN KEY (nct_id, group_id) REFERENCES dbo.fact_group_flow (nct_id, group_id)
);
GO
PRINT 'Database, staging tables and typed tables created.';
