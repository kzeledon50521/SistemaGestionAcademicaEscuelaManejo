
CREATE PROCEDURE [dbo].[sp_Evaluacion_InsertarEvaluacion]
    @id_aprendiz INT,
    @id_instructor INT,
    @fecha DATE,
    @tipo_evaluacion NVARCHAR(50),
    @nota DECIMAL(5, 2),
    @observaciones NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Validaciones básicas previas
    IF NOT EXISTS (SELECT 1 FROM [dbo].[APRENDIZ] WHERE [id_aprendiz] = @id_aprendiz)
    BEGIN
        RAISERROR('El aprendiz especificado no existe.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM [dbo].[INSTRUCTOR] WHERE [id_instructor] = @id_instructor)
    BEGIN
        RAISERROR('El instructor especificado no existe.', 16, 1);
        RETURN;
    END

    IF @nota < 0 OR @nota > 100
    BEGIN
        RAISERROR('La nota debe estar en un rango de 0 a 100.', 16, 1);
        RETURN;
    END

    -- 2. Determinar el resultado según la regla de negocio (> 70)
    DECLARE @resultado NVARCHAR(20);
    
    IF @nota > 70
    BEGIN
        SET @resultado = N'Aprobado';
    END
    ELSE
    BEGIN
        SET @resultado = N'Reprobado';
    END

    -- 3. Insertar la evaluación en la tabla
    BEGIN TRY
        INSERT INTO [dbo].[EVALUACION] (
            [id_aprendiz],
            [id_instructor],
            [fecha],
            [tipo_evaluacion],
            [nota],
            [resultado],
            [observaciones]
        )
        VALUES (
            @id_aprendiz,
            @id_instructor,
            @fecha,
            @tipo_evaluacion,
            @nota,
            @resultado,
            @observaciones
        );

   
        SELECT 
            SCOPE_IDENTITY() AS [id_evaluacion], 
            @resultado AS [resultado];

    END TRY
    BEGIN CATCH
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@ErrorMessage, 16, 1);
    END CATCH
END;
GO

