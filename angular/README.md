# El Tradicional en Angular

La tienda de la panadería (catálogo, canasta, cuenta, pedido y pago simulado)
y el panel de quien atiende (`/admin`). Habla con la Edge Function `api` de
Supabase. Empezó como migración de un sitio React anterior, que ya no está en
el repo.

- Angular 22 con componentes standalone, señales, OnPush y sin zone.js.
- Rutas perezosas: cada página es su propio paquete; el panel (126 kB) solo se
  descarga con el rol de quien atiende (`canMatch`).
- Formularios reactivos con las reglas del negocio como validadores
  (`core/pedido/cobro.ts`, `core/cuenta/reglas-cuenta.ts`) y lo escrito
  limpio antes de mandarlo (`shared/formularios/validadores.ts`).
- Sesión con JWT propio (HS256) guardado cifrado (AES-GCM) en
  `sessionStorage`; un interceptor lo pone en cada llamada a la API.

## Requisitos

- Node 24.15 (el de Netlify y el CI) o más nuevo, con npm.
- Para las pruebas en el navegador: Google Chrome.
- Para probar contra la base local: Docker Desktop y el CLI de Supabase.

## Ejecutarlo

```bash
cd angular
npm ci
npm start            # ng serve: http://localhost:4200
```

`npm start` usa `src/environments/environment.ts`, que apunta a la **API
publicada**. Se puede navegar la tienda y entrar con una cuenta real. No hagas
pedidos de prueba ahí: quedan en la base de verdad.

Para trabajar sin tocar la base publicada, con Supabase en Docker:

```bash
# 1. Docker Desktop abierto (docker desktop start) y luego:
cd supabase/pruebas-locales
npm ci
# Solo la primera vez: un secreto de prueba, que git ignora.
node -e "require('fs').writeFileSync('.env','JWT_SECRET_API='+require('crypto').randomBytes(48).toString('base64')+'\n')"
npm run levantar-funciones   # la base local y el buzón (mailpit, http://127.0.0.1:54324)
npm run funciones            # en otra terminal: sirve supabase/functions/api

# 2. En otra terminal:
cd angular
npx ng serve --configuration local   # environment.local.ts -> http://127.0.0.1:54321
```

Los correos (el código para verificar la cuenta o cambiar la contraseña) no
salen a internet: llegan a mailpit. Para apagar todo: `npm run apagar` en
`supabase/pruebas-locales`.

## Construirlo

```bash
npm run build        # ng build: dist/el-tradicional/browser
```

El build de producción no debe dar avisos. Desde la rama `main`, Netlify lo
publica con `netlify.toml` y el CI lo sube a GitHub Pages (con
`--base-href /El_Tradicional/`). La rama `efra` no publica nada.

## Probarlo

```bash
npm test             # ng test: pruebas unitarias con Vitest (jsdom)
```

Prueban las reglas (horario, cobro, cédula y RUC, cuenta), el guardado
cifrado, el token, la canasta, el catálogo, las rutas y los guards, y varias
páginas.

Las pruebas en Chrome van **solo contra Supabase local**: se niegan si la
API no es de `127.0.0.1`. Necesitan `playwright-core` y `axe-core`, que se
instalan una vez fuera del repo:

```bash
mkdir "%LOCALAPPDATA%\panaderia-herramientas" && cd "%LOCALAPPDATA%\panaderia-herramientas"
npm init -y && npm install playwright-core axe-core
```

Con la base local y `ng serve --configuration local` corriendo, desde
`angular/`:

| Prueba | Qué recorre |
| --- | --- |
| `node pruebas/recorrido.mjs` | Tienda, favoritos, crear la cuenta, verificar con el código, confirmar (con errores), pagar, el comprobante, Mis pedidos, la canasta predeterminada, la forma de pago, salir, entrar y recuperar la contraseña. |
| `node pruebas/panel.mjs` | El panel como Administrador (con SQL en la base local): las 12 pestañas, compras, bodega, pedidos y productos; con una cuenta de cliente, `/admin` dice que no. |
| `node pruebas/paginas.mjs` | Nosotros y contacto a cuatro anchos, el mapa, los avisos del local, el globo de ayuda, menos movimiento y colores forzados. |
| `node pruebas/axe.mjs` | axe-core (WCAG 2.2 A y AA) en todas las páginas, a 1280 y 390 px. |

Cada una termina con "Todo bien." o con la lista de lo que falló. Crean
cuentas nuevas en la base local en cada corrida.

## Dónde está cada cosa

```
src/app/
  app.ts, app.routes.ts   la raíz: el router y el globo de ayuda
  core/                   servicios y reglas sin pantalla
    api.ts                las llamadas a la API (espera, errores)
    auth/                 sesión, token, interceptor y guards
    almacenamiento/       sessionStorage cifrado, localStorage, IndexedDB
    catalogo/, pedido/, cuenta/, admin/
    horario.ts            horario y feriados; avisos-local.ts lee Firestore
  features/
    store/                inicio, tienda, nosotros, contacto, la canasta y el marco con la cabecera
    cuenta/               entrar, crear, verificar, recuperar, mis datos, pedidos, favoritos...
    pedido/               confirmar y comprobante
    admin/                el panel y sus 12 secciones
  shared/                 piezas que usan varias páginas (iconos, sello, foto en arco...)
src/environments/         la dirección de la API: publicada, producción o local
pruebas/                  las pruebas en Chrome (arriba)
```

Las rutas:

| Página | Ruta |
| --- | --- |
| Inicio, nosotros, contacto | `/`, `/nosotros`, `/contacto` |
| Tienda y una categoría | `/tienda`, `/tienda/panes` |
| Confirmar y comprobante | `/confirmar`, `/comprobante` |
| Cuenta: datos, entrar, crear, verificar, recuperar | `/cuenta`, `/cuenta/entrar`, `/cuenta/crear`, `/cuenta/verificar`, `/cuenta/recuperar` |
| Pedidos, favoritos, canasta predeterminada, forma de pago | `/cuenta/pedidos`, `/cuenta/favoritos`, `/cuenta/canasta`, `/cuenta/pago` |
| El panel | `/admin` y `/admin/<sección>` |

Las páginas van sin encapsular (`ViewEncapsulation.None`): su CSS se escribió
para el HTML tal cual, con selectores de hijo directo (`>`).
