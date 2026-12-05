package com.dsy1107.auditoria.config;

import com.dsy1107.auditoria.comun.MensajeInvalidoException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.kafka.listener.DefaultErrorHandler;
import org.springframework.util.backoff.ExponentialBackOff;

// Manejo de errores del consumidor Kafka de auditoria.
//
//   error al registrar -> se reintenta con espera creciente (1 s, 2 s).
//   mensaje invalido   -> sin reintentos: reintentarlo daria el mismo resultado.
//   si se agotan       -> queda registrado en el log y el consumidor sigue con el
//                         siguiente evento: un mensaje malo no detiene la particion.
@Configuration
@EnableConfigurationProperties(AuditoriaProperties.class)
public class KafkaConfig {

    private static final Logger log = LoggerFactory.getLogger(KafkaConfig.class);

    @Bean
    DefaultErrorHandler manejoDeErroresKafka(AuditoriaProperties props) {
        AuditoriaProperties.Reintentos r = props.reintentos();
        ExponentialBackOff espera = new ExponentialBackOff(r.esperaInicialMs(), r.multiplicador());
        espera.setMaxAttempts(r.maximo() - 1); // el primer intento + los reintentos = maximo

        DefaultErrorHandler manejador = new DefaultErrorHandler((registro, error) -> {
            Throwable causa = causa(error);
            String como = causa instanceof MensajeInvalidoException
                ? "invalido, sin reintentos"
                : "tras " + r.maximo() + " intentos";
            log.error("[KAFKA] Evento descartado ({}) | topico {} particion {} offset {} | causa: {}",
                como, registro.topic(), registro.partition(), registro.offset(), causa.getMessage());
        }, espera);
        manejador.addNotRetryableExceptions(MensajeInvalidoException.class);
        return manejador;
    }

    // El error propio (mensaje invalido) si lo hay; si no, el mas profundo.
    private static Throwable causa(Throwable e) {
        Throwable c = e;
        while (c.getCause() != null && !(c instanceof MensajeInvalidoException)) {
            c = c.getCause();
        }
        return c;
    }
}
