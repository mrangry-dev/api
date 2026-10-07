using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using BLL.Interfaces;
using model;

namespace btl.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class PaymentsController : ControllerBase
    {
        private readonly IPaymentBusiness _paymentBusiness;

        public PaymentsController(IPaymentBusiness paymentBusiness)
        {
            _paymentBusiness = paymentBusiness;
        }

        [HttpPost("process")]
        public async Task<IActionResult> ProcessPayment([FromBody] PaymentRequestModel request)
        {
            try
            {
                var result = await _paymentBusiness.ProcessPaymentAsync(request);
                if (result)
                {
                    return Ok(ResponseModel.Ok(null, "Thanh toán thành công! Booking đã được xác nhận và sinh Voucher."));
                }
                return BadRequest(ResponseModel.Error("Quá trình thanh toán thất bại."));
            }
            catch (Exception ex)
            {
                return StatusCode(500, ResponseModel.Error(ex.Message));
            }
        }
    }
}