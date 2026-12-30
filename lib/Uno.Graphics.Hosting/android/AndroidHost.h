#pragma once
#include <stdint.h>
#include <jni.h>
#include <EGL/egl.h>

EGLSurface uMobileGLCreateSurface(JNIEnv* env, jobject surface);
void uMobileGLBeginFrame(EGLSurface surface);
void uMobileGLPresentFrame(EGLSurface surface);
void uMobileGLDestroySurface(EGLSurface surface);
