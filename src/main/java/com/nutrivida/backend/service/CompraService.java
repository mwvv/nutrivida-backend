package com.nutrivida.backend.service;

import com.nutrivida.backend.dto.CompraDTO;
import com.nutrivida.backend.model.Producto;
import com.nutrivida.backend.model.Usuario;
import com.nutrivida.backend.model.Venta;
import com.nutrivida.backend.model.VentaDetalle;
import com.nutrivida.backend.repository.ProductoRepository;
import com.nutrivida.backend.repository.UsuarioRepository;
import com.nutrivida.backend.repository.VentaDetalleRepository;
import com.nutrivida.backend.repository.VentaRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class CompraService {

    static final int MAXIMO_POR_PRODUCTO = 20;

    private final VentaRepository ventaRepository;
    private final VentaDetalleRepository ventaDetalleRepository;
    private final ProductoRepository productoRepository;
    private final UsuarioRepository usuarioRepository;

    public CompraService(VentaRepository ventaRepository, VentaDetalleRepository ventaDetalleRepository,
                         ProductoRepository productoRepository, UsuarioRepository usuarioRepository) {
        this.ventaRepository = ventaRepository;
        this.ventaDetalleRepository = ventaDetalleRepository;
        this.productoRepository = productoRepository;
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * Registra la compra del usuario autenticado.
     * - El comprador sale del token (correo), no del JSON: nadie puede comprar a nombre de otro.
     * - El precio sale de la base de datos, no del navegador: nadie puede cambiar el precio.
     * - Venta y detalle se guardan en una sola transacción: o se guarda todo o nada.
     */
    @Transactional
    public CompraDTO.Response comprar(String correo, CompraDTO.Request dto) {
        Usuario usuario = usuarioRepository.findByCorreo(correo)
                .orElseThrow(() -> new NoSuchElementException("Usuario no encontrado"));

        // Si el mismo producto viene dos veces se suman las cantidades (una línea por producto)
        Map<Long, Integer> cantidades = new LinkedHashMap<>();
        for (CompraDTO.Item item : dto.getItems()) {
            cantidades.merge(item.getProductoId(), item.getCantidad(), Integer::sum);
        }

        List<VentaDetalle> lineas = new ArrayList<>();
        List<CompraDTO.Detalle> detalle = new ArrayList<>();
        int total = 0;
        for (Map.Entry<Long, Integer> e : cantidades.entrySet()) {
            if (e.getValue() > MAXIMO_POR_PRODUCTO) {
                throw new IllegalArgumentException("La cantidad máxima por producto es " + MAXIMO_POR_PRODUCTO);
            }
            Producto producto = productoRepository.findById(e.getKey())
                    .orElseThrow(() -> new NoSuchElementException("Producto no encontrado"));
            int subtotal = producto.getPrecio() * e.getValue();
            total += subtotal;
            VentaDetalle linea = new VentaDetalle(null, null, producto.getId(), e.getValue(), producto.getPrecio(), subtotal);
            lineas.add(linea);
            detalle.add(toDetalle(linea, producto.getNombre()));
        }

        Venta venta = ventaRepository.save(new Venta(null, LocalDate.now(), usuario.getId(), total));
        lineas.forEach(l -> l.setVentaId(venta.getId()));
        ventaDetalleRepository.saveAll(lineas);

        return toResponse(venta, detalle);
    }

    /**
     * Historial del usuario autenticado: solo sus compras (el usuario sale del token),
     * cada una con su detalle y el precio que pagó en ese momento.
     */
    @Transactional(readOnly = true)
    public List<CompraDTO.Response> misCompras(String correo) {
        Usuario usuario = usuarioRepository.findByCorreo(correo)
                .orElseThrow(() -> new NoSuchElementException("Usuario no encontrado"));

        List<Venta> ventas = ventaRepository.findByUsuarioIdOrderByIdDesc(usuario.getId());
        if (ventas.isEmpty()) {
            return List.of();
        }

        // Dos consultas en total (detalle y productos), no una por cada venta
        List<VentaDetalle> lineas = ventaDetalleRepository.findByVentaIdIn(ventas.stream().map(Venta::getId).toList());
        Map<Long, String> nombres = productoRepository.findAllById(
                        lineas.stream().map(VentaDetalle::getProductoId).distinct().toList()).stream()
                .collect(Collectors.toMap(Producto::getId, Producto::getNombre));
        Map<Long, List<VentaDetalle>> porVenta = lineas.stream()
                .collect(Collectors.groupingBy(VentaDetalle::getVentaId));

        return ventas.stream()
                .map(v -> toResponse(v, porVenta.getOrDefault(v.getId(), List.of()).stream()
                        .map(l -> toDetalle(l, nombres.getOrDefault(l.getProductoId(), "Producto eliminado")))
                        .toList()))
                .toList();
    }

    private CompraDTO.Detalle toDetalle(VentaDetalle linea, String nombre) {
        CompraDTO.Detalle d = new CompraDTO.Detalle();
        d.setProductoId(linea.getProductoId());
        d.setNombre(nombre);
        d.setCantidad(linea.getCantidad());
        d.setPrecioUnitario(linea.getPrecioUnitario());
        d.setSubtotal(linea.getSubtotal());
        return d;
    }

    private CompraDTO.Response toResponse(Venta venta, List<CompraDTO.Detalle> detalle) {
        CompraDTO.Response r = new CompraDTO.Response();
        r.setVentaId(venta.getId());
        r.setFecha(venta.getFecha());
        r.setTotal(venta.getTotal());
        r.setDetalle(detalle);
        return r;
    }
}
