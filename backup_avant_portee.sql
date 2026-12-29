


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_net" WITH SCHEMA "public";






CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE TYPE "public"."type_fichier_enum" AS ENUM (
    'pdf',
    'image',
    'docx',
    'autre'
);


ALTER TYPE "public"."type_fichier_enum" OWNER TO "postgres";


CREATE TYPE "public"."user_role" AS ENUM (
    'student',
    'delegate',
    'admin',
    'etudiant',
    'delegue',
    'association'
);


ALTER TYPE "public"."user_role" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."a_mandat_actif"() RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.mandats m
    where m.utilisateur_id = auth.uid()
      and m.statut = 'actif'
      and m.expire_le > now()
  );
$$;


ALTER FUNCTION "public"."a_mandat_actif"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."annuler_migration_profils"("p_lot" "uuid") RETURNS bigint
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_rows bigint;
begin
  update profiles p
  set universite_id = (l.avant->>'universite_id')::uuid,
      faculte_id = (l.avant->>'faculte_id')::uuid,
      departement_id = (l.avant->>'departement_id')::uuid,
      promotion_id = (l.avant->>'promotion_id')::uuid,
      rattachement_statut = coalesce(l.statut_avant, 'non_rattache'),
      rattachement_maj_le = now()
  from migration_profils_log l
  where l.lot_id = p_lot
    and p.id = l.profil_id
    and (p.universite_id, p.faculte_id, p.departement_id, p.promotion_id)
        is not distinct from
        ((l.apres->>'universite_id')::uuid, (l.apres->>'faculte_id')::uuid,
         (l.apres->>'departement_id')::uuid, (l.apres->>'promotion_id')::uuid);

  get diagnostics v_rows = row_count;
  return v_rows;
end;
$$;


ALTER FUNCTION "public"."annuler_migration_profils"("p_lot" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."appliquer_limite_par_defaut"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_est_premium boolean;
begin
  select est_premium into v_est_premium from profiles where id = new.cree_par;

  if new.type = 'communautaire' then
    new.limite_membres := case when coalesce(v_est_premium, false) then 1000 else 100 end;
  elsif new.type = 'groupe' then
    new.limite_membres := 50;
  elsif new.type = 'association' then
    new.limite_membres := null;
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."appliquer_limite_par_defaut"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."appliquer_validation_badge"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if new.statut != 'valide' or old.statut = 'valide' then
    return new;
  end if;

  if new.type_demande = 'partenaire' and old.statut != 'payee' then
    raise exception 'Une demande partenaire doit être marquée payée avant validation.';
  end if;

  if new.type_demande = 'communautaire' then
    update profiles
    set statut_etudiant = 'annonceur',
        portee_max_autorisee = coalesce(
          new.infos_soumises->>'portee_demandee',
          portee_max_autorisee,
          'promotion'
        ),
        portee_accordee_par = new.traite_par,
        portee_accordee_le = new.traite_le
    where id = new.demandeur_id;

  elsif new.type_demande = 'delegue' then
    insert into mandats (
      utilisateur_id, portee, cible_id, est_titulaire,
      annee_academique, expire_le, valide_par, valide_le
    )
    values (
      new.demandeur_id,
      (new.infos_soumises->>'portee')::varchar,
      nullif(new.infos_soumises->>'cible_id', '')::uuid,
      coalesce(nullif(new.infos_soumises->>'est_titulaire', '')::boolean, true),
      coalesce(new.infos_soumises->>'annee_academique', ''),
      coalesce(
        nullif(new.infos_soumises->>'expire_le', '')::timestamptz,
        now() + interval '1 year'
      ),
      new.traite_par,
      coalesce(new.traite_le, now())
    );

  elsif new.type_demande = 'partenaire' then
    insert into conversations (nom, type, cree_par, description, statut_validation)
    values (
      coalesce(nullif(new.infos_soumises->>'nom_structure', ''), 'Partenaire'),
      'partenaire',
      new.demandeur_id,
      new.infos_soumises->>'description',
      'valide'
    );
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."appliquer_validation_badge"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."archiver_canaux_inactifs"() RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  update conversations
  set archive = true
  where archive = false
    and type in ('association', 'communautaire', 'partenaire')
    and coalesce(derniere_publication_le, created_at) < now() - interval '3 months';
end;
$$;


ALTER FUNCTION "public"."archiver_canaux_inactifs"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."basculer_epingle"("document_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_role TEXT;
BEGIN
  -- 1. Récupérer le rôle de l'utilisateur qui appelle la fonction (auth.uid())
  SELECT role INTO v_role 
  FROM public.profiles 
  WHERE id = auth.uid();

  -- 2. Bloquer l'exécution si l'utilisateur n'est pas délégué ou association
  IF v_role IS NULL OR v_role NOT IN ('delegue', 'association') THEN
    RAISE EXCEPTION 'Action non autorisée : Droits insuffisants.';
  END IF;

  -- 3. Si le rôle est correct, inverser l'état de l'épinglage
  UPDATE public.documents
  SET epingle = NOT epingle
  WHERE id = document_id;
END;
$$;


ALTER FUNCTION "public"."basculer_epingle"("document_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."compter_abonnements"("p_user_id" "uuid") RETURNS bigint
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT COUNT(*) FROM public.suivis WHERE abonne_id = p_user_id;
$$;


ALTER FUNCTION "public"."compter_abonnements"("p_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."compter_abonnes"("p_user_id" "uuid") RETURNS bigint
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  SELECT COUNT(*) FROM public.suivis WHERE cible_id = p_user_id;
$$;


ALTER FUNCTION "public"."compter_abonnes"("p_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."declencher_modifie_le"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
  NEW.modifie_le = NOW(); -- On injecte l'heure exacte du serveur Supabase
  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."declencher_modifie_le"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."conversations" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "nom" "text",
    "type" character varying(20) NOT NULL,
    "photo_url" "text",
    "cree_par" "uuid",
    "dernier_message" "text",
    "derniere_activite" timestamp with time zone DEFAULT "now"() NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "dernier_expediteur_id" "uuid",
    "description" "text",
    "membres_count" integer DEFAULT 0 NOT NULL,
    "limite_membres" integer,
    "statut_validation" character varying DEFAULT 'auto'::character varying NOT NULL,
    "portee_diffusion" character varying,
    "cible_diffusion_id" "uuid",
    "universite_id" "uuid",
    "derniere_publication_le" timestamp with time zone,
    "archive" boolean DEFAULT false NOT NULL,
    "mode_adhesion" character varying DEFAULT 'libre'::character varying NOT NULL,
    CONSTRAINT "conversations_mode_adhesion_check" CHECK ((("mode_adhesion")::"text" = ANY ((ARRAY['libre'::character varying, 'sur_demande'::character varying])::"text"[]))),
    CONSTRAINT "conversations_portee_diffusion_check" CHECK ((("portee_diffusion")::"text" = ANY ((ARRAY['promotion'::character varying, 'parcours'::character varying, 'faculte'::character varying, 'general'::character varying, 'inter_universitaire'::character varying])::"text"[]))),
    CONSTRAINT "conversations_statut_validation_check" CHECK ((("statut_validation")::"text" = ANY ((ARRAY['auto'::character varying, 'en_attente'::character varying, 'valide'::character varying, 'rejete'::character varying])::"text"[]))),
    CONSTRAINT "conversations_type_check" CHECK ((("type")::"text" = ANY ((ARRAY['direct'::character varying, 'groupe'::character varying, 'association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying])::"text"[])))
);

ALTER TABLE ONLY "public"."conversations" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."conversations" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."decouvrir_communautes"("p_user_id" "uuid") RETURNS SETOF "public"."conversations"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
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


ALTER FUNCTION "public"."decouvrir_communautes"("p_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."decrementer_like"("post_id" "uuid") RETURNS "void"
    LANGUAGE "sql"
    AS $$
  update posts set likes_count = greatest(likes_count - 1, 0) where id = post_id;
$$;


ALTER FUNCTION "public"."decrementer_like"("post_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."empecher_modification_type_et_statut"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if new.type != old.type then
    raise exception 'Le type d''une conversation ne peut pas être modifié après création.';
  end if;

  if new.cree_par != old.cree_par then
    raise exception 'Le créateur d''une conversation ne peut pas être modifié.';
  end if;

  if new.statut_validation != old.statut_validation and not public.is_admin() then
    raise exception 'Seul un administrateur peut modifier le statut de validation.';
  end if;

  if (new.portee_diffusion is distinct from old.portee_diffusion
      or new.cible_diffusion_id is distinct from old.cible_diffusion_id)
     and not public.is_admin() then
    raise exception 'La portée de diffusion est verrouillée après création. Contacte l''administration pour la modifier.';
  end if;

  if new.mode_adhesion is distinct from old.mode_adhesion and not public.is_admin() then
    raise exception 'Le mode d''adhésion est verrouillé après création. Contacte l''administration pour le modifier.';
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."empecher_modification_type_et_statut"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."expirer_mandats_perimes"() RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  update mandats
  set statut = 'expire'
  where statut = 'actif'
    and expire_le < now();
end;
$$;


ALTER FUNCTION "public"."expirer_mandats_perimes"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."forcer_valeurs_inscription"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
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


ALTER FUNCTION "public"."forcer_valeurs_inscription"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."incrementer_like"("post_id" "uuid") RETURNS "void"
    LANGUAGE "sql"
    AS $$
  update posts set likes_count = likes_count + 1 where id = post_id;
$$;


ALTER FUNCTION "public"."incrementer_like"("post_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."incrementer_telechargement"("document_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  UPDATE public.documents
  SET telechargements = telechargements + 1
  WHERE id = document_id;
END;
$$;


ALTER FUNCTION "public"."incrementer_telechargement"("document_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."incrementer_vue_annonce"("annonce_id" "uuid") RETURNS "void"
    LANGUAGE "sql"
    AS $$
  update annonces set vus_count = vus_count + 1 where id = annonce_id;
$$;


ALTER FUNCTION "public"."incrementer_vue_annonce"("annonce_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."is_admin"() RETURNS boolean
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1 from profiles
    where id = auth.uid() and role = 'admin'
  );
$$;


ALTER FUNCTION "public"."is_admin"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."maj_commentaires_count"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE public.posts
    SET commentaires_count = commentaires_count + 1
    WHERE id = NEW.post_id;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE public.posts
    SET commentaires_count = GREATEST(commentaires_count - 1, 0)
    WHERE id = OLD.post_id;
  END IF;
  RETURN NULL;
END;
$$;


ALTER FUNCTION "public"."maj_commentaires_count"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."maj_derniere_activite"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
DECLARE
  v_aperçu TEXT;
BEGIN
  v_aperçu := CASE 
    WHEN NEW.type = 'image'    THEN '📷 Image'
    WHEN NEW.type = 'document' THEN '📄 Document partagé'
    WHEN NEW.contenu IS NOT NULL AND NEW.contenu <> '' THEN NEW.contenu
    ELSE '📁 Pièce jointe'
  END;

  UPDATE public.conversations
  SET
    dernier_message       = substring(v_aperçu from 1 for 100),
    dernier_expediteur_id = NEW.expediteur_id,
    derniere_activite     = NEW.created_at
  WHERE id = NEW.conversation_id;

  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."maj_derniere_activite"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."maj_derniere_publication"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  update conversations
  set derniere_publication_le = new.created_at,
      archive = false
  where id = new.conversation_id;
  return new;
end;
$$;


ALTER FUNCTION "public"."maj_derniere_publication"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."maj_membres_count"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if TG_OP = 'INSERT' then
    update conversations set membres_count = membres_count + 1
    where id = new.conversation_id;
  elsif TG_OP = 'DELETE' then
    update conversations set membres_count = membres_count - 1
    where id = old.conversation_id;
  end if;
  return null;
end;
$$;


ALTER FUNCTION "public"."maj_membres_count"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."maj_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."maj_updated_at"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."marquer_message_lu"("p_message_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
BEGIN
  -- Vérification de sécurité (optionnelle mais recommandée)
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Utilisateur non connecté';
  END IF;

  -- On insère en forçant l'utilisation de auth.uid()
  INSERT INTO public.message_lectures (message_id, utilisateur_id)
  VALUES (p_message_id, auth.uid())
  ON CONFLICT (message_id, utilisateur_id) DO NOTHING;
END;
$$;


ALTER FUNCTION "public"."marquer_message_lu"("p_message_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."marquer_message_lu"("message_id" "uuid", "user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
BEGIN
  -- Sécurité interne : On s'assure que l'utilisateur connecté ne triche pas 
  -- et valide uniquement pour lui-même, pas pour quelqu'un d'autre.
  IF auth.uid() <> user_id THEN
    RAISE EXCEPTION 'Action non autorisée pour cet utilisateur';
  END IF;

  UPDATE public.messages
  SET lu_par = array_append(lu_par, user_id)
  WHERE id = message_id
  AND NOT (user_id = ANY(lu_par));
END;
$$;


ALTER FUNCTION "public"."marquer_message_lu"("message_id" "uuid", "user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."marquer_tous_messages_lus"("p_conversation_id" "uuid", "p_user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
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


ALTER FUNCTION "public"."marquer_tous_messages_lus"("p_conversation_id" "uuid", "p_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."migrer_profils_hierarchie"("p_annee" "text" DEFAULT NULL::"text", "p_dry_run" boolean DEFAULT true) RETURNS TABLE("indicateur" "text", "valeur" "text")
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_an int := extract(year from now())::int;
  v_annee text;
  v_lot uuid := gen_random_uuid();
  v_attendu bigint;
  v_modifies bigint;
begin
  -- Année académique : septembre → août. Surchargeable (ex. '2025-2026').
  v_annee := coalesce(
    p_annee,
    case when extract(month from now()) >= 9
         then v_an::text || '-' || (v_an + 1)::text
         else (v_an - 1)::text || '-' || v_an::text end
  );

  if not p_dry_run then
    lock table profiles in share row exclusive mode;
  end if;

  drop table if exists tmp_rattachement;
  create temp table tmp_rattachement on commit drop as
  with base as (
    select p.id,
           p.universite_id as u0, p.faculte_id as f0,
           p.departement_id as d0, p.promotion_id as p0,
           p.rattachement_statut as statut0,
           public.normaliser_texte(p.university)  as n_univ,
           public.normaliser_texte(p.domaine)     as n_dom,
           public.normaliser_texte(p.departement) as n_dept,
           public.normaliser_texte(p.niveau)      as n_niv
    from profiles p
  ),
  step_u as (
    select b.*,
      coalesce(b.u0, (
        select case when count(*) = 1 then (array_agg(u.id))[1] end
        from universites u
        where b.n_univ <> ''
          and (public.normaliser_texte(u.nom) = b.n_univ
               or public.normaliser_texte(u.sigle) = b.n_univ)
      )) as u1
    from base b
  ),
  step_d as (
    select s.*,
      coalesce(s.d0, (
        select case when count(*) = 1 then (array_agg(d.id))[1] end
        from departements d
        join facultes f on f.id = d.faculte_id
        where s.u1 is not null
          and f.universite_id = s.u1
          and s.n_dept <> ''
          and public.normaliser_texte(d.nom) = s.n_dept
          and (s.f0 is null or d.faculte_id = s.f0)
      )) as d1
    from step_u s
  ),
  step_f as (
    select s.*,
      coalesce(
        s.f0,
        (select d.faculte_id from departements d where d.id = s.d1),
        (select case when count(*) = 1 then (array_agg(f.id))[1] end
         from facultes f
         where s.u1 is not null
           and f.universite_id = s.u1
           and s.n_dom <> ''
           and public.normaliser_texte(f.nom) = s.n_dom)
      ) as f1
    from step_d s
  ),
  step_p as (
    select s.*,
      coalesce(s.p0, (
        select case when count(*) = 1 then (array_agg(pr.id))[1] end
        from promotions pr
        where s.d1 is not null
          and pr.departement_id = s.d1
          and s.n_niv <> ''
          and public.normaliser_texte(pr.niveau) = s.n_niv
          and pr.annee_academique = v_annee
      )) as p1
    from step_f s
  )
  select s.id, s.u0, s.f0, s.d0, s.p0, s.u1, s.f1, s.d1, s.p1, s.statut0,
         case
           when s.u1 is not null and s.f1 is not null
                and s.d1 is not null and s.p1 is not null then 'complet'
           when s.u1 is not null or s.f1 is not null
                or s.d1 is not null or s.p1 is not null then 'partiel'
           else 'non_rattache'
         end as statut1
  from step_p s;

  -- Rapport (identique en dry-run et en réel)
  return query select 'annee_academique_utilisee', v_annee;
  return query select 'mode', case when p_dry_run then 'DRY-RUN (rien écrit)' else 'REEL' end;
  return query select 'profils_total', count(*)::text from tmp_rattachement;
  return query select 'a_mettre_a_jour', count(*)::text from tmp_rattachement t
    where (t.u1, t.f1, t.d1, t.p1) is distinct from (t.u0, t.f0, t.d0, t.p0)
       or t.statut1 <> t.statut0;
  return query select 'complets_apres', count(*)::text from tmp_rattachement where statut1 = 'complet';
  return query select 'partiels_apres', count(*)::text from tmp_rattachement where statut1 = 'partiel';
  return query select 'non_rattaches_apres', count(*)::text from tmp_rattachement where statut1 = 'non_rattache';

  if not p_dry_run then
    select count(*) into v_attendu from tmp_rattachement t
    where (t.u1, t.f1, t.d1, t.p1) is distinct from (t.u0, t.f0, t.d0, t.p0)
       or t.statut1 <> t.statut0;

    insert into migration_profils_log (lot_id, profil_id, avant, apres, statut_avant, statut_apres)
    select v_lot, t.id,
           jsonb_build_object('universite_id', t.u0, 'faculte_id', t.f0,
                              'departement_id', t.d0, 'promotion_id', t.p0),
           jsonb_build_object('universite_id', t.u1, 'faculte_id', t.f1,
                              'departement_id', t.d1, 'promotion_id', t.p1),
           t.statut0, t.statut1
    from tmp_rattachement t
    where (t.u1, t.f1, t.d1, t.p1) is distinct from (t.u0, t.f0, t.d0, t.p0)
       or t.statut1 <> t.statut0;

    update profiles p
    set universite_id = t.u1,
        faculte_id = t.f1,
        departement_id = t.d1,
        promotion_id = t.p1,
        rattachement_statut = t.statut1,
        rattachement_maj_le = now()
    from tmp_rattachement t
    where p.id = t.id
      and ((t.u1, t.f1, t.d1, t.p1) is distinct from (t.u0, t.f0, t.d0, t.p0)
           or t.statut1 <> t.statut0);

    get diagnostics v_modifies = row_count;

    -- Filet de sécurité : si RLS (FORCE) ou un trigger a empêché des mises à
    -- jour, tout le lot est annulé plutôt que de rester à moitié appliqué.
    if v_modifies <> v_attendu then
      raise exception 'Migration annulée : % lignes attendues, % modifiées (RLS ou trigger sur profiles ?)',
        v_attendu, v_modifies;
    end if;

    return query select 'lot_id', v_lot::text;
    return query select 'profils_modifies', v_modifies::text;
  end if;
end;
$$;


ALTER FUNCTION "public"."migrer_profils_hierarchie"("p_annee" "text", "p_dry_run" boolean) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."mon_role"() RETURNS "text"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
  select role::text from public.profiles where id = auth.uid();
$$;


ALTER FUNCTION "public"."mon_role"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."normaliser_texte"("p" "text") RETURNS "text"
    LANGUAGE "sql" IMMUTABLE PARALLEL SAFE
    AS $$
  select btrim(regexp_replace(
    lower(translate(coalesce(p, ''),
      'àâäéèêëîïôöùûüçÀÂÄÉÈÊËÎÏÔÖÙÛÜÇ',
      'aaaeeeeiioouuucAAAEEEEIIOOUUUC')),
    '\s+', ' ', 'g'));
$$;


ALTER FUNCTION "public"."normaliser_texte"("p" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."notifier_nouveau_document"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
BEGIN
  PERFORM extensions.http_post(
    url := 'https://fhuzreagkpdiwjnhvasm.supabase.co/functions/v1/envoyer-notification',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZodXpyZWFna3BkaXdqbmh2YXNtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc0MDQzMTUsImV4cCI6MjA5Mjk4MDMxNX0.R-Ip8Cq2h4mPtr2zZowTf9wV0FYn3spfbPs-yyLwaEc'
    ),
    body := jsonb_build_object(
      'record', jsonb_build_object(
        'id',         NEW.id,
        'auteur_id',  NEW.auteur_id,
        'auteur_nom', NEW.auteur_nom,
        'titre',      NEW.titre,
        'type_fichier', NEW.type_fichier,
        'target_path',  NEW.target_path
      )
    )::text
  );
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Ne jamais bloquer l'INSERT si la notif échoue
    RAISE WARNING 'Erreur notification document : %', SQLERRM;
    RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."notifier_nouveau_document"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."poids_portee"("p_portee" character varying) RETURNS integer
    LANGUAGE "sql" IMMUTABLE STRICT
    AS $$
  select case p_portee
    when 'promotion' then 1
    when 'parcours' then 2
    when 'faculte' then 3
    when 'general' then 4
    when 'inter_universitaire' then 5
    else 0
  end;
$$;


ALTER FUNCTION "public"."poids_portee"("p_portee" character varying) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."proteger_colonnes_profil"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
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


ALTER FUNCTION "public"."proteger_colonnes_profil"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."traiter_demande_adhesion"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if new.statut = 'acceptee' and old.statut != 'acceptee' then
    if not exists (
      select 1 from conversation_membres
      where conversation_id = new.conversation_id and user_id = new.demandeur_id
    ) then
      insert into conversation_membres (conversation_id, user_id, user_nom, role)
      select new.conversation_id, p.id, p.name, 'membre'
      from profiles p
      where p.id = new.demandeur_id;
    end if;
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."traiter_demande_adhesion"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verifier_cible_diffusion"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_universite_cible uuid;
begin
  if new.universite_id is null then
    select universite_id into new.universite_id
    from profiles where id = new.cree_par;
  end if;

  if new.portee_diffusion is null then
    return new;
  end if;

  if new.portee_diffusion = 'promotion' then
    select f.universite_id into v_universite_cible
    from promotions p
    join departements d on d.id = p.departement_id
    join facultes f on f.id = d.faculte_id
    where p.id = new.cible_diffusion_id;

  elsif new.portee_diffusion = 'parcours' then
    select f.universite_id into v_universite_cible
    from departements d
    join facultes f on f.id = d.faculte_id
    where d.id = new.cible_diffusion_id;

  elsif new.portee_diffusion = 'faculte' then
    select f.universite_id into v_universite_cible
    from facultes f
    where f.id = new.cible_diffusion_id;

  elsif new.portee_diffusion in ('general', 'inter_universitaire') then
    if new.cible_diffusion_id is not null then
      raise exception 'cible_diffusion_id doit être NULL pour une portée générale ou inter-universitaire.';
    end if;
    if new.portee_diffusion = 'inter_universitaire' then
      return new;
    end if;
    v_universite_cible := new.universite_id;
  end if;

  if new.portee_diffusion not in ('general', 'inter_universitaire') and v_universite_cible is null then
    raise exception 'cible_diffusion_id invalide pour la portée %.', new.portee_diffusion;
  end if;

  if new.universite_id is null or v_universite_cible != new.universite_id then
    raise exception 'La cible de diffusion doit appartenir à l''université du créateur.';
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."verifier_cible_diffusion"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verifier_cible_mandat"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if new.portee = 'promotion' then
    if new.cible_id is null or not exists (select 1 from promotions where id = new.cible_id) then
      raise exception 'cible_id invalide ou manquant pour un mandat de portée promotion.';
    end if;

  elsif new.portee = 'parcours' then
    if new.cible_id is null or not exists (select 1 from departements where id = new.cible_id) then
      raise exception 'cible_id invalide ou manquant pour un mandat de portée parcours.';
    end if;

  elsif new.portee = 'faculte' then
    if new.cible_id is null or not exists (select 1 from facultes where id = new.cible_id) then
      raise exception 'cible_id invalide ou manquant pour un mandat de portée faculté.';
    end if;
  end if;
  -- 'general' : cible_id doit être null, déjà garanti par mandats_cible_coherente

  return new;
end;
$$;


ALTER FUNCTION "public"."verifier_cible_mandat"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verifier_droit_portee"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_portee_max varchar;
begin
  if new.portee_diffusion is null or public.is_admin() then
    return new;
  end if;

  select portee_max_autorisee into v_portee_max
  from profiles where id = new.cree_par;

  if v_portee_max is null or poids_portee(new.portee_diffusion) > poids_portee(v_portee_max) then
    raise exception 'Portée de diffusion non autorisée pour ce compte. Contacte l''administration.';
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."verifier_droit_portee"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verifier_limite_membres"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_limite integer;
  v_count integer;
begin
  -- Verrouille la ligne conversation le temps de la vérification,
  -- empêchant une 2e transaction concurrente de lire l'ancien compte
  select limite_membres, membres_count into v_limite, v_count
  from conversations
  where id = new.conversation_id
  for update;

  if v_limite is not null and v_count >= v_limite then
    raise exception 'Limite de membres atteinte pour ce canal (%).', v_limite;
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."verifier_limite_membres"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verifier_portee_demandee"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_portee_demandee varchar;
begin
  if new.statut != 'valide' or old.statut = 'valide' or new.type_demande != 'communautaire' then
    return new;
  end if;

  v_portee_demandee := new.infos_soumises->>'portee_demandee';

  if v_portee_demandee is not null and poids_portee(v_portee_demandee) >= poids_portee('general') and not public.is_admin() then
    raise exception 'Seul un administrateur peut valider une demande de portée générale ou supérieure.';
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."verifier_portee_demandee"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verifier_quota_communautaire"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare
  v_est_premium boolean;
  v_nb_existants integer;
begin
  if new.type != 'communautaire' then
    return new;
  end if;

  select est_premium into v_est_premium from profiles where id = new.cree_par;
  if coalesce(v_est_premium, false) then
    return new;
  end if;

  select count(*) into v_nb_existants
  from conversations
  where cree_par = new.cree_par and type = 'communautaire';

  if v_nb_existants >= 1 then
    raise exception 'Passe en Premium pour créer plusieurs canaux communautaires.';
  end if;

  return new;
end;
$$;


ALTER FUNCTION "public"."verifier_quota_communautaire"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."verrouiller_demande_apres_soumission"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    AS $$
begin
  if old.statut not in ('soumise', 'paiement_requis') and not public.is_admin() then
    raise exception 'Cette demande ne peut plus être modifiée par le demandeur.';
  end if;
  return new;
end;
$$;


ALTER FUNCTION "public"."verrouiller_demande_apres_soumission"() OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."annonces" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "delegue_id" "uuid",
    "delegue_nom" "text" NOT NULL,
    "titre" "text" NOT NULL,
    "contenu" "text" NOT NULL,
    "type" "text" NOT NULL,
    "piece_jointe_url" "text",
    "target_path" "text",
    "created_at" timestamp without time zone DEFAULT "now"(),
    "vus_count" integer DEFAULT 0
);


ALTER TABLE "public"."annonces" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."commentaires_posts" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "post_id" "uuid" NOT NULL,
    "auteur_id" "uuid" NOT NULL,
    "contenu" "text" NOT NULL,
    "reply_to" "uuid",
    "likes_count" integer DEFAULT 0,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "commentaires_posts_contenu_check" CHECK (("char_length"("contenu") <= 500))
);


ALTER TABLE "public"."commentaires_posts" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."conversation_membres" (
    "conversation_id" "uuid" NOT NULL,
    "user_id" "uuid" NOT NULL,
    "user_nom" character varying(255) NOT NULL,
    "role" character varying(50) DEFAULT 'membre'::character varying NOT NULL,
    "joined_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."conversation_membres" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."conversation_membres" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."demandes_adhesion" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "conversation_id" "uuid" NOT NULL,
    "demandeur_id" "uuid" NOT NULL,
    "message" "text",
    "statut" character varying DEFAULT 'en_attente'::character varying NOT NULL,
    "traite_par" "uuid",
    "traite_le" timestamp with time zone,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "demandes_adhesion_statut_check" CHECK ((("statut")::"text" = ANY ((ARRAY['en_attente'::character varying, 'acceptee'::character varying, 'refusee'::character varying])::"text"[])))
);

ALTER TABLE ONLY "public"."demandes_adhesion" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."demandes_adhesion" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."demandes_badge" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "demandeur_id" "uuid" NOT NULL,
    "type_demande" character varying NOT NULL,
    "statut" character varying DEFAULT 'soumise'::character varying NOT NULL,
    "infos_soumises" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "type_facturation" character varying DEFAULT 'unique'::character varying NOT NULL,
    "montant_paye" numeric(10,2),
    "paye_le" timestamp with time zone,
    "expire_le" timestamp with time zone,
    "traite_par" "uuid",
    "traite_le" timestamp with time zone,
    "motif_rejet" "text",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "demandes_badge_rejet_motif" CHECK (((("statut")::"text" <> 'rejete'::"text") OR ("motif_rejet" IS NOT NULL))),
    CONSTRAINT "demandes_badge_statut_check" CHECK ((("statut")::"text" = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying, 'payee'::character varying, 'en_attente_validation'::character varying, 'valide'::character varying, 'rejete'::character varying])::"text"[]))),
    CONSTRAINT "demandes_badge_traitement_coherent" CHECK (((("statut")::"text" <> ALL ((ARRAY['valide'::character varying, 'rejete'::character varying])::"text"[])) OR (("traite_par" IS NOT NULL) AND ("traite_le" IS NOT NULL)))),
    CONSTRAINT "demandes_badge_type_demande_check" CHECK ((("type_demande")::"text" = ANY ((ARRAY['association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying, 'delegue'::character varying])::"text"[]))),
    CONSTRAINT "demandes_badge_type_facturation_check" CHECK ((("type_facturation")::"text" = ANY ((ARRAY['unique'::character varying, 'recurrente'::character varying])::"text"[])))
);

ALTER TABLE ONLY "public"."demandes_badge" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."demandes_badge" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."departements" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "faculte_id" "uuid" NOT NULL,
    "nom" character varying NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."departements" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."departements" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."document_commentaires" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "document_id" "uuid" NOT NULL,
    "auteur_id" "uuid" NOT NULL,
    "auteur_nom" "text" NOT NULL,
    "auteur_photo" "text",
    "contenu" "text" NOT NULL,
    "likes" integer DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."document_commentaires" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."documents" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "auteur_id" "uuid" NOT NULL,
    "auteur_nom" character varying(255) NOT NULL,
    "titre" character varying(255) NOT NULL,
    "fichier_url" "text" NOT NULL,
    "type_fichier" "public"."type_fichier_enum" DEFAULT 'autre'::"public"."type_fichier_enum" NOT NULL,
    "taille_octets" bigint,
    "target_path" "text",
    "telechargements" integer DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL,
    "epingle" boolean DEFAULT false,
    "commentaires_count" integer DEFAULT 0
);


ALTER TABLE "public"."documents" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."evenements" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "association_id" "uuid" NOT NULL,
    "association_nom" character varying(255) NOT NULL,
    "association_photo_url" "text",
    "titre" character varying(255) NOT NULL,
    "description" "text" DEFAULT ''::"text" NOT NULL,
    "lieu" character varying(255) DEFAULT ''::character varying NOT NULL,
    "date_evenement" timestamp with time zone NOT NULL,
    "affiche_url" "text",
    "participants_count" integer DEFAULT 0 NOT NULL,
    "public_cible" character varying(100),
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."evenements" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."facultes" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "universite_id" "uuid" NOT NULL,
    "nom" character varying NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."facultes" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."facultes" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."likes" (
    "user_id" "uuid" NOT NULL,
    "post_id" "uuid" NOT NULL,
    "created_at" timestamp without time zone DEFAULT "now"()
);


ALTER TABLE "public"."likes" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."mandats" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "utilisateur_id" "uuid" NOT NULL,
    "type_mandat" character varying DEFAULT 'delegue'::character varying NOT NULL,
    "portee" character varying NOT NULL,
    "cible_id" "uuid",
    "est_titulaire" boolean DEFAULT true NOT NULL,
    "annee_academique" character varying NOT NULL,
    "debute_le" timestamp with time zone DEFAULT "now"() NOT NULL,
    "expire_le" timestamp with time zone NOT NULL,
    "statut" character varying DEFAULT 'actif'::character varying NOT NULL,
    "valide_par" "uuid",
    "valide_le" timestamp with time zone,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "mandats_cible_coherente" CHECK ((((("portee")::"text" = 'general'::"text") AND ("cible_id" IS NULL)) OR ((("portee")::"text" <> 'general'::"text") AND ("cible_id" IS NOT NULL)))),
    CONSTRAINT "mandats_portee_check" CHECK ((("portee")::"text" = ANY ((ARRAY['promotion'::character varying, 'parcours'::character varying, 'faculte'::character varying, 'general'::character varying])::"text"[]))),
    CONSTRAINT "mandats_statut_check" CHECK ((("statut")::"text" = ANY ((ARRAY['actif'::character varying, 'expire'::character varying, 'revoque'::character varying])::"text"[]))),
    CONSTRAINT "mandats_type_mandat_check" CHECK ((("type_mandat")::"text" = 'delegue'::"text"))
);

ALTER TABLE ONLY "public"."mandats" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."mandats" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."message_lectures" (
    "message_id" "uuid" NOT NULL,
    "utilisateur_id" "uuid" NOT NULL,
    "lu_le" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."message_lectures" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."messages" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "conversation_id" "uuid" NOT NULL,
    "expediteur_id" "uuid",
    "expediteur_nom" character varying(255) NOT NULL,
    "expediteur_photo" "text",
    "contenu" "text",
    "type" character varying(20) DEFAULT 'texte'::character varying NOT NULL,
    "image_url" "text",
    "reply_to" "uuid",
    "lu_par" "uuid"[] DEFAULT '{}'::"uuid"[] NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."messages" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."migration_profils_log" (
    "id" bigint NOT NULL,
    "lot_id" "uuid" NOT NULL,
    "profil_id" "uuid" NOT NULL,
    "avant" "jsonb" NOT NULL,
    "apres" "jsonb" NOT NULL,
    "statut_avant" "text",
    "statut_apres" "text",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."migration_profils_log" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."migration_profils_log" OWNER TO "postgres";


ALTER TABLE "public"."migration_profils_log" ALTER COLUMN "id" ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME "public"."migration_profils_log_id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);



CREATE TABLE IF NOT EXISTS "public"."posts" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "auteur_id" "uuid",
    "auteur_nom" "text" NOT NULL,
    "auteur_photo_url" "text",
    "contenu" "text" NOT NULL,
    "image_url" "text",
    "likes_count" integer DEFAULT 0,
    "commentaires_count" integer DEFAULT 0,
    "created_at" timestamp without time zone DEFAULT "now"(),
    "role_auteur" "text" DEFAULT 'etudiant'::"text",
    "public_cible" "text"
);


ALTER TABLE "public"."posts" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" NOT NULL,
    "name" "text" NOT NULL,
    "email" "text" NOT NULL,
    "photo_url" "text",
    "university" "text",
    "domaine" "text",
    "departement" "text",
    "niveau" "text",
    "role" "public"."user_role" DEFAULT 'etudiant'::"public"."user_role",
    "groups" "uuid"[] DEFAULT '{}'::"uuid"[],
    "updated_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()),
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()),
    "couverture_url" "text",
    "statut_etudiant" character varying DEFAULT 'simple'::character varying NOT NULL,
    "est_premium" boolean DEFAULT false NOT NULL,
    "premium_expire_le" timestamp with time zone,
    "portee_max_autorisee" character varying,
    "universite_id" "uuid",
    "faculte_id" "uuid",
    "departement_id" "uuid",
    "promotion_id" "uuid",
    "portee_accordee_par" "uuid",
    "portee_accordee_le" timestamp with time zone,
    "rattachement_statut" "text" DEFAULT 'non_rattache'::"text" NOT NULL,
    "rattachement_maj_le" timestamp with time zone,
    CONSTRAINT "profiles_portee_max_autorisee_check" CHECK ((("portee_max_autorisee")::"text" = ANY ((ARRAY['promotion'::character varying, 'parcours'::character varying, 'faculte'::character varying, 'general'::character varying, 'inter_universitaire'::character varying])::"text"[]))),
    CONSTRAINT "profiles_rattachement_statut_check" CHECK (("rattachement_statut" = ANY (ARRAY['non_rattache'::"text", 'partiel'::"text", 'complet'::"text"]))),
    CONSTRAINT "profiles_role_check" CHECK (("role" = ANY (ARRAY['etudiant'::"public"."user_role", 'delegue'::"public"."user_role", 'association'::"public"."user_role", 'admin'::"public"."user_role"]))),
    CONSTRAINT "profiles_statut_etudiant_check" CHECK ((("statut_etudiant")::"text" = ANY ((ARRAY['simple'::character varying, 'annonceur'::character varying])::"text"[])))
);

ALTER TABLE ONLY "public"."profiles" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."profiles" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."promotions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "departement_id" "uuid" NOT NULL,
    "niveau" character varying NOT NULL,
    "annee_academique" character varying NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."promotions" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."promotions" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."suivis" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "abonne_id" "uuid" NOT NULL,
    "cible_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "suivis_pas_soi_meme" CHECK (("abonne_id" <> "cible_id"))
);


ALTER TABLE "public"."suivis" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."universites" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "nom" character varying NOT NULL,
    "sigle" character varying,
    "pays" character varying,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);

ALTER TABLE ONLY "public"."universites" FORCE ROW LEVEL SECURITY;


ALTER TABLE "public"."universites" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."user_tokens" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "fcm_token" "text" NOT NULL,
    "plateforme" "text" NOT NULL,
    "appareil_id" "text" NOT NULL,
    "actif" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"(),
    CONSTRAINT "user_tokens_plateforme_check" CHECK (("plateforme" = ANY (ARRAY['android'::"text", 'ios'::"text", 'web'::"text"])))
);


ALTER TABLE "public"."user_tokens" OWNER TO "postgres";


ALTER TABLE ONLY "public"."annonces"
    ADD CONSTRAINT "annonces_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."commentaires_posts"
    ADD CONSTRAINT "commentaires_posts_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."conversation_membres"
    ADD CONSTRAINT "conversation_membres_pkey" PRIMARY KEY ("conversation_id", "user_id");



ALTER TABLE ONLY "public"."conversations"
    ADD CONSTRAINT "conversations_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."demandes_adhesion"
    ADD CONSTRAINT "demandes_adhesion_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."demandes_badge"
    ADD CONSTRAINT "demandes_badge_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."departements"
    ADD CONSTRAINT "departements_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."document_commentaires"
    ADD CONSTRAINT "document_commentaires_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."documents"
    ADD CONSTRAINT "documents_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."evenements"
    ADD CONSTRAINT "evenements_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."facultes"
    ADD CONSTRAINT "facultes_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_pkey" PRIMARY KEY ("user_id", "post_id");



ALTER TABLE ONLY "public"."mandats"
    ADD CONSTRAINT "mandats_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."message_lectures"
    ADD CONSTRAINT "message_lectures_pkey" PRIMARY KEY ("message_id", "utilisateur_id");



ALTER TABLE ONLY "public"."messages"
    ADD CONSTRAINT "messages_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."migration_profils_log"
    ADD CONSTRAINT "migration_profils_log_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."posts"
    ADD CONSTRAINT "posts_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."promotions"
    ADD CONSTRAINT "promotions_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."suivis"
    ADD CONSTRAINT "suivis_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."suivis"
    ADD CONSTRAINT "suivis_unique" UNIQUE ("abonne_id", "cible_id");



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "unique_user_post_like" UNIQUE ("user_id", "post_id");



ALTER TABLE ONLY "public"."universites"
    ADD CONSTRAINT "universites_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."departements"
    ADD CONSTRAINT "uq_departements_faculte_nom" UNIQUE ("faculte_id", "nom");



ALTER TABLE ONLY "public"."facultes"
    ADD CONSTRAINT "uq_facultes_universite_nom" UNIQUE ("universite_id", "nom");



ALTER TABLE ONLY "public"."message_lectures"
    ADD CONSTRAINT "uq_message_lectures" UNIQUE ("message_id", "utilisateur_id");



ALTER TABLE ONLY "public"."promotions"
    ADD CONSTRAINT "uq_promotions_dept_niveau_annee" UNIQUE ("departement_id", "niveau", "annee_academique");



ALTER TABLE ONLY "public"."universites"
    ADD CONSTRAINT "uq_universites_nom" UNIQUE ("nom");



ALTER TABLE ONLY "public"."user_tokens"
    ADD CONSTRAINT "user_tokens_appareil_id_key" UNIQUE ("appareil_id");



ALTER TABLE ONLY "public"."user_tokens"
    ADD CONSTRAINT "user_tokens_pkey" PRIMARY KEY ("id");



CREATE INDEX "idx_annonces_created_at" ON "public"."annonces" USING "btree" ("created_at" DESC);



CREATE INDEX "idx_commentaires_post_id" ON "public"."commentaires_posts" USING "btree" ("post_id", "created_at" DESC);



CREATE INDEX "idx_commentaires_reply_to" ON "public"."commentaires_posts" USING "btree" ("reply_to");



CREATE INDEX "idx_conversation_membres_admin_check" ON "public"."conversation_membres" USING "btree" ("conversation_id", "user_id", "role");



CREATE INDEX "idx_conversations_decouverte" ON "public"."conversations" USING "btree" ("universite_id", "portee_diffusion", "cible_diffusion_id") WHERE (("archive" = false) AND (("type")::"text" = ANY ((ARRAY['association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying])::"text"[])) AND (("statut_validation")::"text" = ANY ((ARRAY['auto'::character varying, 'valide'::character varying])::"text"[])));



CREATE INDEX "idx_conversations_decouverte_globale" ON "public"."conversations" USING "btree" ("portee_diffusion") WHERE (("archive" = false) AND (("portee_diffusion")::"text" = ANY ((ARRAY['general'::character varying, 'inter_universitaire'::character varying])::"text"[])) AND (("type")::"text" = ANY ((ARRAY['association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying])::"text"[])) AND (("statut_validation")::"text" = ANY ((ARRAY['auto'::character varying, 'valide'::character varying])::"text"[])));



CREATE INDEX "idx_conversations_derniere_activite" ON "public"."conversations" USING "btree" ("derniere_activite" DESC);



CREATE UNIQUE INDEX "idx_demande_adhesion_unique_pending" ON "public"."demandes_adhesion" USING "btree" ("conversation_id", "demandeur_id") WHERE (("statut")::"text" = 'en_attente'::"text");



CREATE INDEX "idx_demandes_badge_demandeur" ON "public"."demandes_badge" USING "btree" ("demandeur_id");



CREATE INDEX "idx_demandes_badge_statut_en_attente" ON "public"."demandes_badge" USING "btree" ("type_demande", "statut") WHERE (("statut")::"text" = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying, 'payee'::character varying, 'en_attente_validation'::character varying])::"text"[]));



CREATE INDEX "idx_doc_commentaires_document_id" ON "public"."document_commentaires" USING "btree" ("document_id");



CREATE INDEX "idx_doc_comments_doc_id" ON "public"."document_commentaires" USING "btree" ("document_id", "created_at");



CREATE INDEX "idx_documents_auteur_id" ON "public"."documents" USING "btree" ("auteur_id");



CREATE INDEX "idx_documents_created_at" ON "public"."documents" USING "btree" ("created_at" DESC);



CREATE INDEX "idx_evenements_created_at" ON "public"."evenements" USING "btree" ("created_at" DESC);



CREATE INDEX "idx_evenements_date_evenement" ON "public"."evenements" USING "btree" ("date_evenement");



CREATE UNIQUE INDEX "idx_mandat_titulaire_unique_actif" ON "public"."mandats" USING "btree" ("portee", COALESCE("cible_id", '00000000-0000-0000-0000-000000000000'::"uuid")) WHERE ((("statut")::"text" = 'actif'::"text") AND ("est_titulaire" = true));



CREATE INDEX "idx_mandats_utilisateur_actif" ON "public"."mandats" USING "btree" ("utilisateur_id") WHERE (("statut")::"text" = 'actif'::"text");



CREATE INDEX "idx_membres_user_id" ON "public"."conversation_membres" USING "btree" ("user_id");



CREATE INDEX "idx_message_lectures_msg_id" ON "public"."message_lectures" USING "btree" ("message_id");



CREATE INDEX "idx_messages_conversation_date" ON "public"."messages" USING "btree" ("conversation_id", "created_at" DESC);



CREATE INDEX "idx_migration_profils_log_lot" ON "public"."migration_profils_log" USING "btree" ("lot_id");



CREATE INDEX "idx_posts_created_at" ON "public"."posts" USING "btree" ("created_at" DESC);



CREATE INDEX "idx_profiles_rattachement" ON "public"."profiles" USING "btree" ("universite_id", "faculte_id", "departement_id", "promotion_id");



CREATE INDEX "idx_suivis_abonne_id" ON "public"."suivis" USING "btree" ("abonne_id");



CREATE INDEX "idx_suivis_cible_id" ON "public"."suivis" USING "btree" ("cible_id");



CREATE INDEX "idx_user_tokens_user_id" ON "public"."user_tokens" USING "btree" ("user_id") WHERE ("actif" = true);



CREATE UNIQUE INDEX "uq_demandes_badge_en_cours" ON "public"."demandes_badge" USING "btree" ("demandeur_id", "type_demande") WHERE (("statut")::"text" = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying, 'payee'::character varying, 'en_attente_validation'::character varying])::"text"[]));



CREATE OR REPLACE TRIGGER "trg_forcer_valeurs_inscription" BEFORE INSERT ON "public"."profiles" FOR EACH ROW EXECUTE FUNCTION "public"."forcer_valeurs_inscription"();



CREATE OR REPLACE TRIGGER "trg_proteger_colonnes_profil" BEFORE UPDATE ON "public"."profiles" FOR EACH ROW EXECUTE FUNCTION "public"."proteger_colonnes_profil"();



CREATE OR REPLACE TRIGGER "trig_appliquer_validation" AFTER UPDATE ON "public"."demandes_badge" FOR EACH ROW EXECUTE FUNCTION "public"."appliquer_validation_badge"();



CREATE OR REPLACE TRIGGER "trig_limite_defaut" BEFORE INSERT ON "public"."conversations" FOR EACH ROW EXECUTE FUNCTION "public"."appliquer_limite_par_defaut"();



CREATE OR REPLACE TRIGGER "trig_maj_derniere_publication" AFTER INSERT ON "public"."messages" FOR EACH ROW EXECUTE FUNCTION "public"."maj_derniere_publication"();



CREATE OR REPLACE TRIGGER "trig_maj_membres_count" AFTER INSERT OR DELETE ON "public"."conversation_membres" FOR EACH ROW EXECUTE FUNCTION "public"."maj_membres_count"();



CREATE OR REPLACE TRIGGER "trig_quota_communautaire" BEFORE INSERT ON "public"."conversations" FOR EACH ROW EXECUTE FUNCTION "public"."verifier_quota_communautaire"();



CREATE OR REPLACE TRIGGER "trig_traiter_demande_adhesion" AFTER UPDATE ON "public"."demandes_adhesion" FOR EACH ROW EXECUTE FUNCTION "public"."traiter_demande_adhesion"();



CREATE OR REPLACE TRIGGER "trig_verifier_cible_diffusion" BEFORE INSERT OR UPDATE ON "public"."conversations" FOR EACH ROW EXECUTE FUNCTION "public"."verifier_cible_diffusion"();



CREATE OR REPLACE TRIGGER "trig_verifier_cible_mandat" BEFORE INSERT OR UPDATE ON "public"."mandats" FOR EACH ROW EXECUTE FUNCTION "public"."verifier_cible_mandat"();



CREATE OR REPLACE TRIGGER "trig_verifier_droit_portee" BEFORE INSERT ON "public"."conversations" FOR EACH ROW EXECUTE FUNCTION "public"."verifier_droit_portee"();



CREATE OR REPLACE TRIGGER "trig_verifier_limite" BEFORE INSERT ON "public"."conversation_membres" FOR EACH ROW EXECUTE FUNCTION "public"."verifier_limite_membres"();



CREATE OR REPLACE TRIGGER "trig_verifier_portee_demandee" BEFORE UPDATE ON "public"."demandes_badge" FOR EACH ROW EXECUTE FUNCTION "public"."verifier_portee_demandee"();



CREATE OR REPLACE TRIGGER "trig_verrouiller_demande" BEFORE UPDATE ON "public"."demandes_badge" FOR EACH ROW EXECUTE FUNCTION "public"."verrouiller_demande_apres_soumission"();



CREATE OR REPLACE TRIGGER "trig_verrouiller_type_statut" BEFORE UPDATE ON "public"."conversations" FOR EACH ROW EXECUTE FUNCTION "public"."empecher_modification_type_et_statut"();



CREATE OR REPLACE TRIGGER "trigger_actualiser_modifie_le" BEFORE UPDATE ON "public"."commentaires_posts" FOR EACH ROW EXECUTE FUNCTION "public"."declencher_modifie_le"();



CREATE OR REPLACE TRIGGER "trigger_maj_activite" AFTER INSERT ON "public"."messages" FOR EACH ROW EXECUTE FUNCTION "public"."maj_derniere_activite"();



CREATE OR REPLACE TRIGGER "trigger_maj_commentaires" AFTER INSERT OR DELETE ON "public"."commentaires_posts" FOR EACH ROW EXECUTE FUNCTION "public"."maj_commentaires_count"();



CREATE OR REPLACE TRIGGER "trigger_notifier_document" AFTER INSERT ON "public"."documents" FOR EACH ROW EXECUTE FUNCTION "public"."notifier_nouveau_document"();



CREATE OR REPLACE TRIGGER "trigger_user_tokens_updated_at" BEFORE UPDATE ON "public"."user_tokens" FOR EACH ROW EXECUTE FUNCTION "public"."maj_updated_at"();



ALTER TABLE ONLY "public"."annonces"
    ADD CONSTRAINT "annonces_delegue_id_fkey" FOREIGN KEY ("delegue_id") REFERENCES "public"."profiles"("id");



ALTER TABLE ONLY "public"."commentaires_posts"
    ADD CONSTRAINT "commentaires_posts_auteur_id_fkey" FOREIGN KEY ("auteur_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."commentaires_posts"
    ADD CONSTRAINT "commentaires_posts_post_id_fkey" FOREIGN KEY ("post_id") REFERENCES "public"."posts"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."commentaires_posts"
    ADD CONSTRAINT "commentaires_posts_reply_to_fkey" FOREIGN KEY ("reply_to") REFERENCES "public"."commentaires_posts"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."conversation_membres"
    ADD CONSTRAINT "conversation_membres_conversation_id_fkey" FOREIGN KEY ("conversation_id") REFERENCES "public"."conversations"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."conversation_membres"
    ADD CONSTRAINT "conversation_membres_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."conversations"
    ADD CONSTRAINT "conversations_cree_par_fkey" FOREIGN KEY ("cree_par") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."conversations"
    ADD CONSTRAINT "conversations_dernier_expediteur_id_fkey" FOREIGN KEY ("dernier_expediteur_id") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."conversations"
    ADD CONSTRAINT "conversations_universite_id_fkey" FOREIGN KEY ("universite_id") REFERENCES "public"."universites"("id");



ALTER TABLE ONLY "public"."demandes_adhesion"
    ADD CONSTRAINT "demandes_adhesion_conversation_id_fkey" FOREIGN KEY ("conversation_id") REFERENCES "public"."conversations"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."demandes_adhesion"
    ADD CONSTRAINT "demandes_adhesion_demandeur_id_fkey" FOREIGN KEY ("demandeur_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."demandes_adhesion"
    ADD CONSTRAINT "demandes_adhesion_traite_par_fkey" FOREIGN KEY ("traite_par") REFERENCES "public"."profiles"("id");



ALTER TABLE ONLY "public"."demandes_badge"
    ADD CONSTRAINT "demandes_badge_demandeur_id_fkey" FOREIGN KEY ("demandeur_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."demandes_badge"
    ADD CONSTRAINT "demandes_badge_traite_par_fkey" FOREIGN KEY ("traite_par") REFERENCES "public"."profiles"("id");



ALTER TABLE ONLY "public"."departements"
    ADD CONSTRAINT "departements_faculte_id_fkey" FOREIGN KEY ("faculte_id") REFERENCES "public"."facultes"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."document_commentaires"
    ADD CONSTRAINT "document_commentaires_auteur_id_fkey" FOREIGN KEY ("auteur_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."document_commentaires"
    ADD CONSTRAINT "document_commentaires_document_id_fkey" FOREIGN KEY ("document_id") REFERENCES "public"."documents"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."documents"
    ADD CONSTRAINT "documents_auteur_id_fkey" FOREIGN KEY ("auteur_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."evenements"
    ADD CONSTRAINT "evenements_association_id_fkey" FOREIGN KEY ("association_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."facultes"
    ADD CONSTRAINT "facultes_universite_id_fkey" FOREIGN KEY ("universite_id") REFERENCES "public"."universites"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_post_id_fkey" FOREIGN KEY ("post_id") REFERENCES "public"."posts"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."likes"
    ADD CONSTRAINT "likes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."mandats"
    ADD CONSTRAINT "mandats_utilisateur_id_fkey" FOREIGN KEY ("utilisateur_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."mandats"
    ADD CONSTRAINT "mandats_valide_par_fkey" FOREIGN KEY ("valide_par") REFERENCES "public"."profiles"("id");



ALTER TABLE ONLY "public"."message_lectures"
    ADD CONSTRAINT "message_lectures_message_id_fkey" FOREIGN KEY ("message_id") REFERENCES "public"."messages"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."message_lectures"
    ADD CONSTRAINT "message_lectures_utilisateur_id_fkey" FOREIGN KEY ("utilisateur_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."messages"
    ADD CONSTRAINT "messages_conversation_id_fkey" FOREIGN KEY ("conversation_id") REFERENCES "public"."conversations"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."messages"
    ADD CONSTRAINT "messages_expediteur_id_fkey" FOREIGN KEY ("expediteur_id") REFERENCES "auth"."users"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."messages"
    ADD CONSTRAINT "messages_reply_to_fkey" FOREIGN KEY ("reply_to") REFERENCES "public"."messages"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."posts"
    ADD CONSTRAINT "posts_auteur_id_fkey" FOREIGN KEY ("auteur_id") REFERENCES "public"."profiles"("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_departement_id_fkey" FOREIGN KEY ("departement_id") REFERENCES "public"."departements"("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_faculte_id_fkey" FOREIGN KEY ("faculte_id") REFERENCES "public"."facultes"("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY ("id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_portee_accordee_par_fkey" FOREIGN KEY ("portee_accordee_par") REFERENCES "public"."profiles"("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_promotion_id_fkey" FOREIGN KEY ("promotion_id") REFERENCES "public"."promotions"("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_universite_id_fkey" FOREIGN KEY ("universite_id") REFERENCES "public"."universites"("id");



ALTER TABLE ONLY "public"."promotions"
    ADD CONSTRAINT "promotions_departement_id_fkey" FOREIGN KEY ("departement_id") REFERENCES "public"."departements"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."suivis"
    ADD CONSTRAINT "suivis_abonne_id_fkey" FOREIGN KEY ("abonne_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."suivis"
    ADD CONSTRAINT "suivis_cible_id_fkey" FOREIGN KEY ("cible_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."user_tokens"
    ADD CONSTRAINT "user_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



CREATE POLICY "Envoyer un message si on appartient à la conversation" ON "public"."messages" FOR INSERT TO "authenticated" WITH CHECK ((("auth"."uid"() = "expediteur_id") AND (EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "messages"."conversation_id") AND ("conversation_membres"."user_id" = "auth"."uid"()))))));



CREATE POLICY "Les utilisateurs connectés peuvent ajouter un like" ON "public"."likes" FOR INSERT TO "authenticated" WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "Les utilisateurs connectés peuvent voir les likes" ON "public"."likes" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Les utilisateurs peuvent retirer leur propre like" ON "public"."likes" FOR DELETE TO "authenticated" USING (("auth"."uid"() = "user_id"));



CREATE POLICY "Lire les messages si on appartient à la conversation" ON "public"."messages" FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "messages"."conversation_id") AND ("conversation_membres"."user_id" = "auth"."uid"())))));



CREATE POLICY "Permettre la création de posts aux connectés" ON "public"."posts" FOR INSERT TO "authenticated" WITH CHECK (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Permettre la lecture aux utilisateurs authentifiés" ON "public"."documents" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Permettre la lecture des annonces aux connectés" ON "public"."annonces" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Permettre la lecture des posts aux connectés" ON "public"."posts" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Permettre la lecture des événements à tous" ON "public"."evenements" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Permettre la modification uniquement au créateur" ON "public"."annonces" FOR UPDATE TO "authenticated" USING (("auth"."uid"() = "delegue_id")) WITH CHECK (("auth"."uid"() = "delegue_id"));



CREATE POLICY "Permettre la modification uniquement à l'auteur" ON "public"."posts" FOR UPDATE TO "authenticated" USING (("auth"."uid"() = "auteur_id")) WITH CHECK (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Permettre la modification à l'organisateur" ON "public"."evenements" FOR UPDATE TO "authenticated" USING (("auth"."uid"() = "association_id")) WITH CHECK (("auth"."uid"() = "association_id"));



CREATE POLICY "Permettre la suppression uniquement au créateur" ON "public"."annonces" FOR DELETE TO "authenticated" USING (("auth"."uid"() = "delegue_id"));



CREATE POLICY "Permettre la suppression uniquement à l'auteur" ON "public"."documents" FOR DELETE TO "authenticated" USING (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Permettre la suppression uniquement à l'auteur" ON "public"."posts" FOR DELETE TO "authenticated" USING (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Permettre la suppression à l'organisateur" ON "public"."evenements" FOR DELETE TO "authenticated" USING (("auth"."uid"() = "association_id"));



CREATE POLICY "Seul l'auteur peut modifier son commentaire" ON "public"."document_commentaires" FOR UPDATE TO "authenticated" USING (("auth"."uid"() = "auteur_id")) WITH CHECK (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Seul l'auteur peut supprimer son commentaire" ON "public"."document_commentaires" FOR DELETE TO "authenticated" USING (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Utilisateurs connectés peuvent commenter" ON "public"."document_commentaires" FOR INSERT TO "authenticated" WITH CHECK (("auth"."uid"() = "auteur_id"));



CREATE POLICY "Utilisateurs connectés peuvent lire les commentaires" ON "public"."document_commentaires" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "acces_modification_conversations" ON "public"."conversations" FOR UPDATE USING (("public"."is_admin"() OR ((("type")::"text" = ANY ((ARRAY['association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying])::"text"[])) AND ("auth"."uid"() = "cree_par")) OR ((("type")::"text" = 'groupe'::"text") AND (EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "conversations"."id") AND ("conversation_membres"."user_id" = "auth"."uid"()) AND (("conversation_membres"."role")::"text" = 'admin'::"text")))))));



ALTER TABLE "public"."annonces" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "annonces_creation_delegues_mandat" ON "public"."annonces" FOR INSERT TO "authenticated" WITH CHECK ((("auth"."uid"() = "delegue_id") AND ("public"."is_admin"() OR (("public"."mon_role"() = 'delegue'::"text") AND "public"."a_mandat_actif"()))));



CREATE POLICY "commentaires_insertion" ON "public"."document_commentaires" FOR INSERT WITH CHECK ((("auth"."uid"() IS NOT NULL) AND ("auteur_id" = "auth"."uid"())));



CREATE POLICY "commentaires_insertion_proprio" ON "public"."commentaires_posts" FOR INSERT WITH CHECK (("auth"."uid"() = "auteur_id"));



CREATE POLICY "commentaires_lecture" ON "public"."document_commentaires" FOR SELECT USING (("auth"."uid"() IS NOT NULL));



CREATE POLICY "commentaires_lecture_publique" ON "public"."commentaires_posts" FOR SELECT USING (("auth"."uid"() IS NOT NULL));



CREATE POLICY "commentaires_modification_proprio" ON "public"."commentaires_posts" FOR UPDATE USING (("auth"."uid"() = "auteur_id")) WITH CHECK (("auth"."uid"() = "auteur_id"));



ALTER TABLE "public"."commentaires_posts" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "commentaires_suppression_proprio" ON "public"."commentaires_posts" FOR DELETE USING (("auth"."uid"() = "auteur_id"));



CREATE POLICY "commentaires_suppression_proprio" ON "public"."document_commentaires" FOR DELETE USING (("auteur_id" = "auth"."uid"()));



ALTER TABLE "public"."conversation_membres" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."conversations" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "creation_conversations_selon_type" ON "public"."conversations" FOR INSERT WITH CHECK (((("auth"."uid"() = "cree_par") OR "public"."is_admin"()) AND
CASE "type"
    WHEN 'association'::"text" THEN (EXISTS ( SELECT 1
       FROM "public"."profiles"
      WHERE (("profiles"."id" = "auth"."uid"()) AND ("profiles"."role" = ANY (ARRAY['association'::"public"."user_role", 'admin'::"public"."user_role"])))))
    WHEN 'communautaire'::"text" THEN (EXISTS ( SELECT 1
       FROM "public"."profiles"
      WHERE (("profiles"."id" = "auth"."uid"()) AND ((("profiles"."statut_etudiant")::"text" = 'annonceur'::"text") OR ("profiles"."role" = 'admin'::"public"."user_role")))))
    WHEN 'partenaire'::"text" THEN "public"."is_admin"()
    ELSE ("auth"."uid"() = "cree_par")
END));



ALTER TABLE "public"."demandes_adhesion" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "demandes_adhesion_creation" ON "public"."demandes_adhesion" FOR INSERT WITH CHECK ((("auth"."uid"() = "demandeur_id") AND (EXISTS ( SELECT 1
   FROM "public"."conversations" "c"
  WHERE (("c"."id" = "demandes_adhesion"."conversation_id") AND (("c"."statut_validation")::"text" = ANY ((ARRAY['auto'::character varying, 'valide'::character varying])::"text"[])) AND ("c"."archive" = false) AND (("c"."mode_adhesion")::"text" = 'sur_demande'::"text")))) AND (NOT (EXISTS ( SELECT 1
   FROM "public"."conversation_membres" "cm"
  WHERE (("cm"."conversation_id" = "demandes_adhesion"."conversation_id") AND ("cm"."user_id" = "auth"."uid"())))))));



CREATE POLICY "demandes_adhesion_lecture" ON "public"."demandes_adhesion" FOR SELECT USING ((("auth"."uid"() = "demandeur_id") OR "public"."is_admin"() OR (EXISTS ( SELECT 1
   FROM "public"."conversations" "c"
  WHERE (("c"."id" = "demandes_adhesion"."conversation_id") AND ("c"."cree_par" = "auth"."uid"()))))));



CREATE POLICY "demandes_adhesion_traitement" ON "public"."demandes_adhesion" FOR UPDATE USING (("public"."is_admin"() OR (EXISTS ( SELECT 1
   FROM "public"."conversations" "c"
  WHERE (("c"."id" = "demandes_adhesion"."conversation_id") AND ("c"."cree_par" = "auth"."uid"()))))));



ALTER TABLE "public"."demandes_badge" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "demandes_badge_creation" ON "public"."demandes_badge" FOR INSERT WITH CHECK ((("auth"."uid"() = "demandeur_id") AND (("statut")::"text" = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying])::"text"[]))));



CREATE POLICY "demandes_badge_lecture" ON "public"."demandes_badge" FOR SELECT USING ((("auth"."uid"() = "demandeur_id") OR "public"."is_admin"()));



CREATE POLICY "demandes_badge_modification_admin" ON "public"."demandes_badge" FOR UPDATE USING ("public"."is_admin"());



ALTER TABLE "public"."departements" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "departements_ecriture_admin" ON "public"."departements" USING ("public"."is_admin"());



CREATE POLICY "departements_lecture_publique" ON "public"."departements" FOR SELECT USING (true);



ALTER TABLE "public"."document_commentaires" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."documents" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "documents_ajout_mandat_ou_association" ON "public"."documents" FOR INSERT TO "authenticated" WITH CHECK ((("auth"."uid"() = "auteur_id") AND ("public"."is_admin"() OR ("public"."mon_role"() = 'association'::"text") OR (("public"."mon_role"() = 'delegue'::"text") AND "public"."a_mandat_actif"()))));



ALTER TABLE "public"."evenements" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "evenements_creation_associations" ON "public"."evenements" FOR INSERT TO "authenticated" WITH CHECK ((("auth"."uid"() = "association_id") AND ("public"."mon_role"() = ANY (ARRAY['association'::"text", 'admin'::"text"]))));



ALTER TABLE "public"."facultes" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "facultes_ecriture_admin" ON "public"."facultes" USING ("public"."is_admin"());



CREATE POLICY "facultes_lecture_publique" ON "public"."facultes" FOR SELECT USING (true);



CREATE POLICY "lectures_insertion_proprio" ON "public"."message_lectures" FOR INSERT WITH CHECK (("auth"."uid"() = "utilisateur_id"));



CREATE POLICY "lectures_lecture_publique" ON "public"."message_lectures" FOR SELECT USING (("auth"."uid"() IS NOT NULL));



ALTER TABLE "public"."likes" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."mandats" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "mandats_creation_admin_uniquement" ON "public"."mandats" FOR INSERT WITH CHECK ("public"."is_admin"());



CREATE POLICY "mandats_lecture_publique" ON "public"."mandats" FOR SELECT USING (true);



CREATE POLICY "mandats_modification_admin_uniquement" ON "public"."mandats" FOR UPDATE USING ("public"."is_admin"());



CREATE POLICY "membres_envoient_messages" ON "public"."messages" FOR INSERT TO "authenticated" WITH CHECK ((("expediteur_id" = "auth"."uid"()) AND (EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "messages"."conversation_id") AND ("conversation_membres"."user_id" = "auth"."uid"()))))));



CREATE POLICY "membres_lisent_membres" ON "public"."conversation_membres" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "membres_quittent_groupe" ON "public"."conversation_membres" FOR DELETE TO "authenticated" USING (("user_id" = "auth"."uid"()));



CREATE POLICY "membres_voient_conversations" ON "public"."conversations" FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "conversations"."id") AND ("conversation_membres"."user_id" = "auth"."uid"())))) OR ("auth"."uid"() = "cree_par")));



CREATE POLICY "membres_voient_messages" ON "public"."messages" FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "messages"."conversation_id") AND ("conversation_membres"."user_id" = "auth"."uid"())))));



ALTER TABLE "public"."message_lectures" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."messages" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "messages_lecture_membres" ON "public"."messages" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM "public"."conversation_membres"
  WHERE (("conversation_membres"."conversation_id" = "messages"."conversation_id") AND ("conversation_membres"."user_id" = "auth"."uid"())))));



ALTER TABLE "public"."migration_profils_log" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."posts" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "profiles_insertion_propre" ON "public"."profiles" FOR INSERT TO "authenticated" WITH CHECK (("auth"."uid"() = "id"));



CREATE POLICY "profiles_lecture_connectes" ON "public"."profiles" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "profiles_modification_propre" ON "public"."profiles" FOR UPDATE TO "authenticated" USING (("auth"."uid"() = "id")) WITH CHECK (("auth"."uid"() = "id"));



ALTER TABLE "public"."promotions" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "promotions_ecriture_admin" ON "public"."promotions" USING ("public"."is_admin"());



CREATE POLICY "promotions_lecture_publique" ON "public"."promotions" FOR SELECT USING (true);



CREATE POLICY "rejoindre_canal_libre" ON "public"."conversation_membres" FOR INSERT TO "authenticated" WITH CHECK (((("auth"."uid"() = "user_id") AND (("role")::"text" = 'membre'::"text") AND (EXISTS ( SELECT 1
   FROM "public"."conversations" "c"
  WHERE (("c"."id" = "conversation_membres"."conversation_id") AND (("c"."statut_validation")::"text" = ANY ((ARRAY['auto'::character varying, 'valide'::character varying])::"text"[])) AND ("c"."archive" = false) AND (("c"."mode_adhesion")::"text" = 'libre'::"text"))))) OR (EXISTS ( SELECT 1
   FROM "public"."conversations" "c"
  WHERE (("c"."id" = "conversation_membres"."conversation_id") AND ("c"."cree_par" = "auth"."uid"())))) OR "public"."is_admin"()));



ALTER TABLE "public"."suivis" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "suivis_insertion_proprio" ON "public"."suivis" FOR INSERT WITH CHECK (("auth"."uid"() = "abonne_id"));



CREATE POLICY "suivis_lecture_publique" ON "public"."suivis" FOR SELECT USING (("auth"."uid"() IS NOT NULL));



CREATE POLICY "suivis_suppression_proprio" ON "public"."suivis" FOR DELETE USING (("auth"."uid"() = "abonne_id"));



CREATE POLICY "tokens_insertion_proprio" ON "public"."user_tokens" FOR INSERT WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "tokens_lecture_proprio" ON "public"."user_tokens" FOR SELECT USING (("auth"."uid"() = "user_id"));



CREATE POLICY "tokens_maj_proprio" ON "public"."user_tokens" FOR UPDATE USING (("auth"."uid"() = "user_id")) WITH CHECK (("auth"."uid"() = "user_id"));



CREATE POLICY "tokens_suppression_proprio" ON "public"."user_tokens" FOR DELETE USING (("auth"."uid"() = "user_id"));



ALTER TABLE "public"."universites" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "universites_ecriture_admin" ON "public"."universites" USING ("public"."is_admin"());



CREATE POLICY "universites_lecture_publique" ON "public"."universites" FOR SELECT USING (true);



ALTER TABLE "public"."user_tokens" ENABLE ROW LEVEL SECURITY;




ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";






ALTER PUBLICATION "supabase_realtime" ADD TABLE ONLY "public"."commentaires_posts";



ALTER PUBLICATION "supabase_realtime" ADD TABLE ONLY "public"."demandes_adhesion";



ALTER PUBLICATION "supabase_realtime" ADD TABLE ONLY "public"."messages";



GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";

























































































































































GRANT ALL ON FUNCTION "public"."a_mandat_actif"() TO "anon";
GRANT ALL ON FUNCTION "public"."a_mandat_actif"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."a_mandat_actif"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."annuler_migration_profils"("p_lot" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."annuler_migration_profils"("p_lot" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."appliquer_limite_par_defaut"() TO "anon";
GRANT ALL ON FUNCTION "public"."appliquer_limite_par_defaut"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."appliquer_limite_par_defaut"() TO "service_role";



GRANT ALL ON FUNCTION "public"."appliquer_validation_badge"() TO "anon";
GRANT ALL ON FUNCTION "public"."appliquer_validation_badge"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."appliquer_validation_badge"() TO "service_role";



GRANT ALL ON FUNCTION "public"."archiver_canaux_inactifs"() TO "anon";
GRANT ALL ON FUNCTION "public"."archiver_canaux_inactifs"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."archiver_canaux_inactifs"() TO "service_role";



GRANT ALL ON FUNCTION "public"."basculer_epingle"("document_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."basculer_epingle"("document_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."basculer_epingle"("document_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."compter_abonnements"("p_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."compter_abonnements"("p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."compter_abonnements"("p_user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."compter_abonnes"("p_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."compter_abonnes"("p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."compter_abonnes"("p_user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."declencher_modifie_le"() TO "anon";
GRANT ALL ON FUNCTION "public"."declencher_modifie_le"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."declencher_modifie_le"() TO "service_role";



GRANT ALL ON TABLE "public"."conversations" TO "anon";
GRANT ALL ON TABLE "public"."conversations" TO "authenticated";
GRANT ALL ON TABLE "public"."conversations" TO "service_role";



GRANT ALL ON FUNCTION "public"."decouvrir_communautes"("p_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."decouvrir_communautes"("p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."decouvrir_communautes"("p_user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."decrementer_like"("post_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."decrementer_like"("post_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."decrementer_like"("post_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."empecher_modification_type_et_statut"() TO "anon";
GRANT ALL ON FUNCTION "public"."empecher_modification_type_et_statut"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."empecher_modification_type_et_statut"() TO "service_role";



GRANT ALL ON FUNCTION "public"."expirer_mandats_perimes"() TO "anon";
GRANT ALL ON FUNCTION "public"."expirer_mandats_perimes"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."expirer_mandats_perimes"() TO "service_role";



GRANT ALL ON FUNCTION "public"."forcer_valeurs_inscription"() TO "anon";
GRANT ALL ON FUNCTION "public"."forcer_valeurs_inscription"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."forcer_valeurs_inscription"() TO "service_role";



GRANT ALL ON FUNCTION "public"."incrementer_like"("post_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."incrementer_like"("post_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."incrementer_like"("post_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."incrementer_telechargement"("document_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."incrementer_telechargement"("document_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."incrementer_telechargement"("document_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."incrementer_vue_annonce"("annonce_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."incrementer_vue_annonce"("annonce_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."incrementer_vue_annonce"("annonce_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."is_admin"() TO "anon";
GRANT ALL ON FUNCTION "public"."is_admin"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."is_admin"() TO "service_role";



GRANT ALL ON FUNCTION "public"."maj_commentaires_count"() TO "anon";
GRANT ALL ON FUNCTION "public"."maj_commentaires_count"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."maj_commentaires_count"() TO "service_role";



GRANT ALL ON FUNCTION "public"."maj_derniere_activite"() TO "anon";
GRANT ALL ON FUNCTION "public"."maj_derniere_activite"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."maj_derniere_activite"() TO "service_role";



GRANT ALL ON FUNCTION "public"."maj_derniere_publication"() TO "anon";
GRANT ALL ON FUNCTION "public"."maj_derniere_publication"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."maj_derniere_publication"() TO "service_role";



GRANT ALL ON FUNCTION "public"."maj_membres_count"() TO "anon";
GRANT ALL ON FUNCTION "public"."maj_membres_count"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."maj_membres_count"() TO "service_role";



GRANT ALL ON FUNCTION "public"."maj_updated_at"() TO "anon";
GRANT ALL ON FUNCTION "public"."maj_updated_at"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."maj_updated_at"() TO "service_role";



GRANT ALL ON FUNCTION "public"."marquer_message_lu"("p_message_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."marquer_message_lu"("p_message_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."marquer_message_lu"("p_message_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."marquer_message_lu"("message_id" "uuid", "user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."marquer_message_lu"("message_id" "uuid", "user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."marquer_message_lu"("message_id" "uuid", "user_id" "uuid") TO "service_role";



GRANT ALL ON FUNCTION "public"."marquer_tous_messages_lus"("p_conversation_id" "uuid", "p_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."marquer_tous_messages_lus"("p_conversation_id" "uuid", "p_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."marquer_tous_messages_lus"("p_conversation_id" "uuid", "p_user_id" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "public"."migrer_profils_hierarchie"("p_annee" "text", "p_dry_run" boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."migrer_profils_hierarchie"("p_annee" "text", "p_dry_run" boolean) TO "service_role";



GRANT ALL ON FUNCTION "public"."mon_role"() TO "anon";
GRANT ALL ON FUNCTION "public"."mon_role"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."mon_role"() TO "service_role";



GRANT ALL ON FUNCTION "public"."normaliser_texte"("p" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."normaliser_texte"("p" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."normaliser_texte"("p" "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."notifier_nouveau_document"() TO "anon";
GRANT ALL ON FUNCTION "public"."notifier_nouveau_document"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."notifier_nouveau_document"() TO "service_role";



GRANT ALL ON FUNCTION "public"."poids_portee"("p_portee" character varying) TO "anon";
GRANT ALL ON FUNCTION "public"."poids_portee"("p_portee" character varying) TO "authenticated";
GRANT ALL ON FUNCTION "public"."poids_portee"("p_portee" character varying) TO "service_role";



GRANT ALL ON FUNCTION "public"."proteger_colonnes_profil"() TO "anon";
GRANT ALL ON FUNCTION "public"."proteger_colonnes_profil"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."proteger_colonnes_profil"() TO "service_role";



GRANT ALL ON FUNCTION "public"."traiter_demande_adhesion"() TO "anon";
GRANT ALL ON FUNCTION "public"."traiter_demande_adhesion"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."traiter_demande_adhesion"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verifier_cible_diffusion"() TO "anon";
GRANT ALL ON FUNCTION "public"."verifier_cible_diffusion"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verifier_cible_diffusion"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verifier_cible_mandat"() TO "anon";
GRANT ALL ON FUNCTION "public"."verifier_cible_mandat"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verifier_cible_mandat"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verifier_droit_portee"() TO "anon";
GRANT ALL ON FUNCTION "public"."verifier_droit_portee"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verifier_droit_portee"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verifier_limite_membres"() TO "anon";
GRANT ALL ON FUNCTION "public"."verifier_limite_membres"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verifier_limite_membres"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verifier_portee_demandee"() TO "anon";
GRANT ALL ON FUNCTION "public"."verifier_portee_demandee"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verifier_portee_demandee"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verifier_quota_communautaire"() TO "anon";
GRANT ALL ON FUNCTION "public"."verifier_quota_communautaire"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verifier_quota_communautaire"() TO "service_role";



GRANT ALL ON FUNCTION "public"."verrouiller_demande_apres_soumission"() TO "anon";
GRANT ALL ON FUNCTION "public"."verrouiller_demande_apres_soumission"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."verrouiller_demande_apres_soumission"() TO "service_role";


















GRANT ALL ON TABLE "public"."annonces" TO "anon";
GRANT ALL ON TABLE "public"."annonces" TO "authenticated";
GRANT ALL ON TABLE "public"."annonces" TO "service_role";



GRANT ALL ON TABLE "public"."commentaires_posts" TO "anon";
GRANT ALL ON TABLE "public"."commentaires_posts" TO "authenticated";
GRANT ALL ON TABLE "public"."commentaires_posts" TO "service_role";



GRANT ALL ON TABLE "public"."conversation_membres" TO "anon";
GRANT ALL ON TABLE "public"."conversation_membres" TO "authenticated";
GRANT ALL ON TABLE "public"."conversation_membres" TO "service_role";



GRANT ALL ON TABLE "public"."demandes_adhesion" TO "anon";
GRANT ALL ON TABLE "public"."demandes_adhesion" TO "authenticated";
GRANT ALL ON TABLE "public"."demandes_adhesion" TO "service_role";



GRANT ALL ON TABLE "public"."demandes_badge" TO "anon";
GRANT ALL ON TABLE "public"."demandes_badge" TO "authenticated";
GRANT ALL ON TABLE "public"."demandes_badge" TO "service_role";



GRANT ALL ON TABLE "public"."departements" TO "anon";
GRANT ALL ON TABLE "public"."departements" TO "authenticated";
GRANT ALL ON TABLE "public"."departements" TO "service_role";



GRANT ALL ON TABLE "public"."document_commentaires" TO "anon";
GRANT ALL ON TABLE "public"."document_commentaires" TO "authenticated";
GRANT ALL ON TABLE "public"."document_commentaires" TO "service_role";



GRANT ALL ON TABLE "public"."documents" TO "anon";
GRANT ALL ON TABLE "public"."documents" TO "authenticated";
GRANT ALL ON TABLE "public"."documents" TO "service_role";



GRANT ALL ON TABLE "public"."evenements" TO "anon";
GRANT ALL ON TABLE "public"."evenements" TO "authenticated";
GRANT ALL ON TABLE "public"."evenements" TO "service_role";



GRANT ALL ON TABLE "public"."facultes" TO "anon";
GRANT ALL ON TABLE "public"."facultes" TO "authenticated";
GRANT ALL ON TABLE "public"."facultes" TO "service_role";



GRANT ALL ON TABLE "public"."likes" TO "anon";
GRANT ALL ON TABLE "public"."likes" TO "authenticated";
GRANT ALL ON TABLE "public"."likes" TO "service_role";



GRANT ALL ON TABLE "public"."mandats" TO "anon";
GRANT ALL ON TABLE "public"."mandats" TO "authenticated";
GRANT ALL ON TABLE "public"."mandats" TO "service_role";



GRANT ALL ON TABLE "public"."message_lectures" TO "anon";
GRANT ALL ON TABLE "public"."message_lectures" TO "authenticated";
GRANT ALL ON TABLE "public"."message_lectures" TO "service_role";



GRANT ALL ON TABLE "public"."messages" TO "anon";
GRANT ALL ON TABLE "public"."messages" TO "authenticated";
GRANT ALL ON TABLE "public"."messages" TO "service_role";



GRANT ALL ON TABLE "public"."migration_profils_log" TO "service_role";



GRANT ALL ON SEQUENCE "public"."migration_profils_log_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."migration_profils_log_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."migration_profils_log_id_seq" TO "service_role";



GRANT ALL ON TABLE "public"."posts" TO "anon";
GRANT ALL ON TABLE "public"."posts" TO "authenticated";
GRANT ALL ON TABLE "public"."posts" TO "service_role";



GRANT ALL ON TABLE "public"."profiles" TO "anon";
GRANT ALL ON TABLE "public"."profiles" TO "authenticated";
GRANT ALL ON TABLE "public"."profiles" TO "service_role";



GRANT ALL ON TABLE "public"."promotions" TO "anon";
GRANT ALL ON TABLE "public"."promotions" TO "authenticated";
GRANT ALL ON TABLE "public"."promotions" TO "service_role";



GRANT ALL ON TABLE "public"."suivis" TO "anon";
GRANT ALL ON TABLE "public"."suivis" TO "authenticated";
GRANT ALL ON TABLE "public"."suivis" TO "service_role";



GRANT ALL ON TABLE "public"."universites" TO "anon";
GRANT ALL ON TABLE "public"."universites" TO "authenticated";
GRANT ALL ON TABLE "public"."universites" TO "service_role";



GRANT ALL ON TABLE "public"."user_tokens" TO "anon";
GRANT ALL ON TABLE "public"."user_tokens" TO "authenticated";
GRANT ALL ON TABLE "public"."user_tokens" TO "service_role";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";































