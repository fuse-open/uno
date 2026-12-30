#pragma once

#ifdef __EMSCRIPTEN__
# ifdef U_USE_GLES3
#  include <GLES3/gl3.h>
#  include <GLES2/gl2ext.h>
#  define U_GL_ES3
# else
#  include <GLES2/gl2.h>
#  include <GLES2/gl2ext.h>
#  define U_GL_ES2
# endif

#elif defined(WIN32)
# ifndef GLEW_STATIC
#   define GLEW_STATIC
# endif
# include <GL/glew.h>
# include <GL/gl.h>
# include <GL/wglew.h>
# define U_GL_DESKTOP

#elif defined(ANDROID)
# ifdef U_USE_GLES3
#  include <GLES3/gl3.h>
#  include <GLES3/gl3ext.h>
#  define U_GL_ES3
# else
#  include <GLES2/gl2.h>
#  include <GLES2/gl2ext.h>
#  define U_GL_ES2
# endif

#elif defined(__APPLE__)
# include <TargetConditionals.h>
# if TARGET_OS_IPHONE
#  ifdef U_USE_GLES3
#   include <OpenGLES/ES3/gl.h>
#   include <OpenGLES/ES3/glext.h>
#   define U_GL_ES3
#  else
#   include <OpenGLES/ES2/gl.h>
#   include <OpenGLES/ES2/glext.h>
#   define U_GL_ES2
#  endif
# else
#  ifndef GLEW_STATIC
#    define GLEW_STATIC
#  endif
#  include <GL/glew.h>
#  include <OpenGL/gl.h>
#  define U_GL_DESKTOP
# endif

#elif defined(__linux)
# ifdef __arm__
#  ifdef U_USE_GLES3
#   include <GLES3/gl3.h>
#   include <GLES3/gl3ext.h>
#   define U_GL_ES3
#  else
#   include <GLES2/gl2.h>
#   include <GLES2/gl2ext.h>
#   define U_GL_ES2
#  endif
# else
#  include <GL/glew.h>
#  include <GL/gl.h>
#  define U_GL_DESKTOP
# endif

#else
# error "Unsupported platform"
#endif
