using Cronos.DTOs.Models;
using Dapper;
using Npgsql;
using System.Data;
namespace Cronos.DAL.Repositories;
public sealed class ReporteRepository {
    private readonly string _connectionString;
    public ReporteRepository(string connectionString) => _connectionString = connectionString;
    public async Task<IEnumerable<ReporteResultadoDTO>> Consultar(ReporteFiltroDTO filtro) {
        using var connection = new NpgsqlConnection(_connectionString);
        return await connection.QueryAsync<ReporteResultadoDTO>("SELECT * FROM dbo.sp_reporte_consultar(CAST(@Tipo AS text), CAST(@IdCursoPaquete AS integer), CAST(@IdInstructor AS integer), CAST(@FechaInicio AS date), CAST(@FechaFin AS date))", new { filtro.Tipo, filtro.IdCursoPaquete, filtro.IdInstructor, FechaInicio = filtro.FechaInicio?.ToDateTime(TimeOnly.MinValue), FechaFin = filtro.FechaFin?.ToDateTime(TimeOnly.MinValue) });
    }
}

