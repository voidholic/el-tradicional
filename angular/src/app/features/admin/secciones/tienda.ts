import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { FormControl, ReactiveFormsModule } from '@angular/forms';
import { AvisosService } from '../../../core/avisos.service';
import { TiendaService, whatsappTexto } from '../../../core/tienda/tienda.service';
import { Llamada, cargar } from '../comun/admin';
import { Seccion } from '../comun/seccion';

// ---- Panel, Tienda: el WhatsApp que ve el cliente ---------------------------------------
// El número de Contáctanos sale de la base (TIENDAS). Aquí se cambia, y la
// página lo usa sin volver a publicar el sitio. La base acepta 0991234567,
// 099 123 4567 o +593 99 123 4567 y lo guarda como 0991234567.

interface Tienda { nombre: string; whatsapp: string; canton: string; actualizada: string; quien: string | null; }

@Component({
  selector: 'app-admin-tienda',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [Seccion, ReactiveFormsModule],
  template: `
    <app-seccion id="admin-tienda" titulo="El WhatsApp del local" que="los datos del local" [carga]="carga">
      @if (carga.datos(); as t) {
        <p class="admin-nota">
          {{ t.nombre }}, en {{ t.canton }}. Hoy los clientes ven <strong>{{ texto(t.whatsapp) }}</strong> en Contáctanos.
          @if (t.quien) { Lo cambió {{ t.quien }} el {{ cuando(t.actualizada) }}. }
        </p>
        <form class="admin-formulario" (ngSubmit)="guardar()" (input)="api.error.set('')" novalidate aria-labelledby="admin-tienda-cambiar">
          <h3 id="admin-tienda-cambiar" class="admin-subtitulo">Cambiar el número</h3>
          <div class="admin-campos">
            <label class="admin-campo"><span>Celular con WhatsApp</span>
              <input type="tel" inputmode="tel" autocomplete="off" placeholder="0991234567" [formControl]="numero"
                     [attr.aria-invalid]="api.error() ? true : null" [attr.aria-describedby]="api.error() ? 'admin-tienda-error' : null" />
            </label>
          </div>
          @if (api.error()) { <p id="admin-tienda-error" class="admin-error" role="alert">{{ api.error() }}</p> }
          <div class="admin-acciones">
            <button class="cuenta-pedido-otra admin-guardar" type="submit" [attr.aria-disabled]="api.trabajando() || null">{{ api.trabajando() ? 'Guardando…' : 'Guardar' }}</button>
          </div>
        </form>
      }
    </app-seccion>
  `,
})
export class TiendaAdmin {
  protected readonly carga = cargar<Tienda>('/admin/tienda');
  protected readonly api = new Llamada();
  protected readonly numero = new FormControl('', { nonNullable: true });
  private readonly avisos = inject(AvisosService);
  private readonly tienda = inject(TiendaService);
  protected readonly texto = whatsappTexto;

  protected cuando(iso: string): string {
    return new Date(iso).toLocaleDateString('es-EC', { day: 'numeric', month: 'long', year: 'numeric' });
  }

  protected async guardar(): Promise<void> {
    if (!this.numero.value.trim()) { this.api.error.set('Escribe el celular, por ejemplo 0991234567.'); return; }
    const hecho = await this.api.hacer<Tienda>('/admin/tienda', 'PUT', { whatsapp: this.numero.value });
    if (!hecho) return;
    this.carga.ponerDatos(hecho.datos);
    this.tienda.poner(hecho.datos.whatsapp);
    this.numero.reset();
    this.avisos.avisar(`Listo: los clientes ya ven ${whatsappTexto(hecho.datos.whatsapp)} en Contáctanos.`);
  }
}
