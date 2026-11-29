package com.nutrivida.backend.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.time.LocalDate;
import java.util.List;

// Compra desde el carrito: el cliente solo envía qué productos y cuántos.
// El usuario sale del token y los precios de la base de datos.
public class CompraDTO {

    @Data
    @Schema(name = "CompraRequest")
    public static class Request {
        @NotEmpty(message = "El carrito está vacío")
        @Valid
        private List<Item> items;
    }

    @Data
    @Schema(name = "CompraItem")
    public static class Item {
        @NotNull(message = "El producto es obligatorio")
        private Long productoId;

        @NotNull(message = "La cantidad es obligatoria")
        @Min(value = 1, message = "La cantidad mínima es 1")
        @Max(value = 20, message = "La cantidad máxima por producto es 20")
        private Integer cantidad;
    }

    @Data
    @Schema(name = "CompraResponse")
    public static class Response {
        private Long ventaId;
        private LocalDate fecha;
        private Integer total;
        private List<Detalle> detalle;
    }

    @Data
    @Schema(name = "CompraDetalle")
    public static class Detalle {
        private Long productoId;
        private String nombre;
        private Integer cantidad;
        private Integer precioUnitario;
        private Integer subtotal;
    }
}
