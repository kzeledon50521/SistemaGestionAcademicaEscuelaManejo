using System;
using System.Collections.Generic;
using System.Text;

namespace Cronos.DTOs.Models
{
    public class EvaluacionSeguimientoDTO
    {
       
        public int IdAprendiz { get; set; }
        public string Aprendiz { get; set; } = string.Empty;
        public int Evaluaciones { get; set; }
        public decimal Promedio { get; set; }
        public int SesionesCompletadas { get; set; }
        public decimal? IndicePreparacion { get; set; }
        public string? Estado { get; set; }
        public string? AreasPendientes { get; set; }
     
    }
}
