-- =========================================================
-- Publication réservée aux délégués ayant un mandat actif
-- =========================================================

-- Vrai si l'utilisateur connecté a un mandat actif et non expiré.
-- Un admin n'a pas besoin de mandat.
create or replace function public.a_mandat_actif()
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
  );
$$;

-- ---------- Annonces : délégué avec mandat actif, ou admin ----------
drop policy if exists "annonces_creation_delegues" on public.annonces;

create policy "annonces_creation_delegues_mandat"
  on public.annonces for insert
  to authenticated
  with check (
    auth.uid() = delegue_id
    and (
      public.is_admin()
      or (public.mon_role() = 'delegue' and public.a_mandat_actif())
    )
  );

-- ---------- Documents : délégué avec mandat actif, association, ou admin ----------
drop policy if exists "documents_ajout_delegues_associations" on public.documents;

create policy "documents_ajout_mandat_ou_association"
  on public.documents for insert
  to authenticated
  with check (
    auth.uid() = auteur_id
    and (
      public.is_admin()
      or public.mon_role() = 'association'
      or (public.mon_role() = 'delegue' and public.a_mandat_actif())
    )
  );