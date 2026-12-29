-- =========================================================
-- Sécurité : qui peut publier annonces, événements, documents
-- =========================================================

-- Rôle de l'utilisateur connecté (lecture seule, sans contourner la RLS de profiles)
create or replace function public.mon_role()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select role::text from public.profiles where id = auth.uid();
$$;

-- ---------- Annonces : délégués et admin uniquement ----------
drop policy if exists "Permettre la création d'annonces aux délégués" on public.annonces;

create policy "annonces_creation_delegues"
  on public.annonces for insert
  to authenticated
  with check (
    auth.uid() = delegue_id
    and public.mon_role() in ('delegue', 'admin')
  );

-- ---------- Événements : associations et admin uniquement ----------
drop policy if exists "Permettre la création aux associations" on public.evenements;

create policy "evenements_creation_associations"
  on public.evenements for insert
  to authenticated
  with check (
    auth.uid() = association_id
    and public.mon_role() in ('association', 'admin')
  );

-- ---------- Documents : délégués, associations et admin ----------
drop policy if exists "Permettre l'ajout de document aux authentifiés" on public.documents;

create policy "documents_ajout_delegues_associations"
  on public.documents for insert
  to authenticated
  with check (
    auth.uid() = auteur_id
    and public.mon_role() in ('delegue', 'association', 'admin')
  );