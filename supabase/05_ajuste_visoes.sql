-- =====================================================================
-- AVISO DE PROVENIÊNCIA — Gerado no ambiente da Prime Holding.
-- Modelo: Claude Opus 5.5 (claude-opus-5-5)
-- Solicitante: rosameire.henriques@vmimedica.com.br
--
-- OPCIONAL — atualiza as visões de consulta (Table Editor / Power BI):
--   v_especialista:   coluna "pre_analises" passa a se chamar "analises"
--   v_juridico_brisa: inclui as colunas de "Outras atividades"
-- O formulário e o dashboard funcionam sem este script. Não apaga dados.
-- =====================================================================

drop view if exists public.v_especialista;
create or replace view public.v_especialista with (security_invoker = true) as
select data_ref,
       (dados->>'pre_analises')::int as analises, (dados->>'propostas')::int as propostas,
       (dados->>'fund_recurso')::int as fund_recurso, (dados->>'fund_impugnacao')::int as fund_impugnacoes,
       (dados->>'contrarrazoes')::int as contrarrazoes, (dados->>'diligencias')::int as diligencias,
       dados->>'obs' as observacoes, responsavel, registrado_por, registrado_em
from public.registros where setor = 'especialista';

drop view if exists public.v_juridico_brisa;
create or replace view public.v_juridico_brisa with (security_invoker = true) as
select data_ref,
       (dados->>'com_impugnacoes')::int as comercial_impugnacoes, (dados->>'com_recursos')::int as comercial_recursos,
       (dados->>'com_contrarrazoes')::int as comercial_contrarrazoes, (dados->>'com_direito_peticao')::int as comercial_direito_peticao,
       (dados->>'com_outras')::int as comercial_outras_atividades,
       (dados->>'pv_orientacoes')::int as pos_venda_orientacoes, (dados->>'pv_analises')::int as pos_venda_analises,
       (dados->>'pv_confeccao')::int as pos_venda_confeccao_contratos, (dados->>'pv_notificacao')::int as pos_venda_resposta_notificacao,
       (dados->>'pv_outras')::int as pos_venda_outras_atividades,
       (dados->>'at_orientacoes')::int as assist_tecnica_orientacoes, (dados->>'at_analises')::int as assist_tecnica_analises,
       (dados->>'at_notificacao')::int as assist_tecnica_resposta_notificacao, (dados->>'at_outras')::int as assist_tecnica_outras_atividades,
       (dados->>'si_orientacoes')::int as serv_imagem_orientacoes, (dados->>'si_analises')::int as serv_imagem_analises,
       (dados->>'si_notificacao')::int as serv_imagem_resposta_notificacao, (dados->>'si_outras')::int as serv_imagem_outras_atividades,
       (dados->>'fab_orientacoes')::int as fabrica_orientacoes, (dados->>'fab_analises')::int as fabrica_analises, (dados->>'fab_outras')::int as fabrica_outras_atividades,
       dados->>'obs_com' as obs_comercial, dados->>'obs_pv' as obs_pos_venda, dados->>'obs_at' as obs_assist_tecnica,
       dados->>'obs_si' as obs_serv_imagem, dados->>'obs_fab' as obs_fabrica,
       responsavel, registrado_por, registrado_em
from public.registros where setor = 'juridico_brisa';

grant select on public.v_especialista, public.v_juridico_brisa to authenticated;
revoke all on public.v_especialista, public.v_juridico_brisa from anon;
