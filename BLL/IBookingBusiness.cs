using System.Threading.Tasks;
using model;

namespace BLL.Interfaces
{
    public interface IBookingBusiness
    {
        Task<BookingModel> CreateBookingAsync(BookingModel model);
    }
}