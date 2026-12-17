#pragma once

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
// Needed for UuidCreate()
#include <Rpc.h>
// Needed for SHGetKnownFolderPath()
#include <ShlObj.h>
// Needed for CommandLineToArgvW()
#include <Shellapi.h>

// windows.h is mean, and define pre-processor symbols that cause problems :(

#undef ChangeDirectory
#undef CopyFile
#undef CreateDirectory
#undef CreateFile
#undef CreateMutex
#undef CreateSemaphore
#undef DeleteFile
#undef DispatchMessage
#undef FindFirstFile
#undef GetCurrentDirectory
#undef GetEnvironmentVariable
#undef GetMessage
#undef GetObject
#undef GetSystemDirectory
#undef GetTempPath
#undef MessageBox
#undef MoveFile
#undef RegisterClass
#undef SetCurrentDirectory
