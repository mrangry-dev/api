using System.Threading.Tasks;
using model;

namespace DAL
{
    public interface IBookingRepository
    {
        Task<BookingModel> CreateBookingAsync(BookingModel model);
    }
}