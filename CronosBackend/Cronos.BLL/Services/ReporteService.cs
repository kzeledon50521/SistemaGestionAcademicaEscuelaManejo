using Cronos.DAL.Repositories;
using Cronos.DTOs.Models;
namespace Cronos.BLL.Services;
public sealed class ReporteService {
    private readonly ReporteRepository _repository;
    public ReporteService(ReporteRepository repository) => _repository = repository;
    public Task<IEnumerable<ReporteResultadoDTO>> Consultar(ReporteFiltroDTO filtro) {
        if (!new[] { "seguimiento", "instructor", "curso", "evaluaciones" }.Contains(filtro.Tipo, StringComparer.OrdinalIgnoreCase))
            throw new ArgumentException("Seleccione un tipo de reporte válido.");
        if (filtro.FechaInicio > filtro.FechaFin)
            throw new ArgumentException("La fecha inicial no puede ser posterior a la fecha final.");
        if (filtro.IdCursoPaquete < 1 || filtro.IdInstructor < 1)
            throw new ArgumentException("Seleccione filtros válidos.");
        if (filtro.Tipo.Equals("curso", StringComparison.OrdinalIgnoreCase) && filtro.IdInstructor.HasValue)
            throw new ArgumentException("El filtro de instructor no aplica al reporte por curso.");
        return _repository.Consultar(filtro);
    }
}

