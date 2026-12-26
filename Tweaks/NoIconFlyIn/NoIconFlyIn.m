#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static void TCSwizzle(Class cls, SEL sel, IMP repl, IMP *oldOut) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    if (oldOut) *oldOut = method_getImplementation(m);
    method_setImplementation(m, repl);
}
static void TCNoopPrepare(id self, SEL _cmd, double velocity, BOOL flyIn) {}
__attribute__((constructor)) static void NoIconFlyInInit(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        Class c = NSClassFromString(@"SBCoverSheetIconFlyInAnimator");
        if (c) TCSwizzle(c, NSSelectorFromString(@"prepareWithVelocity:forFlyIn:"), (IMP)TCNoopPrepare, NULL);
    });
}
