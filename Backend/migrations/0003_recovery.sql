CREATE TABLE recovery_codes (
  user_id TEXT PRIMARY KEY REFERENCES users(id),
  code_hash TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL
);

CREATE TABLE recovery_requests (
  id TEXT PRIMARY KEY,
  ip_hash TEXT NOT NULL,
  email TEXT NOT NULL,
  code_hash TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE INDEX recovery_requests_ip_time ON recovery_requests(ip_hash, created_at);
CREATE INDEX recovery_requests_email_time ON recovery_requests(email, created_at);
CREATE INDEX recovery_requests_code_time ON recovery_requests(code_hash, created_at);

CREATE TABLE recovery_challenges (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id),
  original_email TEXT NOT NULL,
  email TEXT NOT NULL,
  recovery_hash TEXT NOT NULL,
  code_hash TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  attempts INTEGER NOT NULL DEFAULT 0,
  verification_id TEXT,
  consumed_at INTEGER
);
