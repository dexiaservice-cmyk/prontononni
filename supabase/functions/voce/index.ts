// ProntoNonni – funzione "voce": trasforma la risposta dell'assistente in una voce naturale (ElevenLabs).
// Segreti su Supabase: ELEVENLABS_API_KEY (obbligatorio), ELEVENLABS_VOICE_ID (facoltativo: la voce scelta).
// Se manca la chiave o qualcosa va storto, l'app usa la voce del telefono.
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  const key = Deno.env.get('ELEVENLABS_API_KEY') || Deno.env.get('elevenlabs_api_key');
  if (!key) return json({ error: 'voce non configurata' }, 503);
  let body: { text?: string } = {};
  try { body = await req.json(); } catch { return json({ error: 'richiesta non valida' }, 400); }
  const text = String(body.text || '').replace(/[*_#>`]/g, '').trim().slice(0, 1200);
  if (!text) return json({ error: 'testo vuoto' }, 400);
  const voice = Deno.env.get('ELEVENLABS_VOICE_ID') || 'zFA34HbdHBvF8WhlSusK' // Nora (italiano);
  const r = await fetch(`https://api.elevenlabs.io/v1/text-to-speech/${voice}?output_format=mp3_44100_64`, {
    method: 'POST',
    headers: { 'xi-api-key': key, 'content-type': 'application/json', accept: 'audio/mpeg' },
    body: JSON.stringify({ text, model_id: 'eleven_flash_v2_5', language_code: 'it', voice_settings: { stability: 0.55, similarity_boost: 0.8, style: 0.25, use_speaker_boost: true, speed: 0.92 } }),
  });
  if (!r.ok) { console.error('ElevenLabs', r.status, (await r.text()).slice(0, 300)); return json({ error: 'voce non disponibile' }, 502); }
  const buf = new Uint8Array(await r.arrayBuffer());
  let bin = ''; for (let i = 0; i < buf.length; i += 0x8000) bin += String.fromCharCode(...buf.subarray(i, i + 0x8000));
  return json({ audio: btoa(bin), type: 'audio/mpeg' });
});
