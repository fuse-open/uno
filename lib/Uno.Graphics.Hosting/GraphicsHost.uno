using OpenGL;
using Uno;
using Uno.Compiler.ExportTargetInterop;
using Uno.Platform;
using Uno.Platform.EventSources;

namespace Uno.Graphics.Hosting
{
    // Owns a drawable surface and frame loop on mobile. Desktop and WebGL use
    // Uno.Application's existing window loop instead.
    extern(OPENGL)
    public class GraphicsHost
    {
        readonly Action _draw;
        static GraphicsHost _current;
        long _surface;
        long _iosView;

        public int2 Size { get; private set; }
        public int4 SafeArea { get; private set; }

        public GraphicsHost(Action draw)
        {
            _draw = draw;

            if defined(MOBILE)
            {
                _current = this;

                if defined(ANDROID)
                    InstallAndroid();
                else if defined(IOS)
                    _iosView = InstallIOS();

                Displays.MainDisplay.Tick += OnTick;
            }
        }

        void OnTick(object sender, TimerEventArgs args)
        {
            if (CoreApp.State != ApplicationState.Foreground &&
                CoreApp.State != ApplicationState.Interactive)
                return;

            if defined(ANDROID)
            {
                if (_surface == 0 || Size.X <= 0 || Size.Y <= 0)
                    return;

                BeginAndroid(_surface);
            }
            else if defined(IOS)
            {
                long size = BeginIOS(_iosView);

                if (size == 0)
                    return;

                Size = int2((int)(size >> 32), (int)size);
                SafeArea = int4(
                    GetIOSSafeAreaInset(_iosView, 0), GetIOSSafeAreaInset(_iosView, 1),
                    GetIOSSafeAreaInset(_iosView, 2), GetIOSSafeAreaInset(_iosView, 3));
            }
            else
                return;

            GL.Viewport(0, 0, Size.X, Size.Y);
            GL.Scissor(0, 0, Size.X, Size.Y);
            GL.ClearColor(0.03f, 0.06f, 0.10f, 1);
            GL.ClearDepth(1);
            GL.DepthMask(true);
            GL.Clear(GLClearBufferMask.ColorBufferBit | GLClearBufferMask.DepthBufferBit);

            _draw();

            if defined(ANDROID)
                PresentAndroid(_surface);
            else if defined(IOS)
                PresentIOS(_iosView);
        }

        static PointerEventArgs PointerArgs(float x, float y)
        {
            return new PointerEventArgs(PointerType.Touch, 0, true, float2(x, y), 0, 0,
                float2(0, 0), WheelDeltaMode.DeltaPixel);
        }

        void Press(float x, float y)
        {
            MouseSource.OnPointerPressed(PointerArgs(x, y));
        }

        void Move(float x, float y)
        {
            MouseSource.OnPointerMoved(PointerArgs(x, y));
        }

        void Release(float x, float y)
        {
            MouseSource.OnPointerReleased(PointerArgs(x, y));
        }

        public static void TouchPressed(float x, float y)
        {
            if (_current != null)
                _current.Press(x, y);
        }

        public static void TouchMoved(float x, float y)
        {
            if (_current != null)
                _current.Move(x, y);
        }

        public static void TouchReleased(float x, float y)
        {
            if (_current != null)
                _current.Release(x, y);
        }

        extern(ANDROID) void SurfaceCreated(Java.Object surface)
        {
            if (_surface != 0)
                DestroyAndroid(_surface);

            var obj = ((Android.Base.Wrappers.IJWrapper)surface)._GetJavaObject();
            _surface = extern<long>(Android.Base.JNI.GetEnvPtr(), obj) "(int64_t)(intptr_t)uMobileGLCreateSurface($0, $1)";
        }

        extern(ANDROID) void SurfaceChanged(int width, int height)
        {
            Size = int2(width, height);
        }

        extern(ANDROID) void SetSafeArea(int left, int top, int right, int bottom)
        {
            SafeArea = int4(left, top, right, bottom);
        }

        extern(ANDROID) void SurfaceDestroyed()
        {
            if (_surface != 0)
                DestroyAndroid(_surface);

            _surface = 0;
            Size = int2(0, 0);
        }

        [Foreign(Language.Java)]
        extern(ANDROID) void InstallAndroid()
        @{
            final UnoObject host = _this;
            final android.app.Activity activity = com.fuse.Activity.getRootActivity();
            androidx.appcompat.app.ActionBar actionBar =
                ((androidx.appcompat.app.AppCompatActivity)activity).getSupportActionBar();
            if (actionBar != null)
                actionBar.hide();

            final android.view.SurfaceView view = new android.view.SurfaceView(activity);
            androidx.core.view.ViewCompat.setOnApplyWindowInsetsListener(view,
                new androidx.core.view.OnApplyWindowInsetsListener() {
                    public androidx.core.view.WindowInsetsCompat onApplyWindowInsets(
                        android.view.View v, androidx.core.view.WindowInsetsCompat insets) {
                        androidx.core.graphics.Insets bars = insets.getInsets(
                            androidx.core.view.WindowInsetsCompat.Type.systemBars() |
                            androidx.core.view.WindowInsetsCompat.Type.displayCutout());
                        android.view.View root = v.getRootView();
                        int[] location = new int[2];
                        int[] rootLocation = new int[2];
                        v.getLocationOnScreen(location);
                        root.getLocationOnScreen(rootLocation);
                        int x = location[0] - rootLocation[0];
                        int y = location[1] - rootLocation[1];
                        int left = Math.max(0, bars.left - x);
                        int top = Math.max(0, bars.top - y);
                        int right = Math.max(0, bars.right - (root.getWidth() - x - v.getWidth()));
                        int bottom = Math.max(0, bars.bottom - (root.getHeight() - y - v.getHeight()));
                        @{Uno.Graphics.Hosting.GraphicsHost:of(host).SetSafeArea(int,int,int,int):call(left, top, right, bottom)};
                        return insets;
                    }
                });

            view.addOnLayoutChangeListener(new android.view.View.OnLayoutChangeListener() {
                public void onLayoutChange(android.view.View v, int left, int top, int right, int bottom,
                    int oldLeft, int oldTop, int oldRight, int oldBottom) {
                    androidx.core.view.ViewCompat.requestApplyInsets(v);
                }
            });

            view.getHolder().addCallback(new android.view.SurfaceHolder.Callback() {
                public void surfaceCreated(android.view.SurfaceHolder holder) {
                    @{Uno.Graphics.Hosting.GraphicsHost:of(host).SurfaceCreated(Java.Object):call(holder.getSurface())};
                }
                public void surfaceChanged(android.view.SurfaceHolder holder, int format, int width, int height) {
                    @{Uno.Graphics.Hosting.GraphicsHost:of(host).SurfaceChanged(int,int):call(width, height)};
                }
                public void surfaceDestroyed(android.view.SurfaceHolder holder) {
                    @{Uno.Graphics.Hosting.GraphicsHost:of(host).SurfaceDestroyed():call()};
                }
            });

            view.setOnTouchListener(new android.view.View.OnTouchListener() {
                public boolean onTouch(android.view.View v, android.view.MotionEvent event) {
                    switch (event.getActionMasked()) {
                        case android.view.MotionEvent.ACTION_DOWN:
                            @{Uno.Graphics.Hosting.GraphicsHost:of(host).Press(float,float):call(event.getX(), event.getY())};
                            break;
                        case android.view.MotionEvent.ACTION_MOVE:
                            @{Uno.Graphics.Hosting.GraphicsHost:of(host).Move(float,float):call(event.getX(), event.getY())};
                            break;
                        case android.view.MotionEvent.ACTION_UP:
                        case android.view.MotionEvent.ACTION_CANCEL:
                            @{Uno.Graphics.Hosting.GraphicsHost:of(host).Release(float,float):call(event.getX(), event.getY())};
                            break;
                    }
                    return true;
                }
            });

            activity.setContentView(view);
            androidx.core.view.ViewCompat.requestApplyInsets(view);
        @}

        [Require("source.include", "AndroidHost.h")]
        extern(ANDROID) static void BeginAndroid(long surface)
        {
            extern(surface) "uMobileGLBeginFrame((EGLSurface)(intptr_t)$0)";
        }

        [Require("source.include", "AndroidHost.h")]
        extern(ANDROID) static void PresentAndroid(long surface)
        {
            extern(surface) "uMobileGLPresentFrame((EGLSurface)(intptr_t)$0)";
        }

        [Require("source.include", "AndroidHost.h")]
        extern(ANDROID) static void DestroyAndroid(long surface)
        {
            extern(surface) "uMobileGLDestroySurface((EGLSurface)(intptr_t)$0)";
        }

        [Require("source.include", "iOSHost.h")]
        extern(IOS) static long InstallIOS()
        {
            return extern<long> "(int64_t)(intptr_t)uMobileGLInstallView()";
        }

        [Require("source.include", "iOSHost.h")]
        extern(IOS) static long BeginIOS(long view)
        {
            return extern<long>(view) "uMobileGLBeginFrame((void*)(intptr_t)$0)";
        }

        [Require("source.include", "iOSHost.h")]
        extern(IOS) static int GetIOSSafeAreaInset(long view, int edge)
        {
            return extern<int>(view, edge) "uMobileGLGetSafeAreaInset((void*)(intptr_t)$0, $1)";
        }

        [Require("source.include", "iOSHost.h")]
        extern(IOS) static void PresentIOS(long view)
        {
            extern(view) "uMobileGLPresentFrame((void*)(intptr_t)$0)";
        }
    }
}
