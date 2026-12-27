#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <stdatomic.h>

static _Atomic double gAnimsSpeed = 1.0;
static _Atomic BOOL gAnimsEnabled = YES;
static void (*orig_animate1)(id, SEL, NSTimeInterval, void (^)(void));
static void (*orig_animate2)(id, SEL, NSTimeInterval, void (^)(void), void (^)(BOOL));
static void (*orig_animate4)(id, SEL, NSTimeInterval, NSTimeInterval, UIViewAnimationOptions, void (^)(void), void (^)(BOOL));
static void (*orig_spring)(id, SEL, NSTimeInterval, NSTimeInterval, CGFloat, CGFloat, UIViewAnimationOptions, void (^)(void), void (^)(BOOL));
static void (*orig_addAnim)(id, SEL, CAAnimation *, NSString *);
static void (*orig_setDuration)(id, SEL, CFTimeInterval);

static NSDictionary *TCReadAnimsPrefs(void) {
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    id speed = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("speed"),
                                                           CFSTR("com.hvrizxn.anims")));
    id enabled = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("enabled"),
                                                             CFSTR("com.hvrizxn.anims")));
    if ([speed isKindOfClass:NSNumber.class]) out[@"speed"] = speed;
    if ([enabled isKindOfClass:NSNumber.class]) out[@"enabled"] = enabled;
    if (out.count) return out;
    for (NSString *p in @[@"/var/mobile/Library/Preferences/com.hvrizxn.anims.plist",
                          @"/var/mobile/TweakCore/Config/anims.plist"]) {
        NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:p];
        if (d) return d;
    }
    return @{};
}

static void TCReloadAnimsPrefs(void) {
    NSDictionary *d = TCReadAnimsPrefs();
    NSNumber *speed = [d[@"speed"] isKindOfClass:NSNumber.class] ? d[@"speed"] : @1.0;
    double s = speed.doubleValue;
    if (s < 0.1 || s > 10.0) s = 1.0;
    atomic_store(&gAnimsSpeed, s);
    NSNumber *en = [d[@"enabled"] isKindOfClass:NSNumber.class] ? d[@"enabled"] : @YES;
    atomic_store(&gAnimsEnabled, en.boolValue);
}

static void TCAnimsNotify(CFNotificationCenterRef center, void *observer,
                          CFStringRef name, const void *object, CFDictionaryRef info) {
    TCReloadAnimsPrefs();
}

static inline NSTimeInterval TCAdjusted(NSTimeInterval duration) {
    if (!atomic_load(&gAnimsEnabled)) return duration;
    double speed = atomic_load(&gAnimsSpeed);
    if (speed <= 0.01) speed = 1.0;
    return duration / speed;
}

static void TCAnimWithDuration(id self, SEL _cmd, NSTimeInterval d, void (^a)(void)) {
    orig_animate1(self, _cmd, TCAdjusted(d), a);
}
static void TCAnimWithDurationCompletion(id self, SEL _cmd, NSTimeInterval d, void (^a)(void), void (^c)(BOOL)) {
    orig_animate2(self, _cmd, TCAdjusted(d), a, c);
}
static void TCAnimWithDurationDelay(id self, SEL _cmd, NSTimeInterval d, NSTimeInterval delay, UIViewAnimationOptions o, void (^a)(void), void (^c)(BOOL)) {
    orig_animate4(self, _cmd, TCAdjusted(d), delay, o, a, c);
}
static void TCAnimSpring(id self, SEL _cmd, NSTimeInterval d, NSTimeInterval delay, CGFloat damping, CGFloat velocity, UIViewAnimationOptions o, void (^a)(void), void (^c)(BOOL)) {
    orig_spring(self, _cmd, TCAdjusted(d), delay, damping, velocity, o, a, c);
}
static void TCAddAnimation(id self, SEL _cmd, CAAnimation *anim, NSString *key) {
    if (anim && atomic_load(&gAnimsEnabled)) {
        double speed = atomic_load(&gAnimsSpeed);
        if (speed > 0.01 && anim.duration > 0)
            anim.duration = anim.duration / speed;
    }
    orig_addAnim(self, _cmd, anim, key);
}
static void TCSetAnimationDuration(id self, SEL _cmd, CFTimeInterval d) {
    orig_setDuration(self, _cmd, TCAdjusted(d));
}

static void TCSwizzle(Class cls, SEL sel, IMP repl, IMP *oldOut) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    if (oldOut) *oldOut = method_getImplementation(m);
    method_setImplementation(m, repl);
}

static void TCSwizzleClass(Class cls, SEL sel, IMP repl, IMP *oldOut) {
    Method m = class_getClassMethod(cls, sel);
    if (!m) return;
    if (oldOut) *oldOut = method_getImplementation(m);
    method_setImplementation(m, repl);
}

__attribute__((constructor)) static void AnimsInit(void) {
    TCReloadAnimsPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
        NULL, TCAnimsNotify, CFSTR("com.hvrizxn.anims.changed"), NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately);
    dispatch_async(dispatch_get_main_queue(), ^{
        Class uiv = NSClassFromString(@"UIView");
        Class cal = NSClassFromString(@"CALayer");
        Class cat = NSClassFromString(@"CATransaction");
        TCSwizzleClass(uiv, @selector(animateWithDuration:animations:), (IMP)TCAnimWithDuration, (IMP *)&orig_animate1);
        TCSwizzleClass(uiv, @selector(animateWithDuration:animations:completion:), (IMP)TCAnimWithDurationCompletion, (IMP *)&orig_animate2);
        TCSwizzleClass(uiv, @selector(animateWithDuration:delay:options:animations:completion:), (IMP)TCAnimWithDurationDelay, (IMP *)&orig_animate4);
        TCSwizzleClass(uiv, @selector(animateWithDuration:delay:usingSpringWithDamping:initialSpringVelocity:options:animations:completion:), (IMP)TCAnimSpring, (IMP *)&orig_spring);
        TCSwizzle(cal, @selector(addAnimation:forKey:), (IMP)TCAddAnimation, (IMP *)&orig_addAnim);
        if (cat) {
            Method cm = class_getClassMethod(cat, @selector(setAnimationDuration:));
            if (cm) {
                *(IMP *)&orig_setDuration = method_getImplementation(cm);
                method_setImplementation(cm, (IMP)TCSetAnimationDuration);
            }
        }
    });
}
