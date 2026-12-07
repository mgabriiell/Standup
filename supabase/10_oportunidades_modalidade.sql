-- =====================================================================
-- AVISO DE PROVENIÊNCIA — Gerado no ambiente da Prime Holding.
-- Modelo: Claude Opus 5.5 (claude-opus-5-5)
-- Solicitante: marcos.santos@vmimedica.com.br
--
-- Oportunidades: nova coluna "modalidade" (venda / locacao)
-- Onde rodar: Supabase > SQL Editor > New query > colar tudo > Run.
-- Pode ser executado mais de uma vez. Não apaga dados.
-- =====================================================================

alter table public.oportunidades add column if not exists modalidade text;

alter table public.oportunidades drop constraint if exists oportunidades_modalidade_check;
alter table public.oportunidades add constraint oportunidades_modalidade_check
  check (modalidade is null or modalidade in ('venda', 'locacao'));

create index if not exists oportunidades_modalidade_idx on public.oportunidades (modalidade);

-- Oportunidades já cadastradas ficam "sem modalidade" até alguém editar.
-- Para classificar de uma vez pelo SQL, use por exemplo:
--   update public.oportunidades set modalidade = 'venda'   where id in (1, 2);
--   update public.oportunidades set modalidade = 'locacao' where id in (3);

-- Conferência: oportunidades sem modalidade
select id, cliente, equipamento, valor, status, situacao
from public.oportunidades
where modalidade is null
order by id;
