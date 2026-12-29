-- =========================================================
-- Sécurité : profils, inscription, adhésion, fonctions
-- =========================================================

-- ---------- 1. Profils : policies propres ----------
alter table public.profiles enable row level security;

drop policy if exists "Allow_Select_All" on public.profiles;
drop policy if exists "Les profils sont visibles par tous" on public.profiles;
drop policy if exists "Allow_Insert_For_Registration" on public.profiles;
drop policy if exists "Allow_Update_Own_Profile" on public.profiles;
drop policy if exists "Les utilisateurs peuvent modifier leur propre profil" on public.profiles;

create policy "profiles_lecture_connectes"
  on public.profiles for select
  to authenticated
  using (true);

create policy "profiles_insertion_propre"
  on public.profiles for insert
  to authenticated
  with check (auth.uid() = id);

create policy "profiles_modification_propre"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- ---------- 2. Valeur par défaut cohérente avec l'app ----------
alter table public.profiles alter column role set default 'etudiant';

-- ---------- 3. Inscription : le serveur impose les valeurs ----------
-- Un utilisateur ne peut pas s'inscrire avec un rôle, un statut
-- ou un droit de portée. Ces droits s'obtiennent par demande validée.
create or replace function public.forcer_valeurs_inscription()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  -- Sans session (SQL Editor, migrations, service role), on ne touche à rien
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  new.role := 'etudiant';
  new.statut_etudiant := 'simple';
  new.est_premium := false;
  new.portee_max_autorisee := null;
  new.portee_accordee_par := null;
  new.portee_accordee_le := null;
  new.rattachement_statut := 'non_rattache';

  return new;
end;
$$;

drop trigger if exists trg_forcer_valeurs_inscription on public.profiles;
create trigger trg_forcer_valeurs_inscription
  before insert on public.profiles
  for each row execute function public.forcer_valeurs_inscription();

-- ---------- 4. Modification : colonnes sensibles réservées à l'admin ----------
create or replace function public.proteger_colonnes_profil()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  if new.role is distinct from old.role
     or new.est_premium is distinct from old.est_premium
     or new.statut_etudiant is distinct from old.statut_etudiant
     or new.portee_max_autorisee is distinct from old.portee_max_autorisee
     or new.portee_accordee_par is distinct from old.portee_accordee_par
     or new.portee_accordee_le is distinct from old.portee_accordee_le then
    raise exception 'Ce champ de profil ne peut être modifié que par l''administration.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_proteger_colonnes_profil on public.profiles;
create trigger trg_proteger_colonnes_profil
  before update on public.profiles
  for each row execute function public.proteger_colonnes_profil();

-- ---------- 5. Adhésion aux canaux libres : rôle imposé ----------
drop policy if exists "rejoindre_canal_libre" on public.conversation_membres;

create policy "rejoindre_canal_libre"
  on public.conversation_membres for insert
  to authenticated
  with check (
    (
      auth.uid() = user_id
      and role = 'membre'
      and exists (
        select 1 from public.conversations c
        where c.id = conversation_membres.conversation_id
          and c.statut_validation in ('auto', 'valide')
          and c.archive = false
          and c.mode_adhesion = 'libre'
      )
    )
    or exists (
      select 1 from public.conversations c
      where c.id = conversation_membres.conversation_id
        and c.cree_par = auth.uid()
    )
    or public.is_admin()
  );

-- ---------- 6. Fonctions : contrôle d'identité ----------
create or replace function public.marquer_tous_messages_lus(p_conversation_id uuid, p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is distinct from p_user_id then
    raise exception 'Action non autorisée pour cet utilisateur';
  end if;

  if not exists (
    select 1 from public.conversation_membres cm
    where cm.conversation_id = p_conversation_id and cm.user_id = p_user_id
  ) then
    raise exception 'Vous n''êtes pas membre de cette conversation';
  end if;

  insert into public.message_lectures (message_id, utilisateur_id)
  select m.id, p_user_id
  from public.messages m
  where m.conversation_id = p_conversation_id
    and m.expediteur_id <> p_user_id
  on conflict (message_id, utilisateur_id) do nothing;
end;
$$;

create or replace function public.decouvrir_communautes(p_user_id uuid)
returns setof public.conversations
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_univ uuid;
  v_fac uuid;
  v_dept uuid;
  v_prom uuid;
begin
  if auth.uid() is distinct from p_user_id then
    raise exception 'Action non autorisée pour cet utilisateur';
  end if;

  select universite_id, faculte_id, departement_id, promotion_id
  into v_univ, v_fac, v_dept, v_prom
  from public.profiles
  where id = p_user_id;

  return query
  select c.*
  from public.conversations c
  where c.archive = false
    and c.statut_validation in ('auto', 'valide')
    and c.type in ('association', 'communautaire', 'partenaire')
    and not exists (
      select 1 from public.conversation_membres cm
      where cm.conversation_id = c.id and cm.user_id = p_user_id
    )
    and (
      c.portee_diffusion = 'inter_universitaire'
      or (c.portee_diffusion = 'general' and c.universite_id = v_univ)
      or (c.portee_diffusion = 'faculte' and c.cible_diffusion_id = v_fac)
      or (c.portee_diffusion = 'parcours' and c.cible_diffusion_id = v_dept)
      or (c.portee_diffusion = 'promotion' and c.cible_diffusion_id = v_prom)
    );
end;
$$;

-- ---------- 7. search_path fixé sur les fonctions SECURITY DEFINER ----------
alter function public.is_admin() set search_path = public, pg_temp;
alter function public.appliquer_limite_par_defaut() set search_path = public, pg_temp;
alter function public.expirer_mandats_perimes() set search_path = public, pg_temp;
alter function public.compter_abonnes(uuid) set search_path = public, pg_temp;
alter function public.compter_abonnements(uuid) set search_path = public, pg_temp;
alter function public.basculer_epingle(uuid) set search_path = public, pg_temp;
alter function public.incrementer_telechargement(uuid) set search_path = public, pg_temp;
alter function public.maj_commentaires_count() set search_path = public, pg_temp;
alter function public.maj_membres_count() set search_path = public, pg_temp;
alter function public.verifier_limite_membres() set search_path = public, pg_temp;
alter function public.verifier_quota_communautaire() set search_path = public, pg_temp;