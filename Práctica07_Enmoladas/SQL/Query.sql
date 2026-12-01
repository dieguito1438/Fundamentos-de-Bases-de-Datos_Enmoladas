
-- Premios cuyo rango de edad sea juvenil y cuyo puntos necesarios sea mayor a 2000.
SELECT IDPremio, Nombre, RangoEdad, ValorAproximado, (ValorAproximado * 0.5) AS PuntosNecesarios
FROM Premio
WHERE RangoEdad = 'Juvenil'
  AND (ValorAproximado * 0.5) > 2000

-- Clientes cuyo nombre empiece con R
SELECT *
FROM Cliente
WHERE Nombre LIKE 'R%';
