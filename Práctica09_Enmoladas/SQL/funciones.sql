-- Función para obtener la edad del cliente
CREATE OR REPLACE FUNCTION obtenerEdad(numCliente INT)
	RETURNS INT
	AS $$
	DECLARE
		Edad INT;
	BEGIN 
		SELECT EXTRACT(YEAR FROM AGE(CURRENT_DATE, Cliente.FechaNacimiento))
		INTO Edad
		FROM Cliente 
		WHERE IDCliente = numCliente;

		RETURN Edad;
	END;
	$$
	LANGUAGE plpgsql;


-- Ejemplo de prueba
SELECT IDCliente,
       obtenerEdad(IDCliente) AS Edad
FROM Cliente;


-- Función para otener las ganancias de una sucursal
CREATE OR REPLACE FUNCTION obtenerGanancias(numSucursal INT)
	RETURNS NUMERIC
	AS $$
	DECLARE
		Ganancias NUMERIC;
		TotalRecargas NUMERIC;
		TotalPremios NUMERIC;
	BEGIN

		SELECT SUM(Recarga.Monto)
		INTO TotalRecargas
		FROM Recarga
		JOIN Cajero ON Recarga.CURPCajero = Cajero.CURPCajero
		WHERE Cajero.IDSucursal = numSucursal
		AND Recarga.Fecha >= '2026-01-01'
		AND Recarga.Fecha < '2027-01-01';
		
		SELECT SUM(Premio.ValorAproximado * 0.50 * Incluir.Cantidad)
		INTO TotalPremios
		FROM Canje
		JOIN EncargadoPremios ON Canje.CURPEncPremios = EncargadoPremios.CURPEncPremios
		JOIN Incluir ON Canje.IDCanjeo = Incluir.IDCanjeo
		JOIN Premio ON Incluir.IDPremio = Premio.IDPremio
		WHERE EncargadoPremios.IDSucursal = numSucursal
		AND Canje.Fecha >= '2026-01-01'
		AND Canje.Fecha < '2027-01-01';
		

		IF TotalRecargas IS NULL THEN
			TotalRecargas := 0;
		END IF;

		IF TotalPremios IS NULL THEN
			TotalPremios := 0;
		END IF;

		Ganancias := TotalRecargas - TotalPremios;
		
		RETURN Ganancias;
	END
	$$
	LANGUAGE plpgsql;

	