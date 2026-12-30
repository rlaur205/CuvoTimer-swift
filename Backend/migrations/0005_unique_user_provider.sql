-- Garantiza como máximo una identidad por proveedor (Google/Apple) para cada usuario.
-- Antes de crear el índice único, archiva cualquier duplicado previo conservando
-- la identidad más antigua de cada par (user_id, provider) para preservar la integridad.

CREATE TABLE IF NOT EXISTS provider_identities_archived (
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  user_id TEXT NOT NULL,
  email TEXT,
  created_at INTEGER NOT NULL,
  archived_at INTEGER NOT NULL,
  PRIMARY KEY (provider, subject)
);
CREATE INDEX IF NOT EXISTS provider_identities_archived_user ON provider_identities_archived(user_id);

INSERT OR IGNORE INTO provider_identities_archived (provider, subject, user_id, email, created_at, archived_at)
SELECT p.provider, p.subject, p.user_id, p.email, p.created_at, CAST(strftime('%s', 'now') AS INTEGER)
FROM provider_identities p
WHERE EXISTS (
  SELECT 1 FROM provider_identities keep
  WHERE keep.user_id = p.user_id
    AND keep.provider = p.provider
    AND (
      keep.created_at < p.created_at
      OR (keep.created_at = p.created_at AND keep.subject < p.subject)
    )
);

DELETE FROM provider_identities
WHERE EXISTS (
  SELECT 1 FROM provider_identities keep
  WHERE keep.user_id = provider_identities.user_id
    AND keep.provider = provider_identities.provider
    AND (
      keep.created_at < provider_identities.created_at
      OR (keep.created_at = provider_identities.created_at AND keep.subject < provider_identities.subject)
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS provider_identities_user_provider ON provider_identities(user_id, provider);
