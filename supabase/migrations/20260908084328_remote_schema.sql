SET local check_function_bodies = off;

CREATE EXTENSION "pg_net" SCHEMA "public";

CREATE TABLE "public"."annonces" (
  "id"               uuid                        NOT NULL DEFAULT gen_random_uuid(),
  "delegue_id"       uuid,
  "delegue_nom"      text                        NOT NULL,
  "titre"            text                        NOT NULL,
  "contenu"          text                        NOT NULL,
  "type"             text                        NOT NULL,
  "piece_jointe_url" text,
  "target_path"      text,
  "created_at"       timestamp without time zone DEFAULT now(),
  "vus_count"        integer                     DEFAULT 0,
  CONSTRAINT "annonces_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."annonces"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."commentaires_posts" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "post_id"     uuid                     NOT NULL,
  "auteur_id"   uuid                     NOT NULL,
  "contenu"     text                     NOT NULL,
  "reply_to"    uuid,
  "likes_count" integer                  DEFAULT 0,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "commentaires_posts_contenu_check" CHECK ((char_length(contenu) <= 500)),
  CONSTRAINT "commentaires_posts_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."commentaires_posts"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."conversation_membres" (
  "conversation_id" uuid                     NOT NULL,
  "user_id"         uuid                     NOT NULL,
  "user_nom"        character varying(255)   NOT NULL,
  "role"            character varying(50)    NOT NULL DEFAULT 'membre'::character varying,
  "joined_at"       timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "conversation_membres_pkey" PRIMARY KEY (conversation_id, user_id)
);

ALTER TABLE "public"."conversation_membres"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."conversation_membres"
  FORCE ROW LEVEL SECURITY;

CREATE TABLE "public"."conversations" (
  "id"                    uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "nom"                   text,
  "type"                  character varying(20)    NOT NULL,
  "photo_url"             text,
  "cree_par"              uuid,
  "dernier_message"       text,
  "derniere_activite"     timestamp with time zone NOT NULL DEFAULT now(),
  "created_at"            timestamp with time zone NOT NULL DEFAULT now(),
  "dernier_expediteur_id" uuid,
  "description"           text,
  "membres_count"         integer                  NOT NULL DEFAULT 0,
  "limite_membres"        integer,
  "statut_validation"     character varying        NOT NULL DEFAULT 'auto'::character varying,
  CONSTRAINT "conversations_pkey" PRIMARY KEY (id),
  CONSTRAINT "conversations_statut_validation_check"
    CHECK
    (((statut_validation)::text = ANY ((ARRAY['auto'::character varying, 'en_attente'::character varying, 'valide'::character varying, 'rejete'::character varying])::text[]))),
  CONSTRAINT "conversations_type_check"
    CHECK
    (((type)::text = ANY ((ARRAY['direct'::character varying, 'groupe'::character varying, 'association'::character varying, 'communautaire'::character varying,
    'partenaire'::character varying])::text[])))
);

ALTER TABLE "public"."conversations"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."conversations"
  FORCE ROW LEVEL SECURITY;

CREATE TABLE "public"."document_commentaires" (
  "id"           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "document_id"  uuid                     NOT NULL,
  "auteur_id"    uuid                     NOT NULL,
  "auteur_nom"   text                     NOT NULL,
  "auteur_photo" text,
  "contenu"      text                     NOT NULL,
  "likes"        integer                  NOT NULL DEFAULT 0,
  "created_at"   timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "document_commentaires_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."document_commentaires"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."documents" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "auteur_id"          uuid                     NOT NULL,
  "auteur_nom"         character varying(255)   NOT NULL,
  "titre"              character varying(255)   NOT NULL,
  "fichier_url"        text                     NOT NULL,
  "taille_octets"      bigint,
  "target_path"        text,
  "telechargements"    integer                  NOT NULL DEFAULT 0,
  "created_at"         timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  "epingle"            boolean                  DEFAULT false,
  "commentaires_count" integer                  DEFAULT 0,
  CONSTRAINT "documents_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."documents"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."evenements" (
  "id"                    uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "association_id"        uuid                     NOT NULL,
  "association_nom"       character varying(255)   NOT NULL,
  "association_photo_url" text,
  "titre"                 character varying(255)   NOT NULL,
  "description"           text                     NOT NULL DEFAULT ''::text,
  "lieu"                  character varying(255)   NOT NULL DEFAULT ''::character varying,
  "date_evenement"        timestamp with time zone NOT NULL,
  "affiche_url"           text,
  "participants_count"    integer                  NOT NULL DEFAULT 0,
  "public_cible"          character varying(100),
  "created_at"            timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "evenements_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."evenements"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."likes" (
  "user_id"    uuid                        NOT NULL,
  "post_id"    uuid                        NOT NULL,
  "created_at" timestamp without time zone DEFAULT now(),
  CONSTRAINT "likes_pkey" PRIMARY KEY (user_id, post_id),
  CONSTRAINT "unique_user_post_like" UNIQUE (user_id, post_id)
);

ALTER TABLE "public"."likes"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."mandats" (
  "id"               uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "utilisateur_id"   uuid                     NOT NULL,
  "type_mandat"      character varying        NOT NULL DEFAULT 'delegue'::character varying,
  "portee"           character varying        NOT NULL,
  "cible_id"         uuid,
  "est_titulaire"    boolean                  NOT NULL DEFAULT true,
  "annee_academique" character varying        NOT NULL,
  "debute_le"        timestamp with time zone NOT NULL DEFAULT now(),
  "expire_le"        timestamp with time zone NOT NULL,
  "statut"           character varying        NOT NULL DEFAULT 'actif'::character varying,
  "valide_par"       uuid,
  "valide_le"        timestamp with time zone,
  "created_at"       timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "mandats_cible_coherente" CHECK (((((portee)::text = 'general'::text) AND (cible_id IS NULL)) OR (((portee)::text <> 'general'::text) AND (cible_id IS NOT NULL)))),
  CONSTRAINT "mandats_pkey" PRIMARY KEY (id),
  CONSTRAINT "mandats_portee_check"
    CHECK (((portee)::text = ANY ((ARRAY['promotion'::character varying, 'parcours'::character varying, 'faculte'::character varying, 'general'::character varying])::text[]))),
  CONSTRAINT "mandats_statut_check" CHECK (((statut)::text = ANY ((ARRAY['actif'::character varying, 'expire'::character varying, 'revoque'::character varying])::text[]))),
  CONSTRAINT "mandats_type_mandat_check" CHECK (((type_mandat)::text = 'delegue'::text))
);

ALTER TABLE "public"."mandats"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."mandats"
  FORCE ROW LEVEL SECURITY;

CREATE TABLE "public"."message_lectures" (
  "message_id"     uuid                     NOT NULL,
  "utilisateur_id" uuid                     NOT NULL,
  "lu_le"          timestamp with time zone DEFAULT now(),
  CONSTRAINT "message_lectures_pkey" PRIMARY KEY (message_id, utilisateur_id)
);

ALTER TABLE "public"."message_lectures"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."messages" (
  "id"               uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "conversation_id"  uuid                     NOT NULL,
  "expediteur_id"    uuid,
  "expediteur_nom"   character varying(255)   NOT NULL,
  "expediteur_photo" text,
  "contenu"          text,
  "type"             character varying(20)    NOT NULL DEFAULT 'texte'::character varying,
  "image_url"        text,
  "reply_to"         uuid,
  "lu_par"           uuid[]                   NOT NULL DEFAULT '{}'::uuid[],
  "created_at"       timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "messages_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."messages"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."posts" (
  "id"                 uuid                        NOT NULL DEFAULT gen_random_uuid(),
  "auteur_id"          uuid,
  "auteur_nom"         text                        NOT NULL,
  "auteur_photo_url"   text,
  "contenu"            text                        NOT NULL,
  "image_url"          text,
  "likes_count"        integer                     DEFAULT 0,
  "commentaires_count" integer                     DEFAULT 0,
  "created_at"         timestamp without time zone DEFAULT now(),
  "role_auteur"        text                        DEFAULT 'etudiant'::text,
  "public_cible"       text,
  CONSTRAINT "posts_pkey" PRIMARY KEY (id)
);

ALTER TABLE "public"."posts"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."profiles" (
  "id"                uuid                     NOT NULL,
  "name"              text                     NOT NULL,
  "email"             text                     NOT NULL,
  "photo_url"         text,
  "university"        text,
  "domaine"           text,
  "departement"       text,
  "niveau"            text,
  "groups"            uuid[]                   DEFAULT '{}'::uuid[],
  "updated_at"        timestamp with time zone DEFAULT timezone('utc'::text, now()),
  "created_at"        timestamp with time zone DEFAULT timezone('utc'::text, now()),
  "couverture_url"    text,
  "statut_etudiant"   character varying        NOT NULL DEFAULT 'simple'::character varying,
  "est_premium"       boolean                  NOT NULL DEFAULT false,
  "premium_expire_le" timestamp with time zone,
  CONSTRAINT "profiles_pkey" PRIMARY KEY (id),
  CONSTRAINT "profiles_statut_etudiant_check" CHECK (((statut_etudiant)::text = ANY ((ARRAY['simple'::character varying, 'annonceur'::character varying])::text[])))
);

ALTER TABLE "public"."profiles"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."profiles"
  FORCE ROW LEVEL SECURITY;

CREATE TABLE "public"."suivis" (
  "id"         uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "abonne_id"  uuid                     NOT NULL,
  "cible_id"   uuid                     NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "suivis_pas_soi_meme" CHECK ((abonne_id <> cible_id)),
  CONSTRAINT "suivis_pkey" PRIMARY KEY (id),
  CONSTRAINT "suivis_unique" UNIQUE (abonne_id, cible_id)
);

ALTER TABLE "public"."suivis"
  ENABLE ROW LEVEL SECURITY;

CREATE TABLE "public"."user_tokens" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"     uuid                     NOT NULL,
  "fcm_token"   text                     NOT NULL,
  "plateforme"  text                     NOT NULL,
  "appareil_id" text                     NOT NULL,
  "actif"       boolean                  DEFAULT true,
  "created_at"  timestamp with time zone DEFAULT now(),
  "updated_at"  timestamp with time zone DEFAULT now(),
  CONSTRAINT "user_tokens_appareil_id_key" UNIQUE (appareil_id),
  CONSTRAINT "user_tokens_pkey" PRIMARY KEY (id),
  CONSTRAINT "user_tokens_plateforme_check" CHECK ((plateforme = ANY (ARRAY['android'::text, 'ios'::text, 'web'::text])))
);

ALTER TABLE "public"."user_tokens"
  ENABLE ROW LEVEL SECURITY;

CREATE TYPE "public"."type_fichier_enum" AS ENUM (
  'pdf',
  'image',
  'docx',
  'autre'
);

ALTER TABLE "public"."documents"
  ADD COLUMN "type_fichier" public.type_fichier_enum NOT NULL DEFAULT 'autre'::public.type_fichier_enum;

CREATE TYPE "public"."user_role" AS ENUM (
  'student',
  'delegate',
  'admin',
  'etudiant',
  'delegue',
  'association'
);

ALTER TABLE "public"."profiles"
  ADD COLUMN "role" public.user_role DEFAULT 'student'::public.user_role;

CREATE OR REPLACE FUNCTION public.appliquer_limite_par_defaut()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.basculer_epingle (
  document_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.compter_abonnements (
  p_user_id uuid
)
  RETURNS bigint
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  AS $function$
  SELECT COUNT(*) FROM public.suivis WHERE abonne_id = p_user_id;
$function$;

CREATE OR REPLACE FUNCTION public.compter_abonnes (
  p_user_id uuid
)
  RETURNS bigint
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  AS $function$
  SELECT COUNT(*) FROM public.suivis WHERE cible_id = p_user_id;
$function$;

CREATE OR REPLACE FUNCTION public.declencher_modifie_le()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  AS $function$
BEGIN
  NEW.modifie_le = NOW(); -- On injecte l'heure exacte du serveur Supabase
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.decrementer_like (
  post_id uuid
)
  RETURNS void
  LANGUAGE sql
  AS $function$
  update posts set likes_count = greatest(likes_count - 1, 0) where id = post_id;
$function$;

CREATE OR REPLACE FUNCTION public.empecher_modification_type_et_statut()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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

  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.expirer_mandats_perimes()
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
begin
  update mandats
  set statut = 'expire'
  where statut = 'actif'
    and expire_le < now();
end;
$function$;

CREATE OR REPLACE FUNCTION public.forcer_attente_partenaire()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
begin
  if new.type = 'partenaire' then
    new.statut_validation := 'en_attente';
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.incrementer_like (
  post_id uuid
)
  RETURNS void
  LANGUAGE sql
  AS $function$
  update posts set likes_count = likes_count + 1 where id = post_id;
$function$;

CREATE OR REPLACE FUNCTION public.incrementer_telechargement (
  document_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
BEGIN
  UPDATE public.documents
  SET telechargements = telechargements + 1
  WHERE id = document_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.incrementer_vue_annonce (
  annonce_id uuid
)
  RETURNS void
  LANGUAGE sql
  AS $function$
  update annonces set vus_count = vus_count + 1 where id = annonce_id;
$function$;

CREATE OR REPLACE FUNCTION public.is_admin()
  RETURNS boolean
  LANGUAGE sql
  SECURITY DEFINER
  AS $function$
  select exists (
    select 1 from profiles
    where id = auth.uid() and role = 'admin'
  );
$function$;

CREATE OR REPLACE FUNCTION public.maj_commentaires_count()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.maj_derniere_activite()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.maj_membres_count()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.maj_updated_at()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  AS $function$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.marquer_message_lu (
  p_message_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.marquer_message_lu (
  message_id uuid,
  user_id    uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public'
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.notifier_nouveau_document()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.verifier_limite_membres()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.verifier_quota_communautaire()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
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
$function$;

ALTER TABLE "public"."commentaires_posts"
  ADD CONSTRAINT "commentaires_posts_reply_to_fkey" FOREIGN KEY (reply_to) REFERENCES public.commentaires_posts(id) ON DELETE SET NULL;

ALTER TABLE "public"."conversation_membres"
  ADD CONSTRAINT "conversation_membres_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."conversations"
  ADD CONSTRAINT "conversations_cree_par_fkey" FOREIGN KEY (cree_par) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."conversations"
  ADD CONSTRAINT "conversations_dernier_expediteur_id_fkey" FOREIGN KEY (dernier_expediteur_id) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."conversation_membres"
  ADD CONSTRAINT "conversation_membres_conversation_id_fkey" FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;

ALTER TABLE "public"."document_commentaires"
  ADD CONSTRAINT "document_commentaires_auteur_id_fkey" FOREIGN KEY (auteur_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."documents"
  ADD CONSTRAINT "documents_auteur_id_fkey" FOREIGN KEY (auteur_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."document_commentaires"
  ADD CONSTRAINT "document_commentaires_document_id_fkey" FOREIGN KEY (document_id) REFERENCES public.documents(id) ON DELETE CASCADE;

ALTER TABLE "public"."evenements"
  ADD CONSTRAINT "evenements_association_id_fkey" FOREIGN KEY (association_id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE "public"."messages"
  ADD CONSTRAINT "messages_conversation_id_fkey" FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;

ALTER TABLE "public"."messages"
  ADD CONSTRAINT "messages_expediteur_id_fkey" FOREIGN KEY (expediteur_id) REFERENCES auth.users(id) ON DELETE SET NULL;

ALTER TABLE "public"."message_lectures"
  ADD CONSTRAINT "message_lectures_message_id_fkey" FOREIGN KEY (message_id) REFERENCES public.messages(id) ON DELETE CASCADE;

ALTER TABLE "public"."messages"
  ADD CONSTRAINT "messages_reply_to_fkey" FOREIGN KEY (reply_to) REFERENCES public.messages(id) ON DELETE SET NULL;

ALTER TABLE "public"."commentaires_posts"
  ADD CONSTRAINT "commentaires_posts_post_id_fkey" FOREIGN KEY (post_id) REFERENCES public.posts(id) ON DELETE CASCADE;

ALTER TABLE "public"."likes"
  ADD CONSTRAINT "likes_post_id_fkey" FOREIGN KEY (post_id) REFERENCES public.posts(id) ON DELETE CASCADE;

ALTER TABLE "public"."profiles"
  ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY (id) REFERENCES auth.users(id);

ALTER TABLE "public"."annonces"
  ADD CONSTRAINT "annonces_delegue_id_fkey" FOREIGN KEY (delegue_id) REFERENCES public.profiles(id);

ALTER TABLE "public"."commentaires_posts"
  ADD CONSTRAINT "commentaires_posts_auteur_id_fkey" FOREIGN KEY (auteur_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

ALTER TABLE "public"."likes"
  ADD CONSTRAINT "likes_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

ALTER TABLE "public"."mandats"
  ADD CONSTRAINT "mandats_utilisateur_id_fkey" FOREIGN KEY (utilisateur_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

ALTER TABLE "public"."mandats"
  ADD CONSTRAINT "mandats_valide_par_fkey" FOREIGN KEY (valide_par) REFERENCES public.profiles(id);

ALTER TABLE "public"."message_lectures"
  ADD CONSTRAINT "message_lectures_utilisateur_id_fkey" FOREIGN KEY (utilisateur_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

ALTER TABLE "public"."posts"
  ADD CONSTRAINT "posts_auteur_id_fkey" FOREIGN KEY (auteur_id) REFERENCES public.profiles(id);

ALTER TABLE "public"."suivis"
  ADD CONSTRAINT "suivis_abonne_id_fkey" FOREIGN KEY (abonne_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

ALTER TABLE "public"."suivis"
  ADD CONSTRAINT "suivis_cible_id_fkey" FOREIGN KEY (cible_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

ALTER TABLE "public"."user_tokens"
  ADD CONSTRAINT "user_tokens_user_id_fkey" FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

CREATE INDEX idx_annonces_created_at ON public.annonces USING btree (created_at DESC);

CREATE INDEX idx_commentaires_post_id ON public.commentaires_posts USING btree (post_id, created_at DESC);

CREATE INDEX idx_commentaires_reply_to ON public.commentaires_posts USING btree (reply_to);

CREATE INDEX idx_conversation_membres_admin_check ON public.conversation_membres USING btree (conversation_id, user_id, ROLE);

CREATE INDEX idx_conversations_derniere_activite ON public.conversations USING btree (derniere_activite DESC);

CREATE INDEX idx_doc_commentaires_document_id ON public.document_commentaires USING btree (document_id);

CREATE INDEX idx_doc_comments_doc_id ON public.document_commentaires USING btree (document_id, created_at);

CREATE INDEX idx_documents_auteur_id ON public.documents USING btree (auteur_id);

CREATE INDEX idx_documents_created_at ON public.documents USING btree (created_at DESC);

CREATE INDEX idx_evenements_created_at ON public.evenements USING btree (created_at DESC);

CREATE INDEX idx_evenements_date_evenement ON public.evenements USING btree (date_evenement);

CREATE UNIQUE INDEX idx_mandat_titulaire_unique_actif ON public.mandats USING btree (portee, COALESCE(cible_id, '00000000-0000-0000-0000-000000000000'::uuid))
  WHERE (((statut)::text = 'actif'::text) AND (est_titulaire = true));

CREATE INDEX idx_mandats_utilisateur_actif ON public.mandats USING btree (utilisateur_id)
  WHERE ((statut)::text = 'actif'::text);

CREATE INDEX idx_membres_user_id ON public.conversation_membres USING btree (user_id);

CREATE INDEX idx_message_lectures_msg_id ON public.message_lectures USING btree (message_id);

CREATE INDEX idx_messages_conversation_date ON public.messages USING btree (conversation_id, created_at DESC);

CREATE INDEX idx_posts_created_at ON public.posts USING btree (created_at DESC);

CREATE INDEX idx_suivis_abonne_id ON public.suivis USING btree (abonne_id);

CREATE INDEX idx_suivis_cible_id ON public.suivis USING btree (cible_id);

CREATE INDEX idx_user_tokens_user_id ON public.user_tokens USING btree (user_id)
  WHERE (actif = true);

CREATE TRIGGER trigger_actualiser_modifie_le
  BEFORE UPDATE ON public.commentaires_posts
  FOR EACH ROW
  EXECUTE FUNCTION public.declencher_modifie_le();

CREATE TRIGGER trigger_maj_commentaires
  AFTER INSERT OR DELETE ON public.commentaires_posts
  FOR EACH ROW
  EXECUTE FUNCTION public.maj_commentaires_count();

CREATE TRIGGER trig_maj_membres_count
  AFTER INSERT OR DELETE ON public.conversation_membres
  FOR EACH ROW
  EXECUTE FUNCTION public.maj_membres_count();

CREATE TRIGGER trig_verifier_limite
  BEFORE INSERT ON public.conversation_membres
  FOR EACH ROW
  EXECUTE FUNCTION public.verifier_limite_membres();

CREATE TRIGGER trig_attente_partenaire
  BEFORE INSERT ON public.conversations
  FOR EACH ROW
  EXECUTE FUNCTION public.forcer_attente_partenaire();

CREATE TRIGGER trig_limite_defaut
  BEFORE INSERT ON public.conversations
  FOR EACH ROW
  EXECUTE FUNCTION public.appliquer_limite_par_defaut();

CREATE TRIGGER trig_quota_communautaire
  BEFORE INSERT ON public.conversations
  FOR EACH ROW
  EXECUTE FUNCTION public.verifier_quota_communautaire();

CREATE TRIGGER trig_verrouiller_type_statut
  BEFORE UPDATE ON public.conversations
  FOR EACH ROW
  EXECUTE FUNCTION public.empecher_modification_type_et_statut();

CREATE TRIGGER trigger_notifier_document
  AFTER INSERT ON public.documents
  FOR EACH ROW
  EXECUTE FUNCTION public.notifier_nouveau_document();

CREATE TRIGGER trigger_maj_activite
  AFTER INSERT ON public.messages
  FOR EACH ROW
  EXECUTE FUNCTION public.maj_derniere_activite();

CREATE TRIGGER trigger_user_tokens_updated_at
  BEFORE UPDATE ON public.user_tokens
  FOR EACH ROW
  EXECUTE FUNCTION public.maj_updated_at();

CREATE POLICY "Permettre la création d'annonces aux délégués" ON "public"."annonces"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((auth.uid() = delegue_id));

CREATE POLICY "Permettre la lecture des annonces aux connectés" ON "public"."annonces"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "Permettre la modification uniquement au créateur" ON "public"."annonces"
  FOR UPDATE
  TO "authenticated"
  USING ((auth.uid() = delegue_id))
  WITH CHECK ((auth.uid() = delegue_id));

CREATE POLICY "Permettre la suppression uniquement au créateur" ON "public"."annonces"
  FOR DELETE
  TO "authenticated"
  USING ((auth.uid() = delegue_id));

CREATE POLICY "commentaires_insertion_proprio" ON "public"."commentaires_posts"
  FOR INSERT
  TO PUBLIC
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "commentaires_lecture_publique" ON "public"."commentaires_posts"
  FOR SELECT
  TO PUBLIC
  USING ((auth.uid() IS NOT NULL));

CREATE POLICY "commentaires_modification_proprio" ON "public"."commentaires_posts"
  FOR UPDATE
  TO PUBLIC
  USING ((auth.uid() = auteur_id))
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "commentaires_suppression_proprio" ON "public"."commentaires_posts"
  FOR DELETE
  TO PUBLIC
  USING ((auth.uid() = auteur_id));

CREATE POLICY "membres_insèrent_membres" ON "public"."conversation_membres"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (true);

CREATE POLICY "membres_lisent_membres" ON "public"."conversation_membres"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "membres_quittent_groupe" ON "public"."conversation_membres"
  FOR DELETE
  TO "authenticated"
  USING ((user_id = auth.uid()));

CREATE POLICY "acces_modification_conversations" ON "public"."conversations"
  FOR UPDATE
  TO PUBLIC
  USING
    ((public.is_admin() OR (((TYPE)::text = ANY ((ARRAY['association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying])::text[])) AND
    (auth.uid() = cree_par)) OR (((TYPE)::text = 'groupe'::text) AND (EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = conversations.id) AND (conversation_membres.user_id = auth.uid()) AND ((conversation_membres.role)::text = 'admin'::text)))))));

CREATE POLICY "creation_conversations_selon_type" ON "public"."conversations"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((auth.uid() = cree_par) AND
CASE type
    WHEN 'association'::text THEN (EXISTS ( SELECT 1
       FROM public.profiles
      WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['association'::public.user_role, 'admin'::public.user_role])))))
    WHEN 'communautaire'::text THEN (EXISTS ( SELECT 1
       FROM public.profiles
      WHERE ((profiles.id = auth.uid()) AND (((profiles.statut_etudiant)::text = 'annonceur'::text) OR (profiles.role = 'admin'::public.user_role)))))
    ELSE true
END));

CREATE POLICY "membres_voient_conversations" ON "public"."conversations"
  FOR SELECT
  TO "authenticated"
  USING (((EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = conversations.id) AND (conversation_membres.user_id = auth.uid())))) OR (auth.uid() = cree_par)));

CREATE POLICY "Seul l'auteur peut modifier son commentaire" ON "public"."document_commentaires"
  FOR UPDATE
  TO "authenticated"
  USING ((auth.uid() = auteur_id))
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "Seul l'auteur peut supprimer son commentaire" ON "public"."document_commentaires"
  FOR DELETE
  TO "authenticated"
  USING ((auth.uid() = auteur_id));

CREATE POLICY "Utilisateurs connectés peuvent commenter" ON "public"."document_commentaires"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "Utilisateurs connectés peuvent lire les commentaires" ON "public"."document_commentaires"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "commentaires_insertion" ON "public"."document_commentaires"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((auth.uid() IS NOT NULL) AND (auteur_id = auth.uid())));

CREATE POLICY "commentaires_lecture" ON "public"."document_commentaires"
  FOR SELECT
  TO PUBLIC
  USING ((auth.uid() IS NOT NULL));

CREATE POLICY "commentaires_suppression_proprio" ON "public"."document_commentaires"
  FOR DELETE
  TO PUBLIC
  USING ((auteur_id = auth.uid()));

CREATE POLICY "Permettre l'ajout de document aux authentifiés" ON "public"."documents"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "Permettre la lecture aux utilisateurs authentifiés" ON "public"."documents"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "Permettre la suppression uniquement à l'auteur" ON "public"."documents"
  FOR DELETE
  TO "authenticated"
  USING ((auth.uid() = auteur_id));

CREATE POLICY "Permettre la création aux associations" ON "public"."evenements"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((auth.uid() = association_id));

CREATE POLICY "Permettre la lecture des événements à tous" ON "public"."evenements"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "Permettre la modification à l'organisateur" ON "public"."evenements"
  FOR UPDATE
  TO "authenticated"
  USING ((auth.uid() = association_id))
  WITH CHECK ((auth.uid() = association_id));

CREATE POLICY "Permettre la suppression à l'organisateur" ON "public"."evenements"
  FOR DELETE
  TO "authenticated"
  USING ((auth.uid() = association_id));

CREATE POLICY "Les utilisateurs connectés peuvent ajouter un like" ON "public"."likes"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((auth.uid() = user_id));

CREATE POLICY "Les utilisateurs connectés peuvent voir les likes" ON "public"."likes"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "Les utilisateurs peuvent retirer leur propre like" ON "public"."likes"
  FOR DELETE
  TO "authenticated"
  USING ((auth.uid() = user_id));

CREATE POLICY "mandats_creation_admin_uniquement" ON "public"."mandats"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (public.is_admin());

CREATE POLICY "mandats_lecture_publique" ON "public"."mandats"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "mandats_modification_admin_uniquement" ON "public"."mandats"
  FOR UPDATE
  TO PUBLIC
  USING (public.is_admin());

CREATE POLICY "lectures_insertion_proprio" ON "public"."message_lectures"
  FOR INSERT
  TO PUBLIC
  WITH CHECK ((auth.uid() = utilisateur_id));

CREATE POLICY "lectures_lecture_publique" ON "public"."message_lectures"
  FOR SELECT
  TO PUBLIC
  USING ((auth.uid() IS NOT NULL));

CREATE POLICY "Envoyer un message si on appartient à la conversation" ON "public"."messages"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((auth.uid() = expediteur_id) AND (EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = messages.conversation_id) AND (conversation_membres.user_id = auth.uid()))))));

CREATE POLICY "Lire les messages si on appartient à la conversation" ON "public"."messages"
  FOR SELECT
  TO "authenticated"
  USING ((EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = messages.conversation_id) AND (conversation_membres.user_id = auth.uid())))));

CREATE POLICY "membres_envoient_messages" ON "public"."messages"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((expediteur_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = messages.conversation_id) AND (conversation_membres.user_id = auth.uid()))))));

CREATE POLICY "membres_voient_messages" ON "public"."messages"
  FOR SELECT
  TO "authenticated"
  USING ((EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = messages.conversation_id) AND (conversation_membres.user_id = auth.uid())))));

CREATE POLICY "messages_lecture_membres" ON "public"."messages"
  FOR SELECT
  TO PUBLIC
  USING ((EXISTS ( SELECT 1
   FROM public.conversation_membres
  WHERE ((conversation_membres.conversation_id = messages.conversation_id) AND (conversation_membres.user_id = auth.uid())))));

CREATE POLICY "Permettre la création de posts aux connectés" ON "public"."posts"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "Permettre la lecture des posts aux connectés" ON "public"."posts"
  FOR SELECT
  TO "authenticated"
  USING (true);

CREATE POLICY "Permettre la modification uniquement à l'auteur" ON "public"."posts"
  FOR UPDATE
  TO "authenticated"
  USING ((auth.uid() = auteur_id))
  WITH CHECK ((auth.uid() = auteur_id));

CREATE POLICY "Permettre la suppression uniquement à l'auteur" ON "public"."posts"
  FOR DELETE
  TO "authenticated"
  USING ((auth.uid() = auteur_id));

CREATE POLICY "Les profils sont visibles par tous" ON "public"."profiles"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "Les utilisateurs peuvent modifier leur propre profil" ON "public"."profiles"
  FOR UPDATE
  TO PUBLIC
  USING ((auth.uid() = id));

CREATE POLICY "Allow_Insert_For_Registration" ON "public"."profiles"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (true);

CREATE POLICY "Allow_Select_All" ON "public"."profiles"
  FOR SELECT
  TO PUBLIC
  USING (true);

CREATE POLICY "Allow_Update_Own_Profile" ON "public"."profiles"
  FOR UPDATE
  TO PUBLIC
  USING ((auth.uid() = id))
  WITH CHECK ((auth.uid() = id));

CREATE POLICY "suivis_insertion_proprio" ON "public"."suivis"
  FOR INSERT
  TO PUBLIC
  WITH CHECK ((auth.uid() = abonne_id));

CREATE POLICY "suivis_lecture_publique" ON "public"."suivis"
  FOR SELECT
  TO PUBLIC
  USING ((auth.uid() IS NOT NULL));

CREATE POLICY "suivis_suppression_proprio" ON "public"."suivis"
  FOR DELETE
  TO PUBLIC
  USING ((auth.uid() = abonne_id));

CREATE POLICY "tokens_insertion_proprio" ON "public"."user_tokens"
  FOR INSERT
  TO PUBLIC
  WITH CHECK ((auth.uid() = user_id));

CREATE POLICY "tokens_lecture_proprio" ON "public"."user_tokens"
  FOR SELECT
  TO PUBLIC
  USING ((auth.uid() = user_id));

CREATE POLICY "tokens_maj_proprio" ON "public"."user_tokens"
  FOR UPDATE
  TO PUBLIC
  USING ((auth.uid() = user_id))
  WITH CHECK ((auth.uid() = user_id));

CREATE POLICY "tokens_suppression_proprio" ON "public"."user_tokens"
  FOR DELETE
  TO PUBLIC
  USING ((auth.uid() = user_id));

CREATE POLICY "Autoriser l'upload pour les connectés" ON "storage"."objects"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((bucket_id = 'avatars'::text));

CREATE POLICY "Autoriser la suppression de son propre avatar" ON "storage"."objects"
  FOR DELETE
  TO PUBLIC
  USING (((bucket_id = 'avatars'::text) AND ((auth.uid())::text = (storage.foldername(name))[1])));

CREATE POLICY "Owner_Update_Delete_Policy" ON "storage"."objects"
  FOR ALL
  TO "authenticated"
  USING (((bucket_id = 'avatars'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));

CREATE POLICY "Public_View_Avatar_Policy" ON "storage"."objects"
  FOR SELECT
  TO PUBLIC
  USING ((bucket_id = 'avatars'::text));

CREATE POLICY "Upload_Avatar_Policy" ON "storage"."objects"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((bucket_id = 'avatars'::text));

CREATE POLICY "documents_lecture_publique" ON "storage"."objects"
  FOR SELECT
  TO PUBLIC
  USING ((bucket_id = 'documents'::text));

CREATE POLICY "documents_suppression_proprio" ON "storage"."objects"
  FOR DELETE
  TO PUBLIC
  USING (((bucket_id = 'documents'::text) AND (auth.uid() IS NOT NULL) AND (split_part(name, '/'::text, 1) = (auth.uid())::text)));

CREATE POLICY "documents_upload_delegue_asso" ON "storage"."objects"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((bucket_id = 'documents'::text) AND (auth.uid() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['delegue'::public.user_role, 'association'::public.user_role])))))));

CREATE POLICY "lecture_posts" ON "storage"."objects"
  FOR SELECT
  TO PUBLIC
  USING ((bucket_id = 'posts'::text));

CREATE POLICY "upload_posts" ON "storage"."objects"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((bucket_id = 'posts'::text));

ALTER PUBLICATION "supabase_realtime" ADD TABLE "public"."commentaires_posts";

ALTER PUBLICATION "supabase_realtime" ADD TABLE "public"."messages";

COMMENT ON EXTENSION "pg_net" IS 'Async HTTP';

GRANT EXECUTE ON FUNCTION "public"."appliquer_limite_par_defaut"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."basculer_epingle"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."compter_abonnements"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."compter_abonnes"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."declencher_modifie_le"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."decrementer_like"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."empecher_modification_type_et_statut"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."expirer_mandats_perimes"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."forcer_attente_partenaire"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."incrementer_like"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."incrementer_telechargement"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."incrementer_vue_annonce"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."is_admin"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."maj_commentaires_count"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."maj_derniere_activite"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."maj_membres_count"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."maj_updated_at"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."marquer_message_lu"(uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."marquer_message_lu"(uuid, uuid) TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."notifier_nouveau_document"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."verifier_limite_membres"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT EXECUTE ON FUNCTION "public"."verifier_quota_communautaire"() TO PUBLIC, "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."annonces" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."commentaires_posts" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."conversation_membres" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."conversations" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."document_commentaires" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."documents" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."evenements" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."likes" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."mandats" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."message_lectures" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."messages" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."posts" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."profiles" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."suivis" TO "anon", "authenticated", "postgres", "service_role";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."user_tokens" TO "anon", "authenticated", "postgres", "service_role";

GRANT USAGE ON TYPE "public"."type_fichier_enum" TO "postgres";

GRANT USAGE ON TYPE "public"."user_role" TO "postgres";

