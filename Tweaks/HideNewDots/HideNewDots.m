#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static BOOL TCFalse(id self, SEL _cmd) { return NO; }
__attribute__((constructor)) static void HideNewDotsInit(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        Class c = NSClassFromString(@"SBApplication");
        if (!c) return;
        for (NSString *selName in @[@"_isNewlyInstalled", @"_isRecentlyUpdated"]) {
            Method m = class_getInstanceMethod(c, NSSelectorFromString(selName));
            if (m) method_setImplementation(m, (IMP)TCFalse);
        }
    });
}
