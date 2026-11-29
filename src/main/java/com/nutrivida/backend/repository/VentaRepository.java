package com.nutrivida.backend.repository;

import com.nutrivida.backend.model.Venta;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface VentaRepository extends JpaRepository<Venta, Long> {

    // Historial del cliente: sus ventas, de la más reciente a la más antigua
    List<Venta> findByUsuarioIdOrderByIdDesc(Long usuarioId);
}
