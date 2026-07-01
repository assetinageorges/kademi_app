import { serve } from 'https://deno.land/std@0.177.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ─── Types ───────────────────────────────────────────────────
interface FcmMessage {
  token: string
  notification: { title: string; body: string }
  data: Record<string, string>
  android: { priority: string }
  apns: { payload: { aps: { sound: string } } }
}

// ─── Obtenir un Access Token Google OAuth2 ───────────────────
async function obtenirAccessTokenGoogle(): Promise<string> {
  const clePriveeBrute = Deno.env.get('FIREBASE_PRIVATE_KEY')!
  const clientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')!

  // ← Nettoyage robuste de la clé
  const clePrivee = clePriveeBrute
    .replace(/\\n/g, '\n')      // \n textuels → vrais sauts de ligne
    .replace(/^"/, '')           // guillemet ouvrant éventuel
    .replace(/"$/, '')           // guillemet fermant éventuel
    .trim()

  console.log('🔑 Email service account :', clientEmail)
  console.log('🔑 Début clé :', clePrivee.substring(0, 50))

  const maintenant = Math.floor(Date.now() / 1000)

  // ← URL-safe Base64 sans padding (requis pour JWT)
  const base64url = (str: string) =>
    btoa(str).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, '')

  const header = base64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  const claims = base64url(JSON.stringify({
    iss: clientEmail,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: maintenant,
    exp: maintenant + 3600,
  }))

  const contenuJwt = `${header}.${claims}`

  // ← Import de la clé
  const cle = await crypto.subtle.importKey(
    'pkcs8',
    _pemVersArrayBuffer(clePrivee),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  )

  const signatureBuffer = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    cle,
    new TextEncoder().encode(contenuJwt),
  )

  // ← URL-safe Base64 pour la signature
  const signature = btoa(
    String.fromCharCode(...new Uint8Array(signatureBuffer))
  ).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, '')

  const jwt = `${contenuJwt}.${signature}`

  // Échange JWT → access token
  const reponse = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  })

  const data = await reponse.json()

  if (!data.access_token) {
    console.error('❌ Échec OAuth :', JSON.stringify(data))
    throw new Error(`OAuth failed: ${data.error_description ?? data.error}`)
  }

  console.log('✅ Access token obtenu')
  return data.access_token
}

// ─── Envoyer un message FCM à un token ───────────────────────
async function envoyerFcm(
  accessToken: string,
  projetId: string,
  message: FcmMessage,
): Promise<{ succes: boolean; token: string }> {
  const url =
    `https://fcm.googleapis.com/v1/projects/${projetId}/messages:send`

  const reponse = await fetch(url, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ message }),
  })

  if (!reponse.ok) {
    const erreur = await reponse.json()
    console.error(`❌ FCM erreur pour ${message.token}:`, erreur)
    return { succes: false, token: message.token }
  }

  return { succes: true, token: message.token }
}

// ─── Handler principal ────────────────────────────────────────
serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return new Response('Méthode non autorisée', { status: 405 })
  }

  try {
    const body = await req.json()

    // ── Détection du format ──────────────────────────────────
    let cible_id: string
    let titre: string
    let corps: string
    let type: string
    let route: string
    const payloadData: Record<string, string> = {}

    if (body.record) {
      // ← Webhook Supabase (INSERT sur documents)
      const doc = body.record
      cible_id = doc.auteur_id
      titre    = `📄 Nouveau document de ${doc.auteur_nom}`
      corps    = doc.titre
      type     = 'document'
      route    = '/documents'
      console.log(`📥 Webhook reçu — document : ${doc.titre}`)
    } else {
      // ← Appel direct Flutter
      cible_id = body.cible_id
      titre    = body.titre
      corps    = body.corps
      type     = body.type ?? 'document'
      route    = body.route ?? '/documents'
      console.log(`📥 Appel direct — cible : ${cible_id}`)
    }

    // Validation
    if (!cible_id || !titre || !corps) {
      return new Response(
        JSON.stringify({ erreur: 'Paramètres manquants' }),
        { status: 400, headers: { 'Content-Type': 'application/json' } },
      )
    }

    payloadData['type']     = type
    payloadData['cible_id'] = cible_id
    payloadData['route']    = route

    if (type === 'message' && body.conversation_id) {
      payloadData['conversation_id'] = body.conversation_id
      payloadData['expediteur_nom']  = body.expediteur_nom ?? ''
    }

    // Client Supabase admin
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    let idsDestinataires: string[] = []

    // 🎯 CORRECTION CRITIQUE : Tri des destinataires sans planter sur 'suivis'
    if (type === 'message' && body.destinataire_id) {
      // ← Cas A : Message direct (On prend l'ID fourni directement)
      idsDestinataires = [body.destinataire_id]
    } else {
      // ← Cas B : Document / Annonce globale
      // N'ayant pas de table 'suivis', on bascule sur une diffusion à TOUT LE MONDE
      console.log("📢 Mode Document : Récupération de tous les profils de l'application...")
      const { data: profs, error: erreurProfs } = await supabase
        .from('profiles')
        .select('id')

      if (erreurProfs) throw erreurProfs

      if (profs) {
        // On retient tout le monde sauf l'auteur du document lui-même
        idsDestinataires = profs
          .map((p: { id: string }) => p.id)
          .filter((id: string) => id !== cible_id)
      }
    }

    if (idsDestinataires.length === 0) {
      return new Response(
        JSON.stringify({ message: 'Aucun destinataire', envoyes: 0 }),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      )
    }

    console.log(`📢 ${idsDestinataires.length} destinataire(s) identifié(s)`)

    // ② Récupérer les tokens FCM actifs
    const { data: tokens, error: erreurTokens } = await supabase
      .from('user_tokens')
      .select('fcm_token, user_id, appareil_id')
      .in('user_id', idsDestinataires)
      .eq('actif', true)

    if (erreurTokens) throw erreurTokens
    if (!tokens || tokens.length === 0) {
      return new Response(
        JSON.stringify({ message: 'Aucun token actif', envoyes: 0 }),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      )
    }

    console.log(`🔑 ${tokens.length} tokens valides à notifier`)

    // ③ Access token Google
    const accessToken = await obtenirAccessTokenGoogle()
    const projetId = Deno.env.get('FIREBASE_PROJECT_ID')!

    // ④ Envoi par lots de 100
    const resultats: { succes: boolean; token: string }[] = []
    const tailleLot = 100

    for (let i = 0; i < tokens.length; i += tailleLot) {
      const lot = tokens.slice(i, i + tailleLot)

      const promesses = lot.map((t: { fcm_token: string }) =>
        envoyerFcm(accessToken, projetId, {
          token: t.fcm_token,
          notification: { title: titre, body: corps },
          data: payloadData,
          android: { priority: 'high' },
          apns: { payload: { aps: { sound: 'default' } } },
        })
      )

      const resultatsLot = await Promise.allSettled(promesses)
      resultatsLot.forEach((r) => {
        if (r.status === 'fulfilled') resultats.push(r.value)
      })
    }

    // ⑤ Désactiver les tokens invalides (nettoyage automatique)
    const tokensEchoues = resultats
      .filter((r) => !r.succes)
      .map((r) => r.token)

    if (tokensEchoues.length > 0) {
      await supabase
        .from('user_tokens')
        .update({ actif: false })
        .in('fcm_token', tokensEchoues)
      console.log(`🗑️ ${tokensEchoues.length} tokens obsolètes désactivés`)
    }

    const nbSucces = resultats.filter((r) => r.succes).length
    console.log(`✅ ${nbSucces}/${tokens.length} notifications envoyées avec succès`)

    return new Response(
      JSON.stringify({
        envoyes: nbSucces,
        echoues: tokensEchoues.length,
        total: tokens.length,
      }),
      { status: 200, headers: { 'Content-Type': 'application/json' } },
    )
  } catch (erreur) {
    console.error('❌ Erreur Edge Function:', erreur)
    return new Response(
      JSON.stringify({ erreur: String(erreur) }),
      { status: 500, headers: { 'Content-Type': 'application/json' } },
    )
  }
})

// ─── Helper PEM → ArrayBuffer (Version Blindée) ─────────────────
function _pemVersArrayBuffer(pem: string): ArrayBuffer {
  // Extraire uniquement le contenu Base64 entre les marqueurs
  const lignes = pem.split('\n')
  const base64 = lignes
    .filter(l =>
      !l.includes('-----BEGIN') &&
      !l.includes('-----END') &&
      l.trim().length > 0
    )
    .join('')
    .replace(/\s/g, '')

  const binaire = atob(base64)
  const buffer = new Uint8Array(binaire.length)
  for (let i = 0; i < binaire.length; i++) {
    buffer[i] = binaire.charCodeAt(i)
  }
  return buffer.buffer
}