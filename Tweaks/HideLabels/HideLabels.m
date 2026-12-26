#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static BOOL TCNeverShowLabel(id self, SEL _cmd) { return NO; }
__attribute__((constructor)) static void HideLabelsInit(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        Class c = NSClassFromString(@"SBIconView");
        if (!c) return;
        Method m = class_getInstanceMethod(c, NSSelectorFromString(@"_shouldShowLabel"));
        if (m) method_setImplementation(m, (IMP)TCNeverShowLabel);
    });
}
