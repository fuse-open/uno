#include <AndroidHost.h>
#include <uDroid/GLHelper.h>

EGLSurface uMobileGLCreateSurface(JNIEnv* env, jobject surface)
{
    ANativeWindow* window = ANativeWindow_fromSurface(env, surface);
    if (!window)
        return EGL_NO_SURFACE;
    EGLSurface result = EGL_NO_SURFACE;
    try
    {
        GLHelper::CreateNewSurfaceAndMakeCurrent(window, result);
    }
    catch (...)
    {
        ANativeWindow_release(window);
        throw;
    }
    ANativeWindow_release(window);
    return result;
}

void uMobileGLBeginFrame(EGLSurface surface)
{
    GLHelper::MakeCurrent(GLHelper::GetSurfaceContext(), surface);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
}

void uMobileGLPresentFrame(EGLSurface surface)
{
    GLHelper::SwapBuffers(surface);
}

void uMobileGLDestroySurface(EGLSurface surface)
{
    GLHelper::SwapBackToBackgroundSurface(surface);
}
