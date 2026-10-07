using System;

namespace model
{
    public class BookingModel
    {
        // Thông tin gửi lên để tạo Booking
        public int CustomerId { get; set; }
        public int TourId { get; set; }
        public int DepartureId { get; set; }
        public string? TourName { get; set; }
        public DateTime DepartureDate { get; set; }
        public DateTime? ReturnDate { get; set; }
        public string? MeetingPoint { get; set; }
        public int NumAdults { get; set; }
        public int NumChildren { get; set; }
        public decimal PriceAdult { get; set; }
        public decimal PriceChild { get; set; }
        public string? ContactName { get; set; }
        public string? ContactPhone { get; set; }
        public string? ContactEmail { get; set; }
        public string BookingSource { get; set; } = "Web";
        public string? Note { get; set; }
        public int? CreatedBy { get; set; }

        // Thông tin trả về sau khi tạo Booking thành công
        public int? BookingId { get; set; }
        public string? BookingCode { get; set; }
        public decimal? TotalAmount { get; set; }
        public DateTime? ExpiresAt { get; set; }
    }
}