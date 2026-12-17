#pragma once

#include <curl/curl.h>
#include <cstdint>
#include <string>
#include <vector>

namespace UnoCurl
{
    enum EventType { Header = 1, HeadersReady, Body, Progress, Done, Error, Timeout };

    struct Event
    {
        int requestId;
        EventType type;
        int status = 0;
        int current = 0;
        int total = 0;
        bool hasTotal = false;
        std::string text;
        std::vector<uint8_t> bytes;
    };

    struct Session;

    Session* Create(int requestId, const char* method, const char* url);
    void Destroy(Session* session);
    void Abort(Session* session);
    void SetHeader(Session* session, const char* name, const char* value);
    void SetTimeout(Session* session, int milliseconds);
    void Send(Session* session, const uint8_t* data, int length);
    void Perform();
    Event* TakeEvent();
}
