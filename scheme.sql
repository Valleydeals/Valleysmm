
-- ==========================================
-- VALLEYSMM DATABASE
-- PostgreSQL
-- ==========================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. CUSTOMER ACCOUNTS
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name VARCHAR(120) NOT NULL,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    phone VARCHAR(30),
    country_code VARCHAR(5),
    country VARCHAR(100),
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    role VARCHAR(20) NOT NULL DEFAULT 'customer'
        CHECK (role IN ('customer', 'reseller', 'admin')),
    status VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'suspended', 'pending')),
    email_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. WALLETS
CREATE TABLE IF NOT EXISTS wallets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    balance NUMERIC(20,2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, currency)
);

-- 3. SERVICE CATEGORIES
CREATE TABLE IF NOT EXISTS categories (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    icon VARCHAR(100),
    sort_order INTEGER DEFAULT 0,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. API PROVIDERS
CREATE TABLE IF NOT EXISTS providers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(150) NOT NULL,
    api_url TEXT NOT NULL,
    api_key_encrypted TEXT,
    status VARCHAR(20) DEFAULT 'inactive',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. SERVICES
CREATE TABLE IF NOT EXISTS services (
    id BIGSERIAL PRIMARY KEY,
    category_id BIGINT REFERENCES categories(id),
    provider_id UUID REFERENCES providers(id),
    provider_service_id VARCHAR(100),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    platform VARCHAR(80),
    rate NUMERIC(20,4) NOT NULL DEFAULT 0,
    minimum_quantity BIGINT NOT NULL DEFAULT 1,
    maximum_quantity BIGINT NOT NULL DEFAULT 1000000,
    refill_enabled BOOLEAN DEFAULT FALSE,
    cancel_enabled BOOLEAN DEFAULT FALSE,
    dripfeed_enabled BOOLEAN DEFAULT FALSE,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CHECK (rate >= 0),
    CHECK (minimum_quantity > 0),
    CHECK (maximum_quantity >= minimum_quantity)
);

-- 6. CUSTOMER ORDERS
CREATE TABLE IF NOT EXISTS orders (
    id BIGSERIAL PRIMARY KEY,
    order_number VARCHAR(40) UNIQUE NOT NULL,
    user_id UUID NOT NULL REFERENCES users(id),
    service_id BIGINT NOT NULL REFERENCES services(id),
    provider_id UUID REFERENCES providers(id),
    provider_order_id VARCHAR(100),
    link TEXT NOT NULL,
    quantity BIGINT NOT NULL,
    charge NUMERIC(20,4) NOT NULL,
    start_count BIGINT DEFAULT 0,
    remains BIGINT DEFAULT 0,
    status VARCHAR(30) NOT NULL DEFAULT 'pending'
        CHECK (status IN (
            'pending', 'processing', 'in_progress',
            'completed', 'partial', 'cancelled', 'failed'
        )),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CHECK (quantity > 0),
    CHECK (charge >= 0)
);

-- 7. TRANSACTIONS
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    wallet_id UUID NOT NULL REFERENCES wallets(id),
    reference VARCHAR(120) UNIQUE NOT NULL,
    type VARCHAR(30) NOT NULL
        CHECK (type IN ('deposit', 'order', 'refund', 'adjustment')),
    amount NUMERIC(20,2) NOT NULL CHECK (amount > 0),
    currency VARCHAR(3) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'completed', 'failed', 'reversed')),
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. PAYMENT RECORDS
CREATE TABLE IF NOT EXISTS payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    transaction_id UUID REFERENCES transactions(id),
    provider VARCHAR(50) NOT NULL,
    provider_reference VARCHAR(150),
    amount NUMERIC(20,2) NOT NULL,
    currency VARCHAR(3) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    callback_data JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 9. CUSTOMER API KEYS
CREATE TABLE IF NOT EXISTS api_keys (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    key_hash TEXT NOT NULL UNIQUE,
    name VARCHAR(100),
    last_used_at TIMESTAMPTZ,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 10. SUPPORT TICKETS
CREATE TABLE IF NOT EXISTS support_tickets (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id),
    subject VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    status VARCHAR(30) DEFAULT 'open',
    priority VARCHAR(20) DEFAULT 'normal',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 11. TICKET MESSAGES
CREATE TABLE IF NOT EXISTS ticket_messages (
    id BIGSERIAL PRIMARY KEY,
    ticket_id BIGINT NOT NULL REFERENCES support_tickets(id),
    sender_id UUID NOT NULL REFERENCES users(id),
    message TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 12. RESELLER ACCOUNTS
CREATE TABLE IF NOT EXISTS reseller_accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES users(id),
    parent_reseller_id UUID REFERENCES reseller_accounts(id),
    panel_domain VARCHAR(255) UNIQUE,
    markup_percentage NUMERIC(8,2) DEFAULT 0,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    CHECK (markup_percentage >= 0)
);

-- 13. NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id),
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 14. SYSTEM SETTINGS
CREATE TABLE IF NOT EXISTS settings (
    id BIGSERIAL PRIMARY KEY,
    setting_key VARCHAR(150) UNIQUE NOT NULL,
    setting_value JSONB NOT NULL DEFAULT '{}'::jsonb,
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 15. ADMIN ACTIVITY LOG
CREATE TABLE IF NOT EXISTS admin_logs (
    id BIGSERIAL PRIMARY KEY,
    admin_id UUID REFERENCES users(id),
    action VARCHAR(255) NOT NULL,
    details JSONB,
    ip_address INET,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 16. DRIP-FEED SCHEDULES
CREATE TABLE IF NOT EXISTS dripfeed_schedules (
    id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES orders(id),
    runs_total INTEGER NOT NULL,
    runs_completed INTEGER DEFAULT 0,
    quantity_per_run BIGINT NOT NULL,
    interval_minutes INTEGER NOT NULL,
    next_run_at TIMESTAMPTZ,
    status VARCHAR(20) DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- INDEXES
CREATE INDEX IF NOT EXISTS idx_users_email
ON users(email);

CREATE INDEX IF NOT EXISTS idx_orders_user
ON orders(user_id);

CREATE INDEX IF NOT EXISTS idx_orders_status
ON orders(status);

CREATE INDEX IF NOT EXISTS idx_orders_created
ON orders(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_services_category
ON services(category_id);

CREATE INDEX IF NOT EXISTS idx_transactions_user
ON transactions(user_id);

CREATE INDEX IF NOT EXISTS idx_payments_reference
ON payments(provider_reference);

CREATE INDEX IF NOT EXISTS idx_notifications_user
ON notifications(user_id);

CREATE INDEX IF NOT EXISTS idx_ticket_messages_ticket
ON ticket_messages(ticket_id);

-- DEFAULT CATEGORIES
INSERT INTO categories (name, description, icon)
SELECT v.name, v.description, v.icon
FROM (VALUES
 ('Instagram', 'Instagram marketing services', 'instagram'),
 ('Facebook', 'Facebook marketing services', 'facebook'),
 ('YouTube', 'YouTube marketing services', 'youtube'),
 ('TikTok', 'TikTok marketing services', 'music'),
 ('Telegram', 'Telegram marketing services', 'send'),
 ('LinkedIn', 'LinkedIn marketing services', 'linkedin'),
 ('Spotify', 'Spotify marketing services', 'music-2'),
 ('Other', 'Other digital marketing services', 'globe')
) AS v(name, description, icon)
WHERE NOT EXISTS (
    SELECT 1 FROM categories c WHERE c.name = v.name
);

-- DEFAULT SETTINGS
INSERT INTO settings (setting_key, setting_value)
VALUES
 ('site_name', '"ValleySMM"'),
 ('default_currency', '"USD"'),
 ('registration_enabled', 'true'),
 ('maintenance_mode', 'false')
ON CONFLICT (setting_key) DO NOTHING;
