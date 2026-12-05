package com.dsy1107.auditoria.comun;

import org.springframework.stereotype.Component;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.ObjectMapper;

// Convierte el cuerpo del mensaje en un SolicitudEvento y valida que traiga lo minimo.
// Se lee a mano y no con un deserializador de Kafka: asi un JSON roto es un error
// que se maneja explicitamente (MensajeInvalidoException) y no detiene la particion.
@Component
public class LectorEventos {

    private final ObjectMapper json;

    public LectorEventos(ObjectMapper json) {
        this.json = json;
    }

    public SolicitudEvento leer(byte[] cuerpo) {
        SolicitudEvento evento;
        try {
            evento = json.readValue(cuerpo, SolicitudEvento.class);
        } catch (JacksonException e) {
            throw new MensajeInvalidoException("El cuerpo no es un evento JSON valido", e);
        }
        if (evento == null || evento.id() == null || evento.tipo() == null) {
            throw new MensajeInvalidoException("Al evento le falta el id o el tipo", null);
        }
        return evento;
    }
}
