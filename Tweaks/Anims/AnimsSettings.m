#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <notify.h>

@interface PSListController : UIViewController
@end

@interface AnimsController : PSListController
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation AnimsController
- (void)loadView {
    self.view = [[UIView alloc] initWithFrame:CGRectZero];
}
- (void)viewDidLoad {
    self.title = @"Anims";
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;
    UILabel *desc = [[UILabel alloc] init];
    desc.translatesAutoresizingMaskIntoConstraints = NO;
    desc.numberOfLines = 0;
    desc.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    desc.textColor = UIColor.secondaryLabelColor;
    desc.text = @"Animation speed multiplier. Lower values make animations slower; higher values make them faster (1.0× is stock).";
    self.valueLabel = [[UILabel alloc] init];
    self.valueLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:22 weight:UIFontWeightBold];
    self.valueLabel.textAlignment = NSTextAlignmentCenter;
    self.slider = [[UISlider alloc] init];
    self.slider.translatesAutoresizingMaskIntoConstraints = NO;
    self.slider.minimumValue = 0.1;
    self.slider.maximumValue = 4.0;
    self.slider.continuous = YES;
    [self.slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    self.statusLabel.textColor = UIColor.secondaryLabelColor;
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[desc, self.valueLabel, self.slider, self.statusLabel]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 18;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:24],
        [stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-24],
    ]];
    id prefSpeed = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("speed"),
                                                               CFSTR("com.hvrizxn.anims")));
    if (![prefSpeed isKindOfClass:NSNumber.class]) {
        NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:
            @"/var/mobile/TweakCore/Config/anims.plist"] ?: @{};
        prefSpeed = [prefs[@"speed"] isKindOfClass:NSNumber.class] ? prefs[@"speed"] : @1.0;
    }
    double speed = [prefSpeed isKindOfClass:NSNumber.class] ? [prefSpeed doubleValue] : 1.0;
    self.slider.value = (float)speed;
    [self updateLabel];
    [self saveSpeed:speed status:nil];
}
- (void)updateLabel {
    self.valueLabel.text = [NSString stringWithFormat:@"%.2f×", self.slider.value];
}
- (void)sliderChanged:(UISlider *)slider {
    [self updateLabel];
    [self saveSpeed:slider.value status:@"Applied — respring may be needed for some system animations."];
}
- (void)saveSpeed:(double)speed status:(NSString *)status {
    CFPreferencesSetAppValue(CFSTR("speed"), (__bridge CFPropertyListRef)@(speed),
                             CFSTR("com.hvrizxn.anims"));
    CFPreferencesSetAppValue(CFSTR("enabled"), kCFBooleanTrue,
                             CFSTR("com.hvrizxn.anims"));
    CFPreferencesAppSynchronize(CFSTR("com.hvrizxn.anims"));
    NSDictionary *prefs = @{@"speed": @(speed), @"enabled": @YES};
    NSArray *paths = @[@"/var/mobile/Library/Preferences/com.hvrizxn.anims.plist",
                       @"/var/mobile/TweakCore/Config/anims.plist"];
    NSString *written = nil;
    for (NSString *p in paths) {
        NSString *dir = [p stringByDeletingLastPathComponent];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir
            withIntermediateDirectories:YES attributes:nil error:nil];
        if ([prefs writeToFile:p atomically:YES]) written = p;
    }
    notify_post("com.hvrizxn.anims.changed");
    if (status) {
        self.statusLabel.text = written ? status : @"Could not write preference file.";
    }
}
@end
