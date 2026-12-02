using Uno;

namespace Uno.Net.Http
{
    // Sees every request made with HttpMessageHandler, for developer tools such as the network
    // view of fuse-preview's dashboard. Only preview builds call it (if defined(PREVIEW)); other
    // builds leave the calls out, so an observer costs them nothing, and none can be set there.
    public interface IHttpObserver
    {
        // A request sent: the headers set on it, as name, value, name, value..., and its body,
        // or null. On the thread that sent it.
        void Sent(HttpMessageHandlerRequest request, string[] headers, byte[] body);

        // A request ended: Done, Errored (error says why), TimedOut or Aborted. On its dispatcher,
        // before the handlers of its owner, so its status, headers and content can be read here.
        void Ended(HttpMessageHandlerRequest request, HttpRequestState state, string error);
    }

    public static class HttpObserver
    {
        // Null unless a tool sets it.
        public static IHttpObserver Current;
    }
}
