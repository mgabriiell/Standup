-- =====================================================================
-- AVISO DE PROVENIÊNCIA — Gerado no ambiente da Prime Holding.
-- Modelo: Claude Opus 5.5 (claude-opus-5-5)
-- Solicitante: rosameire.henriques@vmimedica.com.br
--
-- Atualização: carteira de Oportunidades + lista de equipamentos + acesso do Felipe
-- Onde rodar: Supabase > SQL Editor > New query > colar tudo > Run.
-- Pode ser executado mais de uma vez. Não apaga nenhum dado.
-- Antes: crie o login do Felipe em Authentication > Users > Add user.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Lista de equipamentos (o que aparece para escolher no formulário)
--    Para incluir/retirar: Table Editor > equipamentos (ativo = false esconde).
-- ---------------------------------------------------------------------
create table if not exists public.equipamentos (
  nome   text primary key,
  ativo  boolean not null default true
);

insert into public.equipamentos (nome) values
  ('Apolo D'), ('Aquila D'), ('Digix'), ('Pulsar 32')
on conflict (nome) do nothing;

-- ---------------------------------------------------------------------
-- 2. Oportunidades (cada uma é cadastrada uma vez e atualizada até encerrar)
-- ---------------------------------------------------------------------
create table if not exists public.oportunidades (
  id                   bigint generated always as identity primary key,
  cliente              text not null,
  equipamento          text not null,
  valor                numeric(14,2) not null check (valor >= 0),
  status               text not null check (status in ('frio','morno','quente')),
  data_ultimo_contato  date not null,
  proxima_acao         text,
  situacao             text not null default 'aberta' check (situacao in ('aberta','ganha','perdida')),
  encerrada_em         date,
  responsavel          text,
  criado_por           text,
  criado_em            timestamptz not null default now(),
  atualizado_por       text,
  atualizado_em        timestamptz not null default now()
);
create index if not exists oportunidades_situacao_idx on public.oportunidades (situacao, status);

-- Quem criou / alterou e quando (preenchido pelo banco)
create or replace function public.oportunidades_carimbo()
returns trigger language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.criado_por := nullif(public.email_atual(), '');
    new.criado_em  := now();
  else
    new.criado_por := old.criado_por;
    new.criado_em  := old.criado_em;
  end if;
  new.atualizado_por := nullif(public.email_atual(), '');
  new.atualizado_em  := now();
  if new.situacao = 'aberta' then
    new.encerrada_em := null;
  elsif new.encerrada_em is null then
    new.encerrada_em := (now() at time zone 'America/Sao_Paulo')::date;
  end if;
  return new;
end $$;

drop trigger if exists oportunidades_carimbo on public.oportunidades;
create trigger oportunidades_carimbo before insert or update on public.oportunidades
for each row execute function public.oportunidades_carimbo();

-- ---------------------------------------------------------------------
-- 3. Segurança: todos os usuários liberados veem (dashboard);
--    só quem tem o setor "oportunidades" (ou '*') cria, altera e exclui.
-- ---------------------------------------------------------------------
alter table public.equipamentos  enable row level security;
alter table public.oportunidades enable row level security;

revoke all on public.equipamentos, public.oportunidades from anon;
grant select on public.equipamentos to authenticated;
grant select, insert, update, delete on public.oportunidades to authenticated;

drop policy if exists equipamentos_ler on public.equipamentos;
create policy equipamentos_ler on public.equipamentos
  for select to authenticated using (public.usuario_ativo());

drop policy if exists oportunidades_ler on public.oportunidades;
create policy oportunidades_ler on public.oportunidades
  for select to authenticated using (public.usuario_ativo());

drop policy if exists oportunidades_incluir on public.oportunidades;
create policy oportunidades_incluir on public.oportunidades
  for insert to authenticated with check (public.pode_editar('oportunidades'));

drop policy if exists oportunidades_alterar on public.oportunidades;
create policy oportunidades_alterar on public.oportunidades
  for update to authenticated using (public.pode_editar('oportunidades')) with check (public.pode_editar('oportunidades'));

drop policy if exists oportunidades_excluir on public.oportunidades;
create policy oportunidades_excluir on public.oportunidades
  for delete to authenticated using (public.pode_editar('oportunidades'));

-- ---------------------------------------------------------------------
-- 4. Dashboard atualiza sozinho quando uma oportunidade muda
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'oportunidades') then
    alter publication supabase_realtime add table public.oportunidades;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5. Acesso do Felipe: preenche Oportunidades e vê o dashboard
--    (para dar a outra pessoa, inclua 'oportunidades' nos setores dela)
-- ---------------------------------------------------------------------
insert into public.usuarios (email, nome, setores) values
  ('felipe.araujo@servimagem.com.br', 'Felipe Araujo', '{oportunidades}')
on conflict (email) do update set setores = excluded.setores, ativo = true;

-- Conferência
select u.email, u.nome, u.setores,
       exists (select 1 from auth.users a where lower(a.email) = u.email) as login_criado
from public.usuarios u
where 'oportunidades' = any(u.setores) or '*' = any(u.setores)
order by u.nome;
