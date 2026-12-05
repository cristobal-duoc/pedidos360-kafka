package com.dsy1107.auditoria.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

// Los topicos, el consumer group y los reintentos, leidos de application.yml (bloque "kafka-eventos").
@ConfigurationProperties(prefix = "kafka-eventos")
public record AuditoriaProperties(Topicos topicos, String grupo, Reintentos reintentos) {

    public record Topicos(String creadas, String resueltas) {
    }

    public record Reintentos(int maximo, long esperaInicialMs, double multiplicador) {
    }
}
