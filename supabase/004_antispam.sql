-- =========================================================
-- 004: proteção contra spam nos formulários públicos.
-- Limita quantos registros visitantes conseguem criar por minuto
-- e por hora, e repetições do mesmo celular/e-mail.
-- O admin (painel) não é afetado. Pode rodar de novo.
-- =========================================================

create index if not exists livro_interessados_criado_idx on public.livro_interessados (criado_em);
create index if not exists livro_mensagens_criado_idx on public.livro_mensagens (criado_em);
create index if not exists livro_interessados_email_idx on public.livro_interessados (lower(email));
create index if not exists livro_pedidos_telefone_idx on public.livro_pedidos (telefone, criado_em);

create or replace function public.livro_antispam()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  n_min int; n_hora int; n_igual int;
begin
  if public.livro_is_admin() then
    return new;
  end if;

  if tg_table_name = 'livro_pedidos' then
    select count(*) into n_min  from public.livro_pedidos where criado_em > now() - interval '1 minute';
    select count(*) into n_hora from public.livro_pedidos where criado_em > now() - interval '1 hour';
    select count(*) into n_igual from public.livro_pedidos
      where telefone = new.telefone and criado_em > now() - interval '10 minutes';
    if n_min >= 8 or n_hora >= 60 or n_igual >= 3 then
      raise exception 'limite_de_envios' using errcode = 'P0001';
    end if;

  elsif tg_table_name = 'livro_mensagens' then
    select count(*) into n_min  from public.livro_mensagens where criado_em > now() - interval '1 minute';
    select count(*) into n_hora from public.livro_mensagens where criado_em > now() - interval '1 hour';
    select count(*) into n_igual from public.livro_mensagens
      where lower(email) = lower(new.email) and criado_em > now() - interval '10 minutes';
    if n_min >= 8 or n_hora >= 60 or n_igual >= 3 then
      raise exception 'limite_de_envios' using errcode = 'P0001';
    end if;

  elsif tg_table_name = 'livro_interessados' then
    -- Mesmo e-mail já cadastrado: ignora em silêncio (sem duplicar a lista)
    if exists (select 1 from public.livro_interessados where lower(email) = lower(new.email)) then
      return null;
    end if;
    select count(*) into n_min  from public.livro_interessados where criado_em > now() - interval '1 minute';
    select count(*) into n_hora from public.livro_interessados where criado_em > now() - interval '1 hour';
    if n_min >= 10 or n_hora >= 100 then
      raise exception 'limite_de_envios' using errcode = 'P0001';
    end if;

  elsif tg_table_name = 'livro_visitas' then
    -- Excesso de visitas registradas: descarta em silêncio, sem erro para o visitante
    select count(*) into n_min from public.livro_visitas where criado_em > now() - interval '1 minute';
    if n_min >= 120 then
      return null;
    end if;
  end if;

  return new;
end $$;

drop trigger if exists livro_antispam on public.livro_pedidos;
create trigger livro_antispam before insert on public.livro_pedidos
  for each row execute function public.livro_antispam();
drop trigger if exists livro_antispam on public.livro_mensagens;
create trigger livro_antispam before insert on public.livro_mensagens
  for each row execute function public.livro_antispam();
drop trigger if exists livro_antispam on public.livro_interessados;
create trigger livro_antispam before insert on public.livro_interessados
  for each row execute function public.livro_antispam();
drop trigger if exists livro_antispam on public.livro_visitas;
create trigger livro_antispam before insert on public.livro_visitas
  for each row execute function public.livro_antispam();
