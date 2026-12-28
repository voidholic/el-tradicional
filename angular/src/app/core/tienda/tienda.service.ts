import { HttpClient } from '@angular/common/http';
import { Injectable, computed, inject, signal } from '@angular/core';
import { pedirApi } from '../api';

// ---- Los datos del local (GET /tienda) ------------------------------------------
// El WhatsApp se cambia en el panel (sección Tienda) y la página lo pide a la
// API. Mientras llega, o si la API no contesta, se usa el número de ejemplo
// que estaba escrito en el código antes.

const POR_DEFECTO = '0990000000';
const SALUDO = 'Hola, quiero hacer una consulta sobre El Tradicional.';

/** "0991234567" -> "+593 99 123 4567" (como se lee en Ecuador). */
export function whatsappTexto(celular: string): string {
  const n = celular.slice(1);
  return `+593 ${n.slice(0, 2)} ${n.slice(2, 5)} ${n.slice(5)}`;
}

/** "0991234567" -> el enlace de WhatsApp con el saludo escrito. */
export function whatsappEnlace(celular: string): string {
  return `https://wa.me/593${celular.slice(1)}?text=${encodeURIComponent(SALUDO)}`;
}

@Injectable({ providedIn: 'root' })
export class TiendaService {
  private readonly http = inject(HttpClient);
  private readonly celular = signal(POR_DEFECTO);
  private pedido = false;

  readonly whatsapp = computed(() => ({ texto: whatsappTexto(this.celular()), enlace: whatsappEnlace(this.celular()) }));

  /** Se pide una sola vez por visita; un fallo deja el número de ejemplo. */
  cargar(): void {
    if (this.pedido) return;
    this.pedido = true;
    pedirApi<{ whatsapp: string }>(this.http, '/tienda')
      .then((d) => { if (/^09\d{8}$/.test(d?.whatsapp ?? '')) this.celular.set(d.whatsapp); })
      .catch(() => { /* se queda el de ejemplo */ });
  }

  /** El panel lo cambió: la página lo usa sin volver a pedirlo. */
  poner(celular: string): void {
    this.celular.set(celular);
  }
}
