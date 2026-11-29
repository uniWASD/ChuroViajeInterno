package com.churoviaje.backend.puntaapunta;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.churoviaje.backend.config.PruebaIntegracionPostgis;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.MockMvc;

/**
 * T-107 (#88): cada operación que {@code 03_des/02_Arquitectura/05_contratos.md} define entre la app, el simulador o
 * el servicio de WhatsApp y el backend está implementada y aparece en la documentación OpenAPI.
 */
class ContratosEnOpenApiTest extends PruebaIntegracionPostgis {

    /** Las operaciones de las secciones «App y simulador con el backend» y «Servicio de WhatsApp/LLM con el backend». */
    private static final List<String> CONTRATO = List.of(
            "post /sesion/google", "post /sesion/renovar", "post /sesion/cerrar", "post /sesion/prueba",
            "post /simulacion/borrar", "get /catalogos", "post /rutas", "post /rutas/revision", "post /eventos",
            "get /eventos", "post /telemetria", "post /eventos/{id}/votos", "get /surtidores",
            "post /surtidores/{id}/confirmaciones", "get /lugares", "get /monitoreo/surtidores",
            "post /monitoreo/resultados");

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;

    @Test
    @DisplayName("Las 17 operaciones de 05_contratos.md están en /v3/api-docs con su método")
    void cadaOperacionDelContratoEstaDocumentada() throws Exception {
        JsonNode rutas = json.readTree(mvc.perform(get("/v3/api-docs")).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString()).path("paths");
        List<String> faltan = new ArrayList<>();
        for (String operacion : CONTRATO) {
            String[] partes = operacion.split(" ");
            if (!rutas.path(partes[1]).has(partes[0])) {
                faltan.add(operacion);
            }
        }
        assertThat(faltan).as("operaciones del contrato que no están en OpenAPI").isEmpty();
    }
}
