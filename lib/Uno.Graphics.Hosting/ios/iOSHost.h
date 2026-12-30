#pragma once
#include <stdint.h>

void* uMobileGLInstallView();
int64_t uMobileGLBeginFrame(void* view);
int uMobileGLGetSafeAreaInset(void* view, int edge);
void uMobileGLPresentFrame(void* view);
