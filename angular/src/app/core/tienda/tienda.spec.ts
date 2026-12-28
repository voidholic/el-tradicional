import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { environment } from '../../../environments/environment';
import { TiendaService, whatsappEnlace, whatsappTexto } from './tienda.service';

describe('El WhatsApp del local', () => {
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] }));

  it('se escribe como en Ecuador y el enlace lleva el +593 y el saludo', () => {
    expect(whatsappTexto('0991234567')).toBe('+593 99 123 4567');
    expect(whatsappEnlace('0991234567')).toBe('https://wa.me/593991234567?text=Hola%2C%20quiero%20hacer%20una%20consulta%20sobre%20El%20Tradicional.');
  });

  it('sale de GET /tienda una sola vez; mientras tanto, el número de ejemplo', async () => {
    const tienda = TestBed.inject(TiendaService);
    const http = TestBed.inject(HttpTestingController);
    expect(tienda.whatsapp().texto).toBe('+593 99 000 0000');
    tienda.cargar();
    tienda.cargar();
    http.expectOne(`${environment.apiUrl}/tienda`).flush({ nombre: 'El Tradicional', whatsapp: '0987654321' });
    await vi.waitFor(() => expect(tienda.whatsapp().texto).toBe('+593 98 765 4321'));
    http.verify();
  });

  it('si la API falla o manda algo raro, se queda el de ejemplo', async () => {
    const tienda = TestBed.inject(TiendaService);
    tienda.cargar();
    TestBed.inject(HttpTestingController).expectOne(`${environment.apiUrl}/tienda`).flush({ whatsapp: '12345' });
    await new Promise((r) => setTimeout(r));
    expect(tienda.whatsapp().enlace).toContain('wa.me/593990000000');
  });
});
