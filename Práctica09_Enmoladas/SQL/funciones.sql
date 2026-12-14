-- Función para obtener la edad del cliente
CREATE or replace function obtenerEdad(FechaNacimiento DATE)
	returns INT
	as $$
	declare
		Edad INT;
	begin 
		Edad := EXTRACT(YEAR FROM AGE(CURRENT_DATE, FechaNacimiento));
		return Edad;
	end;
	$$
	Language plpgsql;


-- Función para otener las ganancias de una sucursal
create or replace function obtenerGanancias(numSucursal INT)
	returns NUMERIC
	as $$
	declare
		Ganancias NUMERIC;
		TotalRecargas NUMERIC;
		TotalPremios NUMERIC;
	begin

		select SUM(Recarga.Monto)
		INTO TotalRecargas
		from Recarga
		join Cajero on Recarga.CURPCajero = Cajero.CURPCajero
		where Cajero.IDSucursal = numSucursal
		and Recarga.Fecha >= '2026-01-01'
		and Recarga.Fecha < '2027-01-01';
		
		select SUM(Premio.ValorAproximado * 0.50 * Incluir.Cantidad)
		INTO TotalPremios
		from Canje
		join EncargadoPremios on Canje.CURPEncPremios = EncargadoPremios.CURPEncPremios
		join Incluir on Canje.IDCanjeo = Incluir.IDCanjeo
		join Premio on Incluir.IDPremio = Premio.IDPremio
		where EncargadoPremios.IDSucursal = numSucursal
		and Canje.Fecha >= '2026-01-01'
		and Canje.Fecha < '2027-01-01';
		

		if TotalRecargas is null then
			TotalRecargas := 0;
		end if;

		if TotalPremios is null then
			TotalPremios := 0;
		end if;

		Ganancias := TotalRecargas - TotalPremios;
		
		return Ganancias;
	end
	$$
	language plpgsql;

	