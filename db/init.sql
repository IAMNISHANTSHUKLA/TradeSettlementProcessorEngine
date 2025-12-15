-- ====================================================
-- UBS Trade Settlement Database Initialization Script
-- ====================================================
-- This script runs when PostgreSQL container starts
-- Created: December 2023
-- ====================================================

-- Enable UUID extension for primary keys
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create schemas if they don't exist
CREATE SCHEMA IF NOT EXISTS trade_schema;
CREATE SCHEMA IF NOT EXISTS audit_schema;

-- Set search path
SET search_path TO trade_schema, audit_schema, public;

-- ====================================================
-- Create custom types/enums
-- ====================================================

-- Trade status enum
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'trade_status_enum') THEN
CREATE TYPE trade_status_enum AS ENUM (
            'RECEIVED',
            'VALIDATED',
            'ENRICHED',
            'RISK_APPROVED',
            'SETTLED',
            'FAILED'
        );
END IF;
END$$;

-- Risk rating enum
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'risk_rating_enum') THEN
CREATE TYPE risk_rating_enum AS ENUM (
            'LOW',
            'MEDIUM',
            'HIGH',
            'VERY_HIGH'
        );
END IF;
END$$;

-- Outbox status enum
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'outbox_status_enum') THEN
CREATE TYPE outbox_status_enum AS ENUM (
            'PENDING',
            'PROCESSING',
            'SENT',
            'FAILED'
        );
END IF;
END$$;

-- ====================================================
-- Create tables (these will be managed by Liquibase)
-- but we create some lookup/reference tables here
-- ====================================================

-- Counterparty reference table
CREATE TABLE IF NOT EXISTS counterparty_reference (
                                                      counterparty_id VARCHAR(50) PRIMARY KEY,
    counterparty_name VARCHAR(100) NOT NULL,
    country_code CHAR(2) NOT NULL,
    credit_rating VARCHAR(10),
    registration_number VARCHAR(50),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

-- Financial instrument reference table
CREATE TABLE IF NOT EXISTS instrument_reference (
                                                    instrument_id VARCHAR(50) PRIMARY KEY,
    instrument_name VARCHAR(100) NOT NULL,
    instrument_type VARCHAR(20) NOT NULL,
    asset_class VARCHAR(20),
    exchange_code VARCHAR(10),
    currency CHAR(3) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

-- Risk limits configuration
CREATE TABLE IF NOT EXISTS risk_limit_config (
                                                 limit_id VARCHAR(50) PRIMARY KEY,
    limit_type VARCHAR(50) NOT NULL,
    limit_description TEXT,
    default_value DECIMAL(20,6),
    currency CHAR(3),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

-- ====================================================
-- Insert reference data
-- ====================================================

-- Insert sample counterparties
INSERT INTO counterparty_reference (counterparty_id, counterparty_name, country_code, credit_rating) VALUES
                                                                                                         ('CP001', 'UBS AG', 'CH', 'AA'),
                                                                                                         ('CP002', 'HSBC Bank', 'GB', 'A+'),
                                                                                                         ('CP003', 'Goldman Sachs', 'US', 'AA-'),
                                                                                                         ('CP004', 'JP Morgan', 'US', 'AA'),
                                                                                                         ('CP005', 'Deutsche Bank', 'DE', 'BBB+'),
                                                                                                         ('CP006', 'Morgan Stanley', 'US', 'A+'),
                                                                                                         ('CP007', 'Citibank', 'US', 'A'),
                                                                                                         ('CP008', 'Barclays', 'GB', 'BBB+'),
                                                                                                         ('CP009', 'BNP Paribas', 'FR', 'A-'),
                                                                                                         ('CP010', 'Credit Suisse', 'CH', 'BBB')
    ON CONFLICT (counterparty_id) DO NOTHING;

-- Insert sample instruments
INSERT INTO instrument_reference (instrument_id, instrument_name, instrument_type, asset_class, currency) VALUES
                                                                                                              ('AAPL_US_EQ', 'Apple Inc.', 'EQUITY', 'EQUITIES', 'USD'),
                                                                                                              ('GOOGL_US_EQ', 'Alphabet Inc.', 'EQUITY', 'EQUITIES', 'USD'),
                                                                                                              ('MSFT_US_EQ', 'Microsoft Corp', 'EQUITY', 'EQUITIES', 'USD'),
                                                                                                              ('TSLA_US_EQ', 'Tesla Inc.', 'EQUITY', 'EQUITIES', 'USD'),
                                                                                                              ('AMZN_US_EQ', 'Amazon.com Inc.', 'EQUITY', 'EQUITIES', 'USD'),
                                                                                                              ('EURUSD_FX', 'EUR/USD', 'FOREX', 'CURRENCY', 'USD'),
                                                                                                              ('GBPUSD_FX', 'GBP/USD', 'FOREX', 'CURRENCY', 'USD'),
                                                                                                              ('US10Y_BOND', 'US 10Y Treasury', 'BOND', 'FIXED_INCOME', 'USD'),
                                                                                                              ('ES_FUTURE', 'S&P 500 E-mini', 'FUTURE', 'DERIVATIVES', 'USD'),
                                                                                                              ('BTC_CRYPTO', 'Bitcoin', 'CRYPTO', 'CRYPTOCURRENCY', 'USD')
    ON CONFLICT (instrument_id) DO NOTHING;

-- Insert risk limits
INSERT INTO risk_limit_config (limit_id, limit_type, limit_description, default_value, currency) VALUES
                                                                                                     ('CREDIT_LIMIT_DEFAULT', 'CREDIT_LIMIT', 'Default credit limit per counterparty', 10000000.00, 'USD'),
                                                                                                     ('POSITION_LIMIT_DEFAULT', 'POSITION_LIMIT', 'Default position limit per instrument', 5000000.00, 'USD'),
                                                                                                     ('DAILY_VOLUME_LIMIT', 'DAILY_VOLUME', 'Daily trading volume limit', 50000000.00, 'USD'),
                                                                                                     ('SINGLE_TRADE_LIMIT', 'SINGLE_TRADE', 'Maximum notional per single trade', 2500000.00, 'USD'),
                                                                                                     ('VAR_LIMIT_95', 'VAR_LIMIT', 'Value at Risk limit at 95% confidence', 1000000.00, 'USD')
    ON CONFLICT (limit_id) DO NOTHING;

-- ====================================================
-- Create default counterparty risk profiles
-- ====================================================

INSERT INTO counterparty_risk_profile (counterparty_id, credit_limit, current_exposure, risk_rating) VALUES
                                                                                                         ('CP001', 50000000.00, 0.00, 'LOW'),
                                                                                                         ('CP002', 30000000.00, 0.00, 'MEDIUM'),
                                                                                                         ('CP003', 40000000.00, 0.00, 'LOW'),
                                                                                                         ('CP004', 50000000.00, 0.00, 'LOW'),
                                                                                                         ('CP005', 20000000.00, 0.00, 'HIGH'),
                                                                                                         ('CP006', 35000000.00, 0.00, 'MEDIUM'),
                                                                                                         ('CP007', 30000000.00, 0.00, 'MEDIUM'),
                                                                                                         ('CP008', 25000000.00, 0.00, 'HIGH'),
                                                                                                         ('CP009', 20000000.00, 0.00, 'MEDIUM'),
                                                                                                         ('CP010', 15000000.00, 0.00, 'VERY_HIGH')
    ON CONFLICT (counterparty_id) DO NOTHING;

-- ====================================================
-- Create indexes for performance
-- ====================================================

CREATE INDEX IF NOT EXISTS idx_counterparty_ref_country ON counterparty_reference(country_code);
CREATE INDEX IF NOT EXISTS idx_instrument_ref_type ON instrument_reference(instrument_type);
CREATE INDEX IF NOT EXISTS idx_instrument_ref_currency ON instrument_reference(currency);

-- ====================================================
-- Create views for reporting
-- ====================================================

-- View for active trades
CREATE OR REPLACE VIEW active_trades_view AS
SELECT
    t.trade_id,
    t.counterparty_id,
    c.counterparty_name,
    t.instrument_id,
    i.instrument_name,
    t.quantity,
    t.price,
    t.notional_amount,
    t.currency,
    t.trade_status,
    t.trade_date
FROM trade t
         LEFT JOIN counterparty_reference c ON t.counterparty_id = c.counterparty_id
         LEFT JOIN instrument_reference i ON t.instrument_id = i.instrument_id
WHERE c.is_active = true AND i.is_active = true;

-- View for risk exposure
CREATE OR REPLACE VIEW counterparty_exposure_view AS
SELECT
    cr.counterparty_id,
    cr.counterparty_name,
    cr.credit_rating,
    crp.credit_limit,
    crp.current_exposure,
    crp.risk_rating,
    (crp.credit_limit - crp.current_exposure) AS available_limit,
    ROUND((crp.current_exposure / crp.credit_limit) * 100, 2) AS limit_utilization_pct
FROM counterparty_reference cr
         JOIN counterparty_risk_profile crp ON cr.counterparty_id = crp.counterparty_id
WHERE cr.is_active = true AND crp.is_active = true;

-- ====================================================
-- Create functions
-- ====================================================

-- Function to calculate notional amount
CREATE OR REPLACE FUNCTION calculate_notional_amount(
    p_quantity DECIMAL,
    p_price DECIMAL
) RETURNS DECIMAL AS $$
BEGIN
RETURN p_quantity * p_price;
END;
$$ LANGUAGE plpgsql;

-- Function to update counterparty exposure
CREATE OR REPLACE FUNCTION update_counterparty_exposure(
    p_counterparty_id VARCHAR,
    p_trade_amount DECIMAL
) RETURNS VOID AS $$
BEGIN
UPDATE counterparty_risk_profile
SET current_exposure = current_exposure + p_trade_amount,
    updated_at = CURRENT_TIMESTAMP
WHERE counterparty_id = p_counterparty_id;
END;
$$ LANGUAGE plpgsql;

-- Function to get trade statistics
CREATE OR REPLACE FUNCTION get_trade_statistics(
    p_start_date TIMESTAMP,
    p_end_date TIMESTAMP
) RETURNS TABLE(
    total_trades BIGINT,
    total_notional DECIMAL,
    avg_trade_size DECIMAL,
    settled_trades BIGINT,
    failed_trades BIGINT
) AS $$
BEGIN
RETURN QUERY
SELECT
    COUNT(*) as total_trades,
    COALESCE(SUM(notional_amount), 0) as total_notional,
    COALESCE(AVG(notional_amount), 0) as avg_trade_size,
    COUNT(CASE WHEN trade_status = 'SETTLED' THEN 1 END) as settled_trades,
    COUNT(CASE WHEN trade_status = 'FAILED' THEN 1 END) as failed_trades
FROM trade
WHERE trade_date BETWEEN p_start_date AND p_end_date;
END;
$$ LANGUAGE plpgsql;

-- ====================================================
-- Create audit trigger function
-- ====================================================

CREATE OR REPLACE FUNCTION audit_trade_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit_log (entity_type, entity_id, action, new_value, performed_by)
        VALUES ('TRADE', NEW.trade_id, 'INSERT', row_to_json(NEW), current_user);
RETURN NEW;
ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_log (entity_type, entity_id, action, previous_value, new_value, performed_by)
        VALUES ('TRADE', NEW.trade_id, 'UPDATE', row_to_json(OLD), row_to_json(NEW), current_user);
RETURN NEW;
ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (entity_type, entity_id, action, previous_value, performed_by)
        VALUES ('TRADE', OLD.trade_id, 'DELETE', row_to_json(OLD), current_user);
RETURN OLD;
END IF;
RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for trade table (will be created by Liquibase later)
-- This is just the function definition

-- ====================================================
-- Set up roles and permissions
-- ====================================================

-- Create roles if they don't exist
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'trade_user') THEN
CREATE ROLE trade_user;
END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'trade_admin') THEN
CREATE ROLE trade_admin;
END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'trade_auditor') THEN
CREATE ROLE trade_auditor;
END IF;
END$$;

-- Grant permissions (these will be applied when tables are created by Liquibase)

-- ====================================================
-- Final configuration
-- ====================================================

-- Set timezone
SET TIME ZONE 'UTC';

-- Log successful initialization
DO $$
BEGIN
    RAISE NOTICE 'UBS Trade Settlement Database initialized successfully at %', CURRENT_TIMESTAMP;
    RAISE NOTICE 'Reference data loaded: % counterparties, % instruments',
        (SELECT COUNT(*) FROM counterparty_reference),
        (SELECT COUNT(*) FROM instrument_reference);
END$$;