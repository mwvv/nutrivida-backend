package com.nutrivida.backend.service;

import com.nutrivida.backend.dto.CompraDTO;
import com.nutrivida.backend.model.Producto;
import com.nutrivida.backend.model.Venta;
import com.nutrivida.backend.model.VentaDetalle;
import com.nutrivida.backend.repository.ProductoRepository;
import com.nutrivida.backend.repository.UsuarioRepository;
import com.nutrivida.backend.repository.VentaDetalleRepository;
import com.nutrivida.backend.repository.VentaRepository;
import com.nutrivida.backend.util.DatosFalsos;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.List;
import java.util.NoSuchElementException;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CompraServiceTest {

    @Mock
    private VentaRepository ventaRepository;

    @Mock
    private VentaDetalleRepository ventaDetalleRepository;

    @Mock
    private ProductoRepository productoRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private CompraService compraService;

    private static CompraDTO.Item item(Long productoId, int cantidad) {
        CompraDTO.Item i = new CompraDTO.Item();
        i.setProductoId(productoId);
        i.setCantidad(cantidad);
        return i;
    }

    private static CompraDTO.Request carrito(CompraDTO.Item... items) {
        CompraDTO.Request r = new CompraDTO.Request();
        r.setItems(List.of(items));
        return r;
    }

    private static Producto producto(Long id, int precio) {
        Producto p = DatosFalsos.producto(id);
        p.setPrecio(precio);
        return p;
    }

    private void ventaGuardadaConId(Long id) {
        when(ventaRepository.save(any(Venta.class))).thenAnswer(inv -> {
            Venta v = inv.getArgument(0);
            v.setId(id);
            return v;
        });
    }

    @Test
    void comprarUsaElUsuarioDelTokenYLosPreciosDeLaBaseDeDatos() {
        when(usuarioRepository.findByCorreo("cliente@gmail.com"))
                .thenReturn(Optional.of(DatosFalsos.usuario(2L, "CLIENTE")));
        when(productoRepository.findById(1L)).thenReturn(Optional.of(producto(1L, 1000)));
        when(productoRepository.findById(3L)).thenReturn(Optional.of(producto(3L, 2500)));
        ventaGuardadaConId(50L);

        CompraDTO.Response r = compraService.comprar("cliente@gmail.com", carrito(item(1L, 2), item(3L, 1)));

        ArgumentCaptor<Venta> venta = ArgumentCaptor.forClass(Venta.class);
        verify(ventaRepository).save(venta.capture());
        assertEquals(2L, venta.getValue().getUsuarioId());
        assertEquals(LocalDate.now(), venta.getValue().getFecha());
        assertEquals(4500, venta.getValue().getTotal());
        assertEquals(50L, r.getVentaId());
        assertEquals(4500, r.getTotal());
        assertEquals(2, r.getDetalle().size());
        assertEquals(2000, r.getDetalle().get(0).getSubtotal());
    }

    @Test
    @SuppressWarnings("unchecked")
    void comprarGuardaElDetalleConElIdDeLaVentaYSumaProductosRepetidos() {
        when(usuarioRepository.findByCorreo("cliente@gmail.com"))
                .thenReturn(Optional.of(DatosFalsos.usuario(2L, "CLIENTE")));
        when(productoRepository.findById(1L)).thenReturn(Optional.of(producto(1L, 1000)));
        ventaGuardadaConId(7L);

        compraService.comprar("cliente@gmail.com", carrito(item(1L, 2), item(1L, 3)));

        ArgumentCaptor<List<VentaDetalle>> lineas = ArgumentCaptor.forClass(List.class);
        verify(ventaDetalleRepository).saveAll(lineas.capture());
        assertEquals(1, lineas.getValue().size());
        VentaDetalle linea = lineas.getValue().get(0);
        assertEquals(7L, linea.getVentaId());
        assertEquals(5, linea.getCantidad());
        assertEquals(1000, linea.getPrecioUnitario());
        assertEquals(5000, linea.getSubtotal());
    }

    @Test
    void comprarProductoInexistenteLanzaExcepcionYNoGuardaNada() {
        when(usuarioRepository.findByCorreo("cliente@gmail.com"))
                .thenReturn(Optional.of(DatosFalsos.usuario(2L, "CLIENTE")));
        when(productoRepository.findById(99L)).thenReturn(Optional.empty());

        assertThrows(NoSuchElementException.class,
                () -> compraService.comprar("cliente@gmail.com", carrito(item(99L, 1))));
        verify(ventaRepository, never()).save(any());
    }

    @Test
    void comprarMasDe20UnidadesDelMismoProductoLanzaExcepcion() {
        when(usuarioRepository.findByCorreo("cliente@gmail.com"))
                .thenReturn(Optional.of(DatosFalsos.usuario(2L, "CLIENTE")));

        assertThrows(IllegalArgumentException.class,
                () -> compraService.comprar("cliente@gmail.com", carrito(item(1L, 15), item(1L, 10))));
        verify(ventaRepository, never()).save(any());
    }
}
