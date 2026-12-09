using Cronos.DTOs.Models;
using Dapper;
using Npgsql;
using System.Data;

namespace Cronos.DAL.Repositories
{
    public class EvaluacionRepository
    {
        private readonly string _connectionString;

        public EvaluacionRepository(string connectionString)
        {
            _connectionString = connectionString;
        }

        public async Task<EvaluacionDTO> InsertarEvaluacion(EvaluacionDTO evaluacion)
        {
            using var connection = new NpgsqlConnection(_connectionString);

            var parametros = new
            {
                id_aprendiz = evaluacion.IdAprendiz,
                id_instructor = evaluacion.IdInstructor,
                fecha = DateOnly.TryParse(evaluacion.Fecha, out var parsedDate) ? parsedDate.ToDateTime(TimeOnly.MinValue) : DateTime.Now,
                tipo_evaluacion = evaluacion.TipoEvaluacion,
                nota = evaluacion.Nota,
                observaciones = evaluacion.Observaciones
            };

            // Ejecutamos el SP y esperamos el retorno del ID y Resultado
            var resultado = await connection.QueryFirstOrDefaultAsync<EvaluacionDTO>("SELECT id_evaluacion AS \"IdEvaluacion\", resultado AS \"Resultado\" FROM dbo.sp_evaluacion_insertarevaluacion(@id_aprendiz, @id_instructor, CAST(@fecha AS date), CAST(@tipo_evaluacion AS varchar), @nota, CAST(@observaciones AS varchar))", parametros);

            return resultado ?? throw new InvalidOperationException("No se pudo registrar la evaluación.");
        }

        public async Task<IEnumerable<EvaluacionSeguimientoDTO>> ObtenerSeguimientoAprendices()
        {
            using var connection = new NpgsqlConnection(_connectionString);

            // Consulta el seguimiento de todos los aprendices
            return await connection.QueryAsync<EvaluacionSeguimientoDTO>("SELECT * FROM dbo.sp_evaluacion_obtenerseguimientoaprendices()");
        }

    }
}
