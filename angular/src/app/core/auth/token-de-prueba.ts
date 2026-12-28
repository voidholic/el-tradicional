// Un token de prueba para las pruebas unitarias: cabecera y carga en
// base64url, sin firma real (la firma la mira la API, no la página). Va en su
// propio archivo porque un .spec.ts que importa otro .spec.ts hace que, según
// el orden en que se carguen, las pruebas del importado no se registren.
const b64 = (o: object) => btoa(JSON.stringify(o)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
export const tokenDePrueba = (carga: object) => `${b64({ alg: 'HS256', typ: 'JWT' })}.${b64(carga)}.firma`;
