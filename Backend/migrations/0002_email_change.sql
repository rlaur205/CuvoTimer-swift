CREATE TABLE email_change_challenges (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id),
  original_email TEXT NOT NULL,
  email TEXT NOT NULL,
  ip_hash TEXT NOT NULL,
  code_hash TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  attempts INTEGER NOT NULL DEFAULT 0,
  verification_id TEXT,
  consumed_at INTEGER
);
CREATE INDEX email_change_user_time ON email_change_challenges(user_id, created_at);
CREATE INDEX email_change_email_time ON email_change_challenges(email, created_at);
CREATE INDEX email_change_ip_time ON email_change_challenges(ip_hash, created_at);
