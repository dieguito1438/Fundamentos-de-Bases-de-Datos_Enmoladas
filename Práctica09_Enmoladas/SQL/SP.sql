-- i. Procedimiento almacenado para registrar un Gerente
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


-- ii. Procedimiento almacenado para eliminar un Premio y sus referencias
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