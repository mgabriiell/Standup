-- =====================================================================
-- AVISO DE PROVENIÊNCIA — Gerado no ambiente da Prime Holding.
-- Modelo: Claude Opus 5.5 (claude-opus-5-5)
-- Solicitante: rosameire.henriques@vmimedica.com.br
--
-- Atualização: novo setor "Marketing" (id: marketing) + acesso da Renata
-- Onde rodar: Supabase > SQL Editor > New query > colar tudo > Run.
-- Pode ser executado mais de uma vez. Não apaga nenhum dado.
-- Antes: crie o login da Renata em Authentication > Users > Add user.
-- =====================================================================

-- 1. Aceitar o novo setor na tabela de registros
alter table public.registros drop constraint if exists registros_setor_check;
alter table public.registros add constraint registros_setor_check
  check (setor in ('juridico','juridico_brisa','publico','captacao','marketing','privado','especialista','geral'));

-- 2. Importação de .json reconhecendo o novo setor
create or replace function public.importar_json(p_setor text, p_conteudo jsonb)
returns integer language plpgsql
set search_path = ''
as $$
declare
  v_lista jsonb;
  v_n     integer;
begin
  if p_setor not in ('juridico','juridico_brisa','publico','captacao','marketing','privado','especialista','geral') then
    raise exception 'Setor inválido: %', p_setor;
  end if;
  if jsonb_typeof(p_conteudo) = 'object' then
    if p_conteudo ? 'setor' and p_conteudo ->> 'setor' <> p_setor then
      raise exception 'Este arquivo é do setor "%" e não de "%".', p_conteudo ->> 'setor', p_setor;
    end if;
    v_lista := coalesce(p_conteudo -> 'registros', '[]'::jsonb);
  else
    v_lista := p_conteudo;
  end if;

  insert into public.registros (setor, data_ref, dados, responsavel, registrado_em)
  select p_setor,
         (r ->> 'data_ref')::date,
         r - 'data_ref' - 'responsavel' - 'registrado_em' - 'registrado_por',
         coalesce(nullif(trim(r ->> 'responsavel'), ''), '(importado)'),
         case when r ->> 'registrado_em' is null then now()
              else (r ->> 'registrado_em')::timestamp at time zone 'America/Sao_Paulo' end
  from jsonb_array_elements(v_lista) as r
  where r ->> 'data_ref' is not null
  on conflict (setor, data_ref) do update
     set dados = excluded.dados, responsavel = excluded.responsavel, registrado_em = excluded.registrado_em;

  get diagnostics v_n = row_count;
  return v_n;
end $$;

revoke execute on function public.importar_json(text, jsonb) from public, anon, authenticated;

-- 3. Visão para consulta (Table Editor, Excel, Power BI)
create or replace view public.v_marketing with (security_invoker = true) as
select data_ref, (dados->>'leads')::int as leads, dados->>'obs' as observacoes,
       responsavel, registrado_por, registrado_em
from public.registros where setor = 'marketing';
grant select on public.v_marketing to authenticated;
revoke all on public.v_marketing from anon;

-- 4. Acesso da Renata: preenche Marketing e vê o dashboard
insert into public.usuarios (email, nome, setores) values
  ('renata.marques@vmimedica.com.br', 'Renata Marques', '{marketing}')
on conflict (email) do update set setores = excluded.setores, ativo = true;

-- Conferência: quem pode preencher Marketing (e se o login já foi criado)
select u.email, u.nome, u.setores,
       exists (select 1 from auth.users a where lower(a.email) = u.email) as login_criado
from public.usuarios u
where 'marketing' = any(u.setores) or '*' = any(u.setores)
order by u.nome;
