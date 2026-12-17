#include <uThread/posix_mutex.h>
#include <pthread.h>
#include <errno.h>
#include <chrono>
#include <sched.h>

bool uPthreadCreateMutex(pthread_mutex_t* mutex)
{
    pthread_mutexattr_t attr;
    if (pthread_mutexattr_init(&attr) != 0 ||
        pthread_mutexattr_settype(&attr, PTHREAD_MUTEX_RECURSIVE) != 0)
        return false;

    return pthread_mutex_init(mutex, &attr) == 0;
}

bool uPthreadWaitOneMutex(pthread_mutex_t* mutexHandle, int millisecondsTimeout)
{
    if (millisecondsTimeout < 0)
        return pthread_mutex_lock(mutexHandle) == 0;
    else if (millisecondsTimeout == 0)
        return pthread_mutex_trylock(mutexHandle) == 0;

    // spin-based emulation
    auto timeout = std::chrono::steady_clock::now() + std::chrono::milliseconds(millisecondsTimeout);
    int result;
    while ((result = pthread_mutex_trylock(mutexHandle)) == EBUSY)
    {
        if (std::chrono::steady_clock::now() >= timeout)
            return false;

        sched_yield();
    }
    return result == 0;
}
