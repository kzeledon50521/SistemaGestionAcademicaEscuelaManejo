CREATE PROCEDURE dbo.sp_Sesion_Reprogramar
    @IdSesion INT,
    @IdHorarioDestino INT = NULL,
    @FechaDestino DATE = NULL,
    @HoraDestino TIME(7) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @IdInstructor INT, @IdAprendiz INT, @Zona NVARCHAR(50);
    DECLARE @FechaOrigen DATE, @HoraOrigen TIME(7);
    DECLARE @InstructorDestino INT, @EstadoDestino NVARCHAR(20);
    DECLARE @HoraPrevia TIME(7), @IdHorarioPrevio INT, @EstadoPrevio NVARCHAR(20);
    DECLARE @Ahora DATETIME2(7) = CONVERT(DATETIME2(7),
        SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'Central America Standard Time');

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @IdInstructor = id_instructor,
               @IdAprendiz = id_aprendiz,
               @Zona = zona,
               @FechaOrigen = fecha,
               @HoraOrigen = hora
        FROM dbo.SESION_PRACTICA WITH (UPDLOCK, HOLDLOCK)
        WHERE id_sesion = @IdSesion AND estado = N'Agendada';

        IF @IdInstructor IS NULL
            THROW 51101, N'La sesión no existe o no está agendada.', 1;

        IF DATEADD(SECOND, DATEDIFF(SECOND, '00:00:00', @HoraOrigen),
            CAST(@FechaOrigen AS DATETIME2)) <= @Ahora
            THROW 51102, N'No se pueden modificar sesiones que ya comenzaron.', 1;

        IF ISNULL(@IdHorarioDestino, 0) > 0
        BEGIN
            SELECT @InstructorDestino = id_instructor,
                   @FechaDestino = fecha, @HoraDestino = hora, @EstadoDestino = estado
            FROM dbo.HORARIO_INSTRUCTOR WITH (UPDLOCK, HOLDLOCK)
            WHERE id_horario = @IdHorarioDestino;
            IF @InstructorDestino IS NULL THROW 51103, N'El horario no existe.', 1;
            IF @InstructorDestino <> @IdInstructor THROW 51104, N'El horario pertenece a otro instructor.', 1;
        END
        ELSE
        BEGIN
            IF @FechaDestino IS NULL OR @HoraDestino IS NULL THROW 51103, N'Indique fecha y hora válidas.', 1;
            SET @IdHorarioDestino = NULL;
            SELECT @IdHorarioDestino = id_horario, @EstadoDestino = estado
            FROM dbo.HORARIO_INSTRUCTOR WITH (UPDLOCK, HOLDLOCK)
            WHERE id_instructor = @IdInstructor AND fecha = @FechaDestino AND hora = @HoraDestino;
        END

        IF @FechaOrigen = @FechaDestino AND @HoraOrigen = @HoraDestino
            THROW 51105, N'Debe seleccionar un horario diferente al actual.', 1;

        IF @EstadoDestino IS NOT NULL AND @EstadoDestino <> N'Activo'
            THROW 51106, N'El horario seleccionado no está disponible.', 1;

        IF DATEADD(SECOND, DATEDIFF(SECOND, '00:00:00', @HoraDestino),
            CAST(@FechaDestino AS DATETIME2)) <= @Ahora
            THROW 51107, N'No se pueden programar sesiones en fechas u horas anteriores.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.INSTRUCTOR
            WHERE id_instructor = @IdInstructor
              AND estado = N'Activo'
              AND zona_trabajo = @Zona
        )
            THROW 51108, N'El instructor no está activo o su zona cambió.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.ZONA Z
            JOIN dbo.ZONA_DIA_DISPONIBLE D ON D.id_zona = Z.id_zona
            WHERE Z.nombre = @Zona
              AND D.dia_semana = ((DATEDIFF(DAY, '19000101', @FechaDestino) % 7 + 7) % 7) + 1
        )
            THROW 51109, N'La zona no permite clases durante el día seleccionado.', 1;

        IF EXISTS (
            SELECT 1 FROM dbo.SESION_PRACTICA WITH (UPDLOCK, HOLDLOCK)
            WHERE id_sesion <> @IdSesion
              AND id_instructor = @IdInstructor
              AND fecha = @FechaDestino
              AND hora = @HoraDestino
              AND estado = N'Agendada'
        )
            THROW 51110, N'Conflicto: el instructor ya tiene una sesión en ese horario.', 1;

        IF EXISTS (
            SELECT 1 FROM dbo.SESION_PRACTICA WITH (UPDLOCK, HOLDLOCK)
            WHERE id_sesion <> @IdSesion
              AND id_aprendiz = @IdAprendiz
              AND fecha = @FechaDestino
              AND hora = @HoraDestino
              AND estado = N'Agendada'
        )
            THROW 51111, N'Conflicto: el aprendiz ya tiene una sesión en ese horario.', 1;

        IF DATEPART(MINUTE, @HoraDestino) <> 0 OR DATEPART(SECOND, @HoraDestino) <> 0
            THROW 51116, N'Las sesiones deben comenzar a una hora en punto.', 1;
        IF EXISTS (
            SELECT 1 FROM dbo.SESION_PRACTICA WITH (UPDLOCK, HOLDLOCK)
            WHERE id_instructor = @IdInstructor AND fecha = @FechaDestino
              AND estado = N'Agendada' AND id_sesion <> @IdSesion
              AND hora = CAST(DATEADD(HOUR, 1, CAST(@HoraDestino AS DATETIME2)) AS TIME(7))
        )
            THROW 51117, N'Conflicto: esa hora se necesita para el traslado de otra sesión.', 1;

        IF @HoraDestino < '01:00:00'
            THROW 51112, N'No es posible reservar la hora previa de traslado.', 1;

        SET @HoraPrevia = CAST(DATEADD(HOUR, -1,
            CAST(@HoraDestino AS DATETIME2)) AS TIME(7));

        SELECT @IdHorarioPrevio = id_horario,
               @EstadoPrevio = estado
        FROM dbo.HORARIO_INSTRUCTOR WITH (UPDLOCK, HOLDLOCK)
        WHERE id_instructor = @IdInstructor
          AND fecha = @FechaDestino
          AND hora = @HoraPrevia;

        IF @IdHorarioPrevio IS NOT NULL AND @EstadoPrevio <> N'Activo'
            THROW 51113, N'Conflicto: la hora previa necesaria para traslado está ocupada.', 1;

        IF EXISTS (
            SELECT 1 FROM dbo.SESION_PRACTICA WITH (UPDLOCK, HOLDLOCK)
            WHERE id_sesion <> @IdSesion
              AND id_instructor = @IdInstructor
              AND fecha = @FechaDestino
              AND hora = @HoraPrevia
              AND estado = N'Agendada'
        )
            THROW 51114, N'Conflicto: existe una sesión durante la hora de traslado.', 1;

        IF @IdHorarioDestino IS NULL
            INSERT INTO dbo.HORARIO_INSTRUCTOR (id_instructor, fecha, hora, estado)
            VALUES (@IdInstructor, @FechaDestino, @HoraDestino, N'Agendado');
        ELSE
        BEGIN
            UPDATE dbo.HORARIO_INSTRUCTOR SET estado = N'Agendado'
            WHERE id_horario = @IdHorarioDestino AND estado = N'Activo';
            IF @@ROWCOUNT <> 1 THROW 51115, N'El horario dejó de estar disponible.', 1;
        END

        IF @IdHorarioPrevio IS NOT NULL
            UPDATE dbo.HORARIO_INSTRUCTOR
            SET estado = N'Traslado'
            WHERE id_horario = @IdHorarioPrevio;
        ELSE
            INSERT INTO dbo.HORARIO_INSTRUCTOR(id_instructor, fecha, hora, estado)
            VALUES (@IdInstructor, @FechaDestino, @HoraPrevia, N'Traslado');

        UPDATE dbo.SESION_PRACTICA
        SET fecha = @FechaDestino, hora = @HoraDestino
        WHERE id_sesion = @IdSesion AND estado = N'Agendada';

        UPDATE dbo.HORARIO_INSTRUCTOR
        SET estado = N'Activo'
        WHERE id_instructor = @IdInstructor
          AND fecha = @FechaOrigen
          AND hora = @HoraOrigen
          AND estado = N'Agendado';

        UPDATE H
        SET estado = N'Activo'
        FROM dbo.HORARIO_INSTRUCTOR H
        WHERE H.id_instructor = @IdInstructor
          AND H.fecha = @FechaOrigen
          AND H.hora = CAST(DATEADD(HOUR, -1,
              CAST(@HoraOrigen AS DATETIME2)) AS TIME(7))
          AND H.estado = N'Traslado'
          AND NOT EXISTS (
              SELECT 1 FROM dbo.SESION_PRACTICA S
              WHERE S.id_instructor = H.id_instructor
                AND S.fecha = H.fecha
                AND S.hora = @HoraOrigen
                AND S.estado = N'Agendada'
          );

        COMMIT TRANSACTION;
        SELECT 1 AS Resultado;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO