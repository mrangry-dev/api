using System;
using System.Threading.Tasks;
using DAL;
using model;
using BLL.Interfaces;

namespace BLL
{
    public class CancellationBusiness : ICancellationBusiness
    {
        private readonly ICancellationRepository _cancelRepo;

        public CancellationBusiness(ICancellationRepository cancelRepo)
        {
            _cancelRepo = cancelRepo;
        }

        public async Task<CancellationRequestModel> RequestCancellationAsync(CancellationRequestModel request)
        {
            if (request.BookingId <= 0)
            {
                throw new Exception("Mã Booking không hợp lệ.");
            }
            if (string.IsNullOrWhiteSpace(request.Reason))
            {
                throw new Exception("Vui lòng nhập lý do huỷ tour.");
            }

            return await _cancelRepo.RequestCancellationAsync(request);
        }
    }
}