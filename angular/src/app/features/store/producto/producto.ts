import {
  AfterViewInit, ChangeDetectionStrategy, Component, ElementRef, ViewEncapsulation, computed, effect, inject, input, signal, viewChild,
} from '@angular/core';
import { RouterLink } from '@angular/router';
import { AvisosService } from '../../../core/avisos.service';
import { CatalogoService } from '../../../core/catalogo/catalogo.service';
import { ANCHOS, dinero, fotoDe, idDe, nombreCategoria } from '../../../core/catalogo/producto';
import { VistaService } from '../../../core/vista.service';
import { ControlCantidad } from '../canasta/control-cantidad/control-cantidad';
import { BotonFavorito } from '../catalogo/boton-favorito';

// ---- "/producto/:id": un producto, con su foto grande ---------------------------------
// El id sale del nombre ("Pan de yuca" -> pan-de-yuca), el mismo que usa la
// canasta. La foto, la descripción (se escribe en el panel, Productos), sus
// tamaños con el precio de cada uno y el control de la canasta, el mismo de
// la ficha del catálogo. Un id que no existe dice que no está y lleva a la
// tienda.
@Component({
  selector: 'app-producto',
  changeDetection: ChangeDetectionStrategy.OnPush,
  encapsulation: ViewEncapsulation.None,
  imports: [RouterLink, ControlCantidad, BotonFavorito],
  styleUrl: './producto.css',
  template: `
    <section class="producto-pagina" aria-labelledby="producto-titulo">
      <a class="producto-volver" [routerLink]="volverA()">← {{ volverTexto() }}</a>
      @if (producto(); as p) {
        <div class="producto-cuerpo">
          <div class="producto-foto" [class.is-loading]="foto() === 'cargando'" [class.image-unavailable]="foto() === 'fallo'">
            <img [src]="src()" [attr.srcset]="srcset()" sizes="(max-width: 760px) calc(100vw - 32px), 520px" [alt]="p.alt"
                 width="840" height="630" fetchpriority="high" [hidden]="foto() === 'fallo'"
                 (load)="foto.set('lista')" (error)="foto.set('fallo')" />
            @if (!p.disponible) { <span class="producto-sello">Agotado por hoy</span> }
            <app-boton-favorito [nombre]="p.nombre" />
          </div>
          <div class="producto-texto">
            @if (categoria(); as c) { <span class="producto-categoria">{{ c }}</span> }
            <h1 #titulo id="producto-titulo" class="producto-nombre" tabindex="-1">{{ p.nombre }}</h1>
            @if (p.descripcion) { <p class="producto-descripcion">{{ p.descripcion }}</p> }
            @if (p.tamanos.length) {
              <fieldset class="producto-tamanos">
                <legend>Elige el tamaño</legend>
                @for (t of p.tamanos; track t.valor; let i = $index) {
                  <label class="producto-tamano" [class.is-elegido]="elegido() === i">
                    <input type="radio" name="producto-tamano" [value]="i" [checked]="elegido() === i"
                           [disabled]="!p.disponible || t.existencia === 0" (change)="elegir(i)" />
                    <span>{{ t.valor }}</span><strong>{{ dinero(t.precio) }}</strong>
                    @if (t.existencia === 0) { <small>Agotado</small> }
                  </label>
                }
              </fieldset>
            }
            <div class="producto-comprar">
              <strong class="producto-precio">{{ dinero(precio()) }}</strong>
              @if (!p.disponible || quedan() === 0) {
                <span class="producto-agotado">Vuelve mañana</span>
              } @else {
                <div app-control-cantidad [nombre]="nombreLinea()" [precio]="precio()" [quedan]="quedan()"></div>
              }
            </div>
            @if (quedan() !== null && quedan()! > 0 && quedan()! <= 5) {
              <p class="producto-quedan">Quedan {{ quedan() }} por hoy.</p>
            }
          </div>
        </div>
      } @else {
        <h1 #titulo id="producto-titulo" class="producto-nombre" tabindex="-1">No encontramos ese producto</h1>
        <p class="producto-descripcion">Puede que el enlace esté mal escrito o que ya no lo vendamos. En la tienda está todo lo que hay hoy.</p>
        <a class="button button-yellow" routerLink="/tienda">Ir a la tienda</a>
      }
    </section>
  `,
})
export class ProductoPagina implements AfterViewInit {
  /** El id de la dirección (lo pone el router). */
  readonly id = input('');

  private readonly catalogo = inject(CatalogoService);
  private readonly vista = inject(VistaService);
  private readonly avisos = inject(AvisosService);
  private readonly titulo = viewChild.required<ElementRef<HTMLElement>>('titulo');

  protected readonly dinero = dinero;
  protected readonly producto = computed(() => this.catalogo.productos().find((p) => idDe(p.nombre) === this.id()) ?? null);
  protected readonly categoria = computed(() => nombreCategoria(this.producto()?.categoria ?? ''));
  protected readonly elegido = signal(0);
  protected readonly foto = signal<'cargando' | 'lista' | 'fallo'>('cargando');

  protected readonly src = computed(() => { const p = this.producto(); return p ? fotoDe(p, 840) : ''; });
  protected readonly srcset = computed(() => { const p = this.producto(); return p ? ANCHOS.map((w) => `${fotoDe(p, w)} ${w}w`).join(', ') : ''; });
  protected readonly precio = computed(() => { const p = this.producto(); return p ? (p.tamanos[this.elegido()]?.precio ?? p.precio) : 0; });
  protected readonly quedan = computed(() => {
    const p = this.producto();
    if (!p) return null;
    const t = p.tamanos[this.elegido()];
    return t ? (t.existencia ?? null) : (p.existencia ?? null);
  });
  // Con tamaño, la línea de la canasta lleva el tamaño (como en la ficha).
  protected readonly nombreLinea = computed(() => {
    const p = this.producto();
    const t = p?.tamanos[this.elegido()];
    return t ? `${p!.nombre} ${t.valor}` : (p?.nombre ?? '');
  });
  // Volver lleva a la categoría del producto.
  protected readonly volverA = computed(() => (this.producto() ? ['/tienda', this.producto()!.categoria] : ['/tienda']));
  protected readonly volverTexto = computed(() => (this.categoria() ? `Volver a ${this.categoria()}` : 'Volver a la tienda'));

  constructor() {
    // Otro producto (un enlace desde esta misma página): tamaño y foto de cero.
    effect(() => { this.id(); this.elegido.set(0); this.foto.set('cargando'); });
  }

  ngAfterViewInit(): void {
    const p = this.producto();
    this.vista.entrar(p ? `${p.nombre} | El Tradicional` : 'Producto no encontrado | El Tradicional', this.titulo().nativeElement);
  }

  protected elegir(i: number): void {
    this.elegido.set(i);
    const t = this.producto()?.tamanos[i];
    if (t) this.avisos.avisar(`${this.producto()!.nombre} ${t.valor}, ${dinero(t.precio)}.`);
  }
}
