namespace model
{
    public class ResponseModel
    {
        public bool Success { get; set; }
        public string? Message { get; set; }
        public object? Data { get; set; }

        // Hàm hỗ trợ tạo Response thành công
        public static ResponseModel Ok(object? data = null, string message = "Thành công")
        {
            return new ResponseModel { Success = true, Message = message, Data = data };
        }

        // Hàm hỗ trợ tạo Response thất bại
        public static ResponseModel Error(string message = "Thất bại")
        {
            return new ResponseModel { Success = false, Message = message, Data = null };
        }
    }
} 