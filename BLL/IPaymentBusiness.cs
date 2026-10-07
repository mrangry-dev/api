using System.Threading.Tasks;
using model;

namespace BLL.Interfaces
{
    public interface IPaymentBusiness
    {
        Task<bool> ProcessPaymentAsync(PaymentRequestModel request);
    }
}