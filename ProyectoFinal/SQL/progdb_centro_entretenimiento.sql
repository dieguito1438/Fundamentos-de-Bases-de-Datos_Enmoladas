-- 2 procedimientos almacenados y 2 disparadores

-- Procedimientos almacenados

-- 1. Procedimiento almacenado para registrar un Gerente
CREATE OR REPLACE PROCEDURE registrar_gerente(
    p_curp IN CHAR(18),
    p_id_sucursal IN INT,
    p_rfc IN VARCHAR(13),
    p_nombre IN VARCHAR(50),
    p_apellido_paterno IN VARCHAR(50),
    p_apellido_materno IN VARCHAR(50),
    p_fecha_nacimiento IN DATE,
    p_fecha_contratacion IN DATE,
    p_salario IN NUMERIC(12, 2),
    p_cedula_profesional IN VARCHAR(8)
)
    AS $$
    BEGIN
        IF p_nombre IS NULL
           OR LENGTH(TRIM(p_nombre)) = 0
           OR p_nombre !~ '^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ ]+$' THEN
            RAISE EXCEPTION 'El nombre del gerente (%) no es válido: no se permiten números ni símbolos.',
                p_nombre;
        END IF;

        IF p_apellido_paterno IS NULL
           OR LENGTH(TRIM(p_apellido_paterno)) = 0
           OR p_apellido_paterno !~ '^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ ]+$' THEN
            RAISE EXCEPTION 'El apellido paterno del gerente (%) no es válido: no se permiten números ni símbolos.',
                p_apellido_paterno;
        END IF;

        IF p_apellido_materno IS NULL
           OR LENGTH(TRIM(p_apellido_materno)) = 0
           OR p_apellido_materno !~ '^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ ]+$' THEN
            RAISE EXCEPTION 'El apellido materno del gerente (%) no es válido: no se permiten números ni símbolos.',
                p_apellido_materno;
        END IF;

        INSERT INTO Gerente (
            CURPGerente,
            IDSucursal,
            RFCGerente,
            NombreGerente,
            ApellidoPaternoGerente,
            ApellidoMaternoGerente,
            FechaNacimientoGerente,
            FechaContratacionGerente,
            SalarioGerente,
            CedulaProfesional
        ) VALUES (
            p_curp,
            p_id_sucursal,
            p_rfc,
            TRIM(p_nombre),
            TRIM(p_apellido_paterno),
            TRIM(p_apellido_materno),
            p_fecha_nacimiento,
            p_fecha_contratacion,
            p_salario,
            p_cedula_profesional
        );

        RAISE NOTICE 'Gerente % % % (CURP: %) registrado correctamente.',
            TRIM(p_nombre), TRIM(p_apellido_paterno), TRIM(p_apellido_materno), p_curp;
    END;
    $$
    Language plpgsql;

-- 2. Procedimiento almacenado para eliminar un Premio y sus referencias
CREATE OR REPLACE PROCEDURE eliminar_premio(
    p_id_premio IN INT
)
    AS $$
    BEGIN
        IF p_id_premio IS NULL
           OR NOT EXISTS (SELECT 1 FROM Premio WHERE IDPremio = p_id_premio) THEN
            RAISE EXCEPTION 'No existe ningún premio registrado con el ID %.',
                p_id_premio;
        END IF;

        DELETE FROM Incluir WHERE IDPremio = p_id_premio;
        DELETE FROM Guardar WHERE IDPremio = p_id_premio;
        DELETE FROM Premio WHERE IDPremio = p_id_premio;

        RAISE NOTICE 'Premio con ID % fueron eliminados',
            p_id_premio;
    END;
    $$
    Language plpgsql;

-- 3. Procedimiento almacenado para registrar un Cliente junto con su Tarjeta
CREATE OR REPLACE PROCEDURE registrar_cliente_tarjeta(
    p_id_cliente IN INT,
    p_nombre IN VARCHAR(100),
    p_apellido_p IN VARCHAR(100),
    p_apellido_m IN VARCHAR(100),
    p_fecha_nacimiento IN DATE,
    p_sexo IN CHAR(1),
    p_no_tarjeta IN INT
)
AS $$
BEGIN
    IF p_id_cliente IS NULL OR p_id_cliente < 0 THEN
        RAISE EXCEPTION 'El ID del cliente (%) no es válido: debe ser un entero mayor o igual a 0.',
            p_id_cliente;
    END IF;

    IF EXISTS (SELECT 1 FROM Cliente WHERE IDCliente = p_id_cliente) THEN
        RAISE EXCEPTION 'Ya existe un cliente registrado con el ID %.', p_id_cliente;
    END IF;

    IF p_nombre IS NULL
       OR LENGTH(TRIM(p_nombre)) = 0
       OR p_nombre !~ '^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ ]+$' THEN
        RAISE EXCEPTION 'El nombre del cliente (%) no es válido: no se permiten números ni símbolos.',
            p_nombre;
    END IF;

    IF p_apellido_p IS NULL
       OR LENGTH(TRIM(p_apellido_p)) = 0
       OR p_apellido_p !~ '^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ ]+$' THEN
        RAISE EXCEPTION 'El apellido paterno del cliente (%) no es válido: no se permiten números ni símbolos.',
            p_apellido_p;
    END IF;

    IF p_apellido_m IS NULL
       OR LENGTH(TRIM(p_apellido_m)) = 0
       OR p_apellido_m !~ '^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ ]+$' THEN
        RAISE EXCEPTION 'El apellido materno del cliente (%) no es válido: no se permiten números ni símbolos.',
            p_apellido_m;
    END IF;

    IF p_fecha_nacimiento IS NULL
       OR p_fecha_nacimiento < '1909-01-01'
       OR p_fecha_nacimiento > CURRENT_DATE - INTERVAL '3 years' THEN
        RAISE EXCEPTION 'La fecha de nacimiento (%) no es válida: debe ser desde 1909-01-01 y el cliente debe tener al menos 3 años.',
            p_fecha_nacimiento;
    END IF;

    IF p_sexo IS NULL OR p_sexo NOT IN ('M', 'F', 'O') THEN
        RAISE EXCEPTION 'El sexo (%) no es válido: debe ser M, F u O.',
            p_sexo;
    END IF;

    IF p_no_tarjeta IS NULL OR p_no_tarjeta < 0 THEN
        RAISE EXCEPTION 'El número de tarjeta (%) no es válido: debe ser un entero mayor o igual a 0.',
            p_no_tarjeta;
    END IF;

    IF EXISTS (SELECT 1 FROM Tarjeta WHERE NoTarjeta = p_no_tarjeta) THEN
        RAISE EXCEPTION 'El número de tarjeta % ya está registrado.', p_no_tarjeta;
    END IF;

    INSERT INTO Cliente (
        IDCliente,
        Nombre,
        ApellidoP,
        ApellidoM,
        FechaNacimiento,
        Sexo
    ) VALUES (
        p_id_cliente,
        TRIM(p_nombre),
        TRIM(p_apellido_p),
        TRIM(p_apellido_m),
        p_fecha_nacimiento,
        p_sexo
    );

    INSERT INTO Tarjeta (
        NoTarjeta,
        IDCliente
    ) VALUES (
        p_no_tarjeta,
        p_id_cliente
    );

    RAISE NOTICE 'Cliente % % % (ID: %) registrado correctamente con la tarjeta %.',
        TRIM(p_nombre), TRIM(p_apellido_p), TRIM(p_apellido_m), p_id_cliente, p_no_tarjeta;
END;
$$ LANGUAGE plpgsql;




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
