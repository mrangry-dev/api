using System;

namespace model
{
    public class TourModel
    {
        public int Id { get; set; }
        public string? Code { get; set; }
        public string? Name { get; set; }
        public string? Destination { get; set; }
        public string? Region { get; set; }
        public string? Transport { get; set; }
        public int DurationDays { get; set; }
        public decimal PriceAdult { get; set; }
        public decimal PriceChild { get; set; }
        public string? ThumbnailUrl { get; set; }
        public decimal RatingAvg { get; set; }
        public int RatingCount { get; set; }
        public bool IsFeatured { get; set; }
        public string? Status { get; set; }
        public int? CategoryId { get; set; }
        public string? CategoryName { get; set; }
        public DateTime? NextDepartureDate { get; set; }
        public int? AvailableSeats { get; set; }
        public int TotalCount { get; set; } // Tổng số dòng (dùng cho phân trang)
    }
}