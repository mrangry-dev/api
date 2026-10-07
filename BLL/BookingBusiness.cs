using System;
using System.Threading.Tasks;
using DAL;
using model;
using BLL.Interfaces;

namespace BLL
{
    public class BookingBusiness : IBookingBusiness
    {
        private readonly IBookingRepository _bookingRepository;

        public BookingBusiness(IBookingRepository bookingRepository)
        {
            _bookingRepository = bookingRepository;
        }

        public async Task<BookingModel> CreateBookingAsync(BookingModel model)
        {
            // Kiểm tra nghiệp vụ (Logic validation) trước khi gọi DB
            if (model.NumAdults < 1)
            {
                throw new Exception("Bắt buộc phải có ít nhất 1 người lớn để đặt tour.");
            }
            if (model.CustomerId <= 0 || model.TourId <= 0 || model.DepartureId <= 0)
            {
                throw new Exception("Thiếu thông tin Tour hoặc Khách hàng.");
            }

            return await _bookingRepository.CreateBookingAsync(model);
        }
    }
}