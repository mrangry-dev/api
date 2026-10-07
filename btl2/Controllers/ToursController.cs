using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using BLL;
using model;

namespace btl.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ToursController : ControllerBase
    {
        private readonly ITourBusiness _tourBusiness;

        public ToursController(ITourBusiness tourBusiness)
        {
            _tourBusiness = tourBusiness;
        }

        [HttpGet]
        public async Task<IActionResult> GetAll()
        {
            try
            {
                var result = await _tourBusiness.GetToursAsync();
                return Ok(ResponseModel.Ok(result));
            }
            catch (Exception ex)
            {
                return StatusCode(500, ResponseModel.Error(ex.Message));
            }
        }

        [HttpGet("search")]
        public async Task<IActionResult> Search(
            [FromQuery] string? destination,
            [FromQuery] decimal? minPrice,
            [FromQuery] decimal? maxPrice,
            [FromQuery] int page = 1,
            [FromQuery] int pageSize = 12)
        {
            try
            {
                var result = await _tourBusiness.SearchToursAsync(destination, minPrice, maxPrice, page, pageSize);
                return Ok(ResponseModel.Ok(result));
            }
            catch (Exception ex)
            {
                return StatusCode(500, ResponseModel.Error(ex.Message));
            }
        }
    }
}