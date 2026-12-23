// @(MSG_ORIGIN)
// @(MSG_EDIT_WARNING)

#include <uPlatform/GLHelper.h>
#include <cstdlib>
#include <cstring>
#include <chrono>
#include <sstream>
#include <string>
#include <system_error>
#include <thread>
@{Uno.Diagnostics.Clock:includeDirective}
@{Uno.Exception:includeDirective}
@{Uno.Platform.WindowBackend:includeDirective}
@{Uno.Platform.GraphicsContextBackend:includeDirective}
@{Uno.Application:includeDirective}
@{string:includeDirective}

#if WIN32
#include <uno/WinAPI.h>
#else
#if @(SDL3:defined)
#include <SDL3/SDL.h>
#elif @(SDL2:defined)
#include <SDL2/SDL.h>
#endif
#endif

#ifdef DEBUG_DUMPS
#include <stdio.h> // needed for sprintf
#endif

// Used by Uno.Environment.GetCommandLineArgs()
int uArgc = 0;
char** uArgv = nullptr;

struct uNativeBackendLifetime
{
    ~uNativeBackendLifetime()
    {
        @{Uno.Platform.GraphicsContextBackend.Shutdown():call()};
        @{Uno.Platform.WindowBackend.Shutdown():call()};
    }
};

struct uMainLoop
{
    uMainLoop()
    {
        uNativeBackendLifetime lifetime;
        @{Uno.Platform.WindowBackend.Initialize(string):call(uString::Utf8("@(project.title)"))};
        int maxFps = @{Uno.Platform.WindowBackend.GetCurrentRefreshRate():call()};

        const char* hidden = getenv("UNO_WINDOW_HIDDEN");
        if (hidden && !strcmp(hidden, "1"))
            @{Uno.Platform.WindowBackend.Hide():call()};

        @{Uno.Platform.GraphicsContextBackend.Initialize():call()};
#ifdef U_GL_DESKTOP
        glEnable(GL_VERTEX_PROGRAM_POINT_SIZE);
#endif
        glClearColor(0, 0, 0, 0);
        glClear(GL_COLOR_BUFFER_BIT);
        @{Uno.Platform.GraphicsContextBackend.SetCurrentSwapInterval(int):call(0)};
        @{Uno.Platform.GraphicsContextBackend.SwapCurrent():call()};

        @{Uno.Platform.WindowBackend.ProcessMessages():call()};
        @{Uno.Platform.WindowBackend.StartApp():call()};

        while (!@{Uno.Platform.WindowBackend.HasClosed():call()})
        {
            double startTime = @{Uno.Diagnostics.Clock.GetSeconds():call()};
            @{Uno.Platform.WindowBackend.ProcessMessages():call()};
            if (@{Uno.Platform.WindowBackend.HasClosed():call()})
                break;
            {
                uAutoReleasePool pool;
                @{Uno.Platform.WindowBackend.OnUpdate():call()};
            }
            if (@{Uno.Platform.WindowBackend.IsVisible():call()})
                OnDraw();

            if (maxFps > 0)
            {
                double targetTime = 1.0 / (double)maxFps;
                double renderTime = @{Uno.Diagnostics.Clock.GetSeconds():call()} - startTime;
                int msTimeout = (int)((targetTime - renderTime) * 1000.0 + 0.5);
                if (msTimeout > 0)
                    std::this_thread::sleep_for(std::chrono::milliseconds(msTimeout));
            }
        }
    }

    void OnDraw()
    {
        uAutoReleasePool pool;
        if (@{Uno.Application.Current:get()} && @{Uno.Application.Current:get().NeedsRedraw:get()})
        {
            @{Uno.Platform.WindowBackend.OnDraw():call()};
            @{Uno.Platform.GraphicsContextBackend.SwapCurrent():call()};
        }
#ifdef DEBUG_DUMPS
        static int frame = 0;
        char path[32];
        sprintf(path, "draw%d.dot", frame++);
        uDumpAllStrongRefs(path);
#endif
    }
};

static void uUnhandledException(const char* msg, const char* function = nullptr, int line = 0, uArray* nativeStackTrace = nullptr)
{
    std::stringstream ss;
    ss << msg;
    if (function)
        ss << "\n\nFunction: " << function << "\nLine: " << line;

    uString* nativeTrace = uNativeStackTraceString(nativeStackTrace);
    if (nativeTrace)
    {
        uCString trace(nativeTrace);
        ss << "\n\nNative stack trace:\n" << trace.Ptr;
    }

    uLog(uLogLevelFatal, "Unhandled Exception: %s", ss.str().c_str());
#if WIN32
    uString* message = uString::Utf8(msg);
    MessageBoxW(nullptr, (LPCWSTR)message->Ptr(), L"Unhandled Exception", MB_OK | MB_ICONERROR);
#else
    SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, "Unhandled Exception", msg, nullptr);
#endif
}

int main(int argc, char** argv)
{
    uArgc = argc;
    uArgv = argv;

    uRuntime uno;
    uAutoReleasePool pool;

    try
    {
        uMainLoop();
    }
    catch (const uThrowable& t)
    {
        uCString cstr(t.Exception->ToString());
        uUnhandledException(cstr.Ptr, t.Function, t.Line, t.Exception->NativeStackTrace);
        return 1;
    }
    catch (const std::system_error& e)
    {
        std::stringstream ss;
        ss << "std::system_error " << e.code();
        uUnhandledException(ss.str().c_str());
        return 1;
    }
    catch (const std::exception& e)
    {
        uUnhandledException(e.what());
        return 1;
    }

    return 0;
}

#if WIN32
int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPSTR lpCmdLine, int nCmdShow)
{
    return main(__argc, __argv);
}
#endif

@(typeObjects.declaration:joinSorted())
void uInitTypes(uType*(*factories[])());

void uInitTypes()
{
    static uType*(*factories[])() =
    {
        @(typeObjects.functionPointer:joinSorted('\n        ', '', ','))
        nullptr
    };

    uInitTypes(factories);
}

@(main.include:joinSorted('\n', '#include <', '>'))

void uStartApp()
{
    @(main.body:indent(' ', 4))
}

/** @} */
