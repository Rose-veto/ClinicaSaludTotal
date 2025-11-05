-- ************************************************
-- PASO 1: CREACIÓN DE LA BASE DE DATOS
-- ************************************************
CREATE DATABASE ClinicaSaludTotal;
GO
 DROP DATABASE ClinicaSaludTotal;

-- PASO 2: DISEÑO Y CREACIÓN DE TABLAS PRINCIPALES (NORMALIZADAS)
-- 2.1 Tabla Medicos (Entidad fuerte)
-- Normalización: Guarda la información esencial del médico.
CREATE TABLE Medicos (
    MedicoID INT PRIMARY KEY IDENTITY(1,1),
    Nombre VARCHAR(100) NOT NULL,
    Apellido VARCHAR(100) NOT NULL,
    Especialidad VARCHAR(100) NOT NULL
);


-- 2.2 Tabla Pacientes (Entidad fuerte)
-- Normalización: Guarda la información del paciente.
CREATE TABLE Pacientes (
    PacienteID INT PRIMARY KEY IDENTITY(1,1),
    Nombre VARCHAR(100) NOT NULL,
    Apellido VARCHAR(100) NOT NULL,
    FechaNacimiento DATE,
    Telefono VARCHAR(20),
    Email VARCHAR(100)
);


-- 2.3 Tabla Servicios (Entidad fuerte con precios)
-- Normalización: Se separa el precio de la consulta para poder auditar sus cambios.
CREATE TABLE Servicios (
    ServicioID INT PRIMARY KEY IDENTITY(1,1),
    NombreServicio VARCHAR(100) NOT NULL UNIQUE,
    PrecioActual DECIMAL(10, 2) NOT NULL
);


-- 2.4 Tabla Citas (Entidad de relación muchos a muchos, con datos de cita)
-- Contiene las claves foráneas a Medicos, Pacientes y el tipo de Servicio.
CREATE TABLE Citas (
    CitaID INT PRIMARY KEY IDENTITY(1,1),
    PacienteID INT NOT NULL,
    MedicoID INT NOT NULL,
    ServicioID INT NOT NULL, -- El tipo de servicio que se brindó
    FechaHora DATETIME NOT NULL,
    Estado VARCHAR(50) NOT NULL DEFAULT 'Pendiente', -- Ej: Pendiente, Completada, Cancelada
    
    FOREIGN KEY (PacienteID) REFERENCES Pacientes(PacienteID),
    FOREIGN KEY (MedicoID) REFERENCES Medicos(MedicoID),
    FOREIGN KEY (ServicioID) REFERENCES Servicios(ServicioID),
    -- Restricción para asegurar que no haya citas duplicadas en el mismo instante para un médico
    UNIQUE (MedicoID, FechaHora) 
);


-- 2.5 Tabla Facturas (Información del cobro)
-- Registra el monto final cobrado por una Cita específica.
CREATE TABLE Facturas (
    FacturaID INT PRIMARY KEY IDENTITY(1,1),
    CitaID INT NOT NULL UNIQUE, -- Una cita solo se factura una vez
    MontoCobrado DECIMAL(10, 2) NOT NULL,
    FechaFactura DATETIME NOT NULL DEFAULT GETDATE(),
    
    FOREIGN KEY (CitaID) REFERENCES Citas(CitaID)
);


-- 2.6 Tabla AuditoriaPrecios (Tabla para el Trigger de auditoría)
-- Permite responder: “¿Quién cambió el precio de una consulta?”
CREATE TABLE AuditoriaPrecios (
    AuditoriaID INT PRIMARY KEY IDENTITY(1,1),
    ServicioID INT NOT NULL,
    NombreServicio VARCHAR(100) NOT NULL,
    PrecioAnterior DECIMAL(10, 2) NOT NULL,
    PrecioNuevo DECIMAL(10, 2) NOT NULL,
    FechaCambio DATETIME NOT NULL DEFAULT GETDATE()
    -- En un entorno real se agregaría: UsuarioCambio VARCHAR(100) para saber 'Quién'
);


-- ************************************************
-- INSERCIÓN DE DATOS DE PRUEBA (DML)
-- ************************************************

-- Medicos
INSERT INTO Medicos (Nombre, Apellido, Especialidad) VALUES
('Dr. Roberto', 'Gómez', 'Medicina General'),
('Dra. Laura', 'Díaz', 'Laboratorio Clínico'),
('Dr. Javier', 'Montes', 'Cardiología'),
('Dra. Ana', 'Rodríguez', 'Pediatría');


-- Pacientes
INSERT INTO Pacientes (Nombre, Apellido, FechaNacimiento, Telefono, Email) VALUES
('Pedro', 'Márquez', '1985-05-15', '555-1234', 'pedro.m@mail.com'),
('María', 'Sánchez', '1998-11-20', '555-5678', 'maria.s@mail.com'),
('Luis', 'Pérez', '2010-02-01', '555-9012', 'luis.p@mail.com'),
('Elena', 'Flores', '1970-07-25', '555-3456', 'elena.f@mail.com');


-- Servicios
INSERT INTO Servicios (NombreServicio, PrecioActual) VALUES
('Consulta Medicina General', 50.00),
('Examen de Sangre Básico', 35.00),
('Consulta de Cardiología', 120.00),
('Consulta de Pediatría', 65.00);


-- Citas (Referenciando Medicos, Pacientes y Servicios)
INSERT INTO Citas (PacienteID, MedicoID, ServicioID, FechaHora, Estado) VALUES
(1, 1, 1, '2023-11-01 09:00:00', 'Completada'), -- Pedro c/ Dr. Gómez (General)
(2, 3, 3, '2023-11-01 10:30:00', 'Completada'), -- María c/ Dr. Montes (Cardio)
(3, 4, 4, '2023-11-02 11:00:00', 'Completada'), -- Luis c/ Dra. Rodríguez (Pediatría)
(4, 1, 1, '2023-11-02 14:00:00', 'Completada'), -- Elena c/ Dr. Gómez (General)
(1, 1, 1, '2023-11-15 15:00:00', 'Pendiente'); -- Pedro c/ Dr. Gómez (General)


-- Facturas (Solo para citas completadas)
INSERT INTO Facturas (CitaID, MontoCobrado) VALUES
(1, 50.00),  -- Cita 1: General (Precio de 50.00)
(2, 120.00), -- Cita 2: Cardiología (Precio de 120.00)
(3, 65.00),  -- Cita 3: Pediatría (Precio de 65.00)
(4, 50.00);  -- Cita 4: General (Precio de 50.00)


-- ************************************************
-- PASO 3: CREAR UN PROCEDIMIENTO ALMACENADO PARA REPORTES DE FACTURACIÓN
-- Objetivo: "¿Cuánto dinero ha facturado cada médico este mes?" (o en cualquier rango)
-- ************************************************
IF OBJECT_ID('sp_ReporteFacturacionMedico') IS NOT NULL
    DROP PROCEDURE sp_ReporteFacturacionMedico;
GO

CREATE PROCEDURE sp_ReporteFacturacionMedico
    @MedicoID INT = NULL, -- Permite filtrar por ID de médico
    @MedicoNombreApellido VARCHAR(200) = NULL -- Permite filtrar por nombre/apellido
AS
BEGIN
    SET NOCOUNT ON; -- Previene mensajes de conteo de filas

    SELECT
        M.Nombre + ' ' + M.Apellido AS NombreMedico,
        M.Especialidad,
        P.Nombre + ' ' + P.Apellido AS NombrePaciente,
        C.FechaHora AS FechaCita,
        F.MontoCobrado
    FROM Medicos AS M
    INNER JOIN Citas AS C ON M.MedicoID = C.MedicoID
    INNER JOIN Facturas AS F ON C.CitaID = F.CitaID -- Solo citas facturadas
    INNER JOIN Pacientes AS P ON C.PacienteID = P.PacienteID
    WHERE
        -- Filtro por ID de Médico (si se proporciona)
        (@MedicoID IS NULL OR M.MedicoID = @MedicoID)
        -- Filtro por Nombre/Apellido (si se proporciona)
        AND (@MedicoNombreApellido IS NULL OR M.Nombre + ' ' + M.Apellido LIKE '%' + @MedicoNombreApellido + '%')
    ORDER BY
        M.Apellido, C.FechaHora DESC;

END
GO
-- Ejemplo de ejecución:
EXEC sp_ReporteFacturacionMedico @MedicoNombreApellido = 'Roberto Gómez';
-- EXEC sp_ReporteFacturacionMedico @MedicoID = 3; -- Dr. Montes


-- ************************************************
-- PASO 4: CREAR UNA FUNCIÓN PARA RESUMEN POR PACIENTE
-- Objetivo: Calcular el total facturado a un paciente.
-- ************************************************
IF OBJECT_ID('fn_TotalFacturadoPorPaciente') IS NOT NULL
    DROP FUNCTION fn_TotalFacturadoPorPaciente;
GO

CREATE FUNCTION fn_TotalFacturadoPorPaciente (@PacienteID INT)
RETURNS DECIMAL(10, 2)
AS
BEGIN
    DECLARE @TotalFacturado DECIMAL(10, 2);

    SELECT @TotalFacturado = ISNULL(SUM(F.MontoCobrado), 0)
    FROM Pacientes AS P
    INNER JOIN Citas AS C ON P.PacienteID = C.PacienteID
    INNER JOIN Facturas AS F ON C.CitaID = F.CitaID
    WHERE P.PacienteID = @PacienteID;

    RETURN @TotalFacturado;
END
GO

-- Ejemplo de uso de la función (PacienteID = 1, Pedro Márquez)
SELECT
    P.Nombre + ' ' + P.Apellido AS Paciente,
    dbo.fn_TotalFacturadoPorPaciente(P.PacienteID) AS TotalFacturado
FROM Pacientes AS P
WHERE P.PacienteID = 1;


-- ************************************************
-- PASO 5: CREAR UNA VISTA PARA LA GERENCIA
-- Objetivo: Reporte ejecutivo con Médico, Paciente, Fecha y Monto Cobrado.
-- Permite responder: “¿Qué pacientes fueron atendidos por el Dr. X?” (con monto)
-- ************************************************
IF OBJECT_ID('vw_ReporteEjecutivoFacturacion') IS NOT NULL
    DROP VIEW vw_ReporteEjecutivoFacturacion;
GO

CREATE VIEW vw_ReporteEjecutivoFacturacion
AS
SELECT
    M.Nombre + ' ' + M.Apellido AS NombreMedico,
    M.Especialidad,
    P.Nombre + ' ' + P.Apellido AS NombrePaciente,
    C.FechaHora AS FechaCita,
    F.MontoCobrado
FROM Facturas AS F
INNER JOIN Citas AS C ON F.CitaID = C.CitaID
INNER JOIN Medicos AS M ON C.MedicoID = M.MedicoID
INNER JOIN Pacientes AS P ON C.PacienteID = P.PacienteID;
GO

-- Ejemplo de uso de la vista:
SELECT *
FROM vw_ReporteEjecutivoFacturacion
WHERE NombreMedico LIKE 'Dr. Roberto Gómez';

-- ************************************************
-- PASO 6: CREAR UN TRIGGER DE AUDITORÍA
-- Objetivo: Registrar cada cambio de precio de un servicio (Tabla Servicios).
-- Permite responder: “¿Quién cambió el precio de una consulta?”
-- ************************************************
IF OBJECT_ID('trg_AuditarCambioPrecioServicio') IS NOT NULL
    DROP TRIGGER trg_AuditarCambioPrecioServicio;
GO

CREATE TRIGGER trg_AuditarCambioPrecioServicio
ON Servicios
AFTER UPDATE
AS
BEGIN
    -- Verificar si la columna PrecioActual realmente cambió
    IF UPDATE(PrecioActual)
    BEGIN
        INSERT INTO AuditoriaPrecios (
            ServicioID,
            NombreServicio,
            PrecioAnterior,
            PrecioNuevo,
            FechaCambio
			            -- En un entorno real, se usaría SUSER_SNAME() para el usuario que hizo el cambio
        )
        SELECT
            i.ServicioID,
            i.NombreServicio,
            d.PrecioActual AS PrecioAnterior, -- d (deleted) contiene el valor antiguo
            i.PrecioActual AS PrecioNuevo,    -- i (inserted) contiene el valor nuevo
            GETDATE()
        FROM
            inserted AS i
        INNER JOIN
            deleted AS d ON i.ServicioID = d.ServicioID
        WHERE
            d.PrecioActual <> i.PrecioActual; -- Solo si el precio cambió
    END
END
GO

-- PRUEBA DEL TRIGGER:
-- 1. Ver el precio actual de Consulta Medicina General (50.00)
SELECT * FROM Servicios WHERE NombreServicio = 'Consulta Medicina General';
-- 2. Actualizar el precio (esto disparará el trigger)
UPDATE Servicios
SET PrecioActual = 55.00
WHERE NombreServicio = 'Consulta Medicina General';
-- 3. Verificar el registro en la tabla de auditoría
SELECT * FROM AuditoriaPrecios; -- Debe mostrar el cambio de 50.00 a 55.00


-- ************************************************
-- PASO 7: CREAR UNA CTE PARA ANÁLISIS DE INGRESOS
-- Objetivo: Calcular ingresos por médico y filtrar a los de mayor facturación.
-- ************************************************
-- Definir el monto mínimo para filtrar
DECLARE @MontoMinimo DECIMAL(10, 2) = 100.00;

WITH MedicosFacturacion AS (
    -- 1. Calcular el total facturado por cada médico
    SELECT
        M.MedicoID,
        M.Nombre + ' ' + M.Apellido AS NombreMedico,
        M.Especialidad,
        SUM(F.MontoCobrado) AS TotalFacturado
    FROM Medicos AS M
    INNER JOIN Citas AS C ON M.MedicoID = C.MedicoID
    INNER JOIN Facturas AS F ON C.CitaID = F.CitaID
    GROUP BY
        M.MedicoID, M.Nombre, M.Apellido, M.Especialidad
)
-- 2. Seleccionar y filtrar solo a los médicos que superan el monto mínimo
SELECT
    NombreMedico,
    Especialidad,
    TotalFacturado
FROM MedicosFacturacion
WHERE TotalFacturado > @MontoMinimo
ORDER BY TotalFacturado DESC;



-- ************************************************
-- ESTRATEGIA DE BACKUP (Plan Básico)
-- Nota: La estrategia de backup debe ejecutarse fuera del script de DDL/DML, 
-- pero se incluye el comando base para referencia.
-- ************************************************

-- Ejemplo de comando de BACKUP COMPLETO (se recomienda ejecutarlo con SQL Server Management Studio o un Job)
-- BACKUP DATABASE ClinicaSaludTotal
-- TO DISK = 'C:\SQL_Backups\ClinicaSaludTotal_FULL_20231103.bak'
-- WITH NOFORMAT, NOINIT,
-- NAME = N'ClinicaSaludTotal-Full Database Backup', SKIP, NOREWIND, NOUNLOAD, STATS = 10;

