namespace Cronos.DTOs.Models;
public sealed class ReporteFiltroDTO {
    public string Tipo { get; set; } = "evaluaciones";
    public int? IdCursoPaquete { get; set; }
    public int? IdInstructor { get; set; }
    public DateOnly? FechaInicio { get; set; }
    public DateOnly? FechaFin { get; set; }
}
public sealed class ReporteResultadoDTO {
    public string Elemento { get; set; } = "";
    public string Detalle { get; set; } = "";
    public decimal? Promedio { get; set; }
    public string Estado { get; set; } = "";
    public string Observacion { get; set; } = "";
}

