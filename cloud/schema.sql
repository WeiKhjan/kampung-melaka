-- One row per kampung. The code is the key the player keeps; whoever has it can load and overwrite that kampung.
CREATE TABLE IF NOT EXISTS saves (
  code TEXT PRIMARY KEY,
  data TEXT NOT NULL,
  rev INTEGER NOT NULL DEFAULT 1,
  created INTEGER NOT NULL,
  updated INTEGER NOT NULL
);
-- How many new codes and writes an address made today (addresses are stored hashed, never in clear).
CREATE TABLE IF NOT EXISTS limits (
  who TEXT NOT NULL,
  day INTEGER NOT NULL,
  made INTEGER NOT NULL DEFAULT 0,
  writes INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (who, day)
);
-- The scoreboard: one row per kampung that was posted. The key is the secret the posting device keeps (whoever
-- has it may post that kampung again); the id is what everybody else sees.
CREATE TABLE IF NOT EXISTS board (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  key TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  score INTEGER NOT NULL,
  parts TEXT NOT NULL,
  shot BLOB,
  created INTEGER NOT NULL,
  updated INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS board_score ON board (score DESC, updated ASC);
