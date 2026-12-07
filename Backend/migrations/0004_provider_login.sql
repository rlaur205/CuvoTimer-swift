CREATE TABLE provider_identities (
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  user_id TEXT NOT NULL REFERENCES users(id),
  email TEXT,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (provider, subject)
);
CREATE INDEX provider_identities_user ON provider_identities(user_id);

CREATE TABLE provider_challenges (
  id TEXT PRIMARY KEY,
  provider TEXT NOT NULL,
  nonce_hash TEXT NOT NULL,
  ip_hash TEXT NOT NULL,
  session_hash TEXT,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  consumed_at INTEGER
);
CREATE INDEX provider_challenges_expiry ON provider_challenges(expires_at);
CREATE INDEX provider_challenges_ip_time ON provider_challenges(ip_hash, created_at);
