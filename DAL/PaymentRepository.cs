using System.Data;
using System.Threading.Tasks;
using Dapper;
using model;

namespace DAL
{
    public class PaymentRepository : IPaymentRepository
    {
        private readonly DatabaseHelper _dbHelper;

        public PaymentRepository(DatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public async Task<bool> ProcessPaymentAsync(PaymentRequestModel request)
        {
            using var connection = _dbHelper.CreateConnection();

            // 1. Tạo hoá đơn
            var pInvoice = new DynamicParameters();
            pInvoice.Add("@booking_id", request.BookingId);
            pInvoice.Add("@customer_id", request.CustomerId);
            pInvoice.Add("@amount", request.Amount);
            var invoice = await connection.QuerySingleOrDefaultAsync<dynamic>(
                "sp_create_invoice", pInvoice, commandType: CommandType.StoredProcedure);

            if (invoice == null) return false;

            // 2. Ghi nhận thanh toán
            var pPayment = new DynamicParameters();
            pPayment.Add("@invoice_id", invoice.invoice_id);
            pPayment.Add("@method", request.Method);
            pPayment.Add("@amount", request.Amount);
            pPayment.Add("@transaction_ref", request.TransactionRef);
            await connection.ExecuteAsync(
                "sp_record_payment", pPayment, commandType: CommandType.StoredProcedure);

            // 3. Xác nhận Booking & Tạo Voucher
            var pConfirm = new DynamicParameters();
            pConfirm.Add("@booking_id", request.BookingId);
            await connection.ExecuteAsync(
                "sp_confirm_booking", pConfirm, commandType: CommandType.StoredProcedure);

            return true;
        }
    }
}