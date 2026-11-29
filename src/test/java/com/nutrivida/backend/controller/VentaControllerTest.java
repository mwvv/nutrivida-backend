package com.nutrivida.backend.controller;

import com.nutrivida.backend.dto.CompraDTO;
import com.nutrivida.backend.dto.VentaDTO;
import com.nutrivida.backend.security.JwtService;
import com.nutrivida.backend.security.SecurityConfig;
import com.nutrivida.backend.security.UsuarioDetailsService;
import com.nutrivida.backend.service.CompraService;
import com.nutrivida.backend.service.VentaService;
import com.nutrivida.backend.util.DatosFalsos;
import com.nutrivida.backend.util.Tokens;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Optional;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(VentaController.class)
@Import({SecurityConfig.class, JwtService.class})
class VentaControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtService jwtService;

    @MockitoBean
    private VentaService ventaService;

    @MockitoBean
    private UsuarioDetailsService usuarioDetailsService;

    @MockitoBean
    private CompraService compraService;

    private static final String CARRITO = "{\"items\":[{\"productoId\":1,\"cantidad\":2}]}";

    @Test
    void comprarComoClienteDevuelve201YUsaElCorreoDelToken() throws Exception {
        CompraDTO.Response respuesta = new CompraDTO.Response();
        respuesta.setVentaId(10L);
        respuesta.setTotal(2000);
        when(compraService.comprar(eq("cliente@gmail.com"), any(CompraDTO.Request.class))).thenReturn(respuesta);

        mockMvc.perform(post("/api/v1/ventas/compra")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.cliente(jwtService))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(CARRITO))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.ventaId").value(10))
                .andExpect(jsonPath("$.total").value(2000));
    }

    @Test
    void comprarSinTokenDevuelve401() throws Exception {
        mockMvc.perform(post("/api/v1/ventas/compra")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(CARRITO))
                .andExpect(status().isUnauthorized());
        verify(compraService, never()).comprar(any(), any());
    }

    @Test
    void comprarConCarritoVacioDevuelve400() throws Exception {
        mockMvc.perform(post("/api/v1/ventas/compra")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.cliente(jwtService))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"items\":[]}"))
                .andExpect(status().isBadRequest());
        verify(compraService, never()).comprar(any(), any());
    }

    @Test
    void misComprasComoClienteDevuelve200ConSusCompras() throws Exception {
        CompraDTO.Response compra = new CompraDTO.Response();
        compra.setVentaId(10L);
        compra.setTotal(2000);
        when(compraService.misCompras("cliente@gmail.com")).thenReturn(List.of(compra));

        mockMvc.perform(get("/api/v1/ventas/mis-compras")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.cliente(jwtService)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$._embedded").exists())
                .andExpect(jsonPath("$._links.self.href").exists());
    }

    @Test
    void misComprasSinTokenDevuelve401() throws Exception {
        mockMvc.perform(get("/api/v1/ventas/mis-compras"))
                .andExpect(status().isUnauthorized());
        verify(compraService, never()).misCompras(any());
    }

    @Test
    void crearVentaDirectaComoClienteSigueDevolviendo403() throws Exception {
        mockMvc.perform(post("/api/v1/ventas")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.cliente(jwtService))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"usuarioId\":2,\"total\":1000}"))
                .andExpect(status().isForbidden());
    }

    @Test
    void listarComoAdminDevuelve200ConLinks() throws Exception {
        when(ventaService.listarTodos()).thenReturn(
                List.of(DatosFalsos.ventaResponse(1L), DatosFalsos.ventaResponse(2L)));

        mockMvc.perform(get("/api/v1/ventas")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.admin(jwtService)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$._embedded").exists())
                .andExpect(jsonPath("$._links.self.href").exists());
    }

    @Test
    void listarSinTokenDevuelve401() throws Exception {
        mockMvc.perform(get("/api/v1/ventas"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void listarComoClienteDevuelve403() throws Exception {
        mockMvc.perform(get("/api/v1/ventas")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.cliente(jwtService)))
                .andExpect(status().isForbidden());
    }

    @Test
    void buscarPorIdComoAdminDevuelveSelfYLinkALaLista() throws Exception {
        VentaDTO.Response venta = DatosFalsos.ventaResponse(1L);
        when(ventaService.buscarPorId(1L)).thenReturn(Optional.of(venta));

        mockMvc.perform(get("/api/v1/ventas/1")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.admin(jwtService)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.total").value(venta.getTotal()))
                .andExpect(jsonPath("$._links.self.href").exists())
                .andExpect(jsonPath("$._links['todas-las-ventas'].href").exists());
    }

    @Test
    void buscarPorIdInexistenteDevuelve404() throws Exception {
        when(ventaService.buscarPorId(99L)).thenReturn(Optional.empty());

        mockMvc.perform(get("/api/v1/ventas/99")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.admin(jwtService)))
                .andExpect(status().isNotFound());
    }

    @Test
    void crearSinFechaEsValidoYDevuelve201() throws Exception {
        VentaDTO.Request request = DatosFalsos.ventaRequest();
        request.setFecha(null);
        when(ventaService.guardar(any(VentaDTO.Request.class))).thenReturn(DatosFalsos.ventaResponse(5L));

        mockMvc.perform(post("/api/v1/ventas")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.admin(jwtService))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(DatosFalsos.json(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(5));
    }

    @Test
    void crearConTotalNegativoDevuelve400() throws Exception {
        VentaDTO.Request request = DatosFalsos.ventaRequest();
        request.setTotal(-100);

        mockMvc.perform(post("/api/v1/ventas")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.admin(jwtService))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(DatosFalsos.json(request)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detalles.total").exists());

        verify(ventaService, never()).guardar(any());
    }

    @Test
    void eliminarComoAdminDevuelve204() throws Exception {
        mockMvc.perform(delete("/api/v1/ventas/1")
                        .header(HttpHeaders.AUTHORIZATION, Tokens.admin(jwtService)))
                .andExpect(status().isNoContent());

        verify(ventaService).eliminar(1L);
    }
}
