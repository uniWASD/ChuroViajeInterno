package com.churoviaje.backend.puntaapunta;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.churoviaje.backend.anh.ServidorAnhFalso;
import com.churoviaje.backend.anh.ServidorAnhFalso.Respuesta;
import com.churoviaje.backend.config.PruebaIntegracionPostgis;
import com.churoviaje.backend.servicios.ConsultaAnh;
import com.churoviaje.backend.motor.AvisoTrafico;
import com.churoviaje.backend.motor.MotorDeRutas;
import com.churoviaje.backend.motor.TraficoDelMotor;
import com.churoviaje.backend.seguridad.JwtServicio;
import com.churoviaje.backend.servicios.ValidadorTokenGoogle;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.function.Predicate;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

/**
 * T-107 (#88): el recorrido principal de cada caso de uso, de CU-01 a CU-09, contra el backend entero: la base
 * PostGIS real de Testcontainers, el núcleo C++ real con la red irregular de prueba
 * ({@code 04_imp/motor_cpp/tests/datos/red_irregular.json}, la de la CI) y, para CU-09, un servidor de ANH falso.
 * Todo entra por HTTP, como lo hacen la app, el simulador y el servicio de WhatsApp. Incluye CP-149, CP-150 y CP-166.
 *
 * <p>En la red irregular, la ruta más corta de la Plaza al Mirador va por el Mercado y la Universidad; la otra, por el
 * Hospital, es unos 170 m más larga.
 */
@EnabledIfEnvironmentVariable(named = "MOTOR_PATH", matches = ".+")
@EnabledIfEnvironmentVariable(named = "RED_VIAL_PATH", matches = ".*red_irregular\\.json")
@TestPropertySource(properties = {"motor.habilitado=true", "motor.ejecutable=${MOTOR_PATH}",
        "motor.red-vial=${RED_VIAL_PATH}",
        "churoviaje.simulacion.credencial=" + CasosDeUsoPuntaAPuntaTest.CREDENCIAL_PRUEBA,
        "churoviaje.simulacion.demostracion=false",
        "churoviaje.simulacion.registro=${java.io.tmpdir}/churoviaje-punta-a-punta.log"})
class CasosDeUsoPuntaAPuntaTest extends PruebaIntegracionPostgis {

    static final String CREDENCIAL_PRUEBA = "credencial-de-prueba-punta-a-punta-0123456789";
    /** La misma de {@code src/test/resources/config/application.yml}. */
    private static final String CREDENCIAL_SERVICIO = "Bearer credencial-de-servicio-solo-para-pruebas-0123456789";

    private static final ZoneId BOLIVIA = ZoneId.of("America/La_Paz");
    /** Cada cuánto consulta la app los eventos nuevos ({@code EventosController.ciclo}). */
    private static final Duration CICLO_DE_LA_APP = Duration.ofSeconds(5);
    /** RNF-01: el evento tiene que verse en otro teléfono en 10 segundos o menos. */
    private static final Duration RNF01 = Duration.ofSeconds(10);
    /** RNF-02 y RNF-03: la ruta y la lista de surtidores, en menos de 3 segundos. */
    private static final Duration RNF02_RNF03 = Duration.ofSeconds(3);

    private static final String PLAZA = "{\"latitud\":-21.5355,\"longitud\":-64.7296}";
    private static final String MIRADOR = "{\"latitud\":-21.529,\"longitud\":-64.722}";
    private static final String PLAZA_A_MIRADOR = "{\"origen\":" + PLAZA + ",\"destino\":" + MIRADOR + "}";

    /** Estación de ANH falsa vinculada a «El Molle» del catálogo (V2). */
    private static final int ANH_EL_MOLLE = 2001;
    private static final String ANH_GASOLINA = "estaciones/?departamento=6&producto=0";
    private static final String ANH_DIESEL = "estaciones/?departamento=6&producto=1";
    private static final ServidorAnhFalso ANH = new ServidorAnhFalso();

    @DynamicPropertySource
    static void anhFalso(DynamicPropertyRegistry registro) {
        registro.add("churoviaje.anh.base", () -> ANH.base().toString());
        registro.add("churoviaje.anh.pausa", () -> "PT0S");
    }

    @AfterAll
    static void apagarAnh() {
        ANH.close();
    }

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;
    @Autowired JdbcTemplate jdbc;
    @Autowired JwtServicio jwtServicio;
    @Autowired MotorDeRutas motor;
    @Autowired TraficoDelMotor trafico;
    @Autowired ConsultaAnh consultaAnh;
    @MockitoBean ValidadorTokenGoogle google;

    private List<Map<String, Object>> vinculosAnh;

    @BeforeEach
    void preparar() throws Exception {
        long limite = System.currentTimeMillis() + 30_000;
        while (!motor.estaListo() && System.currentTimeMillis() < limite) {
            Thread.sleep(50);
        }
        assertThat(motor.estaListo()).as("el núcleo C++ cargó la red").isTrue();
        vaciarEventos();
        jdbc.update("delete from confirmacion_recarga");
        jdbc.update("delete from estado_combustible");
        vinculosAnh = jdbc.queryForList("select id, anh_id from surtidor where anh_id is not null");
    }

    @AfterEach
    void restaurar() {
        vaciarEventos();
        jdbc.update("delete from estado_combustible");
        jdbc.update("update surtidor set anh_id = null");
        for (Map<String, Object> v : vinculosAnh) {
            jdbc.update("update surtidor set anh_id = ? where id = ?", v.get("anh_id"), v.get("id"));
        }
    }

    /** Quita los eventos del núcleo y de la base, para que una prueba no le cambie las rutas a la siguiente. */
    private void vaciarEventos() {
        for (Long id : jdbc.queryForList("select id from evento_vial", Long.class)) {
            trafico.alCambiarUnEvento(AvisoTrafico.retira(id));
        }
        trafico.enviarPendientes();
        assertThat(trafico.cantidadPendiente()).isZero();
        jdbc.update("delete from voto");
        jdbc.update("delete from evento_vial");
    }

    // ------------------------------------------------------------------------------------------------- ayudas

    private long conductor(String googleId) {
        return jdbc.queryForObject("insert into conductor (google_id, fecha_alta) values (?, now()) returning id",
                Long.class, googleId + "-" + System.nanoTime());
    }

    private String jwt(long conductor) {
        return "Bearer " + jwtServicio.emitir(conductor, Instant.now());
    }

    private JsonNode cuerpo(ResultActions r) throws Exception {
        return json.readTree(r.andReturn().getResponse().getContentAsString());
    }

    private static String ahora(Duration desplazamiento) {
        return OffsetDateTime.now(BOLIVIA).plus(desplazamiento).truncatedTo(ChronoUnit.SECONDS).toString();
    }

    private ResultActions reportar(String autorizacion, String tipo, double lat, double lon) throws Exception {
        String cuerpo = "{\"tipo\":\"" + tipo + "\",\"ubicacion\":{\"latitud\":" + lat + ",\"longitud\":" + lon + "},"
                + "\"horaConfirmacion\":\"" + ahora(Duration.ZERO) + "\",\"minutosElegidos\":0}";
        return mvc.perform(post("/eventos").header("Authorization", autorizacion)
                .contentType(MediaType.APPLICATION_JSON).content(cuerpo));
    }

    private JsonNode eventos(String autorizacion) throws Exception {
        return cuerpo(mvc.perform(get("/eventos").header("Authorization", autorizacion)).andExpect(status().isOk()));
    }

    private void votar(long evento, String valor) throws Exception {
        mvc.perform(post("/eventos/" + evento + "/votos").header("Authorization", jwt(conductor("votante")))
                .contentType(MediaType.APPLICATION_JSON).content("{\"valor\":\"" + valor + "\"}"))
                .andExpect(status().isCreated());
    }

    private JsonNode ruta(String autorizacion, String peticion) throws Exception {
        return cuerpo(mvc.perform(post("/rutas").header("Authorization", autorizacion)
                .contentType(MediaType.APPLICATION_JSON).content(peticion)).andExpect(status().isOk()));
    }

    private static List<String> tramos(JsonNode ruta) {
        List<String> ids = new ArrayList<>();
        ruta.path("tramos").forEach(t -> ids.add(t.path("id").asText()));
        return ids;
    }

    /** El aviso al núcleo sale en otro hilo: se repite la ruta hasta que cumpla la condición, o 3 segundos. */
    private JsonNode esperarRuta(String autorizacion, Predicate<JsonNode> condicion) throws Exception {
        long limite = System.currentTimeMillis() + 3000;
        JsonNode r = ruta(autorizacion, PLAZA_A_MIRADOR);
        while (!condicion.test(r) && System.currentTimeMillis() < limite) {
            Thread.sleep(50);
            r = ruta(autorizacion, PLAZA_A_MIRADOR);
        }
        return r;
    }

    private JsonNode surtidor(String autorizacion, String nombre, String lat, String lon) throws Exception {
        JsonNode lista = cuerpo(mvc.perform(get("/surtidores").param("latitud", lat).param("longitud", lon)
                .header("Authorization", autorizacion)).andExpect(status().isOk()));
        for (JsonNode s : lista.path("surtidores")) {
            if (s.path("nombre").asText().equals(nombre)) {
                return s;
            }
        }
        throw new AssertionError("no está el surtidor " + nombre);
    }

    private static JsonNode combustible(JsonNode surtidor, String tipo) {
        for (JsonNode c : surtidor.path("combustibles")) {
            if (c.path("tipo").asText().equals(tipo)) {
                return c;
            }
        }
        throw new AssertionError("el surtidor no trae " + tipo + ": " + surtidor);
    }

    private static long milis(long desdeNanos) {
        return (System.nanoTime() - desdeNanos) / 1_000_000;
    }

    // ------------------------------------------------------------------------------------------------- CU-01

    @Test
    @DisplayName("CU-01: un conductor reporta un control policial; el repetido se rechaza y nadie ve quién lo reportó")
    void cu01ReportarEventoVial() throws Exception {
        String reportante = jwt(conductor("cu01"));
        String cuerpo = "{\"tipo\":\"CONTROL_POLICIAL\",\"ubicacion\":{\"latitud\":-21.5352,\"longitud\":-64.7290},"
                + "\"horaConfirmacion\":\"" + ahora(Duration.ZERO) + "\",\"minutosElegidos\":5,"
                + "\"posicionConductor\":" + PLAZA + "}";
        JsonNode creado = cuerpo(mvc.perform(post("/eventos").header("Authorization", reportante)
                        .contentType(MediaType.APPLICATION_JSON).content(cuerpo))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.tipo").value("CONTROL_POLICIAL"))
                .andExpect(jsonPath("$.estado").value("ACTIVO"))
                .andExpect(jsonPath("$.origen").value("CONDUCTOR")));
        assertThat(creado.has("reportante")).isFalse();

        reportar(reportante, "CONTROL_POLICIAL", -21.5352, -64.7291).andExpect(status().isConflict())
                .andExpect(jsonPath("$.codigo").value("REPORTE_DUPLICADO"));
        reportar(reportante, "CONGESTION", -21.5352, -64.7291).andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.codigo").value("TIPO_NO_REPORTABLE"));

        JsonNode visto = eventos(jwt(conductor("cu01-otro"))).path("eventos").get(0);
        assertThat(visto.path("id").asLong()).isEqualTo(creado.path("id").asLong());
        assertThat(visto.toString()).doesNotContain("reportante").doesNotContain("conductor");
    }

    // ------------------------------------------------------------------------------------------------- CU-02

    @Test
    @DisplayName("CU-02 y CP-149: el evento de un conductor llega a otro en su siguiente consulta en menos de 10 s (RNF-01); tres «falso» lo retiran")
    void cu02Cp149EventoLlegaAOtroConductorYSeRetiraPorVotos() throws Exception {
        String otro = jwt(conductor("cp149-otro"));
        String marca = eventos(otro).path("marca").asText();

        long inicio = System.nanoTime();
        long id = cuerpo(reportar(jwt(conductor("cp149-reportante")), "ACCIDENTE", -21.5340, -64.7270)
                .andExpect(status().isCreated())).path("id").asLong();
        long guardadoMs = milis(inicio);
        JsonNode cambios = cuerpo(mvc.perform(get("/eventos").param("desde", marca).header("Authorization", otro))
                .andExpect(status().isOk()));
        long hastaConsultaMs = milis(inicio);
        assertThat(cambios.path("eventos").findValuesAsText("id")).contains(String.valueOf(id));

        // Lo peor que puede pasar en el teléfono: el evento se guarda justo después de una consulta y la app espera
        // un ciclo entero antes de la siguiente.
        long peorCasoMs = hastaConsultaMs + CICLO_DE_LA_APP.toMillis();
        System.out.printf("CP-149: guardar el evento tardó %d ms; la siguiente consulta del otro conductor lo trajo a"
                        + " los %d ms; peor caso con el ciclo de %d s de la app: %d ms (límite RNF-01: %d ms)%n",
                guardadoMs, hastaConsultaMs, CICLO_DE_LA_APP.toSeconds(), peorCasoMs, RNF01.toMillis());
        assertThat(peorCasoMs).isLessThan(RNF01.toMillis());

        String nuevaMarca = cambios.path("marca").asText();
        for (int i = 0; i < 3; i++) {
            votar(id, "falso");
        }
        JsonNode despues = cuerpo(mvc.perform(get("/eventos").param("desde", nuevaMarca).header("Authorization", otro))
                .andExpect(status().isOk()));
        assertThat(despues.path("quitados").toString()).contains(String.valueOf(id));
        assertThat(jdbc.queryForObject("select estado from evento_vial where id = ?", String.class, id))
                .isEqualTo("RETIRADO");
    }

    // ------------------------------------------------------------------------------------------------- CU-03

    @Test
    @DisplayName("CU-03 y CP-150: la ruta Plaza-Mirador sale en menos de 3 s (RNF-02); un bloqueo reportado en ella la cambia")
    void cu03Cp150BloqueoCambiaLaRuta() throws Exception {
        String conductor = jwt(conductor("cp150"));
        long inicio = System.nanoTime();
        JsonNode antes = ruta(conductor, PLAZA_A_MIRADOR);
        long rutaMs = milis(inicio);
        assertThat(antes.path("estado").asText()).isEqualTo("ENCONTRADA");
        assertThat(tramos(antes)).containsExactly("Plaza-Mercado", "Mercado-Universidad", "Universidad-Mirador");
        assertThat(rutaMs).isLessThan(RNF02_RNF03.toMillis());

        // Bloqueo en la mitad de Mercado-Universidad (RN-03.6: un bloqueo vigente cierra el tramo).
        reportar(jwt(conductor("cp150-reportante")), "BLOQUEO", -21.5324, -64.7270).andExpect(status().isCreated());
        JsonNode despues = esperarRuta(conductor, r -> !tramos(r).contains("Mercado-Universidad"));

        assertThat(despues.path("estado").asText()).isEqualTo("ENCONTRADA");
        assertThat(tramos(despues)).containsExactly("Plaza-Hospital", "Hospital-Universidad", "Universidad-Mirador");
        assertThat(despues.path("distanciaM").asDouble()).isGreaterThan(antes.path("distanciaM").asDouble());
        System.out.printf("CP-150: antes del bloqueo %s (%.0f m, %d ms); con el bloqueo %s (%.0f m)%n", tramos(antes),
                antes.path("distanciaM").asDouble(), rutaMs, tramos(despues), despues.path("distanciaM").asDouble());
    }

    // ------------------------------------------------------------------------------------------------- CU-04

    @Test
    @DisplayName("CU-04: con un accidente adelante la revisión ofrece la alternativa; la telemetría lenta crea una congestión")
    void cu04RevisarRutaYCongestionPorTelemetria() throws Exception {
        String conductor = jwt(conductor("cu04"));
        JsonNode activa = ruta(conductor, PLAZA_A_MIRADOR);
        String faltan = json.writeValueAsString(tramos(activa));
        String revision = "{\"posicion\":" + PLAZA + ",\"tramos\":" + faltan + ",\"destino\":" + MIRADOR + "}";
        mvc.perform(post("/rutas/revision").header("Authorization", conductor)
                        .contentType(MediaType.APPLICATION_JSON).content(revision))
                .andExpect(status().isOk()).andExpect(jsonPath("$.estado").value("SIN_CAMBIOS"));

        long accidente = cuerpo(reportar(jwt(conductor("cu04-reportante")), "ACCIDENTE", -21.5324, -64.7270)
                .andExpect(status().isCreated())).path("id").asLong();
        long limite = System.currentTimeMillis() + 3000;
        JsonNode r;
        do {
            r = cuerpo(mvc.perform(post("/rutas/revision").header("Authorization", conductor)
                    .contentType(MediaType.APPLICATION_JSON).content(revision)).andExpect(status().isOk()));
        } while (!r.path("estado").asText().equals("ALTERNATIVA") && System.currentTimeMillis() < limite);
        assertThat(r.path("estado").asText()).isEqualTo("ALTERNATIVA");
        assertThat(r.path("eventoId").asLong()).isEqualTo(accidente);
        assertThat(r.path("tramos").get(0).path("id").asText()).isEqualTo("Plaza-Hospital");

        // Telemetría (P-13: una lectura cada 3 s): 45 s a 30 km/h y después 2,5 minutos a 4 km/h, por Terminal-Barrio Sur.
        double[] desde = {-21.541, -64.735};
        double[] hasta = {-21.542, -64.727};
        double largoM = 834.865;
        Instant fin = Instant.now().minusSeconds(1);
        int lecturas = (45 + 150) / 3;
        Instant comienzo = fin.minusSeconds(3L * (lecturas - 1));
        List<String> grupo = new ArrayList<>();
        double recorridoM = 0;
        for (int i = 0; i < lecturas; i++) {
            int segundo = 3 * i;
            double kmh = segundo <= 45 ? 30 : 4;
            if (i > 0) {
                recorridoM += kmh / 3.6 * 3;
            }
            double f = recorridoM / largoM;
            String lectura = String.format(Locale.ROOT,
                    "{\"ubicacion\":{\"latitud\":%.7f,\"longitud\":%.7f},\"precisionM\":5,\"momento\":\"%s\"}",
                    desde[0] + (hasta[0] - desde[0]) * f, desde[1] + (hasta[1] - desde[1]) * f,
                    OffsetDateTime.ofInstant(comienzo.plusSeconds(segundo), BOLIVIA));
            grupo.add(lectura);
            if (grupo.size() == 5 || i == lecturas - 1) {
                mvc.perform(post("/telemetria").header("Authorization", conductor)
                                .contentType(MediaType.APPLICATION_JSON)
                                .content("{\"lecturas\":[" + String.join(",", grupo) + "]}"))
                        .andExpect(status().isAccepted());
                grupo.clear();
            }
        }
        limite = System.currentTimeMillis() + 5000;
        JsonNode congestion = null;
        while (congestion == null && System.currentTimeMillis() < limite) {
            for (JsonNode e : eventos(conductor).path("eventos")) {
                if (e.path("tipo").asText().equals("CONGESTION")) {
                    congestion = e;
                }
            }
            Thread.sleep(100);
        }
        assertThat(congestion).as("congestión creada por la telemetría").isNotNull();
        assertThat(congestion.path("origen").asText()).isEqualTo("TELEMETRIA");
        assertThat(congestion.path("trazado").size()).isGreaterThan(1);
        assertThat(jdbc.queryForObject("select count(*) from evento_vial where tipo_codigo = 'CONGESTION'"
                + " and tramo_id = 'Terminal-Barrio_Sur'", Integer.class)).isEqualTo(1);
    }

    // ------------------------------------------------------------------------------------------------- CU-05

    @Test
    @DisplayName("CU-05: la confirmación de recarga en Las Vegas se ve en la lista de surtidores, que sale en menos de 3 s (RNF-03)")
    void cu05ConsultarSurtidoresYConfirmarRecarga() throws Exception {
        String conductor = jwt(conductor("cu05"));
        JsonNode antes = surtidor(conductor, "Las Vegas", "-21.5355", "-64.7296");
        assertThat(antes.path("informacionReciente").asBoolean()).isFalse();

        mvc.perform(post("/surtidores/" + antes.path("id").asLong() + "/confirmaciones")
                        .header("Authorization", conductor).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"tipo\":\"DIESEL\",\"ubicacion\":{\"latitud\":-21.52347,\"longitud\":-64.72477}}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.origen").value("CONDUCTORES"));

        long inicio = System.nanoTime();
        JsonNode despues = surtidor(jwt(conductor("cu05-otro")), "Las Vegas", "-21.5355", "-64.7296");
        long listaMs = milis(inicio);
        JsonNode diesel = combustible(despues, "DIESEL");
        assertThat(diesel.path("disponible").asBoolean()).isTrue();
        assertThat(diesel.path("origen").asText()).isEqualTo("CONDUCTORES");
        assertThat(despues.toString()).doesNotContain("conductor");
        assertThat(listaMs).isLessThan(RNF02_RNF03.toMillis());
        System.out.printf("CU-05: GET /surtidores respondió en %d ms (límite RNF-03: %d ms)%n", listaMs,
                RNF02_RNF03.toMillis());
    }

    // ------------------------------------------------------------------------------------------------- CU-06

    @Test
    @DisplayName("CU-06: el servicio de WhatsApp lee el catálogo, manda un «agotado» y la app lo ve con origen WhatsApp")
    void cu06MonitorearSurtidoresWhatsapp() throws Exception {
        JsonNode catalogo = cuerpo(mvc.perform(get("/monitoreo/surtidores").header("Authorization", CREDENCIAL_SERVICIO))
                .andExpect(status().isOk()));
        assertThat(catalogo.toString()).contains("Las Vegas");
        // 05_contratos.md: un JWT de conductor responde 403; sin credencial, 401.
        mvc.perform(get("/monitoreo/surtidores").header("Authorization", jwt(conductor("cu06-intruso"))))
                .andExpect(status().isForbidden());
        mvc.perform(get("/monitoreo/surtidores")).andExpect(status().isUnauthorized());

        String aviso = "{\"surtidor\":\"Las Vegas\",\"combustible\":\"Gasolina\",\"estado\":\"AGOTADO\",\"fecha\":\""
                + ahora(Duration.ofMinutes(-3)) + "\"}";
        mvc.perform(post("/monitoreo/resultados").header("Authorization", CREDENCIAL_SERVICIO)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"lote\":\"" + ahora(Duration.ZERO) + "\",\"avisos\":[" + aviso + "]}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.aceptados").value(1));

        JsonNode gasolina = combustible(surtidor(jwt(conductor("cu06")), "Las Vegas", "-21.5355", "-64.7296"),
                "GASOLINA");
        assertThat(gasolina.path("disponible").asBoolean()).isFalse();
        assertThat(gasolina.path("origen").asText()).isEqualTo("WHATSAPP");
    }

    // ------------------------------------------------------------------------------------------------- CU-07

    @Test
    @DisplayName("CU-07: un usuario fantasma reporta un evento que un conductor real no ve, y el borrado deja solo los datos reales")
    void cu07SimuladorNoTocaLosDatosReales() throws Exception {
        String real = jwt(conductor("cu07-real"));
        long eventoReal = cuerpo(reportar(real, "OTRO", -21.5415, -64.7300).andExpect(status().isCreated()))
                .path("id").asLong();

        String sesion = json.writeValueAsString(Map.of("credencial", CREDENCIAL_PRUEBA, "pruebaId", "punta-a-punta",
                "usuario", 1));
        String fantasma = "Bearer " + cuerpo(mvc.perform(post("/sesion/prueba")
                .contentType(MediaType.APPLICATION_JSON).content(sesion)).andExpect(status().isOk())).path("jwt").asText();
        long simulado = cuerpo(reportar(fantasma, "CONTROL_POLICIAL", -21.5418, -64.7280)
                .andExpect(status().isCreated())).path("id").asLong();

        List<String> vistos = eventos(jwt(conductor("cu07-otro"))).path("eventos").findValuesAsText("id");
        assertThat(vistos).contains(String.valueOf(eventoReal)).doesNotContain(String.valueOf(simulado));

        mvc.perform(post("/simulacion/borrar").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"credencial\":\"" + CREDENCIAL_PRUEBA + "\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.eventos").value(1))
                .andExpect(jsonPath("$.conductores").value(1));
        assertThat(jdbc.queryForObject("select count(*) from evento_vial where simulado", Integer.class)).isZero();
        assertThat(jdbc.queryForObject("select count(*) from conductor where simulado", Integer.class)).isZero();
        assertThat(jdbc.queryForObject("select count(*) from evento_vial where id = ?", Integer.class, eventoReal))
                .isEqualTo(1);
    }

    // ------------------------------------------------------------------------------------------------- CU-08

    @Test
    @DisplayName("CU-08: entra con Google, usa la app, renueva el JWT y al cerrar la sesión ya no puede renovarlo")
    void cu08IniciarYCerrarSesion() throws Exception {
        String cuenta = "cu08-" + System.nanoTime();
        when(google.identificarCuenta("token-" + cuenta)).thenReturn(Optional.of(cuenta));
        JsonNode sesion = cuerpo(mvc.perform(post("/sesion/google").contentType(MediaType.APPLICATION_JSON)
                .content("{\"tokenGoogle\":\"token-" + cuenta + "\"}")).andExpect(status().isOk()));
        String renovacion = "{\"tokenRenovacion\":\"" + sesion.path("tokenRenovacion").asText() + "\"}";

        mvc.perform(get("/catalogos").header("Authorization", "Bearer " + sesion.path("jwt").asText()))
                .andExpect(status().isOk());
        mvc.perform(get("/catalogos")).andExpect(status().isUnauthorized());

        JsonNode renovada = cuerpo(mvc.perform(post("/sesion/renovar").contentType(MediaType.APPLICATION_JSON)
                .content(renovacion)).andExpect(status().isOk()));
        assertThat(ruta("Bearer " + renovada.path("jwt").asText(), PLAZA_A_MIRADOR).path("estado").asText())
                .isEqualTo("ENCONTRADA");

        mvc.perform(post("/sesion/cerrar").contentType(MediaType.APPLICATION_JSON).content(renovacion))
                .andExpect(status().isNoContent());
        mvc.perform(post("/sesion/renovar").contentType(MediaType.APPLICATION_JSON).content(renovacion))
                .andExpect(status().isUnauthorized());
    }

    // ------------------------------------------------------------------------------------------------- CU-09

    @Test
    @DisplayName("CU-09 y CP-166: ANH falso con 0 litros de Gasolina en El Molle: sale agotado con origen ANH; si ANH responde 503, el dato sigue")
    void cu09Cp166AnhAgotadoYDespues503() throws Exception {
        long elMolle = jdbc.queryForObject("select id from surtidor where nombre = 'El Molle'", Long.class);
        jdbc.update("update surtidor set anh_id = null");
        jdbc.update("update surtidor set anh_id = ? where id = ?", ANH_EL_MOLLE, elMolle);
        String horaAnh = LocalDateTime.now(BOLIVIA).minusMinutes(5).truncatedTo(ChronoUnit.SECONDS)
                .format(DateTimeFormatter.ISO_LOCAL_DATE_TIME);
        ANH.reiniciar();
        ANH.responder("departamentos/?producto=0", Respuesta.json(ServidorAnhFalso.catalogo()));
        ANH.responder(ANH_GASOLINA, Respuesta.json(ServidorAnhFalso.listado(ServidorAnhFalso.estacion(ANH_EL_MOLLE,
                "EL MOLLE S.R.L.", -21.4530516, -64.7533344, 0, "0", "bajo", horaAnh))));
        ANH.responder(ANH_DIESEL, Respuesta.json(ServidorAnhFalso.listado()));
        ReflectionTestUtils.setField(consultaAnh, "noConsultarAntesDe", null);
        consultaAnh.consultar();

        String conductor = jwt(conductor("cp166"));
        JsonNode gasolina = combustible(surtidor(conductor, "El Molle", "-21.4530516", "-64.7533344"), "GASOLINA");
        assertThat(gasolina.path("disponible").asBoolean()).isFalse();
        assertThat(gasolina.path("origen").asText()).isEqualTo("ANH");
        assertThat(gasolina.path("litros").asDouble()).isZero();
        assertThat(gasolina.path("estadoAnh").asText()).isEqualTo("BAJO");

        ANH.responder(ANH_GASOLINA, Respuesta.estado(503));
        ANH.responder(ANH_DIESEL, Respuesta.estado(503));
        ReflectionTestUtils.setField(consultaAnh, "noConsultarAntesDe", null);
        consultaAnh.consultar();
        assertThat(ANH.pedidos(ANH_GASOLINA)).isGreaterThanOrEqualTo(2);

        JsonNode despues = combustible(surtidor(conductor, "El Molle", "-21.4530516", "-64.7533344"), "GASOLINA");
        assertThat(despues).isEqualTo(gasolina);
        System.out.println("CP-166: con 0 litros, El Molle salió Gasolina agotada con origen ANH; después del 503, "
                + "el mismo dato: " + despues);
    }
}
