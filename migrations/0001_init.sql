PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS users (
 id TEXT PRIMARY KEY, name TEXT NOT NULL, email TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL,
 role TEXT NOT NULL DEFAULT 'user' CHECK(role IN ('user','admin')), status TEXT NOT NULL DEFAULT 'active',
 created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE TABLE IF NOT EXISTS settings (
 key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
INSERT OR IGNORE INTO settings(key,value) VALUES ('fee_percent','2'),('qris_name','ZIREX'),('qris_instructions','Silakan transfer sesuai nominal yang tertera. Admin akan memverifikasi pembayaran secara manual.'),('support_whatsapp',''),('maintenance_mode','false');
CREATE TABLE IF NOT EXISTS transactions (
 id TEXT PRIMARY KEY, code TEXT NOT NULL UNIQUE, title TEXT NOT NULL, description TEXT DEFAULT '', category TEXT DEFAULT 'Lainnya',
 buyer_id TEXT NOT NULL REFERENCES users(id), seller_id TEXT REFERENCES users(id), seller_email TEXT,
 amount INTEGER NOT NULL CHECK(amount > 0), fee_percent REAL NOT NULL, fee_amount INTEGER NOT NULL,
 status TEXT NOT NULL DEFAULT 'waiting_seller', payment_note TEXT, payment_proof TEXT,
 dispute_reason TEXT, admin_note TEXT, created_at TEXT NOT NULL DEFAULT (datetime('now')),
 updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE TABLE IF NOT EXISTS transaction_events (
 id TEXT PRIMARY KEY, transaction_id TEXT NOT NULL REFERENCES transactions(id), actor_id TEXT REFERENCES users(id),
 event TEXT NOT NULL, note TEXT DEFAULT '', created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE TABLE IF NOT EXISTS notifications (
 id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id), title TEXT NOT NULL, message TEXT NOT NULL,
 read_at TEXT, created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_transactions_buyer ON transactions(buyer_id);
CREATE INDEX IF NOT EXISTS idx_transactions_seller ON transactions(seller_id);
CREATE INDEX IF NOT EXISTS idx_transactions_status ON transactions(status);
CREATE INDEX IF NOT EXISTS idx_events_tx ON transaction_events(transaction_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id,read_at);
