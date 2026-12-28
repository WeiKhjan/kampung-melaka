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
-- Players today, for all the owner's browser games: one row per game, browser and Malaysian day. The id is a random number the browser makes afresh every day, so nobody can be followed
-- from one day to the next. Rows go after two days; only the daily totals stay.
CREATE TABLE IF NOT EXISTS plays (
  day INTEGER NOT NULL,
  game TEXT NOT NULL,
  id TEXT NOT NULL,
  seen INTEGER NOT NULL,
  PRIMARY KEY (day, game, id)
) WITHOUT ROWID;
CREATE TABLE IF NOT EXISTS play_days (
  day INTEGER NOT NULL,
  game TEXT NOT NULL,
  players INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (day, game)
);
CREATE TABLE IF NOT EXISTS play_limits (
  who TEXT NOT NULL,
  day INTEGER NOT NULL,
  made INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (who, day)
);
