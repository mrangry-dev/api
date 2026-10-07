using System.Collections.Generic;
using System.Data;
using System.Threading.Tasks;
using Dapper;
using model;

namespace DAL
{
    public class TourRepository : ITourRepository
    {
        private readonly DatabaseHelper _dbHelper;

        public TourRepository(DatabaseHelper dbHelper)
        {
            _dbHelper = dbHelper;
        }

        public async Task<IEnumerable<TourModel>> GetAllToursAsync()
        {
            var sql = "SELECT * FROM vw_tour_list";
            using var connection = _dbHelper.CreateConnection();
            return await connection.QueryAsync<TourModel>(sql);
        }

        public async Task<IEnumerable<TourModel>> SearchToursAsync(string? destination, decimal? minPrice, decimal? maxPrice, int page, int pageSize)
        {
            using var connection = _dbHelper.CreateConnection();
            var parameters = new DynamicParameters();
            parameters.Add("@destination", destination);
            parameters.Add("@min_price", minPrice);
            parameters.Add("@max_price", maxPrice);
            parameters.Add("@page", page);
            parameters.Add("@page_size", pageSize);

            return await connection.QueryAsync<TourModel>(
                "sp_search_tours",
                parameters,
                commandType: CommandType.StoredProcedure);
        }
    }
}