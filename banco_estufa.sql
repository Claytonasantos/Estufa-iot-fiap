CREATE DATABASE IF NOT EXISTS estufa_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE estufa_db;


CREATE TABLE IF NOT EXISTS leituras_estufa (
    id                  INT UNSIGNED    NOT NULL AUTO_INCREMENT,

    temperatura         DECIMAL(5, 2)   NULL COMMENT 'Temperatura interna da estufa em °C',
    umidade_ar          DECIMAL(5, 2)   NULL COMMENT 'Umidade relativa do ar interno em %',

    umidade_solo        TINYINT UNSIGNED NULL COMMENT 'Umidade do solo em % (0–100)',

    temp_externa        DECIMAL(5, 2)   NULL COMMENT 'Temperatura externa via OpenWeather em °C',
    umidade_ext         TINYINT UNSIGNED NULL COMMENT 'Umidade externa via OpenWeather em %',
    descricao_clima     VARCHAR(100)    NULL COMMENT 'Descrição textual do clima externo',

    timestamp_leitura   DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                        COMMENT 'Momento exato da leitura (UTC)',

    PRIMARY KEY (id),

    INDEX idx_timestamp (timestamp_leitura)
)
ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_unicode_ci
COMMENT = 'Histórico de leituras dos sensores da estufa inteligente';


CREATE TABLE IF NOT EXISTS alertas_estufa (
    id              INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    tipo_alerta     ENUM(
                        'TEMP_ALTA',
                        'TEMP_BAIXA',
                        'SOLO_SECO',
                        'SOLO_ENCHARCADO',
                        'UMIDADE_BAIXA',
                        'UMIDADE_ALTA'
                    )               NOT NULL COMMENT 'Categoria do alerta disparado',
    descricao       VARCHAR(255)    NOT NULL COMMENT 'Mensagem descritiva do alerta',
    valor_medido    DECIMAL(8, 2)   NOT NULL COMMENT 'Valor que gerou o alerta',
    timestamp_alerta DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    INDEX idx_tipo    (tipo_alerta),
    INDEX idx_ts_alert (timestamp_alerta)
)
ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_unicode_ci
COMMENT = 'Registro de alertas disparados pelo sistema de monitoramento';


INSERT INTO leituras_estufa
    (temperatura, umidade_ar, umidade_solo, temp_externa, umidade_ext, descricao_clima)
VALUES
    (24.5, 62.3, 55, 22.1, 75, 'céu limpo'),
    (26.0, 58.7, 48, 23.5, 70, 'poucas nuvens'),
    (28.3, 55.1, 40, 25.0, 65, 'parcialmente nublado'),
    (30.1, 51.4, 32, 26.8, 60, 'ensolarado'),
    (31.8, 48.0, 25, 28.1, 55, 'ensolarado');


CREATE OR REPLACE VIEW vw_ultima_leitura AS
SELECT *
FROM   leituras_estufa
ORDER BY timestamp_leitura DESC
LIMIT 1;

-- Médias das últimas 24 horas
CREATE OR REPLACE VIEW vw_medias_24h AS
SELECT
    ROUND(AVG(temperatura),    2) AS media_temperatura,
    ROUND(AVG(umidade_ar),     2) AS media_umidade_ar,
    ROUND(AVG(umidade_solo),   2) AS media_umidade_solo,
    ROUND(MAX(temperatura),    2) AS max_temperatura,
    ROUND(MIN(temperatura),    2) AS min_temperatura,
    COUNT(*)                       AS total_leituras
FROM leituras_estufa
WHERE timestamp_leitura >= NOW() - INTERVAL 24 HOUR;

-- Verificação rápida
SELECT 'Banco criado com sucesso! ✅' AS status;
SELECT COUNT(*) AS registros_exemplo FROM leituras_estufa;
SELECT * FROM leituras_estufa;
