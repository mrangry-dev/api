namespace model
{
    public class PaymentRequestModel
    {
        public int BookingId { get; set; }
        public int CustomerId { get; set; }
        public decimal Amount { get; set; }
        public string Method { get; set; } = "VNPay";
        public string? TransactionRef { get; set; }
    }
}