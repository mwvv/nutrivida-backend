package com.nutrivida.backend.repository;

import com.nutrivida.backend.model.VentaDetalle;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface VentaDetalleRepository extends JpaRepository<VentaDetalle, Long> {

    List<VentaDetalle> findByVentaIdIn(List<Long> ventaIds);
}
