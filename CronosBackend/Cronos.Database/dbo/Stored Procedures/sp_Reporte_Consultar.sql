CREATE PROCEDURE dbo.sp_Reporte_Consultar
    @Tipo NVARCHAR(30),
    @IdCursoPaquete INT = NULL,
    @IdInstructor INT = NULL,
    @FechaInicio DATE = NULL,
    @FechaFin DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Tipo NOT IN (N'seguimiento', N'instructor', N'curso', N'evaluaciones')
        THROW 51020, N'Tipo de reporte no válido.', 1;

    IF @FechaInicio > @FechaFin
        THROW 51021, N'La fecha inicial no puede superar la fecha final.', 1;

    -- Reporte por curso: solicitudes e inscripciones reales.
    IF @Tipo = N'curso'
    BEGIN
        IF @IdInstructor IS NOT NULL
            THROW 51022, N'El filtro de instructor no aplica al reporte por curso.', 1;

        SELECT
            C.nombre AS Elemento,
            A.nombre_completo AS Detalle,
            CAST(NULL AS DECIMAL(10,2)) AS Promedio,
            S.estado_solicitud AS Estado,
            CONCAT(N'Solicitud: ', CONVERT(VARCHAR(10), S.fecha_solicitud, 23)) AS Observacion
        FROM dbo.INSCRIPCION S
        INNER JOIN dbo.CURSO_PAQUETE C ON C.id_curso_paquete = S.id_curso_paquete
        INNER JOIN dbo.APRENDIZ A ON A.id_aprendiz = S.id_aprendiz
        WHERE (@IdCursoPaquete IS NULL OR S.id_curso_paquete = @IdCursoPaquete)
          AND (@FechaInicio IS NULL OR S.fecha_solicitud >= @FechaInicio)
          AND (@FechaFin IS NULL OR S.fecha_solicitud <= @FechaFin)
        ORDER BY S.fecha_solicitud DESC, C.nombre;
        RETURN;
    END;

    -- Seguimiento: promedio de evaluaciones dentro del periodo.
    IF @Tipo = N'seguimiento'
    BEGIN
        SELECT
            A.nombre_completo AS Elemento,
            N'Seguimiento por aprendiz' AS Detalle,
            CAST(AVG(E.nota) AS DECIMAL(10,2)) AS Promedio,
            COALESCE(MAX(P.estado), N'Sin seguimiento') AS Estado,
            CONCAT(N'Evaluaciones en el periodo: ', COUNT(E.id_evaluacion)) AS Observacion
        FROM dbo.EVALUACION E
        INNER JOIN dbo.APRENDIZ A ON A.id_aprendiz = E.id_aprendiz
        LEFT JOIN dbo.SEGUIMIENTO_PROGRESO P ON P.id_aprendiz = A.id_aprendiz
        WHERE (@IdInstructor IS NULL OR E.id_instructor = @IdInstructor)
          AND (@FechaInicio IS NULL OR E.fecha >= @FechaInicio)
          AND (@FechaFin IS NULL OR E.fecha <= @FechaFin)
          AND (@IdCursoPaquete IS NULL OR EXISTS (
              SELECT 1 FROM dbo.INSCRIPCION S
              WHERE S.id_aprendiz = A.id_aprendiz
                AND S.id_curso_paquete = @IdCursoPaquete
          ))
        GROUP BY A.id_aprendiz, A.nombre_completo
        ORDER BY A.nombre_completo;
        RETURN;
    END;

    -- Desempeño por instructor.
    IF @Tipo = N'instructor'
    BEGIN
        SELECT
            I.nombre_completo AS Elemento,
            N'Desempeño por instructor' AS Detalle,
            CAST(AVG(E.nota) AS DECIMAL(10,2)) AS Promedio,
            N'Con evaluaciones' AS Estado,
            CONCAT(N'Evaluaciones realizadas: ', COUNT(E.id_evaluacion)) AS Observacion
        FROM dbo.EVALUACION E
        INNER JOIN dbo.INSTRUCTOR I ON I.id_instructor = E.id_instructor
        WHERE (@IdInstructor IS NULL OR E.id_instructor = @IdInstructor)
          AND (@FechaInicio IS NULL OR E.fecha >= @FechaInicio)
          AND (@FechaFin IS NULL OR E.fecha <= @FechaFin)
          AND (@IdCursoPaquete IS NULL OR EXISTS (
              SELECT 1 FROM dbo.INSCRIPCION S
              WHERE S.id_aprendiz = E.id_aprendiz
                AND S.id_curso_paquete = @IdCursoPaquete
          ))
        GROUP BY I.id_instructor, I.nombre_completo
        ORDER BY I.nombre_completo;
        RETURN;
    END;

    -- Evaluaciones realizadas.
    SELECT
        A.nombre_completo AS Elemento,
        CONCAT(I.nombre_completo, N' - ', E.tipo_evaluacion) AS Detalle,
        CAST(E.nota AS DECIMAL(10,2)) AS Promedio,
        E.resultado AS Estado,
        COALESCE(E.observaciones, N'') AS Observacion
    FROM dbo.EVALUACION E
    INNER JOIN dbo.APRENDIZ A ON A.id_aprendiz = E.id_aprendiz
    INNER JOIN dbo.INSTRUCTOR I ON I.id_instructor = E.id_instructor
    WHERE (@IdInstructor IS NULL OR E.id_instructor = @IdInstructor)
      AND (@FechaInicio IS NULL OR E.fecha >= @FechaInicio)
      AND (@FechaFin IS NULL OR E.fecha <= @FechaFin)
      AND (@IdCursoPaquete IS NULL OR EXISTS (
          SELECT 1 FROM dbo.INSCRIPCION S
          WHERE S.id_aprendiz = E.id_aprendiz
            AND S.id_curso_paquete = @IdCursoPaquete
      ))
    ORDER BY E.fecha DESC, A.nombre_completo;
END
GO