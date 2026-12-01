-- =========================================================
-- Painel v2: vendas manuais, pagamento, frete, rastreio,
-- estoque, configurações e pedidos em tempo real.
-- Rodar inteiro no SQL Editor, DEPOIS do schema.sql.
-- Pode rodar de novo sem problema.
-- =========================================================

-- ---------- PEDIDOS: novas colunas ----------
alter table public.livro_pedidos add column if not exists canal text not null default 'site';
alter table public.livro_pedidos add column if not exists pagamento text;
alter table public.livro_pedidos add column if not exists frete numeric(10,2);
alter table public.livro_pedidos add column if not exists rastreio text;
alter table public.livro_pedidos add column if not exists pago_em timestamptz;
alter table public.livro_pedidos add column if not exists enviado_em timestamptz;
alter table public.livro_pedidos add column if not exists entregue_em timestamptz;

alter table public.livro_pedidos drop constraint if exists livro_pedidos_canal_chk;
alter table public.livro_pedidos add constraint livro_pedidos_canal_chk
  check (canal in ('site','whatsapp','evento','igreja','presencial','outro'));
alter table public.livro_pedidos drop constraint if exists livro_pedidos_pagamento_chk;
alter table public.livro_pedidos add constraint livro_pedidos_pagamento_chk
  check (pagamento is null or pagamento in ('pix','dinheiro','cartao','transferencia','outro'));
alter table public.livro_pedidos drop constraint if exists livro_pedidos_frete_chk;
alter table public.livro_pedidos add constraint livro_pedidos_frete_chk check (frete is null or frete >= 0);
alter table public.livro_pedidos drop constraint if exists livro_pedidos_rastreio_chk;
alter table public.livro_pedidos add constraint livro_pedidos_rastreio_chk check (rastreio is null or char_length(rastreio) <= 40);

-- Venda presencial não tem endereço: os campos passam a ser opcionais
-- no banco, mas a regra do visitante (abaixo) continua exigindo.
alter table public.livro_pedidos alter column telefone drop not null;
alter table public.livro_pedidos alter column cep drop not null;
alter table public.livro_pedidos alter column cidade drop not null;
alter table public.livro_pedidos alter column endereco drop not null;

drop policy if exists "visitante cria pedido" on public.livro_pedidos;
create policy "visitante cria pedido" on public.livro_pedidos
  for insert to anon, authenticated
  with check (
    status = 'novo' and canal = 'site' and obs is null and pagamento is null
    and frete is null and rastreio is null and pago_em is null and enviado_em is null and entregue_em is null
    and telefone is not null and cep is not null and cidade is not null and endereco is not null
  );

-- ---------- DATAS AUTOMÁTICAS POR STATUS ----------
create or replace function public.livro_pedidos_datas()
returns trigger language plpgsql as $$
begin
  if new.status in ('pago','enviado','entregue') then new.pago_em := coalesce(new.pago_em, now()); end if;
  if new.status in ('enviado','entregue') then new.enviado_em := coalesce(new.enviado_em, now()); end if;
  if new.status = 'entregue' then new.entregue_em := coalesce(new.entregue_em, now()); end if;
  return new;
end $$;

drop trigger if exists livro_pedidos_datas on public.livro_pedidos;
create trigger livro_pedidos_datas before insert or update on public.livro_pedidos
  for each row execute function public.livro_pedidos_datas();

-- ---------- ESTOQUE ----------
create table if not exists public.livro_estoque_mov (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  tipo text not null check (tipo in ('entrada','saida','ajuste')),
  quantidade int not null check (quantidade <> 0 and quantidade between -10000 and 10000),
  motivo text check (motivo is null or char_length(motivo) <= 160),
  pedido_id uuid references public.livro_pedidos(id) on delete cascade
);
alter table public.livro_estoque_mov enable row level security;
create index if not exists livro_estoque_pedido_idx on public.livro_estoque_mov (pedido_id);

drop policy if exists "admin gerencia estoque" on public.livro_estoque_mov;
create policy "admin gerencia estoque" on public.livro_estoque_mov
  for all to authenticated using (public.livro_is_admin()) with check (public.livro_is_admin());

-- Baixa automática: pedido pago, enviado ou entregue de livro físico
-- tira do estoque; voltou para novo/confirmado/cancelado, devolve.
create or replace function public.livro_pedidos_estoque()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  vendido boolean := new.status in ('pago','enviado','entregue') and new.formato !~* '(e-?book|digital|pdf)';
begin
  if tg_op = 'UPDATE'
     and new.status is not distinct from old.status
     and new.quantidade is not distinct from old.quantidade
     and new.formato is not distinct from old.formato then
    return null;
  end if;
  delete from public.livro_estoque_mov where pedido_id = new.id;
  if vendido then
    insert into public.livro_estoque_mov (criado_em, tipo, quantidade, motivo, pedido_id)
    values (coalesce(new.pago_em, now()), 'saida', new.quantidade, left('Venda: ' || new.nome, 160), new.id);
  end if;
  return null;
end $$;

drop trigger if exists livro_pedidos_estoque on public.livro_pedidos;
create trigger livro_pedidos_estoque after insert or update on public.livro_pedidos
  for each row execute function public.livro_pedidos_estoque();

-- ---------- CONFIGURAÇÕES (só o admin lê) ----------
create table if not exists public.livro_config (
  id int primary key default 1 check (id = 1),
  dados jsonb not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now()
);
alter table public.livro_config enable row level security;
insert into public.livro_config (id) values (1) on conflict (id) do nothing;

drop policy if exists "admin gerencia config" on public.livro_config;
create policy "admin gerencia config" on public.livro_config
  for all to authenticated using (public.livro_is_admin()) with check (public.livro_is_admin());

-- ---------- PEDIDOS EM TEMPO REAL ----------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'livro_pedidos') then
    alter publication supabase_realtime add table public.livro_pedidos;
  end if;
end $$;
