using Uno;
using Uno.Collections;
using Uno.Compiler.ExportTargetInterop;
using Uno.Text;

namespace Uno.Net.Http.Implementation
{
    [TargetSpecificType]
    extern(LINUX || MSVC) struct CurlSessionHandle {}

    [TargetSpecificType]
    extern(LINUX || MSVC) struct CurlEventHandle {}

    [TargetSpecificImplementation]
    internal extern(LINUX || MSVC) static class CurlHttpClient
    {
        static int _nextId = 1;
        static Dictionary<int, CurlHttpRequest> _requests = new Dictionary<int, CurlHttpRequest>();

        internal static CurlSessionHandle Create(CurlHttpRequest request, string method, string url)
        {
            request.Id = _nextId++;
            _requests.Add(request.Id, request);
            return extern<CurlSessionHandle>(request.Id, method, url)
                "UnoCurl::Create($0, uCString($1).Ptr, uCString($2).Ptr)";
        }

        internal static void Remove(int id)
        {
            _requests.Remove(id);
        }

        internal static void ProcessEvents()
        {
            extern "UnoCurl::Perform()";
            while (true)
            {
                CurlEventHandle nativeEvent = extern<CurlEventHandle> "UnoCurl::TakeEvent()";
                if (extern<bool>(nativeEvent) "$0 == nullptr")
                    break;

                try
                {
                    int id = extern<int>(nativeEvent) "$0->requestId";
                    CurlHttpRequest request;
                    if (!_requests.TryGetValue(id, out request))
                        continue;

                    int type = extern<int>(nativeEvent) "(int)$0->type";
                    if (type == 1)
                        request.AddResponseHeader(extern<string>(nativeEvent)
                            "uString::Utf8($0->text.c_str(), (int)$0->text.size())");
                    else if (type == 2)
                        request.HeadersReady(extern<int>(nativeEvent) "$0->status");
                    else if (type == 3)
                        request.AddResponseData(extern<byte[]>(typeof(byte), nativeEvent)
                            "uArray::New($0->Array(), (int)$1->bytes.size(), $1->bytes.data())");
                    else if (type == 4)
                        request.Progress(
                            extern<int>(nativeEvent) "$0->current",
                            extern<int>(nativeEvent) "$0->total",
                            extern<bool>(nativeEvent) "$0->hasTotal");
                    else if (type == 5)
                        request.Done();
                    else if (type == 6)
                        request.Error(extern<string>(nativeEvent)
                            "uString::Utf8($0->text.c_str(), (int)$0->text.size())");
                    else if (type == 7)
                        request.Timeout();
                }
                finally
                {
                    extern(nativeEvent) "delete $0";
                }
            }
        }
    }

    [TargetSpecificImplementation]
    internal extern(LINUX || MSVC) class CurlHttpRequest : IHttpRequest
    {
        internal int Id;
        CurlSessionHandle _session;
        HttpMessageHandlerRequest _request;
        List<string> _responseHeaders = new List<string>();
        List<byte[]> _responseChunks = new List<byte[]>();
        byte[] _responseBody;
        int _responseLength;
        int _status;
        bool _completed;
        bool _disposed;

        internal CurlHttpRequest(HttpMessageHandlerRequest request, string method, string url)
        {
            _request = request;
            _session = CurlHttpClient.Create(this, method, url);
        }

        public void Dispose()
        {
            if (_disposed)
                return;
            _disposed = true;
            _completed = true;
            CurlHttpClient.Remove(Id);
            extern(_session) "UnoCurl::Destroy($0)";
            _session = extern<CurlSessionHandle> "nullptr";
            _request = null;
        }

        public void EnableCache(bool enabled) {}

        public void SetHeader(string name, string value)
        {
            extern(_session, name, value)
                "UnoCurl::SetHeader($0, uCString($1).Ptr, uCString($2).Ptr)";
        }

        public void SetTimeout(int milliseconds)
        {
            extern(_session, milliseconds) "UnoCurl::SetTimeout($0, $1)";
        }

        public void SendAsync(byte[] data)
        {
            extern(_session, data) "UnoCurl::Send($0, (const uint8_t*)$1->Ptr(), $1->Length())";
        }

        public void SendAsync(string data)
        {
            SendAsync(Utf8.GetBytes(data));
        }

        public void SendAsync()
        {
            SendAsync(new byte[0]);
        }

        public void Abort()
        {
            if (_completed || _disposed)
                return;
            _completed = true;
            extern(_session) "UnoCurl::Abort($0)";
            CurlHttpClient.Remove(Id);
        }

        internal void AddResponseHeader(string line)
        {
            int colon = line.IndexOf(':');
            if (colon <= 0)
                return;
            _responseHeaders.Add(line.Substring(0, colon).Trim());
            _responseHeaders.Add(line.Substring(colon + 1).Trim());
        }

        internal void HeadersReady(int status)
        {
            _status = status;
            _request.OnHeadersReceived();
        }

        internal void AddResponseData(byte[] data)
        {
            _responseChunks.Add(data);
            _responseLength += data.Length;
            _responseBody = null;
        }

        internal void Progress(int current, int total, bool hasTotal)
        {
            _request.OnProgress(current, total, hasTotal);
        }

        internal void Done()
        {
            _completed = true;
            CurlHttpClient.Remove(Id);
            _request.OnDone();
        }

        internal void Error(string message)
        {
            _completed = true;
            CurlHttpClient.Remove(Id);
            _request.OnError(message);
        }

        internal void Timeout()
        {
            _completed = true;
            CurlHttpClient.Remove(Id);
            _request.OnTimeout();
        }

        public int GetResponseStatus() { return _status; }

        public string GetResponseHeader(string name)
        {
            for (int i = 0; i < _responseHeaders.Count; i += 2)
                if (_responseHeaders[i].ToLower() == name.ToLower())
                    return _responseHeaders[i + 1];
            return null;
        }

        public string GetResponseHeaders()
        {
            string result = "";
            for (int i = 0; i < _responseHeaders.Count; i += 2)
            {
                if (i != 0) result += "\n";
                result += _responseHeaders[i] + ":" + _responseHeaders[i + 1];
            }
            return result;
        }

        public byte[] GetResponseContentByteArray()
        {
            if (_responseBody == null)
            {
                _responseBody = new byte[_responseLength];
                int offset = 0;
                foreach (byte[] chunk in _responseChunks)
                {
                    Array.Copy(chunk, 0, _responseBody, offset, chunk.Length);
                    offset += chunk.Length;
                }
            }
            return _responseBody;
        }

        public string GetResponseContentString()
        {
            return Utf8.GetString(GetResponseContentByteArray());
        }
    }
}
