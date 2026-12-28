import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Title } from '@angular/platform-browser';
import { Router, provideRouter, withComponentInputBinding } from '@angular/router';
import { App } from '../../../app';
import { routes } from '../../../app.routes';
import { environment } from '../../../../environments/environment';
import { CLAVE_PEDIDO } from '../../../core/pedido/pedido';

const PRODUCTOS = [
  { nombre: 'Pan redondo', categoria: 'panes', precio: 0.25, foto: 'assets/img/productos/pan-redondo', alt: 'Pan', descripcion: 'Corteza dorada, miga suave.' },
  {
    nombre: 'Torta de limón', categoria: 'dulces', precio: 1, foto: 'assets/img/productos/torta', alt: 'Torta',
    tamanos: [{ valor: 'Porción', precio: 1 }, { valor: 'Entera', precio: 8 }],
  },
  { nombre: 'Palanqueta', categoria: 'panes', precio: 0.5, foto: 'assets/img/productos/palanqueta', alt: 'Palanqueta', disponible: false },
];

describe('La página de cada producto y el orden en la dirección', () => {
  let fixture: ComponentFixture<App>;
  let pagina: HTMLElement;

  // Abre una dirección; la primera vez contesta el catálogo.
  async function ir(url: string, primera = true): Promise<void> {
    localStorage.removeItem(CLAVE_PEDIDO);
    const navegacion = TestBed.inject(Router).navigateByUrl(url);
    if (primera) {
      await vi.waitFor(() => TestBed.inject(HttpTestingController).expectOne(`${environment.apiUrl}/productos`).flush({ productos: PRODUCTOS }));
    }
    await navegacion;
    await fixture.whenStable();
  }

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideRouter(routes, withComponentInputBinding()), provideHttpClient(), provideHttpClientTesting()],
    });
    fixture = TestBed.createComponent(App);
    pagina = fixture.nativeElement as HTMLElement;
  });
  // El orden elegido se recuerda en la pestaña: no se lo deja a la prueba siguiente.
  afterEach(() => { localStorage.removeItem(CLAVE_PEDIDO); sessionStorage.clear(); });

  const $ = <T extends HTMLElement = HTMLElement>(sel: string) => pagina.querySelector<T>(sel);

  it('/producto/pan-redondo: foto grande, descripción, precio y el control de la canasta', async () => {
    await ir('/producto/pan-redondo');
    expect($('h1')?.textContent).toBe('Pan redondo');
    expect(TestBed.inject(Title).getTitle()).toBe('Pan redondo | El Tradicional');
    expect($('.producto-descripcion')?.textContent).toBe('Corteza dorada, miga suave.');
    expect($<HTMLImageElement>('.producto-foto img')?.getAttribute('srcset')).toContain('pan-redondo-840.jpg 840w');
    expect($('.producto-precio')?.textContent).toBe('$0.25');
    expect($('.card-cantidad')).not.toBeNull();
    expect($<HTMLAnchorElement>('.producto-volver')?.getAttribute('href')).toBe('/tienda/panes');
  });

  it('con tamaños: elegir otro cambia el precio; sin descripción no sale el párrafo', async () => {
    await ir('/producto/torta-de-limon');
    expect($('.producto-descripcion')).toBeNull();
    const radios = pagina.querySelectorAll<HTMLInputElement>('.producto-tamano input');
    expect(radios).toHaveLength(2);
    radios[1].click();
    await fixture.whenStable();
    expect($('.producto-precio')?.textContent).toBe('$8.00');
  });

  it('agotado: dice que vuelve mañana y no deja pedir', async () => {
    await ir('/producto/palanqueta');
    expect($('.producto-sello')?.textContent).toBe('Agotado por hoy');
    expect($('.producto-agotado')?.textContent).toBe('Vuelve mañana');
    expect($('.card-cantidad')).toBeNull();
  });

  it('un id que no existe dice que no está y lleva a la tienda', async () => {
    await ir('/producto/pan-que-no-existe');
    expect($('h1')?.textContent).toBe('No encontramos ese producto');
    expect(pagina.querySelector<HTMLAnchorElement>('.producto-pagina a.button')?.getAttribute('href')).toBe('/tienda');
  });

  it('el nombre de cada ficha del catálogo lleva a su página', async () => {
    await ir('/tienda');
    const enlace = [...pagina.querySelectorAll<HTMLAnchorElement>('.product-enlace')].find((a) => a.textContent === 'Torta de limón');
    expect(enlace?.getAttribute('href')).toBe('/producto/torta-de-limon');
  });

  it('el orden va en la dirección (?orden=) y al abrirla con él se ordena así', async () => {
    await ir('/tienda?orden=precio-desc');
    const nombres = () => [...pagina.querySelectorAll('.product-card:not([hidden]) h3')].map((h) => h.textContent);
    expect(nombres()[0]).toBe('Torta de limón');
    // Un orden que no existe se ignora: se queda el que estaba.
    await ir('/tienda?orden=cualquiera', false);
    expect(nombres()[0]).toBe('Torta de limón');
  });
});
