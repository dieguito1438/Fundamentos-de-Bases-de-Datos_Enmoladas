-- 1. Obtener todos los juegos de ritmo de velocidad cuyo costo sea menor o igual a $30MXN. Se debe ordenar los resultados de menor a mayor costo, y si se tiene igual precio por nombre.

SELECT *
FROM Juego
WHERE TipoJuego IN ('Ritmo', 'Velocidad')
  AND Costo <= 30
ORDER BY Costo ASC, Nombre ASC;

-- 2. Obtener todos los premios correspondientes al rango de edad adulto, pertenecientes a la categoría de premios medios. Se debe mostrar el nombre, valor aproximado y puntos necesarios, estos valores deberán ser renombrados a valor_monetario y puntos_requeridos.

SELECT
  Nombre,
  ValorAproximado AS valor_monetario,
  (ValorAproximado * 0.5) AS puntos_requeridos
FROM Premio
WHERE RangoEdad = 'Adulto'
  AND (ValorAproximado * 0.5) BETWEEN 1001 AND 3999;

-- 3. Necesitamos saber todas las máquinas que se encuentran en mantenimiento  o fuera de servicio en las diferentes sucursales.

SELECT *
FROM Maquina
WHERE EstadoMaquina IN ('Mantenimiento', 'FueraDeServicio')
ORDER BY IDSucursal, EstadoMaquina;


-- 4. Necesitamos averiguar el inventario de premios de todas las sucursales, incluyendo aquellas que todavía no tienen premios registrados en su inventario.
SELECT 
	s.IDSucursal,
	s.Nombre,
	s.Telefono,
	g.IDPremio,
	g.CantidadInicial 
FROM Sucursal AS s
LEFT JOIN Guardar AS g 
	ON s.IDSucursal = g.IDSucursal;


-- 5. Se debe conocer a los cajeros y los encargados de premios de todas las sucursales, deberá aparecer el RFC, nombre, apellido paterno, apellido materno y horario de trabajo.

SELECT 
  RFCCajero AS RFC,
  NombreCajero AS Nombre,
  ApellidoPaternoCajero AS ApellidoPaterno,
  ApellidoMaternoCajero AS ApellidoMaterno,
  EntradaCajero AS Entrada,
  SalidaCajero AS Salida,
  'Cajero' AS Empleado
FROM Cajero
UNION ALL
SELECT
  RFCEncPremios AS RFC,
  NombreEncPremios AS Nombre,
  ApellidoPaternoEncPremios AS ApellidoPaterno,
  ApellidoMaternoEncPremios AS ApellidoMaterno,
  EntradaEncPremios AS Entrada,
  SalidaEncPremios AS Salida,
  'Encargado Premios' AS Empleado
FROM EncargadoPremios;

-- 6. Se desea identificar a los clientes que han realizado al menos una recarga y que además han realizado al menos un canje de premios.
SELECT
	p.idcliente,
	p.nombre,
	p.apellidom,
	p.apellidop,
	p.fechanacimiento
FROM Pertenecer AS p 
INNER JOIN Recarga AS r 
    ON p.notarjeta = r.NoTarjeta
INNER JOIN Canje AS c 
    ON p.notarjeta = c.NoTarjeta;


-- 7. Debemos conocer a todos los clientes que nunca han realizado un canje.
SELECT idcliente, nombre, apellidop, apellidom 
FROM Cliente
WHERE idcliente NOT IN(
	SELECT Pertenecer.idcliente  
	FROM Pertenecer INNER JOIN Tarjeta ON Pertenecer.notarjeta = Tarjeta.notarjeta INNER JOIN Canje ON Tarjeta.notarjeta = Canje.notarjeta 
	);


-- 8. Se debe calcular el número de máquinas activas que se tiene en cada sucursal.
SELECT Sucursal.idsucursal, COUNT(Maquina.idmaquina) AS maquinas_activas
FROM sucursal LEFT JOIN Maquina ON Sucursal.idsucursal = Maquina.idsucursal AND Maquina.estadomaquina = 'Activo'
GROUP BY Sucursal.idsucursal;


-- 9. Obtener el rendimiento de los jugadores en los diferentes juegos. Para cada juego que se tenga al menos una partida registrada se deberá mostrar, el nombre del juego, tipo de juego, cantidad mínima de puntos obtenidos, cantidad máxima de puntos obtenidos, y el promedio de puntos obtenidos. Se deberá ordenar de mayor a menor promedio de puntos obtenidos.
SELECT Juego.nombre, Juego.tipojuego, MAX(Registropartida.puntuacion) as puntuacionMaxima, MIN(Registropartida.puntuacion) as puntuacionMinima, AVG(Registropartida.puntuacion) AS promedioPuntuaciones
FROM Juego inner JOIN Maquina ON Juego.idjuego = Maquina.idjuego INNER JOIN Registropartida ON Registropartida.idmaquina = Maquina.idmaquina
GROUP BY Juego.nombre, Juego.tipojuego 
ORDER BY promediopuntuaciones DESC;


-- 10. Calcular el dinero obtenido mediante las recargas realizadas durante el mes de noviembre del 2026.

SELECT SUM(Monto) AS TotalRecargasNov
FROM Recarga
WHERE Fecha >= '2026-11-01' AND Fecha <= '2026-11-30';


-- 11. Obtener los premios que han tenido mayor demanda entre los clientes. Se debe conocer el nombre, categoría y cantidad de unidades canjeadas considerando todas las sucursales. Se debe mostrar aquellos premios de los cuales se hayan canjeado al menos 10 unidades. Y mostrar la información ordenada de mayor a menor cantidad de unidades canjeadas.
SELECT Nombre,
       RangoEdad AS categoria,
       SUM(Cantidad) AS unidades_canjeadas
FROM Premio
INNER JOIN Incluir ON Premio.IDPremio = Incluir.IDPremio
GROUP BY Premio.IDPremio, Nombre, RangoEdad
HAVING SUM(Cantidad) >= 10
ORDER BY unidades_canjeadas DESC;


-- 12. Identificar a los empleados cuyo salario sea superior al salario promedio de todos los empleados de Puella Game.(*)

SELECT * FROM (
  SELECT CURPGerente AS CURP, RFCGerente AS RFC, NombreGerente AS Nombre, ApellidoPaternoGerente AS Apellido_Paterno, ApellidoMaternoGerente AS Apellido_Materno, SalarioGerente AS Salario, 'Gerente' AS Empleado
  FROM Gerente
  UNION ALL
  SELECT CURPCajero AS CURP, RFCCajero AS RFC, NombreCajero AS Nombre, ApellidoPaternoCajero AS Apellido_Paterno, ApellidoMaternoCajero AS Apellido_Materno, SalarioCajero AS Salario, 'Cajero' AS Empleado
  FROM Cajero
  UNION ALL 
  Select CURPEncPremios AS CURP, RFCEncPremios AS RFC, NombreEncPremios AS Nombre, ApellidoPaternoEncPremios AS Apellido_Paterno, ApellidoMaternoEncPremios AS Apellido_Materno, SalarioEncPremios AS Salario, 'Encargado Premios' AS Empleado
  FROM EncargadoPremios
  UNION ALL 
  SELECT CURPTecnico AS CURP, RFCTecnico AS RFC, NombreTecnico AS Nombre, ApellidoPaternoTecnico AS Apellido_Paterno, ApellidoMaternoTecnico AS Apellido_Materno, SalarioTecnico as Salario, 'Tecnico' AS Empleado
  FROM Tecnico
) WHERE Salario > (
  SELECT AVG(Salario)
  FROM(
    SELECT SalarioGerente AS Salario FROM Gerente
    UNION ALL
    SELECT SalarioCajero AS Salario FROM Cajero
    UNION ALL
    SELECT SalarioEncPremios AS Salario FROM EncargadoPremios
    UNION ALL
    SELECT SalarioTecnico AS Salario FROM Tecnico
  )
);


-- 13. Identificar todos los juegos que estén en al menos una máquina activa, pero que nunca hayan registrado alguna partida en ninguna de sus máquinas.(*)
SELECT *
FROM Juego
WHERE IDJuego IN (
        SELECT IDJuego
        FROM Maquina
        WHERE EstadoMaquina = 'Activo')
  AND IDJuego NOT IN (
        SELECT Maquina.IDJuego
        FROM Maquina
        INNER JOIN RegistroPartida ON RegistroPartida.IDMaquina = Maquina.IDMaquina
        WHERE Maquina.IDJuego IS NOT NULL);	

