using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Mvc;
using BLL.Interfaces;
using model;

namespace btl.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class BookingsController : ControllerBase
    {
        private readonly IBookingBusiness _bookingBusiness;

        public BookingsController(IBookingBusiness bookingBusiness)
        {
            _bookingBusiness = bookingBusiness;
        }

        [HttpPost("create")]
        public async Task<IActionResult> CreateBooking([FromBody] BookingModel model)
        {
            try
            {
                var result = await _bookingBusiness.CreateBookingAsync(model);
                return Ok(ResponseModel.Ok(result, "Tạo Booking thành công! Trạng thái: Chờ thanh toán."));
            }
            catch (Exception ex)
            {
                return StatusCode(500, ResponseModel.Error(ex.Message));
            }
        }
    }
}