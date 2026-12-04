CREATE PROCEDURE [dbo].[sp_Evaluacion_ObtenerSeguimientoAprendices]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        a.[id_aprendiz],
        a.[nombre_completo] AS [Aprendiz],
        

        ISNULL(COUNT(DISTINCT e.[id_evaluacion]), 0) AS [Evaluaciones],
        

        ISNULL(ROUND(AVG(CAST(e.[nota] AS FLOAT)), 2), 0) AS [Promedio],
        

        ISNULL(COUNT(DISTINCT s.[id_sesion]), 0) AS [SesionesCompletadas],
        
        -- Campos nulos para calcular después
        CAST(NULL AS DECIMAL(5,2)) AS [IndicePreparacion],
        CAST(NULL AS NVARCHAR(50)) AS [Estado]

    FROM [dbo].[APRENDIZ] a
    LEFT JOIN [dbo].[EVALUACION] e ON a.[id_aprendiz] = e.[id_aprendiz]
    LEFT JOIN [dbo].[SESION_PRACTICA] s ON a.[id_aprendiz] = s.[id_aprendiz]
    GROUP BY 
        a.[id_aprendiz], 
        a.[nombre_completo];
END;
GO