using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using BLL.Interfaces;
using model;

namespace btl.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class CancellationsController : ControllerBase
    {
        private readonly ICancellationBusiness _cancelBusiness;

        public CancellationsController(ICancellationBusiness cancelBusiness)
        {
            _cancelBusiness = cancelBusiness;
        }

        [HttpPost("request")]
        public async Task<IActionResult> RequestCancellation([FromBody] CancellationRequestModel request)
        {
            try
            {
                var result = await _cancelBusiness.RequestCancellationAsync(request);
                return Ok(ResponseModel.Ok(result, "Gửi yêu cầu huỷ tour thành công. Số tiền hoàn dự kiến đã được tính toán."));
            }
            catch (Exception ex)
            {
                return StatusCode(500, ResponseModel.Error(ex.Message));
            }
        }
    }
}