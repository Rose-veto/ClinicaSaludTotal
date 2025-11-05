Clínica Salud Total - Caso de Base de Datos SQL Server

Este repositorio contiene la solución completa al caso de cliente de "Clínica Salud Total", migrando su información de Excel/correos a una base de datos normalizada en SQL Server.

El objetivo es construir la estructura de la base de datos y la lógica necesaria para soportar el registro de pacientes, citas, médicos y la facturación, además de cumplir con los requisitos específicos de auditoría y reportes gerenciales.

Archivos del Repositorio

Archivo

Descripción

clinica_salud_total_script.sql

Script completo de SQL Server que incluye: la creación de la base de datos y todas las tablas normalizadas, la inserción de datos de prueba, la definición de objetos como Stored Procedures, Functions, Views, Triggers y ejemplos de CTE.

Objetivos Cumplidos

Los siguientes requisitos de la gerencia se abordaron en el script:

Tablas Normalizadas: Creadas para Pacientes, Médicos, Servicios, Citas y Facturas.

Reporte de Facturación (SP): sp_ReporteFacturacionMedico

Resumen por Paciente (Function): fn_TotalFacturadoPorPaciente

Reporte Ejecutivo (View): vw_ReporteEjecutivoFacturacion

Auditoría de Precios (Trigger): trg_AuditarCambioPrecioServicio

Análisis de Ingresos (CTE): Consulta que calcula el total facturado por médico y filtra a los que superan un monto mínimo.

Instrucciones de Uso

Para ejecutar el proyecto:

Abre SQL Server Management Studio (SSMS).

Carga y ejecuta el script completo clinica_salud_total_script.sql.

El script se encarga de crear la base de datos, las tablas, y poblar los datos de prueba.# ClinicaSaludTotal
