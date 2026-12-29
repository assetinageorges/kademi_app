-- =========================================================
-- Portée explicite des publications de délégués
-- =========================================================

-- Fonction de rôle (idempotente, pour que ce fichier soit autonome)
create or replace function public.mon_role()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select role::text from public.profiles where id = auth.uid();
$$;

-- ---------- 1. Colonnes de portée ----------
-- Nullables : les publications existantes n'ont pas de portée.
alter table public.annonces
  add column if not exists portee varchar,
  add column if not exists cible_id uuid;

alter table public.documents
  add column if not exists portee varchar,
  add column if not exists cible_id uuid;

alter table public.annonces drop constraint if exists annonces_portee_coherente;
alter table public.annonces add constraint annonces_portee_coherente check (
  portee is null
  or (portee in ('general', 'inter_universitaire') and cible_id is null)
  or (portee in ('promotion', 'parcours', 'faculte') and cible_id is not null)
);

alter table public.documents drop constraint if exists documents_portee_coherente;
alter table public.documents add constraint documents_portee_coherente check (
  portee is null
  or (portee in ('general', 'inter_universitaire') and cible_id is null)
  or (portee in ('promotion', 'parcours', 'faculte') and cible_id is not null)
);

-- ---------- 2. Le mandat actif couvre-t-il exactement cette portée ? ----------
-- Correspondance exacte : un délégué publie dans sa portée, pas ailleurs.
-- (L'élargissement par hiérarchie, par exemple faculté couvrant ses promotions,
-- sera ajouté ensuite si besoin.)
create or replace function public.mandat_autorise(p_portee varchar, p_cible uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.mandats m
    where m.utilisateur_id = auth.uid()
      and m.statut = 'actif'
      and m.expire_le > now()
      and m.portee = p_portee
      and m.cible_id is not distinct from p_cible
  );
$$;

-- ---------- 3. Contrôle à l'écriture (annonces et documents) ----------
-- Admin et association ne sont pas concernés ici : leurs règles restent
-- celles des policies. Seul le délégué est contraint par son mandat.
create or replace function public.verifier_portee_publication()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if public.is_admin() or public.mon_role() <> 'delegue' then
    return new;
  end if;

  if new.portee is null then
    raise exception 'Une publication de délégué doit préciser sa portée.';
  end if;

  if not public.mandat_autorise(new.portee, new.cible_id) then
    raise exception 'Cette portée ne correspond à aucun de tes mandats actifs.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_portee_annonces on public.annonces;
create trigger trg_portee_annonces
  before insert or update of portee, cible_id on public.annonces
  for each row execute function public.verifier_portee_publication();

drop trigger if exists trg_portee_documents on public.documents;
create trigger trg_portee_documents
  before insert or update of portee, cible_id on public.documents
  for each row execute function public.verifier_portee_publication();