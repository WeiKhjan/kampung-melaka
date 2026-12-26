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
