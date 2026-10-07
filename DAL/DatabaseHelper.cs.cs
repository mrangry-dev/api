using System.Data;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;

namespace DAL
{
    public class DatabaseHelper
    {
        private readonly string _connectionString;

        public DatabaseHelper(IConfiguration configuration)
        {
            _connectionString = configuration.GetConnectionString("DefaultConnection")
                ?? throw new System.Exception("Không tìm thấy chuỗi kết nối 'DefaultConnection'");
        }

        public IDbConnection CreateConnection() => new SqlConnection(_connectionString);
    }
}