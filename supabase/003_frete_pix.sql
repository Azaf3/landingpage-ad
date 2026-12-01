-- =========================================================
-- 003: preço e frete calculados pelo banco nos pedidos do site
-- (o navegador do cliente não consegue alterar o valor) e
-- QR Code do Pix logo após o pedido. Pode rodar de novo.
-- =========================================================

-- Conteúdo padrão no banco (só se o painel ainda não salvou o livro),
-- para o banco saber o preço de cada formato.
update public.livro_conteudo
set dados = '{"autor":{"nome":"Anderson Vieira Rodrigues","nomeCurto":"Anderson Rodrigues","titulo":"Escritor, psicanalista, pedagogo, teólogo e estudioso das Escrituras","foto":"","credenciais":["Pedagogia","Docência do Ensino Superior","Psicanálise","Teologia","Cristão desde 1993"],"bioVisiveis":2,"bio":["Anderson Rodrigues nasceu em 14 de novembro de 1986 e professa a fé cristã desde 1993. Sua trajetória é marcada por uma caminhada de fé, aprendizado, amadurecimento intelectual e busca constante pelo conhecimento.","Ao longo de sua formação acadêmica, graduou-se em Pedagogia e concluiu pós-graduação em Docência do Ensino Superior, desenvolvendo interesse pela educação, pelo conhecimento e pela formação humana. Posteriormente, aprofundou seus estudos nas áreas da Psicanálise e da Teologia, ampliando sua compreensão sobre o ser humano, a espiritualidade, a fé cristã e as Escrituras Sagradas.","Sua caminhada cristã, entretanto, não foi marcada apenas por certezas e avanços. Após atravessar um período de distanciamento, questionamentos e falta de direcionamento em sua vida espiritual, encontrou, por meio da amizade e do incentivo do Pr. Gildazio, um importante estímulo para retomar o crescimento espiritual e intelectual. Essa amizade representou um marco significativo em sua trajetória, despertando nele o desejo de aprofundar seus conhecimentos, examinar as Escrituras com maior responsabilidade e desenvolver uma fé fundamentada na Palavra de Deus.","O incentivo contínuo ao estudo, à reflexão e à produção intelectual contribuiu para o nascimento de seu primeiro projeto literário: O Púlpito em Ruínas: a triste realidade da igreja moderna.","A obra nasceu da preocupação com os rumos da igreja contemporânea e da convicção de que é necessário resgatar os fundamentos bíblicos, preservar a fidelidade às Escrituras e devolver a Jesus Cristo o lugar de absoluta centralidade na vida, na adoração e na proclamação da igreja.","Mais do que uma experiência editorial, a escrita desse primeiro livro representa uma expressão de sua caminhada pessoal, de suas inquietações espirituais e de seu compromisso com a verdade do Evangelho."],"conviccao":"","redes":{"instagram":"https://www.instagram.com/andersonavr86/","youtube":"https://www.youtube.com/@andersonavr86","facebook":""}},"contato":{"whatsapp":"5561991332886","email":"anderson.v.rodrigues10@gmail.com","pix":{"chave":"4a5eb7e5-96d3-4c68-877b-d91169ca2181","nome":"Anderson Vieira Rodrigues","cidade":"Brasilia"}},"livro":{"titulo":"O Púlpito em Ruínas","subtitulo":"A triste realidade da igreja moderna","genero":"Literatura Cristã","editora":{"nome":"Editora Filos","url":""},"capa":"","chamada":"A igreja não precisa de um novo espetáculo. Precisa retornar à Palavra de Deus e reconhecer novamente a supremacia e a centralidade de Cristo.","sinopse":["Em O Púlpito em Ruínas, Anderson Rodrigues apresenta uma reflexão profunda e necessária sobre os desafios enfrentados pela igreja contemporânea diante do afastamento dos fundamentos das Escrituras.","Ao longo de doze capítulos, a obra aborda questões como o espetáculo religioso, o sincretismo, o misticismo, o pragmatismo e a perda da centralidade de Cristo na adoração e na vida da igreja. Também convida o leitor a refletir sobre a responsabilidade da liderança, a preservação da sã doutrina e a necessidade de uma verdadeira renovação espiritual.","Mais do que apontar problemas, o livro apresenta um chamado ao retorno às Escrituras, à simplicidade do Evangelho e à essência da fé cristã. É um convite ao exame da própria consciência, ao discernimento espiritual e à redescoberta daquilo que jamais deveria ter sido colocado em segundo plano: Jesus Cristo."],"citacao":"Quando Cristo deixa de ocupar o centro, o púlpito pode até permanecer de pé fisicamente, mas sua verdadeira finalidade começa a desmoronar.","capitulos":"12","paginas":"","tamanho":"14,8 x 21 cm","ficha":[["Editora","Editora Filos"],["Tamanho","A5 (14,8 x 21 cm)"],["Miolo","Papel pólen 80g, impressão em preto"],["Capa","Cartão supremo 250g colorida"],["Acabamento","Laminação brilhante"]],"temas":["O espetáculo religioso","O sincretismo","O misticismo","O pragmatismo","A centralidade de Cristo","A liderança","A sã doutrina","A renovação espiritual"],"formatos":[{"id":"fisico","nome":"Livro físico","desc":"A edição impressa, para ler, sublinhar e emprestar.","preco":50,"destaque":true,"itens":["Formato A5 (14,8 x 21 cm)","Miolo em papel pólen 80g (amarelado)","Capa colorida em cartão supremo 250g com laminação brilhante","Envio para o endereço informado"]}],"grupos":{"ativo":true,"nome":"Igrejas e grupos","desc":"Para estudos bíblicos, escolas dominicais e lideranças.","itens":["Pedidos em quantidade","Condições combinadas com o autor","Convites para palestras"]}},"frete":{"estados":{},"outros":19.9},"faq":[["Como faço meu pedido?","Preencha o formulário de pedido com seus dados e a quantidade desejada. O autor recebe o pedido e entra em contato para confirmar pagamento e envio."],["Qual é a forma de pagamento?","O pagamento é por Pix. Ao enviar o pedido, o QR Code e o código copia e cola aparecem na hora, já com o valor do livro e do frete."],["Como é calculado o frete?","O frete é um valor fixo por estado e aparece no resumo do pedido assim que você informa o CEP."],["Posso comprar para minha igreja ou grupo de estudo?","Sim. Para pedidos em quantidade, use o formulário de contato e escolha o assunto \"Compra em quantidade\"."],["O autor aceita convites para palestras?","Sim. Envie o convite pelo formulário de contato com a data, a cidade e o tipo de evento."]]}'::jsonb || coalesce(dados, '{}'::jsonb), atualizado_em = now()
where id = 1 and not (coalesce(dados, '{}'::jsonb) ? 'livro');

-- Frete fixo inicial de R$ 19,90 para todo o Brasil (só se ainda não existir;
-- depois disso o valor é editado no painel, em Editar site > Frete)
update public.livro_conteudo
set dados = dados || '{"frete": {"estados": {}, "outros": 19.9}}'::jsonb
where id = 1 and not (dados ? 'frete');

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

drop trigger if exists livro_pedidos_precos on public.livro_pedidos;
create trigger livro_pedidos_precos before insert on public.livro_pedidos
  for each row execute function public.livro_pedidos_precos();

-- O frete agora vem do banco: a regra do visitante deixa de exigir frete vazio
drop policy if exists "visitante cria pedido" on public.livro_pedidos;
create policy "visitante cria pedido" on public.livro_pedidos
  for insert to anon, authenticated
  with check (
    status = 'novo' and canal = 'site' and obs is null and pagamento is null
    and rastreio is null and pago_em is null and enviado_em is null and entregue_em is null
    and telefone is not null and cep is not null and cidade is not null and endereco is not null
  );
