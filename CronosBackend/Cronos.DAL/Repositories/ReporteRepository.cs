using Cronos.DTOs.Models;
using Dapper;
using Microsoft.Data.SqlClient;
using System.Data;
namespace Cronos.DAL.Repositories;
public sealed class ReporteRepository {
    private readonly string _connectionString;
    public ReporteRepository(string connectionString) => _connectionString = connectionString;
    public async Task<IEnumerable<ReporteResultadoDTO>> Consultar(ReporteFiltroDTO filtro) {
        using var connection = new SqlConnection(_connectionString);
        return await connection.QueryAsync<ReporteResultadoDTO>("dbo.sp_Reporte_Consultar", new {
            filtro.Tipo, filtro.IdCursoPaquete, filtro.IdInstructor,
            FechaInicio = filtro.FechaInicio?.ToDateTime(TimeOnly.MinValue),
            FechaFin = filtro.FechaFin?.ToDateTime(TimeOnly.MinValue)
        }, commandType: CommandType.StoredProcedure);
    }
}

