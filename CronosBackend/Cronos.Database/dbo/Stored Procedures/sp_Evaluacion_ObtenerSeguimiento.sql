CREATE PROCEDURE [dbo].[sp_Evaluacion_ObtenerSeguimientoAprendices]
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Índice = 35% evaluación teórica + 35% evaluación práctica + 30% sesiones
    DECLARE @IndiceMinimo DECIMAL(5,2) = 80;
    DECLARE @SesionesPorDefecto INT = 10; -- aprendices sin un curso aprobado

    DECLARE @Ahora DATETIME2(0) = CONVERT(DATETIME2(0),
        SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'Central America Standard Time');

    SELECT
        a.[id_aprendiz],
        a.[nombre_completo] AS [Aprendiz],
        e.[Evaluaciones],
        CAST(ISNULL(e.[Promedio], 0) AS DECIMAL(5,2)) AS [Promedio],
        s.[SesionesCompletadas],
        r.[SesionesRequeridas],
        ISNULL(e.[Teorica], 0) AS [Teorica],
        ISNULL(e.[Practica], 0) AS [Practica],
        CAST(CASE
            WHEN s.[SesionesCompletadas] >= r.[SesionesRequeridas] THEN 100
            ELSE s.[SesionesCompletadas] * 100.0 / r.[SesionesRequeridas]
        END AS DECIMAL(5,2)) AS [AvanceSesiones]
    INTO #Base
    FROM [dbo].[APRENDIZ] a
    CROSS APPLY (
        SELECT
            COUNT(*) AS [Evaluaciones],
            AVG([nota]) AS [Promedio],
            AVG(CASE WHEN [tipo_evaluacion] = N'Teórica' THEN [nota] END) AS [Teorica],
            AVG(CASE WHEN [tipo_evaluacion] = N'Práctica' THEN [nota] END) AS [Practica]
        FROM [dbo].[EVALUACION]
        WHERE [id_aprendiz] = a.[id_aprendiz]
    ) e
    CROSS APPLY (
        -- Cuenta las sesiones completadas y las agendadas que ya pasaron
        SELECT COUNT(*) AS [SesionesCompletadas]
        FROM [dbo].[SESION_PRACTICA]
        WHERE [id_aprendiz] = a.[id_aprendiz]
          AND ([estado] = N'Completada'
               OR ([estado] = N'Agendada'
                   AND DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00' AS TIME), [hora]),
                               CAST([fecha] AS DATETIME2(0))) < @Ahora))
    ) s
    CROSS APPLY (
        -- Una sesión por cada hora del último curso aprobado
        SELECT ISNULL((
            SELECT TOP (1) NULLIF(c.[duracion_horas], 0)
            FROM [dbo].[INSCRIPCION] i
            INNER JOIN [dbo].[CURSO_PAQUETE] c ON c.[id_curso_paquete] = i.[id_curso_paquete]
            WHERE i.[id_aprendiz] = a.[id_aprendiz]
              AND i.[estado_solicitud] = N'Aprobada'
            ORDER BY i.[fecha_solicitud] DESC, i.[id_inscripcion] DESC
        ), @SesionesPorDefecto) AS [SesionesRequeridas]
    ) r;

    SELECT
        b.*,
        CASE
            WHEN b.[Evaluaciones] > 0 OR b.[SesionesCompletadas] > 0
            THEN CAST(b.[Teorica] * 0.35 + b.[Practica] * 0.35 + b.[AvanceSesiones] * 0.30 AS DECIMAL(5,2))
        END AS [IndicePreparacion]
    INTO #Seguimiento
    FROM #Base b;

    -- Guarda el progreso para que lo usen la lista de aprendices y los reportes
    BEGIN TRANSACTION;

    UPDATE p
    SET p.[evaluaciones_realizadas] = s.[Evaluaciones],
        p.[promedio] = s.[Promedio],
        p.[sesiones_completadas] = s.[SesionesCompletadas],
        p.[indice_preparacion] = ISNULL(s.[IndicePreparacion], 0),
        p.[estado] = CASE
            WHEN s.[IndicePreparacion] IS NULL THEN N'Pendiente'
            WHEN s.[IndicePreparacion] >= @IndiceMinimo THEN N'Apto'
            ELSE N'No apto'
        END
    FROM [dbo].[SEGUIMIENTO_PROGRESO] p WITH (UPDLOCK, HOLDLOCK)
    INNER JOIN #Seguimiento s ON s.[id_aprendiz] = p.[id_aprendiz];

    INSERT INTO [dbo].[SEGUIMIENTO_PROGRESO]
        ([id_aprendiz], [evaluaciones_realizadas], [promedio], [sesiones_completadas], [indice_preparacion], [estado])
    SELECT
        s.[id_aprendiz],
        s.[Evaluaciones],
        s.[Promedio],
        s.[SesionesCompletadas],
        s.[IndicePreparacion],
        CASE WHEN s.[IndicePreparacion] >= @IndiceMinimo THEN N'Apto' ELSE N'No apto' END
    FROM #Seguimiento s
    WHERE s.[IndicePreparacion] IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM [dbo].[SEGUIMIENTO_PROGRESO] p WITH (UPDLOCK, HOLDLOCK)
          WHERE p.[id_aprendiz] = s.[id_aprendiz]
      );

    COMMIT TRANSACTION;

    SELECT
        s.[id_aprendiz] AS [IdAprendiz],
        s.[Aprendiz],
        s.[Evaluaciones],
        s.[Promedio],
        s.[SesionesCompletadas],
        s.[IndicePreparacion],
        CASE
            WHEN s.[IndicePreparacion] IS NULL THEN N'Pendiente'
            WHEN s.[IndicePreparacion] >= @IndiceMinimo THEN N'Apto'
            ELSE N'No apto'
        END AS [Estado],
        -- Si no llega al mínimo, indica las áreas que están por debajo
        CASE
            WHEN s.[IndicePreparacion] >= @IndiceMinimo THEN NULL
            ELSE CONCAT_WS(N', ',
                CASE WHEN s.[Teorica] < @IndiceMinimo THEN N'Evaluación teórica' END,
                CASE WHEN s.[Practica] < @IndiceMinimo THEN N'Evaluación práctica' END,
                CASE WHEN s.[AvanceSesiones] < @IndiceMinimo
                     THEN CONCAT(N'Sesiones prácticas (', s.[SesionesCompletadas], N' de ', s.[SesionesRequeridas], N')') END)
        END AS [AreasPendientes]
    FROM #Seguimiento s
    ORDER BY s.[Aprendiz];
END;
GO
