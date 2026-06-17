// supabase/functions/envoyer-notification/index.ts
import { serve } from 'https://deno.land/std@0.177.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// ─── Types ───────────────────────────────────────────────────
interface PayloadNotification {
  cible_id: string        // ID de l'utilisateur qui a publié
  titre: string           // Titre de la notification
  corps: string           // Corps du message
  route?: string          // Route de navigation (ex: '/documents/abc')
  type: 'document' | 'story' | 'annonce' | 'follow'
}

interface FcmMessage {
  token: string
  notification: { title: string; body: string }
  data: Record<string, string>
  android: { priority: string }
  apns: { payload: { aps: { sound: string } } }
}

// ─── Obtenir un Access Token Google OAuth2 ───────────────────
async function obtenirAccessTokenGoogle(): Promise<string> {
  const clePrivee = Deno.env.get('FIREBASE_PRIVATE_KEY')!.replace(/\\n/g, '\n')
  const clientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')!

  const header = btoa(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  const maintenant = Math.floor(Date.now() / 1000)

  const payload = btoa(JSON.stringify({
    iss: clientEmail,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: maintenant,
    exp: maintenant + 3600,
  }))

  // Signer le JWT avec la clé privée Firebase
  const contenuJwt = `${header}.${payload}`
  const cle = await crypto.subtle.importKey(
    'pkcs8',
    _pemVersArrayBuffer(clePrivee),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  )

  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    cle,
    new TextEncoder().encode(contenuJwt),
  )

  const jwt = `${contenuJwt}.${btoa(String.fromCharCode(...new Uint8Array(signature)))}`

  // Échanger le JWT contre un access token
  const reponse = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  })

  const data = await reponse.json()
  return data.access_token
}

// ─── Envoyer un message FCM à un token ───────────────────────
async function envoyerFcm(
  accessToken: string,
  projetId: string,
  message: FcmMessage,
): Promise<{ succes: boolean; token: string }> {
  const url = `https://fcm.googleapis.com/v1/projects/${projetId}/messages:send`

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
  // Vérification méthode
  if (req.method !== 'POST') {
    return new Response('Méthode non autorisée', { status: 405 })
  }

  try {
    const body = await req.json()
    // ── Détection du format ──────────────────────────────────
    // Format Webhook Supabase : { type, table, record, old_record }
    // Format appel direct     : { cible_id, titre, corps, type, route }

    let cible_id: string
    let titre: string
    let corps: string
    let type: string
    let route: string

    if (body.record) {
      // ← Vient du Webhook Supabase (INSERT sur documents)
      const doc = body.record
      cible_id = doc.auteur_id
      titre    = `📄 Nouveau document de ${doc.auteur_nom}`
      corps    = doc.titre
      type     = 'document'
      route    = '/documents'

      console.log(`📥 Webhook reçu — document : ${doc.titre}`)
    } else {
      // ← Vient d'un appel direct Flutter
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

    // Client Supabase avec la clé service (accès admin)
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    // ① Récupérer tous les abonnés de la cible
    const { data: abonnes, error: erreurAbonnes } = await supabase
      .from('suivis')
      .select('abonne_id')
      .eq('cible_id', cible_id)

    if (erreurAbonnes) throw erreurAbonnes
    if (!abonnes || abonnes.length === 0) {
      return new Response(
        JSON.stringify({ message: 'Aucun abonné trouvé', envoyes: 0 }),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      )
    }

    const idsAbonnes = abonnes.map((a: { abonne_id: string }) => a.abonne_id)
    console.log(`📢 ${idsAbonnes.length} abonnés trouvés pour ${cible_id}`)

    // ② Récupérer les tokens FCM actifs de ces abonnés
    const { data: tokens, error: erreurTokens } = await supabase
      .from('user_tokens')
      .select('fcm_token, user_id, appareil_id')
      .in('user_id', idsAbonnes)
      .eq('actif', true)

    if (erreurTokens) throw erreurTokens
    if (!tokens || tokens.length === 0) {
      return new Response(
        JSON.stringify({ message: 'Aucun token actif trouvé', envoyes: 0 }),
        { status: 200, headers: { 'Content-Type': 'application/json' } },
      )
    }

    console.log(`🔑 ${tokens.length} tokens à notifier`)

    // ③ Obtenir l'access token Google OAuth2
    const accessToken = await obtenirAccessTokenGoogle()
    const projetId = Deno.env.get('FIREBASE_PROJECT_ID')!

    // ④ Envoyer les notifications en parallèle (par lots de 100)
    const resultats: { succes: boolean; token: string }[] = []
    const tailleLot = 100

    for (let i = 0; i < tokens.length; i += tailleLot) {
      const lot = tokens.slice(i, i + tailleLot)

      const promesses = lot.map((t: { fcm_token: string }) =>
        envoyerFcm(accessToken, projetId, {
          token: t.fcm_token,
          notification: { title: titre, body: corps },
          data: {
            type,
            cible_id,
            route: route ?? '/',
          },
          android: { priority: 'high' },
          apns: { payload: { aps: { sound: 'default' } } },
        })
      )

      const resultatsLot = await Promise.allSettled(promesses)
      resultatsLot.forEach((r) => {
        if (r.status === 'fulfilled') resultats.push(r.value)
      })
    }

    // ⑤ Désactiver les tokens invalides (token expiré / désinstallation)
    const tokensEchoues = resultats
      .filter((r) => !r.succes)
      .map((r) => r.token)

    if (tokensEchoues.length > 0) {
      await supabase
        .from('user_tokens')
        .update({ actif: false })
        .in('fcm_token', tokensEchoues)

      console.log(`🗑️ ${tokensEchoues.length} tokens invalides désactivés`)
    }

    const nbSucces = resultats.filter((r) => r.succes).length
    console.log(`✅ ${nbSucces}/${tokens.length} notifications envoyées`)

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

// ─── Helper : convertir PEM en ArrayBuffer ────────────────────
function _pemVersArrayBuffer(pem: string): ArrayBuffer {
  const base64 = pem
    .replace('-----BEGIN PRIVATE KEY-----', '')
    .replace('-----END PRIVATE KEY-----', '')
    .replace(/\s/g, '')
  const binaire = atob(base64)
  const buffer = new Uint8Array(binaire.length)
  for (let i = 0; i < binaire.length; i++) {
    buffer[i] = binaire.charCodeAt(i)
  }
  return buffer.buffer
}