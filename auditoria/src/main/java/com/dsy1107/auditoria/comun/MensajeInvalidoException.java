package com.dsy1107.auditoria.comun;

// Error NO recuperable: el mensaje esta mal formado o le faltan datos.
// Reintentarlo daria el mismo resultado, asi que no se reintenta.
public class MensajeInvalidoException extends RuntimeException {

    public MensajeInvalidoException(String mensaje, Throwable causa) {
        super(mensaje, causa);
    }
}
