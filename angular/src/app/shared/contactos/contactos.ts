import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { EnlaceLlegar } from '../enlace-llegar/enlace-llegar';
import { TiendaService } from '../../core/tienda/tienda.service';

// ---- Cómo escribirnos ---------------------------------------------------------------
// El rótulo encima y el enlace con la ola debajo. "WhatsApp: " va delante en
// el nombre del enlace (sr-only). El número sale de la base (GET /tienda) y
// se cambia en el panel, sección Tienda.
@Component({
  selector: 'app-contactos',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [EnlaceLlegar],
  styles: `:host { display: contents; }`,
  template: `
    <div class="contacto">
      <span class="rotulo contacto-tipo">WhatsApp</span>
      <app-enlace-llegar clase="contacto-valor" [href]="tienda.whatsapp().enlace" prefijo="WhatsApp: " icono="whatsapp" grosor="1.6" [texto]="tienda.whatsapp().texto" />
    </div>
  `,
})
export class Contactos {
  protected readonly tienda = inject(TiendaService);

  constructor() {
    this.tienda.cargar();
  }
}
