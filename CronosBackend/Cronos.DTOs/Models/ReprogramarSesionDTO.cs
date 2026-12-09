namespace Cronos.DTOs.Models
{
    public class ReprogramarSesionDTO
    {
        public int IdSesion { get; set; }
        public int IdHorarioDestino { get; set; }
        public DateOnly? FechaDestino { get; set; }
        public TimeOnly? HoraDestino { get; set; }
    }
}