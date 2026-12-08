using Cronos.DTOs.Models;
using Dapper;
using Microsoft.Data.SqlClient;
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
            using var connection = new SqlConnection(_connectionString);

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
            var resultado = await connection.QueryFirstOrDefaultAsync<EvaluacionDTO>(
                "dbo.sp_Evaluacion_InsertarEvaluacion",
                parametros,
                commandType: CommandType.StoredProcedure
            );

            return resultado ?? throw new InvalidOperationException("No se pudo registrar la evaluación.");
        }

        public async Task<IEnumerable<EvaluacionSeguimientoDTO>> ObtenerSeguimientoAprendices()
        {
            using var connection = new SqlConnection(_connectionString);

            // Consulta el seguimiento de todos los aprendices
            return await connection.QueryAsync<EvaluacionSeguimientoDTO>(
                "dbo.sp_Evaluacion_ObtenerSeguimientoAprendices",
                commandType: CommandType.StoredProcedure
            );
        }

    }
}
