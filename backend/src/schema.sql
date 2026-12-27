CREATE TABLE IF NOT EXISTS organisms (
  key   TEXT PRIMARY KEY,
  name  TEXT NOT NULL,
  phone TEXT
);

CREATE TABLE IF NOT EXISTS categories (
  id                TEXT PRIMARY KEY,
  name              TEXT NOT NULL,
  organism_key      TEXT NOT NULL REFERENCES organisms(key),
  sensitive         INTEGER NOT NULL DEFAULT 0,
  anonymity_allowed INTEGER NOT NULL DEFAULT 0,
  urgent_by_default INTEGER NOT NULL DEFAULT 0,
  urgency_threshold INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS users (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT NOT NULL,
  email         TEXT NOT NULL UNIQUE COLLATE NOCASE,
  phone         TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role          TEXT NOT NULL DEFAULT 'citoyen'
                CHECK (role IN ('citoyen','agent','moderateur','admin')),
  organism_key  TEXT REFERENCES organisms(key),
  commune       TEXT NOT NULL DEFAULT 'Sousse',
  verified      INTEGER NOT NULL DEFAULT 0,
  active        INTEGER NOT NULL DEFAULT 1,
  created_at    TEXT NOT NULL,
  CHECK (role <> 'agent' OR organism_key IS NOT NULL)
);

CREATE TABLE IF NOT EXISTS verification_codes (
  user_id    INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  code_hash  TEXT NOT NULL,
  expires_at TEXT NOT NULL,
  attempts   INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS reports (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  title          TEXT NOT NULL,
  description    TEXT NOT NULL,
  category_id    TEXT NOT NULL REFERENCES categories(id),
  author_id      INTEGER NOT NULL REFERENCES users(id),
  anonymous      INTEGER NOT NULL DEFAULT 0,
  lat            REAL NOT NULL,
  lng            REAL NOT NULL,
  address        TEXT NOT NULL,
  commune        TEXT NOT NULL DEFAULT 'Sousse',
  status         TEXT NOT NULL
                 CHECK (status IN ('envoye','enModeration','recu','enCours','resolu','rejete')),
  reject_reason  TEXT,
  created_at     TEXT NOT NULL,
  resolved_at    TEXT,
  rating         INTEGER CHECK (rating BETWEEN 1 AND 5),
  rating_comment TEXT
);
CREATE INDEX IF NOT EXISTS idx_reports_author   ON reports(author_id);
CREATE INDEX IF NOT EXISTS idx_reports_category ON reports(category_id, status);

CREATE TABLE IF NOT EXISTS votes (
  report_id INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id   INTEGER NOT NULL REFERENCES users(id),
  PRIMARY KEY (report_id, user_id)
);

CREATE TABLE IF NOT EXISTS reposts (
  report_id INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id   INTEGER NOT NULL REFERENCES users(id),
  PRIMARY KEY (report_id, user_id)
);

CREATE TABLE IF NOT EXISTS flags (
  report_id INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id   INTEGER NOT NULL REFERENCES users(id),
  PRIMARY KEY (report_id, user_id)
);

CREATE TABLE IF NOT EXISTS comments (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  report_id  INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id    INTEGER NOT NULL REFERENCES users(id),
  text       TEXT NOT NULL,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_comments_report ON comments(report_id);

CREATE TABLE IF NOT EXISTS status_events (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  report_id  INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  status     TEXT NOT NULL,
  note       TEXT,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_events_report ON status_events(report_id);

CREATE TABLE IF NOT EXISTS photos (
  id        INTEGER PRIMARY KEY AUTOINCREMENT,
  report_id INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  mime      TEXT NOT NULL,
  data      BLOB NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_photos_report ON photos(report_id);

CREATE TABLE IF NOT EXISTS notifications (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  report_id  INTEGER REFERENCES reports(id) ON DELETE CASCADE,
  type       TEXT NOT NULL,
  title      TEXT NOT NULL,
  body       TEXT NOT NULL,
  read       INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id, read);

CREATE TABLE IF NOT EXISTS anonymous_usage (
  user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_anonymous_user ON anonymous_usage(user_id, created_at);
