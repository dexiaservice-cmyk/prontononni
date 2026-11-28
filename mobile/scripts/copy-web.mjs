// Copia l'app web (../public/app) e le icone in www/, il contenuto dell'app nativa.
import { cpSync, rmSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
const root = new URL('../../public/', import.meta.url).pathname;
const www = new URL('../www/', import.meta.url).pathname;
rmSync(www, { recursive: true, force: true });
mkdirSync(www + 'app', { recursive: true });
for (const f of ['favicon.svg', 'apple-touch-icon.png', 'icon-192.png', 'icon-512.png']) cpSync(root + f, www + f);
cpSync(root + 'app', www + 'app', { recursive: true });
// nell'app nativa la pagina iniziale è l'app stessa
// supabase-js incluso nell'app, senza scaricarlo da internet
const umd = new URL('../node_modules/@supabase/supabase-js/dist/umd/', import.meta.url).pathname;
for (const f of ['supabase.js', '591.supabase.js']) cpSync(umd + f, www + 'app/' + f);
let html = readFileSync(www + 'app/index.html', 'utf8');
html = html.replace(/<script src="https:\/\/cdn\.jsdelivr\.net\/npm\/@supabase\/supabase-js@[^"]+"><\/script>/, '<script src="/app/supabase.js"></script>');
if (!html.includes('/app/supabase.js')) throw new Error('supabase-js non sostituito');
writeFileSync(www + 'index.html', html);
writeFileSync(www + 'app/index.html', html);
console.log('www pronto');
