#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
static UIWindow *gPillWindow;
static UILabel *gPillLabel;
static NSTimer *gPillTimer;
__attribute__((constructor)) static void StatusPillInit(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindowScene *scene = nil;
        for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
            if ([s isKindOfClass:UIWindowScene.class]) { scene = (UIWindowScene *)s; break; }
        }
        if (!scene) return;
        gPillWindow = [[UIWindow alloc] initWithWindowScene:scene];
        gPillWindow.windowLevel = UIWindowLevelAlert + 50;
        gPillWindow.backgroundColor = UIColor.clearColor;
        gPillWindow.userInteractionEnabled = NO;
        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = UIColor.clearColor;
        gPillLabel = [[UILabel alloc] init];
        gPillLabel.translatesAutoresizingMaskIntoConstraints = NO;
        gPillLabel.textColor = UIColor.whiteColor;
        gPillLabel.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightSemibold];
        gPillLabel.textAlignment = NSTextAlignmentCenter;
        UIView *pill = [[UIView alloc] init];
        pill.translatesAutoresizingMaskIntoConstraints = NO;
        pill.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.72];
        pill.layer.cornerRadius = 13;
        pill.layer.cornerCurve = kCACornerCurveContinuous;
        [pill addSubview:gPillLabel];
        [vc.view addSubview:pill];
        [NSLayoutConstraint activateConstraints:@[
            [pill.topAnchor constraintEqualToAnchor:vc.view.safeAreaLayoutGuide.topAnchor constant:6],
            [pill.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
            [pill.heightAnchor constraintEqualToConstant:26],
            [gPillLabel.leadingAnchor constraintEqualToAnchor:pill.leadingAnchor constant:12],
            [gPillLabel.trailingAnchor constraintEqualToAnchor:pill.trailingAnchor constant:-12],
            [gPillLabel.centerYAnchor constraintEqualToAnchor:pill.centerYAnchor],
        ]];
        gPillWindow.rootViewController = vc;
        gPillWindow.hidden = NO;
        gPillTimer = [NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *t) {
            double used = (double)([NSProcessInfo processInfo].physicalMemory);
            gPillLabel.text = [NSString stringWithFormat:@"Hvrizxn · %.1f GB", used / 1073741824.0];
        }];
        gPillLabel.text = @"Hvrizxn";
    });
}
