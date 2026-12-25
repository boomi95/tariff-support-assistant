-- Run once in the Supabase SQL editor.
create extension if not exists vector;

-- One row for each chunk of knowledge. gemini-embedding-001 returns 3,072 numbers per chunk.
create table if not exists documents (
  id bigserial primary key,
  content text not null,
  metadata jsonb not null default '{}',
  embedding vector(3072)
);

create table if not exists contracts (
  customer_id text primary key,
  customer text not null,
  plan text not null check (plan in ('Basic', 'Plus', 'Premium')),
  end_date date not null
);

-- Returns the closest chunks. <=> is the cosine distance, so 1 minus it is the similarity.
-- Every row is compared, which is exact and fast enough for a few thousand chunks.
create or replace function match_documents (
  query_embedding vector(3072),
  match_count int default 5,
  filter jsonb default '{}'
) returns table (id bigint, content text, metadata jsonb, similarity float)
language sql stable as $$
  select d.id, d.content, d.metadata, 1 - (d.embedding <=> query_embedding)
  from documents d
  where d.metadata @> filter
  order by d.embedding <=> query_embedding
  limit match_count;
$$;

-- No public access. Only the service key, which n8n keeps in its credentials, can read these tables.
alter table documents enable row level security;
alter table contracts enable row level security;

-- Made-up contracts
insert into contracts (customer_id, customer, plan, end_date) values
  ('C01', 'Harbor Homes', 'Premium', '2027-08-31'),
  ('C02', 'Maple Solar', 'Plus', '2027-03-31'),
  ('C03', 'Cedar Charging', 'Basic', '2027-06-30'),
  ('C04', 'Orchid Stores', 'Plus', '2026-10-31'),
  ('C05', 'Summit Works', 'Basic', '2027-01-31'),
  ('C06', 'Lotus Energy Apps', 'Premium', '2027-12-31')
on conflict (customer_id) do nothing;
