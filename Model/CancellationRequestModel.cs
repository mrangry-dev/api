namespace model
{
    public class CancellationRequestModel
    {
        // Thông tin gửi lên
        public int BookingId { get; set; }
        public int? RequestedBy { get; set; }
        public string? Reason { get; set; }

        // Thông tin hệ thống tự tính và trả về
        public int? RequestId { get; set; }
        public int? DaysBeforeDeparture { get; set; }
        public decimal? RefundPercent { get; set; }
        public decimal? RefundAmount { get; set; }
    }
}