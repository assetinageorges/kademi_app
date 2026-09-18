SET local check_function_bodies = off;

DROP POLICY "acces_modification_conversations" ON "public"."conversations";

DROP POLICY "creation_conversations_selon_type" ON "public"."conversations";

DROP POLICY "demandes_badge_creation" ON "public"."demandes_badge";

DROP TRIGGER "trig_attente_partenaire" ON "public"."conversations";

DROP INDEX "public"."idx_demandes_badge_statut_en_attente";

ALTER TABLE "public"."conversations"
  DROP CONSTRAINT "conversations_statut_validation_check";

ALTER TABLE "public"."conversations"
  DROP CONSTRAINT "conversations_type_check";

ALTER TABLE "public"."demandes_badge"
  DROP CONSTRAINT "demandes_badge_statut_check";

ALTER TABLE "public"."demandes_badge"
  DROP CONSTRAINT "demandes_badge_traitement_coherent";

ALTER TABLE "public"."demandes_badge"
  DROP CONSTRAINT "demandes_badge_type_demande_check";

ALTER TABLE "public"."demandes_badge"
  DROP CONSTRAINT "demandes_badge_type_facturation_check";

ALTER TABLE "public"."mandats"
  DROP CONSTRAINT "mandats_portee_check";

ALTER TABLE "public"."mandats"
  DROP CONSTRAINT "mandats_statut_check";

ALTER TABLE "public"."profiles"
  DROP CONSTRAINT "profiles_statut_etudiant_check";

DROP FUNCTION "public"."forcer_attente_partenaire"();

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

CREATE OR REPLACE FUNCTION public.appliquer_validation_badge()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
  AS $function$
begin
  if new.statut != 'valide' or old.statut = 'valide' then
    return new;
  end if;

  if new.type_demande = 'partenaire' and old.statut != 'payee' then
    raise exception 'Une demande partenaire doit être marquée payée avant validation.';
  end if;

  if new.type_demande = 'communautaire' then
    update profiles set statut_etudiant = 'annonceur'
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
      new.traite_le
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

CREATE OR REPLACE FUNCTION public.verifier_cible_mandat()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
  AS $function$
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

CREATE OR REPLACE FUNCTION public.verrouiller_demande_apres_soumission()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$
begin
  if old.statut not in ('soumise', 'paiement_requis') and not public.is_admin() then
    raise exception 'Cette demande ne peut plus être modifiée par le demandeur.';
  end if;
  return new;
end;
$function$;

ALTER TABLE "public"."conversations"
  ADD CONSTRAINT "conversations_statut_validation_check"
    CHECK
    (((statut_validation)::text = ANY ((ARRAY['auto'::character varying, 'en_attente'::character varying, 'valide'::character varying, 'rejete'::character varying])::text[])));

ALTER TABLE "public"."conversations"
  ADD CONSTRAINT "conversations_type_check"
    CHECK
    (((type)::text = ANY ((ARRAY['direct'::character varying, 'groupe'::character varying, 'association'::character varying, 'communautaire'::character varying,
    'partenaire'::character varying])::text[])));

ALTER TABLE "public"."demandes_badge"
  ADD CONSTRAINT "demandes_badge_statut_check"
    CHECK
    (((statut)::text = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying, 'payee'::character varying, 'en_attente_validation'::character varying,
    'valide'::character varying, 'rejete'::character varying])::text[])));

ALTER TABLE "public"."demandes_badge"
  ADD CONSTRAINT "demandes_badge_traitement_coherent" CHECK ((((statut)::text <> ALL ((ARRAY['valide'::character varying, 'rejete'::character varying])::text[])) OR ((traite_par IS
    NOT NULL) AND (traite_le IS NOT NULL))));

ALTER TABLE "public"."demandes_badge"
  ADD CONSTRAINT "demandes_badge_type_demande_check"
    CHECK
    (((type_demande)::text = ANY ((ARRAY['association'::character varying, 'communautaire'::character varying, 'partenaire'::character varying, 'delegue'::character
    varying])::text[])));

ALTER TABLE "public"."demandes_badge"
  ADD CONSTRAINT "demandes_badge_type_facturation_check" CHECK (((type_facturation)::text = ANY ((ARRAY['unique'::character varying, 'recurrente'::character varying])::text[])));

ALTER TABLE "public"."mandats"
  ADD CONSTRAINT "mandats_portee_check"
    CHECK (((portee)::text = ANY ((ARRAY['promotion'::character varying, 'parcours'::character varying, 'faculte'::character varying, 'general'::character varying])::text[])));

ALTER TABLE "public"."mandats"
  ADD CONSTRAINT "mandats_statut_check" CHECK (((statut)::text = ANY ((ARRAY['actif'::character varying, 'expire'::character varying, 'revoque'::character varying])::text[])));

ALTER TABLE "public"."profiles"
  ADD CONSTRAINT "profiles_statut_etudiant_check" CHECK (((statut_etudiant)::text = ANY ((ARRAY['simple'::character varying, 'annonceur'::character varying])::text[])));

CREATE INDEX idx_demandes_badge_statut_en_attente ON public.demandes_badge USING btree (type_demande, statut)
  WHERE
    ((statut)::text = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying, 'payee'::character varying, 'en_attente_validation'::character
    varying])::text[]));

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
  WITH CHECK ((((auth.uid() = cree_par) OR public.is_admin()) AND
CASE type
    WHEN 'association'::text THEN (EXISTS ( SELECT 1
       FROM public.profiles
      WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['association'::public.user_role, 'admin'::public.user_role])))))
    WHEN 'communautaire'::text THEN (EXISTS ( SELECT 1
       FROM public.profiles
      WHERE ((profiles.id = auth.uid()) AND (((profiles.statut_etudiant)::text = 'annonceur'::text) OR (profiles.role = 'admin'::public.user_role)))))
    WHEN 'partenaire'::text THEN public.is_admin()
    ELSE (auth.uid() = cree_par)
END));

CREATE POLICY "demandes_badge_creation" ON "public"."demandes_badge"
  FOR INSERT
  TO PUBLIC
  WITH CHECK (((auth.uid() = demandeur_id) AND ((statut)::text = ANY ((ARRAY['soumise'::character varying, 'paiement_requis'::character varying])::text[]))));

