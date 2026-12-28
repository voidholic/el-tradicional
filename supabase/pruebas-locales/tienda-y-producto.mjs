// ---- El WhatsApp del local y la descripción de los productos (20261229120000) ----
// Solo contra Supabase LOCAL, con la API servida (npm run levantar-funciones y
// npm run funciones) y la migración aplicada. Prueba:
//   - GET /tienda (sin sesión) y la sección Tienda del panel (ver, cambiar,
//     número mal escrito, sin permiso);
//   - la descripción de un producto: guardarla en el panel y verla en
//     GET /productos;
//   - los casos borde del login: una cuenta verificada en Auth pero sin fila
//     en USUARIOS se completa al entrar, y al recuperar la clave (el código
//     no se gasta en un 500).
//
//   cd supabase/pruebas-locales && npm run probar-tienda
import { execFileSync } from 'node:child_process';

const BASE = 'http://127.0.0.1:54321';
const API = `${BASE}/functions/v1/api`;
// La clave de servicio de Supabase local (la de demostración que trae el CLI).
const SERVICIO = execFileSync(process.execPath, ['node_modules/supabase/dist/supabase.js', 'status', '-o', 'json'], { encoding: 'utf8' })
  .match(/"SERVICE_ROLE_KEY":\s*"([^"]+)"/)?.[1];
if (!SERVICIO) throw new Error('No encontré Supabase local (npm run levantar-funciones).');

const psql = (sql) => execFileSync('docker', ['exec', '-i', 'supabase_db_et_pruebas_locales', 'psql', '-U', 'postgres', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1', '-qAt'],
  { input: sql, encoding: 'utf8' }).trim();
let fallos = 0;
const ok = (cond, que) => { console.log(`${cond ? '  ok ' : '  MAL'} ${que}`); if (!cond) fallos += 1; };
const pedir = (ruta, { metodo = 'GET', cuerpo, token } = {}) => fetch(API + ruta, {
  method: metodo,
  headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
  body: cuerpo === undefined ? undefined : JSON.stringify(cuerpo),
});

// Una cuenta ya verificada en Auth, sin fila en USUARIOS (el caso borde).
const CLAVE = 'Prueba123';
const correo = `tienda-${Date.now()}@ejemplo.com`;
const creada = await fetch(`${BASE}/auth/v1/admin/users`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', apikey: SERVICIO, Authorization: `Bearer ${SERVICIO}` },
  body: JSON.stringify({ email: correo, password: CLAVE, email_confirm: true, user_metadata: { nombres: 'Prueba', apellidos: 'Tienda', telefono: '991234567' } }),
});
ok(creada.status === 200, `la cuenta queda verificada en Auth (${creada.status})`);
ok(psql(`SELECT count(*) FROM usuarios WHERE usu_correo = '${correo}';`) === '0', 'y no tiene fila en USUARIOS');

let r = await pedir('/auth/login', { metodo: 'POST', cuerpo: { correo, clave: CLAVE } });
ok(r.status === 200, `entrar con esa cuenta funciona (${r.status})`);
ok(psql(`SELECT count(*) FROM usuarios WHERE usu_correo = '${correo}';`) === '1', 'al entrar se completó su fila en USUARIOS');
const tokenCliente = (await r.json()).token;

// Un cliente no ve la sección Tienda.
r = await pedir('/admin/tienda', { token: tokenCliente });
ok(r.status === 403, `un cliente no abre /admin/tienda (${r.status})`);

// La misma cuenta, de Administrador.
psql(`UPDATE usuarios SET rol_codigo = (SELECT rol_codigo FROM roles WHERE rol_nombre = 'Administrador') WHERE usu_correo = '${correo}';`);
const token = (await (await pedir('/auth/login', { metodo: 'POST', cuerpo: { correo, clave: CLAVE } })).json()).token;

// ---- El WhatsApp ----
const antes = psql(`SELECT tie_whatsapp FROM tiendas ORDER BY tie_codigo LIMIT 1;`);
r = await pedir('/tienda');
ok(r.status === 200 && (await r.json()).whatsapp === antes, `GET /tienda da el número guardado (${r.status})`);
r = await pedir('/admin/tienda', { token });
ok(r.status === 200 && (await r.json()).canton === 'Tena', `el panel ve los datos del local (${r.status})`);
r = await pedir('/admin/tienda', { metodo: 'PUT', token, cuerpo: { whatsapp: '12345' } });
ok(r.status === 400 && (await r.json()).error.includes('09 y ocho cifras'), `un número mal escrito da 400 con el porqué (${r.status})`);
r = await pedir('/admin/tienda', { metodo: 'PUT', token, cuerpo: {} });
ok(r.status === 400, `sin número da 400 (${r.status})`);
r = await pedir('/admin/tienda', { metodo: 'PUT', token, cuerpo: { whatsapp: '+593 98 765 4321' } });
const cambiada = await r.json();
ok(r.status === 200 && cambiada.whatsapp === '0987654321' && cambiada.quien === 'Prueba Tienda', `con +593 se guarda como 0987654321 y dice quién (${r.status})`);
ok((await (await pedir('/tienda')).json()).whatsapp === '0987654321', 'GET /tienda ya da el número nuevo');
await pedir('/admin/tienda', { metodo: 'PUT', token, cuerpo: { whatsapp: antes } });

// ---- La descripción ----
const PRO = psql(`SELECT pro_codigo FROM productos ORDER BY pro_codigo LIMIT 1;`);
const nombre = psql(`SELECT pro_nombre FROM productos WHERE pro_codigo = '${PRO}';`);
const vieja = psql(`SELECT COALESCE(pro_descripcion, '') FROM productos WHERE pro_codigo = '${PRO}';`);
r = await pedir(`/admin/productos/${PRO}/descripcion`, { metodo: 'PUT', token, cuerpo: { texto: '  Corteza  dorada,   miga suave. ' } });
ok(r.status === 200 && (await r.json()).descripcion === 'Corteza dorada, miga suave.', `se guarda la descripción, sin espacios de más (${r.status})`);
const catalogo = (await (await pedir('/productos')).json()).productos;
ok(catalogo.find((p) => p.nombre === nombre)?.descripcion === 'Corteza dorada, miga suave.', 'GET /productos la trae');
ok(((await (await pedir('/admin/productos', { token })).json()).productos ?? []).find((p) => p.codigo === PRO)?.descripcion === 'Corteza dorada, miga suave.', 'el panel la lista');
r = await pedir(`/admin/productos/${PRO}/descripcion`, { metodo: 'PUT', token, cuerpo: { texto: 'x'.repeat(301) } });
ok(r.status === 400, `más de 300 letras da 400 (${r.status})`);
await pedir(`/admin/productos/${PRO}/descripcion`, { metodo: 'PUT', token, cuerpo: { texto: vieja } });

// La cuenta vuelve a Cliente (el permiso se mira en la base, no en el
// token): ya no cambia la descripción ni el WhatsApp.
psql(`UPDATE usuarios SET rol_codigo = (SELECT rol_codigo FROM roles WHERE rol_nombre = 'Cliente') WHERE usu_correo = '${correo}';`);
r = await pedir(`/admin/productos/${PRO}/descripcion`, { metodo: 'PUT', token, cuerpo: { texto: 'x' } });
ok(r.status === 403, `de Cliente, la descripción no se cambia (${r.status})`);
r = await pedir('/admin/tienda', { metodo: 'PUT', token, cuerpo: { whatsapp: '0991112222' } });
ok(r.status === 403, `de Cliente, el WhatsApp no se cambia (${r.status})`);
// ---- Recuperar la clave de una cuenta sin fila en USUARIOS ----
const otro = `recuperar-${Date.now()}@ejemplo.com`;
await fetch(`${BASE}/auth/v1/admin/users`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', apikey: SERVICIO, Authorization: `Bearer ${SERVICIO}` },
  body: JSON.stringify({ email: otro, password: CLAVE, email_confirm: true, user_metadata: { nombres: 'Prueba', apellidos: 'Recuperar', telefono: '991234567' } }),
});
r = await pedir('/auth/recuperar', { metodo: 'POST', cuerpo: { correo: otro } });
ok(r.status === 202, `pedir el código de recuperar (${r.status})`);
// El código llega al buzón local (mailpit).
let codigo;
for (let i = 0; i < 40 && !codigo; i++) {
  const m = (await (await fetch(`http://127.0.0.1:54324/api/v1/search?query=${encodeURIComponent(`to:"${otro}"`)}`)).json()).messages ?? [];
  if (m.length) codigo = String((await (await fetch(`http://127.0.0.1:54324/api/v1/message/${m[0].ID}`)).json()).Text).match(/\b(\d{6})\b/)?.[1];
  else await new Promise((x) => setTimeout(x, 500));
}
ok(!!codigo, 'el código llegó al buzón');
r = await pedir('/auth/recuperar/verificar', { metodo: 'POST', cuerpo: { correo: otro, codigo, claveNueva: 'OtraClave456' } });
ok(r.status === 200, `con la cuenta sin fila, recuperar cambia la clave (${r.status}, no 500)`);
ok(psql(`SELECT count(*) FROM usuarios WHERE usu_correo = '${otro}';`) === '1', 'y su fila en USUARIOS quedó completa');
r = await pedir('/auth/login', { metodo: 'POST', cuerpo: { correo: otro, clave: 'OtraClave456' } });
ok(r.status === 200, `entra con la clave nueva (${r.status})`);

console.log(fallos ? `\n${fallos} fallo(s).` : '\nTodo bien.');
process.exit(fallos ? 1 : 0);
