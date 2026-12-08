-- Ejecutar una sola vez en Supabase > SQL Editor.
-- Crea la tabla vectorial y la función de búsqueda que usa el nodo "Supabase Vector Store" de n8n.

create extension if not exists vector;

create table if not exists documents (
  id bigserial primary key,
  content text,          -- texto del fragmento (chunk)
  metadata jsonb,        -- metadatos (ej: fuente)
  embedding vector(1536) -- text-embedding-3-small = 1536 dimensiones
);

create or replace function match_documents (
  query_embedding vector(1536),
  match_count int default null,
  filter jsonb default '{}'
) returns table (
  id bigint,
  content text,
  metadata jsonb,
  similarity float
)
language plpgsql
as $$
#variable_conflict use_column
begin
  return query
  select
    id,
    content,
    metadata,
    1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- Para reindexar desde cero:
-- truncate table documents;

-- Buena práctica: la tabla queda con Row Level Security activada.
-- n8n se conecta con la clave privilegiada (service_role / secret key), que la omite,
-- así que no hace falta crear políticas para que el workflow funcione.
alter table documents enable row level security;
