using System.Threading.Tasks;
using model;

namespace DAL
{
    public interface ICancellationRepository
    {
        Task<CancellationRequestModel> RequestCancellationAsync(CancellationRequestModel request);
    }
}