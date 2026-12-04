using Cronos.DAL.Repositories;
using Cronos.DTOs.Models;

namespace Cronos.BLL.Services
{
    public class EvaluacionService
    {
        private readonly EvaluacionRepository _repository;

        public EvaluacionService(EvaluacionRepository repository)
        {
            _repository = repository;
        }


        public async Task<EvaluacionDTO> InsertarEvaluacion(EvaluacionDTO evaluacion)
        {
            if (evaluacion == null)
                throw new ArgumentNullException(nameof(evaluacion), "Los datos de la evaluación no pueden estar vacíos.");

            if (evaluacion.IdAprendiz <= 0)
                throw new ArgumentException("Debe especificar un aprendiz válido.");

            if (evaluacion.IdInstructor <= 0)
                throw new ArgumentException("Debe especificar un instructor válido.");

            if (string.IsNullOrWhiteSpace(evaluacion.TipoEvaluacion))
                throw new ArgumentException("El tipo de evaluación es obligatorio.");

            if (evaluacion.Nota < 0 || evaluacion.Nota > 100)
                throw new ArgumentException("La nota debe encontrarse en un rango de 0 a 100.");

            return await _repository.InsertarEvaluacion(evaluacion);
        }


        public async Task<IEnumerable<EvaluacionSeguimientoDTO>> ObtenerSeguimientoAprendices()
        {
            return await _repository.ObtenerSeguimientoAprendices();
        }
    }
}

