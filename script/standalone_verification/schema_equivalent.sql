-- This file is NOT part of the Rails migration set (ActiveRecord's
-- schema.rb / migrations are the source of truth — see db/migrate/).
-- It is a hand-translated, close equivalent of the DDL those migrations
-- would produce, used ONLY to actually exercise the schema design
-- (foreign keys, uniqueness constraints, GIN indexes, jsonb columns)
-- against a real PostgreSQL 16 server in the build sandbox, since
-- ActiveRecord itself could not be installed/run there (no network
-- access to rubygems.org). See PROJECT_REPORT.md.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email varchar NOT NULL,
  password_digest varchar NOT NULL,
  role integer NOT NULL DEFAULT 0,
  created_at timestamp NOT NULL DEFAULT now(),
  updated_at timestamp NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX index_users_on_email ON users (email);

CREATE TABLE api_keys (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  name varchar NOT NULL,
  token_digest varchar NOT NULL,
  last_used_at timestamp,
  revoked_at timestamp,
  created_at timestamp NOT NULL DEFAULT now(),
  updated_at timestamp NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX index_api_keys_on_token_digest ON api_keys (token_digest);
CREATE INDEX index_api_keys_on_user_id ON api_keys (user_id);

CREATE TABLE endpoints (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  url varchar NOT NULL,
  signing_secret varchar NOT NULL,
  subscribed_event_types varchar[] NOT NULL DEFAULT '{}',
  active boolean NOT NULL DEFAULT true,
  created_at timestamp NOT NULL DEFAULT now(),
  updated_at timestamp NOT NULL DEFAULT now()
);
CREATE INDEX index_endpoints_on_user_id ON endpoints (user_id);
CREATE INDEX index_endpoints_on_subscribed_event_types ON endpoints USING gin (subscribed_event_types);

CREATE TABLE events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  event_type varchar NOT NULL,
  payload jsonb NOT NULL DEFAULT '{}',
  occurred_at timestamp NOT NULL,
  created_at timestamp NOT NULL DEFAULT now(),
  updated_at timestamp NOT NULL DEFAULT now()
);
CREATE INDEX index_events_on_user_id ON events (user_id);
CREATE INDEX index_events_on_event_type ON events (event_type);
CREATE INDEX index_events_on_payload ON events USING gin (payload);

CREATE TABLE deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES events(id),
  endpoint_id uuid NOT NULL REFERENCES endpoints(id),
  status integer NOT NULL DEFAULT 0,
  attempt_count integer NOT NULL DEFAULT 0,
  response_code integer,
  response_body text,
  duration_ms integer,
  created_at timestamp NOT NULL DEFAULT now(),
  updated_at timestamp NOT NULL DEFAULT now()
);
CREATE INDEX index_deliveries_on_status ON deliveries (status);
CREATE UNIQUE INDEX index_deliveries_on_event_and_endpoint ON deliveries (event_id, endpoint_id);

-- Sanity inserts exercising the FKs, the jsonb/array columns and the
-- unique (event_id, endpoint_id) constraint end-to-end.
INSERT INTO users (email, password_digest) VALUES ('owner@example.com', 'x') RETURNING id \gset
INSERT INTO endpoints (user_id, url, signing_secret, subscribed_event_types)
  VALUES (:'id', 'https://example.com/hooks', 'whsec_test', ARRAY['order.created']) RETURNING id \gset endpoint_
INSERT INTO events (user_id, event_type, payload, occurred_at)
  VALUES (:'id', 'order.created', '{"order_id": 123}'::jsonb, now()) RETURNING id \gset event_
INSERT INTO deliveries (event_id, endpoint_id, status) VALUES (:'event_id', :'endpoint_id', 0);

-- This second insert with the SAME (event_id, endpoint_id) pair must fail
-- the unique index — proving duplicate-delivery prevention is enforced at
-- the database level, not just in application code.
\set ON_ERROR_STOP off
INSERT INTO deliveries (event_id, endpoint_id, status) VALUES (:'event_id', :'endpoint_id', 0);
\set ON_ERROR_STOP on

SELECT 'users' AS table, count(*) FROM users
UNION ALL SELECT 'endpoints', count(*) FROM endpoints
UNION ALL SELECT 'events', count(*) FROM events
UNION ALL SELECT 'deliveries', count(*) FROM deliveries;
