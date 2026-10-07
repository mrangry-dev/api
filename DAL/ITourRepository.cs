using System.Collections.Generic;
using System.Threading.Tasks;
using model;

namespace DAL
{
    public interface ITourRepository
    {
        Task<IEnumerable<TourModel>> GetAllToursAsync();
        Task<IEnumerable<TourModel>> SearchToursAsync(string? destination, decimal? minPrice, decimal? maxPrice, int page, int pageSize);
    }
}