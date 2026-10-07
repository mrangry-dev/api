using System.Threading.Tasks;
using model;

namespace BLL.Interfaces
{
    public interface ICancellationBusiness
    {
        Task<CancellationRequestModel> RequestCancellationAsync(CancellationRequestModel request);
    }
}