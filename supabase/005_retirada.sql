-- =========================================================
-- 005: opção de retirar o livro com o autor (sem frete).
-- Pode rodar de novo.
-- =========================================================

alter table public.livro_pedidos add column if not exists entrega text not null default 'envio';
do $$ begin
  alter table public.livro_pedidos add constraint livro_pedidos_entrega_chk check (entrega in ('envio','retirada'));
exception when duplicate_object then null; end $$;

-- Liga a retirada no conteúdo do site (o autor pode desligar no painel)
update public.livro_conteudo
set dados = dados || '{"retirada": {"ativo": true, "local": ""}}'::jsonb
where id = 1 and not (dados ? 'retirada');

create or replace function public.livro_pedidos_precos()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  d jsonb;
  preco numeric;
  uf text;
  vfrete text;
begin
  -- Vendas registradas pelo admin no painel mantêm os valores digitados
  if new.canal <> 'site' or public.livro_is_admin() then
    return new;
  end if;

  select dados into d from public.livro_conteudo where id = 1;

  select (f->>'preco')::numeric into preco
  from jsonb_array_elements(coalesce(d->'livro'->'formatos', '[]'::jsonb)) f
  where f->>'nome' = new.formato
  limit 1;

  if preco is null or preco <= 0 then
    new.valor_unit := null; new.total := null;
  else
    new.valor_unit := preco; new.total := round(preco * new.quantidade, 2);
  end if;

  -- Retirada com o autor: sem frete e sem endereço
  if new.entrega = 'retirada' then
    if coalesce(d->'retirada'->>'ativo', 'true') = 'false' then
      raise exception 'retirada_desativada' using errcode = 'P0001';
    end if;
    new.frete := 0; new.cep := null; new.cidade := null; new.endereco := null;
    return new;
  end if;

  -- UF a partir de "Cidade / UF"
  uf := upper(substring(coalesce(new.cidade, '') from '([A-Za-z]{2})\s*$'));
  vfrete := coalesce(d->'frete'->'estados'->>uf, d->'frete'->>'outros');
  if vfrete is not null and vfrete ~ '^[0-9]+(\.[0-9]+)?$' then
    new.frete := round(vfrete::numeric, 2);
  else
    new.frete := null;
  end if;
  return new;
end $$;

-- Endereço só é obrigatório quando é para enviar
drop policy if exists "visitante cria pedido" on public.livro_pedidos;
create policy "visitante cria pedido" on public.livro_pedidos
  for insert to anon, authenticated
  with check (
    status = 'novo' and canal = 'site' and obs is null and pagamento is null
    and rastreio is null and pago_em is null and enviado_em is null and entregue_em is null
    and telefone is not null
    and (entrega = 'retirada' or (cep is not null and cidade is not null and endereco is not null))
  );
