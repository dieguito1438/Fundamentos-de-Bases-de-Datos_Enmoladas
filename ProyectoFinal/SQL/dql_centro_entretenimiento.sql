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


--4. Clientes que han sido VIP
SELECT Cliente.IDCliente, Cliente.Nombre, Cliente.ApellidoP, Cliente.ApellidoM, ConteoVisitas.Mes AS Mes_Visita, ConteoVisitas.Anio AS Anio_Visita, ((ConteoVisitas.Mes % 12)+ 1) AS Mes_VIP, (ConteoVisitas.Anio + (ConteoVisitas.Mes / 12)) AS Anio_VIP
FROM (
	SELECT Tarjeta.NoTarjeta, EXTRACT(MONTH FROM RegistroPartida.Fecha) AS Mes, EXTRACT (YEAR FROM RegistroPartida.Fecha) AS Anio, COUNT(DISTINCT RegistroPartida.Fecha) AS Visitas_Totales
	FROM RegistroPartida INNER JOIN Tarjeta ON RegistroPartida.NoTarjeta = Tarjeta.NoTarjeta INNER JOIN Pertenecer ON Tarjeta.NoTarjeta = Pertenecer.NoTarjeta
	GROUP BY Tarjeta.NoTarjeta, EXTRACT(MONTH FROM RegistroPartida.Fecha), EXTRACT(YEAR FROM RegistroPartida.Fecha)
		) AS ConteoVisitas
INNER JOIN Pertenecer ON ConteoVisitas.NoTarjeta = Pertenecer.NoTarjeta INNER JOIN Cliente ON Pertenecer.IDCliente = Cliente.IDCliente
WHERE ConteoVisitas.Visitas_Totales >= 10
ORDER BY Anio_VIP, Mes_VIP, Cliente.Nombre;