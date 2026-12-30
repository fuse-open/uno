#include <uno.h>
#include <iOSHost.h>
#include <Uno-iOS/AppDelegate.h>
#include <QuartzCore/CAEAGLLayer.h>
#include <OpenGLES/ES2/gl.h>
@{Uno.Graphics.Hosting.GraphicsHost:includeDirective}

@interface uMobileGLView : UIView
@end

@implementation uMobileGLView

+ (Class)layerClass
{
    return [CAEAGLLayer class];
}

- (void)touchesBegan:(NSSet*)touches withEvent:(UIEvent*)event
{
    UITouch* touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    float x = point.x * self.contentScaleFactor;
    float y = point.y * self.contentScaleFactor;
    uAutoReleasePool pool;
    @{Uno.Graphics.Hosting.GraphicsHost.TouchPressed(float,float):call(x,y)};
}

- (void)touchesMoved:(NSSet*)touches withEvent:(UIEvent*)event
{
    UITouch* touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    float x = point.x * self.contentScaleFactor;
    float y = point.y * self.contentScaleFactor;
    uAutoReleasePool pool;
    @{Uno.Graphics.Hosting.GraphicsHost.TouchMoved(float,float):call(x,y)};
}

- (void)touchesEnded:(NSSet*)touches withEvent:(UIEvent*)event
{
    UITouch* touch = [touches anyObject];
    CGPoint point = [touch locationInView:self];
    float x = point.x * self.contentScaleFactor;
    float y = point.y * self.contentScaleFactor;
    uAutoReleasePool pool;
    @{Uno.Graphics.Hosting.GraphicsHost.TouchReleased(float,float):call(x,y)};
}

- (void)touchesCancelled:(NSSet*)touches withEvent:(UIEvent*)event
{
    [self touchesEnded:touches withEvent:event];
}

@end

static GLuint uMobileGLFramebuffer = 0;
static GLuint uMobileGLColorbuffer = 0;
static GLuint uMobileGLDepthbuffer = 0;
static GLint uMobileGLWidth = 0;
static GLint uMobileGLHeight = 0;

void* uMobileGLInstallView()
{
    uAppDelegate* controller = (uAppDelegate*)[UIApplication sharedApplication].delegate;
    UIView* root = controller.view;
    uMobileGLView* view = [[uMobileGLView alloc] initWithFrame:root.bounds];
    view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    view.contentScaleFactor = UIScreen.mainScreen.scale;
    view.multipleTouchEnabled = NO;
    CAEAGLLayer* layer = (CAEAGLLayer*)view.layer;
    layer.opaque = YES;
    layer.drawableProperties = [NSDictionary dictionaryWithObject:kEAGLColorFormatRGBA8
        forKey:kEAGLDrawablePropertyColorFormat];
    [root addSubview:view];
    return (__bridge void*)view;
}

int64_t uMobileGLBeginFrame(void* handle)
{
    uMobileGLView* view = (__bridge uMobileGLView*)handle;
    if (!view || !view.window)
        return 0;

    uAppDelegate* controller = (uAppDelegate*)[UIApplication sharedApplication].delegate;
    [EAGLContext setCurrentContext:controller.context];

    int width = (int)(view.bounds.size.width * view.contentScaleFactor);
    int height = (int)(view.bounds.size.height * view.contentScaleFactor);
    if (width < 1 || height < 1)
        return 0;

    if (!uMobileGLFramebuffer)
    {
        glGenFramebuffers(1, &uMobileGLFramebuffer);
        glGenRenderbuffers(1, &uMobileGLColorbuffer);
        glGenRenderbuffers(1, &uMobileGLDepthbuffer);
    }

    glBindFramebuffer(GL_FRAMEBUFFER, uMobileGLFramebuffer);
    if (width != uMobileGLWidth || height != uMobileGLHeight)
    {
        glBindRenderbuffer(GL_RENDERBUFFER, uMobileGLColorbuffer);
        if (![controller.context renderbufferStorage:GL_RENDERBUFFER fromDrawable:(CAEAGLLayer*)view.layer])
            return 0;
        glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, uMobileGLColorbuffer);
        glGetRenderbufferParameteriv(GL_RENDERBUFFER, GL_RENDERBUFFER_WIDTH, &uMobileGLWidth);
        glGetRenderbufferParameteriv(GL_RENDERBUFFER, GL_RENDERBUFFER_HEIGHT, &uMobileGLHeight);

        glBindRenderbuffer(GL_RENDERBUFFER, uMobileGLDepthbuffer);
        glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH_COMPONENT16, uMobileGLWidth, uMobileGLHeight);
        glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER, uMobileGLDepthbuffer);
    }

    if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE)
        return 0;
    return ((int64_t)uMobileGLWidth << 32) | (uint32_t)uMobileGLHeight;
}

int uMobileGLGetSafeAreaInset(void* handle, int edge)
{
    uMobileGLView* view = (__bridge uMobileGLView*)handle;
    UIEdgeInsets insets = view.safeAreaInsets;
    CGFloat value = edge == 0 ? insets.left : edge == 1 ? insets.top :
        edge == 2 ? insets.right : insets.bottom;
    return (int)(value * view.contentScaleFactor);
}

void uMobileGLPresentFrame(void* handle)
{
    uAppDelegate* controller = (uAppDelegate*)[UIApplication sharedApplication].delegate;
    glBindRenderbuffer(GL_RENDERBUFFER, uMobileGLColorbuffer);
    [controller.context presentRenderbuffer:GL_RENDERBUFFER];
}
