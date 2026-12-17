#pragma once

#include <cstddef>
#include <cstdio>

#ifdef WIN32
# include <uno/WinAPI.h>
// Older libjpeg headers typedef INT32 as long; the Windows SDK uses int.
# ifndef XMD_H
#  define XMD_H
#  define UNO_JPEG_UNDEF_XMD_H
# endif
#endif

#include <jpeglib.h>

#ifdef UNO_JPEG_UNDEF_XMD_H
# undef XMD_H
# undef UNO_JPEG_UNDEF_XMD_H
#endif
