-- 2 procedimientos almacenados y 2 disparadores

-- Procedimientos almacenados

-- 1.



-- 2.



-- Disparadores

-- 1. Actualiza el stock de los premios cada vez que un cliente canjee algún premio.

CREATE OR REPLACE FUNCTION actualizar_stock_premio() RETURNS TRIGGER
AS 
$$
DECLARE 
    idSucursal INT;
    stockActual INT;
BEGIN
    SELECT ep.IDSucursal INTO idSucursal 
    FROM Canje c
    JOIN EncargadoPremios ep ON c.CURPEncPremios = ep.CURPEncPremios
    WHERE c.IDCanjeo = NEW.IDCanjeo;

    IF idSucursal IS NULL THEN
        RAISE EXCEPTION 'No se encontró una sucursal válida para el canje %', NEW.IDCanjeo;
    END IF;

    SELECT CantidadInicial INTO stockActual
    FROM Guarda
    WHERE IDPremio = NEW.IDPremio AND IDSucursal = idSucursal;

    IF stockActual IS NULL OR stockActual < NEW.Cantidad THEN
        RAISE EXCEPTION 'Stock insuficiente del premio % en la sucursal % (Disponibles: %)', NEW.IDPremio, idSucursal, COALESCE(stockActual, 0);
    END IF;

    UPDATE Guarda
    SET CantidadInicial = CantidadInicial - NEW.Cantidad 
    WHERE IDPremio = NEW.IDPremio AND IDSucursal = idSucursal;

    RETURN NEW;
END;
$$ 
LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER actualizarStock
    BEFORE INSERT ON Incluir
    FOR EACH ROW
    EXECUTE FUNCTION actualizar_stock_premio();

-- 2. Calcula el saldo que se tiene en cada tarjeta. Cada vez que el cliente juegue en algún juego, o recargue esa tarjeta, se tiene que reflejar.

CREATE OR REPLACE FUNCTION obtener_saldo_tarjeta(noTarjeta INT) RETURNS INT
AS
$$
DECLARE
    totalRecargas INT;
    totalGastado INT;
BEGIN
    SELECT COALESCE(SUM(Monto), 0) INTO total_recargas
    FROM Recarga
    WHERE NoTajeta = noTarjeta;

    SELECT COALESCE(SUM(j.Costo), 0) INTO totalGastado
    FROM RegistroPartida rp
    JOIN Maquina m ON rp.IDMaquina = m.IDMaquina
    JOIN Juego j ON m.IDJuego = j.IDJuego
    WHERE rp.NoTarjeta =  noTarjeta;

    Return totalRecargas - totalGastado;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION saldoRecarga() RETURNS TRIGGER 
AS
$$
DECLARE 
    nuevoSaldo INT;
BEGIN
    nuevoSaldo := obtener_saldo_tarjeta(NEW.NoTajeta);
    RAISE NOTICE 'Recarga realizada. Saldo de la tarjeta %: $%', NEW.NoTarjeta, nuevoSaldo;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER recargar_tarjeta
    AFTER INSERT ON Recarga
    FOR EACH ROW
    EXECUTE FUNCTION saldoRecarga();
    

CREATE OR REPLACE FUNCTION saldoPartida() RETURNS TRIGGER
AS
$$
DECLARE 
    saldoActual INT;
    costoJuego INT;
BEGIN
    saldoActual := obtener_saldo_tarjeta(NEW.NoTarjeta);

    SELECT j.Costo INTO costoJuego
    FROM Maquina m
    JOIN Juego j ON m.IDJuego = j.IDJuego
    WHERE m.IDMaquina = NEW.IDMaquina;

    IF costoJuego IS NULL THEN
        RAISE EXCEPTION 'La máquina % no tiene un juego válido asignado.', NEW.IDMaquina;
    END IF;

    IF saldoActual < costoJuego THEN
        RAISE EXCEPTION 'Saldo insuficiente en la tarjeta %', NEW.NoTajeta;
    END IF;

    RAISE NOTICE 'Partida registrada. Saldo restante: $%', (saldoActual - costoJuego);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER registrar_partida
    BEFORE INSERT ON RegistroPartida
    FOR EACH ROW 
    EXECUTE FUNCTION saldoPartida();