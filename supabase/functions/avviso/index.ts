// ProntoNonni – funzione "avviso": quando una richiesta va a DEXIA Service, manda un'email all'operatore.
// Segreti su Supabase: RESEND_API_KEY (obbligatorio), AVVISO_EMAIL (facoltativo, destinatario; predefinito prontodexia@gmail.com),
// AVVISO_FROM (facoltativo, mittente; senza dominio verificato resta onboarding@resend.dev).
import { createClient } from 'npm:@supabase/supabase-js@2';
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });
const NEEDS: Record<string, string> = { spesa: 'La spesa', farmacia: 'Farmacia', passaggio: 'Un passaggio', compagnia: 'Compagnia', casa: 'Un lavoretto in casa', pulizie: 'Le pulizie', auto: "Lavaggio dell'auto", trainer: 'Personal trainer' };
const esc = (s: unknown) => String(s ?? '').replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]!));

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  const key = Deno.env.get('RESEND_API_KEY') || Deno.env.get('resend_API_KEY') || Deno.env.get('resend_api_key');
  if (!key) return json({ error: 'avviso non configurato' }, 503);
  let body: { id?: string } = {};
  try { body = await req.json(); } catch { return json({ error: 'richiesta non valida' }, 400); }
  if (!body.id) return json({ error: 'manca id' }, 400);
  const db = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const { data: r } = await db.from('requests').select('id, type, svc, status, created_at, families(nonno_name, address, zone)').eq('id', body.id).maybeSingle();
  // solo richieste vere, affidate a DEXIA e ancora da confermare
  if (!r || r.svc !== 'richiesta' || r.status === 'fatta') return json({ ok: false });
  // una sola email per richiesta (la chiamano sia il database sia le versioni vecchie dell'app)
  const { data: preso } = await db.from('requests').update({ avvisato_at: new Date().toISOString() }).eq('id', r.id).is('avvisato_at', null).select('id');
  if (!preso || !preso.length) return json({ ok: true, gia: true });
  const f: any = (r as any).families || {};
  const cosa = NEEDS[r.type] || 'Aiuto';
  const quando = new Date().toLocaleString('it-IT', { timeZone: 'Europe/Rome', dateStyle: 'short', timeStyle: 'short' });
  const dove = [f.address, f.zone].filter(Boolean).join(' – ') || 'indirizzo non indicato';
  const html = `<div style="font-family:Arial,sans-serif;font-size:17px;line-height:1.5">
<h2 style="margin:0 0 8px">Nuova richiesta per DEXIA Service</h2>
<p style="margin:0"><b>${esc(f.nonno_name || 'Un nonno')}</b> chiede: <b>${esc(cosa)}</b></p>
<p style="margin:6px 0">Dove: ${esc(dove)}<br>Quando: ${esc(quando)}</p>
<p style="margin:14px 0"><a href="https://prontononni.it/app/" style="background:#151515;color:#fff;padding:10px 18px;border-radius:999px;text-decoration:none;font-weight:bold">Apri ProntoNonni → Servizi</a></p>
<p style="color:#5c5a54;font-size:14px">Nella scheda Servizi tocca "Prendo in carico" e scegli l'ora di arrivo: la famiglia viene avvisata.</p></div>`;
  const s = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      from: Deno.env.get('AVVISO_FROM') || 'ProntoNonni <onboarding@resend.dev>',
      to: [Deno.env.get('AVVISO_EMAIL') || 'prontodexia@gmail.com'],
      subject: `ProntoNonni: ${f.nonno_name || 'un nonno'} chiede ${cosa.toLowerCase()}`,
      html,
    }),
  });
  if (!s.ok) { console.error('Resend', s.status, (await s.text()).slice(0, 300)); return json({ error: 'email non inviata' }, 502); }
  return json({ ok: true });
});
