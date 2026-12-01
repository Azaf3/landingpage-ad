-- =========================================================
-- Site do livro "O Púlpito em Ruínas"
-- Rodar inteiro no SQL Editor do Supabase (pode rodar de novo, é idempotente).
-- Todas as tabelas usam o prefixo livro_ para conviver com outros
-- projetos no mesmo banco.
-- =========================================================

-- ---------- ADMINS ----------
-- Só quem estiver nesta tabela acessa o painel. Ter conta no Auth
-- do projeto NÃO basta (o projeto é compartilhado com outros apps).
create table if not exists public.livro_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  criado_em timestamptz not null default now()
);
alter table public.livro_admins enable row level security;

create or replace function public.livro_is_admin()
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.livro_admins where user_id = auth.uid());
$$;
revoke all on function public.livro_is_admin() from public;
grant execute on function public.livro_is_admin() to anon, authenticated;

drop policy if exists "admin le admins" on public.livro_admins;
create policy "admin le admins" on public.livro_admins
  for select to authenticated using (user_id = auth.uid());

-- ---------- CONTEÚDO (linha única, JSON) ----------
create table if not exists public.livro_conteudo (
  id int primary key default 1 check (id = 1),
  dados jsonb not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now()
);
alter table public.livro_conteudo enable row level security;

drop policy if exists "publico le conteudo" on public.livro_conteudo;
create policy "publico le conteudo" on public.livro_conteudo
  for select to anon, authenticated using (true);
drop policy if exists "admin edita conteudo" on public.livro_conteudo;
create policy "admin edita conteudo" on public.livro_conteudo
  for all to authenticated using (public.livro_is_admin()) with check (public.livro_is_admin());

insert into public.livro_conteudo (id, dados) values (1, '{}'::jsonb)
on conflict (id) do nothing;

-- ---------- PEDIDOS ----------
create table if not exists public.livro_pedidos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  nome text not null check (char_length(nome) between 3 and 100),
  telefone text not null check (char_length(telefone) between 10 and 20),
  email text check (email is null or char_length(email) <= 120),
  cep text not null check (char_length(cep) between 8 and 9),
  cidade text not null check (char_length(cidade) <= 80),
  endereco text not null check (char_length(endereco) <= 160),
  formato text not null check (char_length(formato) <= 60),
  quantidade int not null check (quantidade between 1 and 50),
  valor_unit numeric(10,2),
  total numeric(10,2),
  status text not null default 'novo'
    check (status in ('novo','confirmado','pago','enviado','entregue','cancelado')),
  obs text check (obs is null or char_length(obs) <= 1000)
);
alter table public.livro_pedidos enable row level security;

drop policy if exists "visitante cria pedido" on public.livro_pedidos;
create policy "visitante cria pedido" on public.livro_pedidos
  for insert to anon, authenticated with check (status = 'novo' and obs is null);
drop policy if exists "admin gerencia pedidos" on public.livro_pedidos;
create policy "admin gerencia pedidos" on public.livro_pedidos
  for all to authenticated using (public.livro_is_admin()) with check (public.livro_is_admin());

-- ---------- INTERESSADOS ----------
create table if not exists public.livro_interessados (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  nome text not null check (char_length(nome) between 2 and 100),
  email text not null check (char_length(email) between 5 and 120),
  origem text check (origem is null or char_length(origem) <= 40)
);
alter table public.livro_interessados enable row level security;

drop policy if exists "visitante se cadastra" on public.livro_interessados;
create policy "visitante se cadastra" on public.livro_interessados
  for insert to anon, authenticated with check (true);
drop policy if exists "admin gerencia interessados" on public.livro_interessados;
create policy "admin gerencia interessados" on public.livro_interessados
  for all to authenticated using (public.livro_is_admin()) with check (public.livro_is_admin());

-- ---------- MENSAGENS ----------
create table if not exists public.livro_mensagens (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  nome text not null check (char_length(nome) between 2 and 100),
  email text not null check (char_length(email) between 5 and 120),
  assunto text check (assunto is null or char_length(assunto) <= 80),
  mensagem text not null check (char_length(mensagem) between 10 and 2000),
  lida boolean not null default false
);
alter table public.livro_mensagens enable row level security;

drop policy if exists "visitante envia mensagem" on public.livro_mensagens;
create policy "visitante envia mensagem" on public.livro_mensagens
  for insert to anon, authenticated with check (lida = false);
drop policy if exists "admin gerencia mensagens" on public.livro_mensagens;
create policy "admin gerencia mensagens" on public.livro_mensagens
  for all to authenticated using (public.livro_is_admin()) with check (public.livro_is_admin());

-- ---------- VISITAS ----------
create table if not exists public.livro_visitas (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  pagina text check (pagina is null or char_length(pagina) <= 200),
  origem text check (origem is null or char_length(origem) <= 300)
);
alter table public.livro_visitas enable row level security;

drop policy if exists "visitante registra visita" on public.livro_visitas;
create policy "visitante registra visita" on public.livro_visitas
  for insert to anon, authenticated with check (true);
drop policy if exists "admin le visitas" on public.livro_visitas;
create policy "admin le visitas" on public.livro_visitas
  for select to authenticated using (public.livro_is_admin());

create index if not exists livro_visitas_criado_idx on public.livro_visitas (criado_em);
create index if not exists livro_pedidos_criado_idx on public.livro_pedidos (criado_em);

-- ---------- IMAGENS (Storage) ----------
insert into storage.buckets (id, name, public)
values ('livro-imagens', 'livro-imagens', true)
on conflict (id) do nothing;

drop policy if exists "livro imagens leitura" on storage.objects;
create policy "livro imagens leitura" on storage.objects
  for select to anon, authenticated using (bucket_id = 'livro-imagens');
drop policy if exists "livro imagens admin insere" on storage.objects;
create policy "livro imagens admin insere" on storage.objects
  for insert to authenticated with check (bucket_id = 'livro-imagens' and public.livro_is_admin());
drop policy if exists "livro imagens admin atualiza" on storage.objects;
create policy "livro imagens admin atualiza" on storage.objects
  for update to authenticated using (bucket_id = 'livro-imagens' and public.livro_is_admin());
drop policy if exists "livro imagens admin apaga" on storage.objects;
create policy "livro imagens admin apaga" on storage.objects
  for delete to authenticated using (bucket_id = 'livro-imagens' and public.livro_is_admin());

-- =========================================================
-- DEPOIS DE RODAR:
-- 1. Authentication > Users > Add user: crie o usuário do autor
--    (e-mail + senha, marque "Auto Confirm User").
-- 2. Rode a linha abaixo trocando o e-mail:
--
-- insert into public.livro_admins (user_id)
-- select id from auth.users where email = 'anderson.v.rodrigues10@gmail.com'
-- on conflict do nothing;
-- =========================================================
