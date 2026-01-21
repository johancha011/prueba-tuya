

CREATE DATABASE Prueba_tuya

use Prueba_tuya

CREATE TABLE historia_saldos (
    identificacion VARCHAR(50) NOT NULL,
    corte_mes DATE NOT NULL,
    saldo DECIMAL(18,2) NOT NULL,
    CONSTRAINT PK_historia PRIMARY KEY (identificacion, corte_mes)
);

CREATE TABLE retiros (
    identificacion VARCHAR(50) NOT NULL PRIMARY KEY,
    fecha_retiro DATE NOT NULL
);


select *  from retiros


-- parametros
DECLARE @fecha_base DATE = '2024-12-31';
DECLARE @n INT = 3;

WITH saldos_validos AS (
    SELECT
        h.identificacion,
        h.corte_mes,
        h.saldo
    FROM historia_saldos h
    LEFT JOIN retiros r
        ON h.identificacion = r.identificacion
    WHERE h.corte_mes <= @fecha_base
      AND (r.fecha_retiro IS NULL OR h.corte_mes <= r.fecha_retiro)
),
niveles AS (
    SELECT
        identificacion,
        corte_mes,
        CASE
            WHEN saldo >= 0        AND saldo < 300000   THEN 'N0'
            WHEN saldo >= 300000   AND saldo < 1000000  THEN 'N1'
            WHEN saldo >= 1000000  AND saldo < 3000000  THEN 'N2'
            WHEN saldo >= 3000000  AND saldo < 5000000  THEN 'N3'
            ELSE 'N4'
        END AS nivel
    FROM saldos_validos
),
marcas AS (
    SELECT
        *,
        CASE
            WHEN nivel = LAG(nivel) OVER (
                PARTITION BY identificacion ORDER BY corte_mes
            )
            THEN 0 ELSE 1
        END AS cambio
    FROM niveles
),
grupos AS (
    SELECT
        *,
        SUM(cambio) OVER (
            PARTITION BY identificacion ORDER BY corte_mes
        ) AS grupo_racha
    FROM marcas
),
rachas AS (
    SELECT
        identificacion,
        nivel,
        COUNT(*) AS racha,
        MAX(corte_mes) AS fecha_fin
    FROM grupos
    GROUP BY identificacion, nivel, grupo_racha
),
rachas_validas AS (
    SELECT *
    FROM rachas
    WHERE racha >= @n
      AND fecha_fin <= @fecha_base
),
resultado_final AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY identificacion
            ORDER BY racha DESC, fecha_fin DESC
        ) AS rn
    FROM rachas_validas
)
SELECT
    identificacion,
    racha,
    fecha_fin,
    nivel
FROM resultado_final
WHERE rn = 1;