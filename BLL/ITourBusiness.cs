using System.Collections.Generic;
using System.Threading.Tasks;
using model;

namespace BLL
{
    public interface ITourBusiness
    {
        Task<IEnumerable<TourModel>> GetToursAsync();
        Task<IEnumerable<TourModel>> SearchToursAsync(string? destination, decimal? minPrice, decimal? maxPrice, int page, int pageSize);
    }
}