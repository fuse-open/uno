#include "CurlNative.h"

#include <algorithm>
#include <deque>
#include <memory>
#include <utility>

namespace UnoCurl
{
    struct Session
    {
        int requestId;
        std::string method;
        std::string url;
        int timeout = 0;
        CURL* easy = nullptr;
        curl_slist* headers = nullptr;
        std::vector<std::string> requestHeaders;
        std::vector<uint8_t> upload;
        bool headersReady = false;
    };

    static CURLM* multi = nullptr;
    static std::deque<std::unique_ptr<Event>> events;
    static std::vector<Session*> active;

    static void Queue(Session* session, EventType type)
    {
        auto event = std::unique_ptr<Event>(new Event());
        event->requestId = session->requestId;
        event->type = type;
        events.push_back(std::move(event));
    }

    static void Fail(Session* session, const char* message)
    {
        Queue(session, Error);
        events.back()->text = message;
    }

    static void HeadersReceived(Session* session)
    {
        if (session->headersReady)
            return;
        session->headersReady = true;
        Queue(session, HeadersReady);
        long status = 0;
        curl_easy_getinfo(session->easy, CURLINFO_RESPONSE_CODE, &status);
        events.back()->status = static_cast<int>(status);
    }

    static size_t OnHeader(char* data, size_t size, size_t count, void* userData)
    {
        auto session = static_cast<Session*>(userData);
        size_t length = size * count;
        if (length)
        {
            Queue(session, Header);
            events.back()->text.assign(data, length);
        }
        return length;
    }

    static size_t OnBody(char* data, size_t size, size_t count, void* userData)
    {
        auto session = static_cast<Session*>(userData);
        size_t length = size * count;
        HeadersReceived(session);
        if (length)
        {
            Queue(session, Body);
            events.back()->bytes.assign(data, data + length);
        }
        return length;
    }

    static int OnProgress(void* userData, curl_off_t downloadTotal, curl_off_t downloaded,
                          curl_off_t uploadTotal, curl_off_t uploaded)
    {
        auto session = static_cast<Session*>(userData);
        const bool isDownload = downloaded != 0 || downloadTotal != 0;
        curl_off_t current = isDownload ? downloaded : uploaded;
        curl_off_t total = isDownload ? downloadTotal : uploadTotal;
        if (current && (!isDownload || session->headersReady))
        {
            Queue(session, Progress);
            events.back()->current = static_cast<int>(std::min<curl_off_t>(current, 2147483647));
            events.back()->total = static_cast<int>(std::min<curl_off_t>(total, 2147483647));
            events.back()->hasTotal = total > 0;
        }
        return 0;
    }

    Session* Create(int requestId, const char* method, const char* url)
    {
        auto session = new Session();
        session->requestId = requestId;
        session->method = method;
        session->url = url;
        if (!multi)
        {
            if (curl_global_init(CURL_GLOBAL_DEFAULT) == CURLE_OK)
                multi = curl_multi_init();
            if (!multi)
                Fail(session, "Could not initialize curl multi handle");
        }
        return session;
    }

    void Abort(Session* session)
    {
        if (!session || !session->easy)
            return;
        curl_multi_remove_handle(multi, session->easy);
        curl_easy_cleanup(session->easy);
        session->easy = nullptr;
        active.erase(std::remove(active.begin(), active.end(), session), active.end());
    }

    void Destroy(Session* session)
    {
        if (!session)
            return;
        Abort(session);
        curl_slist_free_all(session->headers);
        delete session;
    }

    void SetHeader(Session* session, const char* name, const char* value)
    {
        session->requestHeaders.push_back(std::string(name) + ":" + value);
    }

    void SetTimeout(Session* session, int milliseconds)
    {
        session->timeout = milliseconds;
    }

    void Send(Session* session, const uint8_t* data, int length)
    {
        if (!multi || session->easy || length < 0)
        {
            Fail(session, "Could not start HTTP request");
            return;
        }

        session->easy = curl_easy_init();
        if (!session->easy)
        {
            Fail(session, "Could not create curl handle");
            return;
        }

        CURL* easy = session->easy;
        session->upload.clear();
        if (length > 0)
            session->upload.assign(data, data + length);

        CURLcode result = CURLE_OK;
        auto set = [&](CURLcode code) { if (result == CURLE_OK) result = code; };
        set(curl_easy_setopt(easy, CURLOPT_PRIVATE, session));
        set(curl_easy_setopt(easy, CURLOPT_URL, session->url.c_str()));
        set(curl_easy_setopt(easy, CURLOPT_USERAGENT, "uno-curl/1.0"));
        set(curl_easy_setopt(easy, CURLOPT_HEADERFUNCTION, OnHeader));
        set(curl_easy_setopt(easy, CURLOPT_HEADERDATA, session));
        set(curl_easy_setopt(easy, CURLOPT_WRITEFUNCTION, OnBody));
        set(curl_easy_setopt(easy, CURLOPT_WRITEDATA, session));
        set(curl_easy_setopt(easy, CURLOPT_XFERINFOFUNCTION, OnProgress));
        set(curl_easy_setopt(easy, CURLOPT_XFERINFODATA, session));
        set(curl_easy_setopt(easy, CURLOPT_NOPROGRESS, 0L));
        if (session->timeout > 0)
            set(curl_easy_setopt(easy, CURLOPT_TIMEOUT_MS, static_cast<long>(session->timeout)));

        if (session->method == "GET")
            set(curl_easy_setopt(easy, CURLOPT_HTTPGET, 1L));
        else if (session->method == "HEAD")
            set(curl_easy_setopt(easy, CURLOPT_NOBODY, 1L));
        else if (session->method == "POST")
            set(curl_easy_setopt(easy, CURLOPT_POST, 1L));

        if (!session->upload.empty())
        {
            set(curl_easy_setopt(easy, CURLOPT_POSTFIELDS, session->upload.data()));
            set(curl_easy_setopt(easy, CURLOPT_POSTFIELDSIZE_LARGE,
                                 static_cast<curl_off_t>(session->upload.size())));
        }
        else if (session->method == "POST")
        {
            set(curl_easy_setopt(easy, CURLOPT_POSTFIELDS, ""));
            set(curl_easy_setopt(easy, CURLOPT_POSTFIELDSIZE, 0L));
        }
        if (session->method != "GET" && session->method != "HEAD" && session->method != "POST")
            set(curl_easy_setopt(easy, CURLOPT_CUSTOMREQUEST, session->method.c_str()));

        for (const auto& header : session->requestHeaders)
            session->headers = curl_slist_append(session->headers, header.c_str());
        if (session->headers)
            set(curl_easy_setopt(easy, CURLOPT_HTTPHEADER, session->headers));

        if (result == CURLE_OK && curl_multi_add_handle(multi, easy) == CURLM_OK)
        {
            active.push_back(session);
            return;
        }

        Fail(session, result == CURLE_OK ? "Could not add curl handle" : curl_easy_strerror(result));
        curl_easy_cleanup(easy);
        session->easy = nullptr;
    }

    void Perform()
    {
        if (!multi)
            return;
        int running = 0;
        CURLMcode result = curl_multi_perform(multi, &running);
        if (result != CURLM_OK)
        {
            auto failed = active;
            for (Session* session : failed)
            {
                Fail(session, curl_multi_strerror(result));
                Abort(session);
            }
            return;
        }

        int remaining = 0;
        CURLMsg* message;
        while ((message = curl_multi_info_read(multi, &remaining)) != nullptr)
        {
            if (message->msg != CURLMSG_DONE)
                continue;
            char* privateData = nullptr;
            curl_easy_getinfo(message->easy_handle, CURLINFO_PRIVATE, &privateData);
            Session* session = reinterpret_cast<Session*>(privateData);
            if (!session)
                continue;
            if (message->data.result == CURLE_OK)
            {
                HeadersReceived(session);
                Queue(session, Done);
            }
            else if (message->data.result == CURLE_OPERATION_TIMEDOUT)
                Queue(session, Timeout);
            else
                Fail(session, curl_easy_strerror(message->data.result));
            Abort(session);
        }
    }

    Event* TakeEvent()
    {
        if (events.empty())
            return nullptr;
        Event* event = events.front().release();
        events.pop_front();
        return event;
    }
}
