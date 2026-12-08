-- Ejecutar una sola vez en Supabase > SQL Editor.
-- Crea la tabla vectorial y la función de búsqueda que usa el nodo "Supabase Vector Store" de n8n.
-- Las dimensiones (3072) son las que devuelve el modelo de embeddings de Gemini
-- (models/gemini-embedding-001). Si se cambia el modelo de embeddings,
-- hay que recrear la tabla con las dimensiones del modelo nuevo.

create extension if not exists vector;

drop function if exists match_documents(vector, int, jsonb);
drop table if exists documents;

create table documents (
  id bigserial primary key,
  content text,          -- texto del fragmento (chunk)
  metadata jsonb,        -- metadatos (ej: fuente)
  embedding vector(3072) -- gemini-embedding-001 = 3072 dimensiones
);

create or replace function match_documents (
  query_embedding vector(3072),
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

-- Buena práctica: la tabla queda con Row Level Security activada.
-- n8n se conecta con la clave privilegiada (service_role / secret key), que la omite,
-- así que no hace falta crear políticas para que el workflow funcione.
alter table documents enable row level security;

-- Para reindexar desde cero:
-- truncate table documents;
