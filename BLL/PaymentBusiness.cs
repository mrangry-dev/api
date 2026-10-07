using System;
using System.Threading.Tasks;
using DAL;
using model;
using BLL.Interfaces;

namespace BLL
{
    public class PaymentBusiness : IPaymentBusiness
    {
        private readonly IPaymentRepository _paymentRepo;

        public PaymentBusiness(IPaymentRepository paymentRepo)
        {
            _paymentRepo = paymentRepo;
        }

        public async Task<bool> ProcessPaymentAsync(PaymentRequestModel request)
        {
            if (request.Amount <= 0)
            {
                throw new Exception("Số tiền thanh toán không hợp lệ.");
            }
            return await _paymentRepo.ProcessPaymentAsync(request);
        }
    }
}