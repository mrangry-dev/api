using System.Collections.Generic;
using System.Threading.Tasks;
using DAL;
using model;

namespace BLL
{
    public class TourBusiness : ITourBusiness
    {
        private readonly ITourRepository _tourRepository;

        public TourBusiness(ITourRepository tourRepository)
        {
            _tourRepository = tourRepository;
        }

        public async Task<IEnumerable<TourModel>> GetToursAsync()
        {
            return await _tourRepository.GetAllToursAsync();
        }

        public async Task<IEnumerable<TourModel>> SearchToursAsync(string? destination, decimal? minPrice, decimal? maxPrice, int page, int pageSize)
        {
            if (page < 1) page = 1;
            if (pageSize < 1) pageSize = 12;
            return await _tourRepository.SearchToursAsync(destination, minPrice, maxPrice, page, pageSize);
        }
    }
}