using System.Data;
using System.Threading.Tasks;
using Dapper;
using model;

namespace DAL
{
    public class CancellationRepository : ICancellationRepository
    {
        private readonly DatabaseHelper _dbHelper;

        public CancellationRepository(DatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public async Task<CancellationRequestModel> RequestCancellationAsync(CancellationRequestModel request)
        {
            using var connection = _dbHelper.CreateConnection();
            var parameters = new DynamicParameters();

            parameters.Add("@booking_id", request.BookingId);
            parameters.Add("@requested_by", request.RequestedBy);
            parameters.Add("@reason", request.Reason);

            // Gọi Stored Procedure để tính toán % hoàn tiền và lưu yêu cầu
            return await connection.QuerySingleOrDefaultAsync<CancellationRequestModel>(
                "sp_request_cancellation",
                parameters,
                commandType: CommandType.StoredProcedure);
        }
    }
}