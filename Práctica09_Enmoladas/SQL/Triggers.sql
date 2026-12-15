-- Disparadores

-- 1. Actualiza el stock de los premios cada vez que un cliente canjee algún premio.

-- Función que se encarga de actualizar el stock de los premios al recibirse un nuevo registro de la tabla Incluir
-- Si el stock es menor al que se solicita se lanza una excepción para invalidar la inserción.
CREATE OR REPLACE FUNCTION actualizar_stock_premio() RETURNS TRIGGER
AS 
$$
DECLARE 
    v_id_sucursal INT;
    stockActual INT;
BEGIN
    -- Buscamos la sucursal en donde se esta realizando el canje para poder obtener su stock.
    SELECT ep.IDSucursal INTO v_id_sucursal 
    FROM Canje c
    JOIN EncargadoPremios ep ON c.CURPEncPremios = ep.CURPEncPremios
    WHERE c.IDCanjeo = NEW.IDCanjeo;

    -- Si la sucursal no existe lanzamos una excepción para detener la inserción. No puede haber canjees en sucursales que no existen.
    IF v_id_sucursal IS NULL THEN
        RAISE EXCEPTION 'No se encontró una sucursal válida para el canje %', NEW.IDCanjeo;
    END IF;

    -- Buscamos el stock en la sucursal del premio por el que se quieren canjear los productos.
    SELECT CantidadInicial INTO stockActual
    FROM Guardar
    WHERE IDPremio = NEW.IDPremio AND IDSucursal = v_id_sucursal;

    -- Si el stock es menor a la cantidad que se solicita, se lanza la excepción explciando que hay menos de los que se solicitan.
    IF stockActual IS NULL OR stockActual < NEW.Cantidad THEN
        RAISE EXCEPTION 'Stock insuficiente del premio % en la sucursal % (Disponibles: %)', NEW.IDPremio, v_id_sucursal, COALESCE(stockActual, 0);
    END IF;

    -- Actualizamos el stock del premio solicitado restandole las unidades canjeadas en la sucursal donde se realizo el canjeo.
    UPDATE Guardar
    SET CantidadInicial = CantidadInicial - NEW.Cantidad 
    WHERE IDPremio = NEW.IDPremio AND IDSucursal = v_id_sucursal;

    RETURN NEW;
END;
$$ 
LANGUAGE plpgsql;

-- Trigger que se encargará de llamar a la función de actualizar_stock_premio() antes de intentar insertar en la tabla Incluir.
-- Para que un premio se incluya en el canjeo debe de estar disponible en esa sucursal y de tener las unidades suficientes.
CREATE OR REPLACE TRIGGER actualizarStock
    BEFORE INSERT ON Incluir
    FOR EACH ROW
    EXECUTE FUNCTION actualizar_stock_premio();


-- 2. Calcula el saldo que se tiene en cada tarjeta. Cada vez que el cliente juegue en algún juego, o recargue esa tarjeta, se tiene que reflejar.

-- Función que se encarga de obtener el saldo de una tarjeta.
-- @param noTarjeta, el número de la tarjeta del cual se desea obtener el saldo actual.
CREATE OR REPLACE FUNCTION obtener_saldo_tarjeta(p_no_tarjeta INT) RETURNS INT
AS
$$
DECLARE
    totalRecargas INT;
    totalGastado INT;
BEGIN
    SELECT COALESCE(SUM(Monto), 0) INTO totalRecargas
    FROM Recarga
    WHERE NoTarjeta = p_no_tarjeta;

    SELECT COALESCE(SUM(j.Costo), 0) INTO totalGastado
    FROM RegistroPartida rp
    JOIN Maquina m ON rp.IDMaquina = m.IDMaquina
    JOIN Juego j ON m.IDJuego = j.IDJuego
    WHERE rp.NoTarjeta = p_no_tarjeta;

    RETURN totalRecargas - totalGastado;
END;
$$ LANGUAGE plpgsql;

-- Función que se encarga de mostrarnos el saldo de la tarjeta a la cual se le realizo una Recarga.
-- Debido a que la BD ya checa que no se registren recargas con saldo menor a 0, solo hay que mostrar el nuevo saldo.
CREATE OR REPLACE FUNCTION saldoRecarga() RETURNS TRIGGER 
AS
$$
DECLARE 
    nuevoSaldo INT;
BEGIN
    -- Obtenemos el saldo de la tarjeta y lo mostramos. Debido a que el disparador se activa despues de registrarse la recarga, esta ya se toma en cuenta en la función llamada.
    nuevoSaldo := obtener_saldo_tarjeta(NEW.NoTarjeta);
    RAISE NOTICE 'Recarga realizada. Saldo de la tarjeta %: $%', NEW.NoTarjeta, nuevoSaldo;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger que se encarga de llamar a la función saldoRecarga() la cual nos muestra el nuevo saldo despues de registrar la recarga.
CREATE OR REPLACE TRIGGER recargar_tarjeta
    AFTER INSERT ON Recarga
    FOR EACH ROW
    EXECUTE FUNCTION saldoRecarga();


-- Función que se encarga de mostrarnos el saldo de la tarjeta al momento de intentar jugar un juego.
-- Si el saldo de la tarjeta es menor al costo del juego no se le permite registrar la partida.
CREATE OR REPLACE FUNCTION saldoPartida() RETURNS TRIGGER
AS
$$
DECLARE 
    saldoActual INT;
    costoJuego INT;
BEGIN
    -- Obtenemos el saldo de la tarjeta con la que se quiere pagar la partida
    saldoActual := obtener_saldo_tarjeta(NEW.NoTarjeta);

    -- Buscamos el costo del juego que se quiere jugar
    SELECT j.Costo INTO costoJuego
    FROM Maquina m
    JOIN Juego j ON m.IDJuego = j.IDJuego
    WHERE m.IDMaquina = NEW.IDMaquina;

    -- Si el costo no existe es porque el juego no existe, por lo que es un error de la BD. (No deberia de suceder)
    IF costoJuego IS NULL THEN
        RAISE EXCEPTION 'La máquina % no tiene un juego válido asignado.', NEW.IDMaquina;
    END IF;

    -- Si el saldo de la tarjeta es menor al costo del juego no se permite registrar la partida.
    IF saldoActual < costoJuego THEN
        RAISE EXCEPTION 'Saldo insuficiente en la tarjeta %', NEW.NoTarjeta;
    END IF;

    -- Si el saldo es suficiente, se permite la incersión de la partida y se calcula el nuevo saldo.
    RAISE NOTICE 'Partida registrada. Saldo restante: $%', (saldoActual - costoJuego);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger que se encarga de llamar a la función saldoPartida() para "autorizar" o no las incersiones de la tabla RegistroPartida.
-- Se dispara antes de la inserción para corroborar que el saldo es suficiente y evitarnos saldos negativos.
CREATE OR REPLACE TRIGGER registrar_partida
    BEFORE INSERT ON RegistroPartida
    FOR EACH ROW 
    EXECUTE FUNCTION saldoPartida();