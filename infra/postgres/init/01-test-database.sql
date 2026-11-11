-- Runs once, when the postgres-data volume is first created.
-- The be test suite uses this database (docs/solution-design.md, section 8).
-- The name has hyphens, so it must be double-quoted in SQL.
CREATE DATABASE "low-and-slow-cooking-lab-test" OWNER low_and_slow;
