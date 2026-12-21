// @(MSG_ORIGIN)
// @(MSG_EDIT_WARNING)

#include <uPlatform/GLHelper.h>
#include <emscripten.h>
#include <exception>
@{Uno.Exception:includeDirective}
@{Uno.Platform.WindowBackend:includeDirective}
@{Uno.Platform.GraphicsContextBackend:includeDirective}
@{Uno.Application:includeDirective}
@{string:includeDirective}

// Used by Uno.Environment.GetCommandLineArgs()
int uArgc = 0;
char** uArgv = nullptr;

static uRuntime* uWebGLRuntime = nullptr;
static bool uWebGLWindowReady = false;
static bool uWebGLGraphicsReady = false;

static void uWebGLShutdown()
{
    if (!uWebGLRuntime)
        return;

    {
        uAutoReleasePool pool;
        if (uWebGLGraphicsReady)
            @{Uno.Platform.GraphicsContextBackend.Shutdown():call()};
        if (uWebGLWindowReady)
            @{Uno.Platform.WindowBackend.Shutdown():call()};
    }

    delete uWebGLRuntime;
    uWebGLRuntime = nullptr;
    uWebGLWindowReady = false;
    uWebGLGraphicsReady = false;
}

static bool uWebGLTick()
{
    uAutoReleasePool pool;
    @{Uno.Platform.WindowBackend.ProcessMessages():call()};
    if (@{Uno.Platform.WindowBackend.HasClosed():call()})
        return false;

    @{Uno.Platform.WindowBackend.OnUpdate():call()};
    if (@{Uno.Platform.WindowBackend.IsVisible():call()} &&
        @{Uno.Application.Current:get()} &&
        @{Uno.Application.Current:get().NeedsRedraw:get()})
    {
        @{Uno.Platform.WindowBackend.OnDraw():call()};
        @{Uno.Platform.GraphicsContextBackend.SwapCurrent():call()};
    }

    return true;
}

static void uWebGLFrame()
{
    try
    {
        if (uWebGLTick())
            return;
    }
    catch (const uThrowable& t)
    {
        uCString message(t.Exception->ToString());
        uLog(uLogLevelFatal, "Unhandled exception: %s", message.Ptr);
    }
    catch (const std::exception& e)
    {
        uLog(uLogLevelFatal, "Unhandled exception: %s", e.what());
    }

    emscripten_cancel_main_loop();
    uWebGLShutdown();
}

int main(int argc, char** argv)
{
    uArgc = argc;
    uArgv = argv;

    try
    {
        uWebGLRuntime = new uRuntime();
        {
            uAutoReleasePool pool;
            @{Uno.Platform.WindowBackend.Initialize(string):call(uString::Utf8("@(project.title)"))};
            uWebGLWindowReady = true;
            @{Uno.Platform.GraphicsContextBackend.Initialize():call()};
            uWebGLGraphicsReady = true;
            glClearColor(0, 0, 0, 0);
            glClear(GL_COLOR_BUFFER_BIT);
            @{Uno.Platform.GraphicsContextBackend.SwapCurrent():call()};
            @{Uno.Platform.WindowBackend.StartApp():call()};
        }
        emscripten_set_main_loop(uWebGLFrame, 0, 0);
        return 0;
    }
    catch (const uThrowable& t)
    {
        uCString message(t.Exception->ToString());
        uLog(uLogLevelFatal, "Unhandled exception: %s", message.Ptr);
    }
    catch (const std::exception& e)
    {
        uLog(uLogLevelFatal, "Unhandled exception: %s", e.what());
    }

    uWebGLShutdown();
    return 1;
}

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
