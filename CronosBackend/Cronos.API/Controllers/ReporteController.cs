using Cronos.BLL.Services;
using Cronos.DTOs.Models;
using Microsoft.AspNetCore.Mvc;
namespace Cronos.API.Controllers;
[ApiController]
[Route("api/[controller]")]
public sealed class ReporteController : ControllerBase {
    private readonly ReporteService _service;
    public ReporteController(ReporteService service) => _service = service;
    [HttpGet]
    public async Task<IActionResult> Consultar([FromQuery] ReporteFiltroDTO filtros) {
        try { return Ok(await _service.Consultar(filtros)); }
        catch (ArgumentException ex) { return BadRequest(new { mensaje = ex.Message }); }
    }
}

