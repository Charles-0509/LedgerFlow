-- Run after schema.sql on a fresh database, or once before deploying the updated backend.
-- MySQL requires a database name on the command line. The application does not run DDL.
CREATE TABLE IF NOT EXISTS auth_session (
  token_hash BINARY(32) PRIMARY KEY,
  user_id BIGINT NOT NULL,
  expires_at DATETIME NOT NULL,
  KEY idx_auth_session_expires_at (expires_at),
  CONSTRAINT fk_auth_session_user FOREIGN KEY (user_id) REFERENCES `user` (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Match the original seed hash byte for byte. Preserve records and changed passwords.
UPDATE `user`
SET status = 0, password_hash = '!'
WHERE username = 'demo'
  AND CAST(password_hash AS BINARY) = '$2a$10$cYLM.qoXpeAzcZhJ3oXRLu9Slkb61LHyWW5qJ4QKvHEMhaxZ5qCPi';
