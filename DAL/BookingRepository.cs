using System.Data;
using System.Threading.Tasks;
using Dapper;
using model;

namespace DAL
{
    public class BookingRepository : IBookingRepository
    {
        private readonly DatabaseHelper _dbHelper;

        public BookingRepository(DatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public async Task<BookingModel> CreateBookingAsync(BookingModel model)
        {
            using var connection = _dbHelper.CreateConnection();
            var parameters = new DynamicParameters();

            // Map dữ liệu từ Model vào các tham số của Stored Procedure
            parameters.Add("@customer_id", model.CustomerId);
            parameters.Add("@tour_id", model.TourId);
            parameters.Add("@departure_id", model.DepartureId);
            parameters.Add("@tour_name", model.TourName);
            parameters.Add("@departure_date", model.DepartureDate);
            parameters.Add("@return_date", model.ReturnDate);
            parameters.Add("@meeting_point", model.MeetingPoint);
            parameters.Add("@num_adults", model.NumAdults);
            parameters.Add("@num_children", model.NumChildren);
            parameters.Add("@price_adult", model.PriceAdult);
            parameters.Add("@price_child", model.PriceChild);
            parameters.Add("@contact_name", model.ContactName);
            parameters.Add("@contact_phone", model.ContactPhone);
            parameters.Add("@contact_email", model.ContactEmail);
            parameters.Add("@booking_source", model.BookingSource);
            parameters.Add("@note", model.Note);
            parameters.Add("@created_by", model.CreatedBy);

            // Thực thi và trả về thông tin Booking vừa tạo (BookingId, Code, TotalAmount...)
            return await connection.QuerySingleOrDefaultAsync<BookingModel>(
                "sp_create_booking",
                parameters,
                commandType: CommandType.StoredProcedure);
        }
    }
}