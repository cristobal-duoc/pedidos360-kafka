package com.dsy1107.auditoria;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.dsy1107.auditoria.comun.LectorEventos;
import com.dsy1107.auditoria.comun.MensajeInvalidoException;
import com.dsy1107.auditoria.comun.SolicitudEvento;
import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

// El contexto arranca con toda la configuracion y el lector valida los eventos.
// El consumidor no se enciende: en las pruebas no hay Kafka.
@SpringBootTest(properties = "spring.kafka.listener.auto-startup=false")
class AuditoriaApplicationTests {

    @Autowired
    LectorEventos lector;

    private static byte[] bytes(String s) {
        return s.getBytes(StandardCharsets.UTF_8);
    }

    @Test
    void contextLoads() {
    }

    @Test
    void leeUnEventoValido() {
        SolicitudEvento e = lector.leer(bytes(
            "{\"tipo\":\"solicitud.creada\",\"id\":7,\"estado\":\"PENDIENTE\",\"fecha\":\"2026-11-27T16:30:08Z\"}"));
        assertEquals(7L, e.id());
        assertEquals("solicitud.creada", e.tipo());
    }

    @Test
    void rechazaJsonRoto() {
        assertThrows(MensajeInvalidoException.class, () -> lector.leer(bytes("esto no es json")));
    }

    @Test
    void rechazaEventoSinId() {
        assertThrows(MensajeInvalidoException.class, () -> lector.leer(bytes("{\"tipo\":\"solicitud.creada\"}")));
    }
}
