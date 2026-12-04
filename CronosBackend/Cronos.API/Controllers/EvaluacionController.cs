using Cronos.BLL.Services;
using Microsoft.AspNetCore.Mvc;
using Cronos.DTOs.Models;

namespace Cronos.API.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class EvaluacionController : ControllerBase
    {
        private readonly EvaluacionService _service;

        public EvaluacionController(EvaluacionService service)
        {
            _service = service;
        }

        [HttpPost("insertar")]
        public async Task<IActionResult> InsertarEvaluacion([FromBody] EvaluacionDTO evaluacion)
        {
            try
            {
                var resultado = await _service.InsertarEvaluacion(evaluacion);
                return Ok(new
                {
                    mensaje = "Evaluación registrada correctamente.",
                    datos = resultado
                });
            }
            catch (ArgumentException ex)
            {
                return BadRequest(new { mensaje = ex.Message });
            }
            catch (InvalidOperationException ex)
            {
                return BadRequest(new { mensaje = ex.Message });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { mensaje = "Ocurrió un error interno al registrar la evaluación.", detalle = ex.Message });
            }
        }

        [HttpGet("seguimiento")]
        public async Task<IActionResult> ObtenerSeguimientoAprendices()
        {
            try
            {
                var seguimiento = await _service.ObtenerSeguimientoAprendices();
                return Ok(seguimiento);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { mensaje = "Ocurrió un error interno al obtener el seguimiento de los aprendices.", detalle = ex.Message });
            }
        }

    }
}
