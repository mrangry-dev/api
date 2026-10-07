using System.Threading.Tasks;
using model;

namespace DAL
{
    public interface IPaymentRepository
    {
        Task<bool> ProcessPaymentAsync(PaymentRequestModel request);
    }
}