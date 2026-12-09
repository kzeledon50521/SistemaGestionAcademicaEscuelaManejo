using System;
using System.Collections.Generic;
using System.Text;

namespace Cronos.DTOs.Models
{
    public class EvaluacionDTO
    {
        public int IdEvaluacion { get; set; }
        public int IdAprendiz { get; set; }
        public int IdInstructor { get; set; }
        public string Fecha { get; set; } = string.Empty;
        public string TipoEvaluacion { get; set; } = string.Empty;
        public decimal Nota { get; set; }
        public string Resultado { get; set; } = string.Empty;
        public string Observaciones { get; set; } = string.Empty;
    }
}
