-- 15 consultas no triviales, deben regresar al menos 50 tuplas

--1. Sucursales con mayor cantidad de clientes
SELECT Sucursal.IDSucursal, Sucursal.Nombre, COUNT(DISTINCT RegistroPartida.NoTarjeta) AS Total_Clientes_Por_Sucursal
FROM Sucursal INNER JOIN Maquina ON Sucursal.IDSucursal = Maquina.IDSucursal INNER JOIN RegistroPartida ON Maquina.IDMaquina = RegistroPartida.IDMaquina 
GROUP BY Sucursal.IDSucursal, Sucursal.nombre 
ORDER BY Total_Clientes_Por_Sucursal DESC;


--2. Los juegos más jugados por sucursal
SELECT Sucursal.Nombre AS Nombre_Sucursal, Juego.Nombre AS Nombre_Juego, COUNT(RegistroPartida.IDRegistro) AS Total_Partidas_Jugadas
FROM RegistroPartida INNER JOIN Maquina ON RegistroPartida.IDMaquina = Maquina.IDMaquina INNER JOIN Sucursal ON Maquina.IDSucursal = Sucursal.IDSucursal INNER JOIN Juego ON Maquina.IDJuego = Juego.IDJuego
GROUP BY Sucursal.IDSucursal, Sucursal.Nombre, Juego.IDJuego, Juego.Nombre 
ORDER BY Sucursal.Nombre, Total_Partidas_Jugadas DESC;


--3. Métodos de pago más utilizados en cada sucursal
SELECT Sucursal.IDsucursal, Sucursal.Nombre, Recarga.MetodoAbono, COUNT(*) AS Recargas_Totales, SUM(Recarga.Monto) AS Monto_Total_Recaudado
FROM Recarga INNER JOIN Cajero ON Recarga.CURPCajero = Cajero.CURPCajero INNER JOIN Sucursal ON Cajero.IDSucursal = Sucursal.IDSucursal
GROUP BY Sucursal.IDSucursal, Sucursal.Nombre, Recarga.MetodoAbono
ORDER BY Sucursal.Nombre, Recargas_Totales DESC;



-- 4. Juegos de ritmo o velocidad con costo menor o igual a $30 MXN, junto con sus máquinas instaladas, partidas jugadas e ingresos estimados.
SELECT
    j.IDJuego,
    j.Nombre AS Nombre_Juego,
    j.TipoJuego,
    j.Costo,
    COUNT(DISTINCT m.IDMaquina) AS Maquinas_Instaladas,
    COUNT(rp.IDRegistro) AS Total_Partidas,
    COUNT(rp.IDRegistro) * j.Costo AS Ingresos_Estimados
FROM Juego j
LEFT JOIN Maquina m ON j.IDJuego = m.IDJuego
LEFT JOIN RegistroPartida rp ON m.IDMaquina = rp.IDMaquina
WHERE j.TipoJuego IN ('Ritmo', 'Velocidad')
  AND j.Costo <= 30
GROUP BY j.IDJuego, j.Nombre, j.TipoJuego, j.Costo
ORDER BY j.Costo ASC, Total_Partidas DESC, j.Nombre ASC;


-- 5. Premios del rango de edad adulto en categoría media (1,001 a 3,999 puntos), mostrando su valor monetario, puntos requeridos, sucursales con inventario, stock total y unidades canjeadas.
SELECT
    p.IDPremio,
    p.Nombre AS Nombre_Premio,
    p.ValorAproximado AS valor_monetario,
    ROUND(p.ValorAproximado * 0.5, 2) AS puntos_requeridos,
    COUNT(DISTINCT g.IDSucursal) AS Sucursales_Con_Stock,
    COALESCE(SUM(g.CantidadInicial), 0) AS Stock_Total,
    COALESCE(
        (SELECT SUM(i.Cantidad) FROM Incluir i WHERE i.IDPremio = p.IDPremio),
        0
    ) AS Unidades_Canjeadas
FROM Premio p
LEFT JOIN Guardar g ON p.IDPremio = g.IDPremio
WHERE p.RangoEdad = 'Adulto'
  AND (p.ValorAproximado * 0.5) BETWEEN 1001 AND 3999
GROUP BY p.IDPremio, p.Nombre, p.ValorAproximado
ORDER BY Unidades_Canjeadas DESC, puntos_requeridos DESC;


-- 6. Estado de las máquinas por sucursal (activas, en mantenimiento y fuera de servicio), porcentaje de disponibilidad y total de mantenimientos históricos.
SELECT
    s.IDSucursal,
    s.Nombre AS Nombre_Sucursal,
    s.Estado,
    COUNT(DISTINCT m.IDMaquina) AS Total_Maquinas,
    COUNT(DISTINCT CASE WHEN m.EstadoMaquina = 'Activo' THEN m.IDMaquina END) AS Activas,
    COUNT(DISTINCT CASE WHEN m.EstadoMaquina = 'Mantenimiento' THEN m.IDMaquina END) AS En_Mantenimiento,
    COUNT(DISTINCT CASE WHEN m.EstadoMaquina = 'FueraDeServicio' THEN m.IDMaquina END) AS Fuera_De_Servicio,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN m.EstadoMaquina = 'Activo' THEN m.IDMaquina END)
        / NULLIF(COUNT(DISTINCT m.IDMaquina), 0),
        2
    ) AS Porcentaje_Disponibilidad,
    COUNT(DISTINCT mt.IDMantenimiento) AS Total_Mantenimientos
FROM Sucursal s
INNER JOIN Maquina m ON s.IDSucursal = m.IDSucursal
LEFT JOIN Mantenimiento mt ON m.IDMaquina = mt.IDMaquina
GROUP BY s.IDSucursal, s.Nombre, s.Estado
ORDER BY Total_Maquinas DESC, Total_Mantenimientos DESC;

-- 7. Clientes con puntuación acumulada mayor o igual al promedio general, sus visitas distintas y gasto en juegos.
SELECT
    c.IDCliente,
    c.Nombre,
    c.ApellidoP,
    c.ApellidoM,
    c.Sexo,
    c.FechaNacimiento,
    t.NoTarjeta,
    COUNT(rp.IDRegistro) AS TotalPartidas,
    v.VisitasDistintas,
    SUM(rp.Puntuacion) AS PuntosAcumulados,
    SUM(j.Costo) AS GastoTotalJuegos
FROM Cliente AS c 
INNER JOIN Tarjeta AS t ON c.IDCliente = t.IDCliente
INNER JOIN RegistroPartida AS rp ON t.NoTarjeta = rp.NoTarjeta
INNER JOIN Maquina AS m ON rp.IDMaquina = m.IDMaquina
INNER JOIN Juego AS j ON m.IDJuego = j.IDJuego
INNER JOIN ( 
    select -- Visitas por tarjeta
        vis.NoTarjeta,
        COUNT(*) AS VisitasDistintas
    FROM ( -- Si alguien juega 10 veces el mismo día el mismo lugar, no son visitas diferentes
        SELECT distinct -- Diferentes:
            rp2.NoTarjeta,
            m2.IDSucursal,
            rp2.Fecha
        FROM RegistroPartida AS rp2
        INNER JOIN Maquina AS m2 ON rp2.IDMaquina = m2.IDMaquina
    ) AS vis 
    GROUP BY vis.NoTarjeta -- Para la cuenta
) AS v ON t.NoTarjeta = v.NoTarjeta -- Join de visitas diferentes por tarjeta con el resto, por NoTarjeta
GROUP BY 
    c.IDCliente,
    c.Nombre,
    c.ApellidoP,
    c.ApellidoM,
    c.Sexo,
    c.FechaNacimiento,
    t.NoTarjeta,
    v.VisitasDistintas
HAVING SUM(rp.Puntuacion) >= ( -- suma de la puntuación por grupo (que es un cliente individual junto con sus visitas)
    SELECT AVG(prom.PuntosTarjeta) -- Promedio de todos los puntajes por NoTarjeta
    FROM ( -- columna con puntajes por NoTarjeta 
        SELECT SUM(Puntuacion) AS PuntosTarjeta
        FROM RegistroPartida
        GROUP BY NoTarjeta
    ) AS prom
)
ORDER BY PuntosAcumulados DESC, VisitasDistintas DESC; -- Mayor puntaje primero, mayor cantidad de visitas después..

-- 8. Clientes que nunca han canjeado un premio y cuyo puntaje acumulado se ubica en el percentil 34 o superior.
SELECT
    c.IDCliente,
    c.Nombre,
    c.ApellidoP,
    c.ApellidoM,
    t.NoTarjeta,
    pt.TotalPartidas,
    pt.PuntosAcumulados
FROM Cliente AS c
INNER JOIN Tarjeta AS t ON c.IDCliente = t.IDCliente 
INNER JOIN ( -- Join de Cliente-Tarjeta con su total de partidas y puntaje acumulado
    SELECT
        NoTarjeta,
        COUNT(*) AS TotalPartidas, 
        SUM(Puntuacion) AS PuntosAcumulados
    FROM RegistroPartida
    GROUP BY NoTarjeta
) AS pt ON t.NoTarjeta = pt.NoTarjeta
WHERE NOT EXISTS ( -- (donde) No existe canjeo por NoTarjeta
    SELECT ca.IDCanjeo
    FROM Canje AS ca
    WHERE ca.NoTarjeta = t.NoTarjeta
)
AND pt.PuntosAcumulados >= ( -- Y que tambien, comparado contra el puntaje frontera del percentil 34
    SELECT MAX(bajos.Puntos) -- El puntaje maximo del 34% inferior es el borde
    FROM ( -- Puntos por tarjeta, solo el 0.34 del total de las tarjetas
        SELECT SUM(Puntuacion) AS Puntos
        FROM RegistroPartida
        GROUP BY NoTarjeta
        ORDER BY Puntos ASC
        LIMIT ( -- Solo la cantidad de tarjetas que representa el 34% del total de jugadores
            SELECT (COUNT(*) * 0.34)::INT
            FROM (
                SELECT DISTINCT NoTarjeta
                FROM RegistroPartida
            ) AS total_jugadores
        )
    ) AS bajos
)
ORDER BY pt.PuntosAcumulados DESC;

-- 9. Porcentaje de recargas realizadas mediante PayPal por cliente, comisión estimada y monto neto recibido.
SELECT
    c.IDCliente,
    c.Nombre,
    c.ApellidoP,
    c.ApellidoM,
    t.NoTarjeta,
    tot.TotalRecargas,
    pp.RecargasPayPal,
    (pp.RecargasPayPal * 100.0 / tot.TotalRecargas)::NUMERIC(5,2) AS PorcentajePayPal, -- Porcentaje de recargas realizadas mediante PayPal
    pp.MontoPayPal,
    pp.ComisionPayPal,
    (pp.MontoPayPal - pp.ComisionPayPal)::NUMERIC(10,2) AS MontoNetoPayPal -- Diferencia entre el monto total recargado por PayPal y la comisión estimada
FROM Cliente AS c
INNER JOIN Tarjeta AS t ON c.IDCliente = t.IDCliente -- Join de Cliente con Tarjeta
INNER JOIN ( -- Subconsulta para obtener el total de recargas por tarjeta
    SELECT
        NoTarjeta,
        COUNT(*) AS TotalRecargas
    FROM Recarga
    GROUP BY NoTarjeta
) AS tot ON t.NoTarjeta = tot.NoTarjeta -- Join con el total de recargas por tarjeta
INNER JOIN ( -- Subconsulta para obtener el total de recargas realizadas mediante PayPal por tarjeta, junto con el monto total y la comisión estimada
    SELECT 
        NoTarjeta,
        COUNT(*) AS RecargasPayPal,
        SUM(Monto) AS MontoPayPal,
        SUM(Monto * 0.0395 + 4.00)::NUMERIC(10,2) AS ComisionPayPal -- Comisión estimada de PayPal (3.95% + $4.00 MXN)
    FROM Recarga
    WHERE MetodoAbono = 'Paypal'
    GROUP BY NoTarjeta
) AS pp ON t.NoTarjeta = pp.NoTarjeta -- Join con el total de recargas realizadas mediante PayPal por tarjeta
ORDER BY PorcentajePayPal DESC, pp.ComisionPayPal DESC;

-- 10. Los Tecnicos con el mayor número de mantenimeintos realizados y sus areas de especialidad.
SELECT
    t.CURPTecnico,
    t.IDSucursal,
    t.NombreTecnico,
    t.ApellidoPaternoTecnico,
    t.ApellidoMaternoTecnico,
    t.Especialidad,
    COUNT(m.IDMantenimiento) AS total_mantenimientos
FROM Tecnico t
LEFT JOIN Mantenimiento m
    ON m.CURPTecnico = t.CURPTecnico
GROUP BY
    t.CURPTecnico,
    t.IDSucursal,
    t.NombreTecnico,
    t.ApellidoPaternoTecnico,
    t.ApellidoMaternoTecnico,
    t.Especialidad
ORDER BY
    total_mantenimientos DESC,
    t.ApellidoPaternoTecnico ASC,
    t.NombreTecnico ASC;



-- 11. Los premios más vendidos en todas las sucursales y la ganancia obtenida por cada uno de ellos.
SELECT 
	p.IDPremio,
	p.Nombre,
	p.ValorAproximado,
	count(i.IDPremio) * p.ValorAproximado AS total_ganancia
FROM Premio p
LEFT JOIN Incluir i
    ON i.IDPremio = p.IDPremio 
 GROUP BY
 	p.IDPremio,
	p.Nombre,
	p.ValorAproximado
ORDER BY
	total_ganancia DESC,
	p.Nombre ASC;

-- 12.  Las sucursales con el mayor porcentaje del presupuesto (total) destinado al sueldo de los empleados.
SELECT
    s.IDSucursal,
    s.Nombre AS nombre_sucursal,
    COALESCE(emp.total_sueldos, 0) AS total_sueldos,
    ROUND(
        COALESCE(emp.total_sueldos, 0) * 100.0 /
        NULLIF(SUM(COALESCE(emp.total_sueldos, 0)) OVER (), 0),
        2
    ) AS porcentaje_del_total_sueldos
FROM Sucursal s
LEFT JOIN (
    SELECT
        IDSucursal,
        SUM(Salario) AS total_sueldos
    FROM (
        SELECT IDSucursal, SalarioGerente AS Salario FROM Gerente
        UNION ALL
        SELECT IDSucursal, SalarioEncPremios AS Salario FROM EncargadoPremios
        UNION ALL
        SELECT IDSucursal, SalarioCajero AS Salario FROM Cajero
        UNION ALL
        SELECT IDSucursal, SalarioTecnico AS Salario FROM Tecnico
    ) todos_empleados
    GROUP BY IDSucursal
) emp
    ON emp.IDSucursal = s.IDSucursal
ORDER BY
    COALESCE(emp.total_sueldos, 0) DESC,
    s.IDSucursal ASC;

-- 13. Consulta Sucursales con mayor actividad de recargas por periodo mensual, y el monto recaudado total, el número de recargas totales en cada sucursal y el porcentaje que representan a nivel global
SELECT Sucursal.IDSucursal, 
	Sucursal.Nombre AS Nombre_Sucursal, 
	EXTRACT(YEAR FROM Recarga.Fecha) AS Anio, 
	EXTRACT(MONTH FROM Recarga.Fecha) AS Mes, 
	COUNT(*) AS Total_Recargas_Por_Sucursal, 
	SUM(Recarga.Monto) AS Monto_Total_Recaudado_Por_Sucursal, 
	
	ROUND(
		SUM(Recarga.Monto) * 100.0 / 
		( 
			SELECT SUM(r.Monto)
			FROM Recarga r
			WHERE EXTRACT(YEAR FROM r.Fecha) = EXTRACT(YEAR FROM MIN(Recarga.Fecha)) 
			AND
			EXTRACT(MONTH FROM r.Fecha) = EXTRACT(MONTH FROM MIN(Recarga.Fecha))
		), 2
	) AS Porcentaje_Recaudacion_Total_Global
FROM Recarga INNER JOIN Cajero ON Recarga.curpcajero  = Cajero.curpcajero INNER JOIN Sucursal ON Cajero.IDSucursal = Sucursal.IDSucursal
GROUP BY Sucursal.idsucursal, Sucursal.nombre , EXTRACT(YEAR FROM Recarga.Fecha), EXTRACT(MONTH FROM Recarga.Fecha)
ORDER BY Anio, Mes, Monto_Total_Recaudado_Por_Sucursal DESC;

-- 14. -- Consulta: Sucursales con menor cantidad de visitas en un mes
-- Obtiene las sucursales cuyo número de visitas (clientes únicos por día)
-- durante noviembre de 2026 fue menor o igual al promedio de la cadena.
SELECT
    s.IDSucursal,
    s.Nombre AS nombre_sucursal,
    s.Estado,
    COUNT(v.NoTarjeta) AS total_visitas
FROM Sucursal AS s
LEFT OUTER JOIN (
    SELECT DISTINCT
        m.IDSucursal,
        rp.NoTarjeta,
        rp.Fecha
    FROM Maquina AS m
    INNER JOIN RegistroPartida AS rp
        ON m.IDMaquina = rp.IDMaquina
    WHERE rp.Fecha BETWEEN '2026-11-01' AND '2026-11-30'
) AS v
    ON s.IDSucursal = v.IDSucursal
GROUP BY
    s.IDSucursal,
    s.Nombre,
    s.Estado
HAVING
    COUNT(v.NoTarjeta) <= (
        SELECT AVG(sub.visitas)
        FROM (
            SELECT COUNT(v2.NoTarjeta) AS visitas
            FROM Sucursal AS s2
            LEFT OUTER JOIN (
                SELECT DISTINCT
                    m2.IDSucursal,
                    rp2.NoTarjeta,
                    rp2.Fecha
                FROM Maquina AS m2
                INNER JOIN RegistroPartida AS rp2
                    ON m2.IDMaquina = rp2.IDMaquina
                WHERE rp2.Fecha BETWEEN '2026-11-01' AND '2026-11-30'
            ) AS v2
                ON s2.IDSucursal = v2.IDSucursal
            GROUP BY s2.IDSucursal
        ) AS sub
    )
ORDER BY
    total_visitas ASC,
    s.Nombre ASC

-- 15. Juegos que tienen máquinas en mantenimiento o fuera de servicio, comparadas contra el total de máquinas que posee cada juego
SELECT
    J.IDJuego,
    J.Nombre,
    J.TipoJuego,
    J.Costo,
    F.MaquinasNoActivas,
    T.TotalMaquinas,
    (F.MaquinasNoActivas * 100) / T.TotalMaquinas AS PorcentajeAfectado
FROM Juego AS J
INNER JOIN (
    SELECT IDJuego, COUNT(*) AS MaquinasNoActivas
    FROM Maquina
    WHERE EstadoMaquina IN ('Mantenimiento', 'FueraDeServicio')
    GROUP BY IDJuego
) AS F
    ON J.IDJuego = F.IDJuego
INNER JOIN (
    SELECT IDJuego, COUNT(*) AS TotalMaquinas
    FROM Maquina
    GROUP BY IDJuego
) AS T
    ON J.IDJuego = T.IDJuego
ORDER BY F.MaquinasNoActivas DESC, PorcentajeAfectado DESC, J.Nombre ASC;
