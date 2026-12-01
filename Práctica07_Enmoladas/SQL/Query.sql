
-- Clientes cuyo nombre empiece con R
SELECT *
FROM Cliente
WHERE Nombre LIKE 'R%';

-- Canjes que se hayan realizado después del 1 de octubre del 2026 pero antes del 3 de noviembre del 2026.
SELECT *
FROM Canje 
WHERE Fecha >= '2026-10-01'
  AND Fecha < '2026-11-03';


-- Gerentes que hayan nacido en el mes de noviembre.
SELECT *
FROM Gerente
WHERE EXTRACT(MONTH FROM FechaNacimientoGerente) = 11;


-- Premios cuyo rango de edad sea juvenil y cuyo puntos necesarios sea mayor a 2000.
SELECT IDPremio, Nombre, RangoEdad, ValorAproximado, (ValorAproximado * 0.5) AS PuntosNecesarios
FROM Premio
WHERE RangoEdad = 'Juvenil'
  AND (ValorAproximado * 0.5) > 2000


SELECT *
FROM Recarga;

