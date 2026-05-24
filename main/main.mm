#import "../loader/init.h"
#import "../core/include.h"
#import "../public/MemoryWR.h"
@interface FovOverlayView : UIView
@end

@implementation FovOverlayView
- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGPoint center = CGPointMake(rect.size.width / 2.0f, rect.size.height / 2.0f);
    float radius = FovRadius;
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:0.8].CGColor);
    CGContextSetLineWidth(ctx, 2.0f);
    CGContextAddArc(ctx, center.x, center.y, radius, 0, 2 * M_PI, 0);
    CGContextStrokePath(ctx);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:0.3].CGColor);
    CGContextSetLineWidth(ctx, 1.0f);
    CGContextAddArc(ctx, center.x, center.y, radius + 1.0f, 0, 2 * M_PI, 0);
    CGContextStrokePath(ctx);
    CGContextAddArc(ctx, center.x, center.y, radius - 1.0f, 0, 2 * M_PI, 0);
    CGContextStrokePath(ctx);
}
@end

@interface MenuContentView : UIView <UITextFieldDelegate>
@property (nonatomic, strong) UIView *dragHandle;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UISegmentedControl *tabControl;
@property (nonatomic, assign) NSInteger selectedTab;
@property (nonatomic, strong) UIView *memoryContentView;
@property (nonatomic, strong) UISwitch *noCDsk1Switch;
@property (nonatomic, strong) UISwitch *noCDsk2Switch;
@property (nonatomic, strong) UISwitch *noDuration1Switch;
@property (nonatomic, strong) UISwitch *noDuration2Switch;
@property (nonatomic, strong) UITextField *noDuration1TextField;
@property (nonatomic, strong) UITextField *noDuration2TextField;
@property (nonatomic, strong) UISwitch *enableSpeedSwitch;
@property (nonatomic, strong) UISlider *fovSlider;
@property (nonatomic, strong) UILabel *fovValueLabel;
@property (nonatomic, strong) UISwitch *aimbotSwitch;
@property (nonatomic, strong) UISwitch *teleportSwitch;
@property (nonatomic, strong) UIView *infoContentView;
@end

@interface PassThroughView : UIView
@end

@implementation PassThroughView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hitView = [super hitTest:point withEvent:event];
    if (hitView == self) {
        return nil; // Pass through to app below
    }
    return hitView;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    for (UIView *subview in self.subviews) {
        if (!subview.hidden && [subview pointInside:[self convertPoint:point toView:subview] withEvent:event]) {
            return YES;
        }
    }
    return NO; // Pass through touches not on subviews
}
@end

@interface MenuMain : UIView
@property (nonatomic, strong) UIWindow *overlayWindow;
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) MenuContentView *menuView;
@property (nonatomic, assign) BOOL isShowing;
@end

static MenuMain *sharedMenu = nil;

@implementation MenuMain

+ (instancetype)sharedInstance {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedMenu = [[MenuMain alloc] init];
    });
    return sharedMenu;
}

+ (void)show {
    [[MenuMain sharedInstance] showMenu];
}

+ (void)hide {
    [[MenuMain sharedInstance] hideMenu];
}

+ (BOOL)isVisible {
    return [MenuMain sharedInstance].isShowing;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        self.frame = CGRectMake(0, 0, 0, 0);
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = YES;
        self.hidden = YES;
        self.isShowing = NO;
        
        [self setupOverlayWindow];
        [self setupToggleButton];
        [self setupMenuView];
    }
    return self;
}

- (void)setupOverlayWindow {
    self.overlayWindow = [UIApplication sharedApplication].keyWindow;
    
    // FOV overlay circle - always visible, screen-space
    FovOverlayView *fovOverlay = [[FovOverlayView alloc] initWithFrame:[UIScreen mainScreen].bounds];
    fovOverlay.backgroundColor = [UIColor clearColor];
    fovOverlay.userInteractionEnabled = NO;
    fovOverlay.tag = 999;
    [self.overlayWindow addSubview:fovOverlay];
}

- (void)setupToggleButton {
    CGFloat size = 40;
    self.toggleButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.toggleButton.frame = CGRectMake(10, 44, size, size);
    self.toggleButton.layer.cornerRadius = size / 2;
    self.toggleButton.layer.masksToBounds = YES;
    self.toggleButton.backgroundColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    self.toggleButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.5].CGColor;
    self.toggleButton.layer.borderWidth = 2.0;
    self.toggleButton.alpha = 0.9;
    self.toggleButton.userInteractionEnabled = YES;
    
    [self.toggleButton addTarget:self action:@selector(toggleTapped:) forControlEvents:UIControlEventTouchUpInside];
    
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(togglePanned:)];
    [self.toggleButton addGestureRecognizer:pan];
    
    [self.overlayWindow addSubview:self.toggleButton];
}

- (void)setupMenuView {
    CGFloat width = 350;
    CGFloat height = 320;
    CGRect screenBounds = [UIScreen mainScreen].bounds;
    CGFloat x = (screenBounds.size.width - width) / 2;
    CGFloat y = (screenBounds.size.height - height) / 2;
    
    self.menuView = [[MenuContentView alloc] initWithFrame:CGRectMake(x, y, width, height)];
    self.menuView.alpha = 0;
    self.menuView.userInteractionEnabled = YES;
    self.menuView.hidden = YES;
    
    [self.overlayWindow addSubview:self.menuView];
}

- (void)toggleTapped:(UIButton *)sender {
    if (self.isShowing) {
        [self hideMenu];
    } else {
        [self showMenu];
    }
}

- (void)showMenu {
    if (!self.isShowing) {
        self.menuView.hidden = NO;
        [UIView animateWithDuration:0.25 animations:^{
            self.menuView.alpha = 1.0;
        }];
        self.isShowing = YES;
    }
}

- (void)hideMenu {
    if (self.isShowing) {
        [UIView animateWithDuration:0.2 animations:^{
            self.menuView.alpha = 0;
        } completion:^(BOOL finished) {
            self.menuView.hidden = YES;
        }];
        self.isShowing = NO;
    }
}

- (void)togglePanned:(UIPanGestureRecognizer *)gesture {
    CGPoint translation = [gesture translationInView:self.overlayWindow];
    
    if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint newCenter = CGPointMake(self.toggleButton.center.x + translation.x,
                                        self.toggleButton.center.y + translation.y);
        
        CGFloat halfSize = self.toggleButton.frame.size.width / 2;
        CGFloat minX = halfSize;
        CGFloat maxX = self.overlayWindow.frame.size.width - halfSize;
        CGFloat minY = 24 + halfSize;
        CGFloat maxY = self.overlayWindow.frame.size.height - halfSize;
        
        newCenter.x = MAX(minX, MIN(maxX, newCenter.x));
        newCenter.y = MAX(minY, MIN(maxY, newCenter.y));
        
        self.toggleButton.center = newCenter;
        [gesture setTranslation:CGPointZero inView:self.overlayWindow];
    }
}

@end

@implementation MenuContentView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
        [self setupPanGesture];
    }
    return self;
}

- (void)setupUI {
    self.backgroundColor = [UIColor colorWithRed:0.09 green:0.11 blue:0.14 alpha:0.98];
    self.layer.cornerRadius = 12;
    self.layer.masksToBounds = YES;
    self.layer.borderColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:0.6].CGColor;
    self.layer.borderWidth = 1.0;
    
    self.dragHandle = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.frame.size.width, 30)];
    self.dragHandle.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.11 alpha:1.0];
    [self addSubview:self.dragHandle];
    
    UIView *indicator = [[UIView alloc] initWithFrame:CGRectMake((self.frame.size.width - 40) / 2, 12, 40, 4)];
    indicator.backgroundColor = [UIColor colorWithWhite:0.4 alpha:0.6];
    indicator.layer.cornerRadius = 2;
    [self.dragHandle addSubview:indicator];
    
    self.closeButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.closeButton.frame = CGRectMake(self.frame.size.width - 30, 5, 20, 20);
    [self.closeButton setTitle:@"X" forState:UIControlStateNormal];
    [self.closeButton setTitleColor:[UIColor colorWithWhite:0.6 alpha:1.0] forState:UIControlStateNormal];
    self.closeButton.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    [self.closeButton addTarget:self action:@selector(closeTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.dragHandle addSubview:self.closeButton];
    
    self.tabControl = [[UISegmentedControl alloc] initWithItems:@[@"Memory", @"Info"]];
    self.tabControl.frame = CGRectMake(10, 38, self.frame.size.width - 20, 28);
    self.tabControl.selectedSegmentIndex = 0;
    self.tabControl.tintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    self.tabControl.backgroundColor = [UIColor colorWithRed:0.12 green:0.14 blue:0.18 alpha:1.0];
    [self.tabControl addTarget:self action:@selector(tabChanged:) forControlEvents:UIControlEventValueChanged];
    [self addSubview:self.tabControl];
    
    // Memory content scroll view
    UIScrollView *memoryScrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 75, self.frame.size.width, self.frame.size.height - 75)];
    memoryScrollView.backgroundColor = [UIColor clearColor];
    memoryScrollView.showsVerticalScrollIndicator = YES;
    memoryScrollView.tag = 100;
    [self addSubview:memoryScrollView];
    
    // Memory content view (inside scroll)
    self.memoryContentView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.frame.size.width, 520)];
    self.memoryContentView.backgroundColor = [UIColor clearColor];
    [memoryScrollView addSubview:self.memoryContentView];
    memoryScrollView.contentSize = self.memoryContentView.frame.size;

    // Helper toolbar for keyboard dismiss
    UIToolbar *kbToolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, self.frame.size.width, 44)];
    UIBarButtonItem *flexSpace = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    UIBarButtonItem *doneBtn = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(doneEditing:)];
    kbToolbar.items = @[flexSpace, doneBtn];

    // NoCDsk1 toggle
    UILabel *noCDsk1Label = [[UILabel alloc] initWithFrame:CGRectMake(15, 10, 200, 30)];
    noCDsk1Label.text = @"No Cooldown Skill 1";
    noCDsk1Label.textColor = [UIColor whiteColor];
    noCDsk1Label.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:noCDsk1Label];

    self.noCDsk1Switch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 15, 50, 30)];
    self.noCDsk1Switch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.noCDsk1Switch addTarget:self action:@selector(noCDsk1Changed:) forControlEvents:UIControlEventValueChanged];
    self.noCDsk1Switch.on = YES;
    [self.memoryContentView addSubview:self.noCDsk1Switch];

    // NoCDsk2 toggle
    UILabel *noCDsk2Label = [[UILabel alloc] initWithFrame:CGRectMake(15, 50, 200, 30)];
    noCDsk2Label.text = @"No Cooldown Skill 2";
    noCDsk2Label.textColor = [UIColor whiteColor];
    noCDsk2Label.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:noCDsk2Label];

    self.noCDsk2Switch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 55, 50, 30)];
    self.noCDsk2Switch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.noCDsk2Switch addTarget:self action:@selector(noCDsk2Changed:) forControlEvents:UIControlEventValueChanged];
    self.noCDsk2Switch.on = YES;
    [self.memoryContentView addSubview:self.noCDsk2Switch];

    // No Duration 1 toggle + input
    UILabel *noDur1Label = [[UILabel alloc] initWithFrame:CGRectMake(15, 90, 140, 30)];
    noDur1Label.text = @"No Duration 1";
    noDur1Label.textColor = [UIColor whiteColor];
    noDur1Label.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:noDur1Label];

    self.noDuration1TextField = [[UITextField alloc] initWithFrame:CGRectMake(self.frame.size.width - 160, 92, 80, 28)];
    self.noDuration1TextField.text = @"9999";
    self.noDuration1TextField.textColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    self.noDuration1TextField.font = [UIFont boldSystemFontOfSize:14];
    self.noDuration1TextField.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1.0];
    self.noDuration1TextField.layer.cornerRadius = 6;
    self.noDuration1TextField.layer.masksToBounds = YES;
    self.noDuration1TextField.keyboardType = UIKeyboardTypeDecimalPad;
    self.noDuration1TextField.inputAccessoryView = kbToolbar;
    self.noDuration1TextField.textAlignment = NSTextAlignmentCenter;
    self.noDuration1TextField.delegate = self;
    [self.memoryContentView addSubview:self.noDuration1TextField];

    self.noDuration1Switch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 92, 50, 30)];
    self.noDuration1Switch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.noDuration1Switch addTarget:self action:@selector(noDuration1Changed:) forControlEvents:UIControlEventValueChanged];
    [self.memoryContentView addSubview:self.noDuration1Switch];

    // No Duration 2 toggle + input
    UILabel *noDur2Label = [[UILabel alloc] initWithFrame:CGRectMake(15, 130, 140, 30)];
    noDur2Label.text = @"No Duration 2";
    noDur2Label.textColor = [UIColor whiteColor];
    noDur2Label.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:noDur2Label];

    self.noDuration2TextField = [[UITextField alloc] initWithFrame:CGRectMake(self.frame.size.width - 160, 132, 80, 28)];
    self.noDuration2TextField.text = @"9999";
    self.noDuration2TextField.textColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    self.noDuration2TextField.font = [UIFont boldSystemFontOfSize:14];
    self.noDuration2TextField.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1.0];
    self.noDuration2TextField.layer.cornerRadius = 6;
    self.noDuration2TextField.layer.masksToBounds = YES;
    self.noDuration2TextField.keyboardType = UIKeyboardTypeDecimalPad;
    self.noDuration2TextField.inputAccessoryView = kbToolbar;
    self.noDuration2TextField.textAlignment = NSTextAlignmentCenter;
    self.noDuration2TextField.delegate = self;
    [self.memoryContentView addSubview:self.noDuration2TextField];

    self.noDuration2Switch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 132, 50, 30)];
    self.noDuration2Switch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.noDuration2Switch addTarget:self action:@selector(noDuration2Changed:) forControlEvents:UIControlEventValueChanged];
    [self.memoryContentView addSubview:self.noDuration2Switch];

    // Enable Speed toggle
    UILabel *enableSpeedLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 170, 200, 30)];
    enableSpeedLabel.text = @"Enable Speed Hack";
    enableSpeedLabel.textColor = [UIColor whiteColor];
    enableSpeedLabel.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:enableSpeedLabel];

    self.enableSpeedSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 175, 50, 30)];
    self.enableSpeedSwitch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.enableSpeedSwitch addTarget:self action:@selector(enableSpeedChanged:) forControlEvents:UIControlEventValueChanged];
    [self.memoryContentView addSubview:self.enableSpeedSwitch];

    // FOV Radius slider
    UILabel *fovLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 210, 200, 30)];
    fovLabel.text = @"FOV Radius:";
    fovLabel.textColor = [UIColor whiteColor];
    fovLabel.font = [UIFont systemFontOfSize:13];
    [self.memoryContentView addSubview:fovLabel];

    self.fovValueLabel = [[UILabel alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 215, 50, 30)];
    self.fovValueLabel.text = @"150";
    self.fovValueLabel.textColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    self.fovValueLabel.font = [UIFont boldSystemFontOfSize:14];
    self.fovValueLabel.textAlignment = NSTextAlignmentRight;
    [self.memoryContentView addSubview:self.fovValueLabel];

    self.fovSlider = [[UISlider alloc] initWithFrame:CGRectMake(15, 250, self.frame.size.width - 30, 30)];
    self.fovSlider.minimumValue = 10.0f;
    self.fovSlider.maximumValue = 500.0f;
    self.fovSlider.value = 150.0f;
    self.fovSlider.tintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.fovSlider addTarget:self action:@selector(fovChanged:) forControlEvents:UIControlEventValueChanged];
    [self.memoryContentView addSubview:self.fovSlider];

    // Aimbot toggle
    UILabel *aimbotLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 290, 200, 30)];
    aimbotLabel.text = @"Aimbot";
    aimbotLabel.textColor = [UIColor whiteColor];
    aimbotLabel.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:aimbotLabel];

    self.aimbotSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 295, 50, 30)];
    self.aimbotSwitch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.aimbotSwitch addTarget:self action:@selector(aimbotChanged:) forControlEvents:UIControlEventValueChanged];
    [self.memoryContentView addSubview:self.aimbotSwitch];

    // Teleport toggle
    UILabel *teleportLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 330, 200, 30)];
    teleportLabel.text = @"Teleport to Low HP";
    teleportLabel.textColor = [UIColor whiteColor];
    teleportLabel.font = [UIFont systemFontOfSize:14];
    [self.memoryContentView addSubview:teleportLabel];

    self.teleportSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(self.frame.size.width - 60, 335, 50, 30)];
    self.teleportSwitch.onTintColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    [self.teleportSwitch addTarget:self action:@selector(teleportChanged:) forControlEvents:UIControlEventValueChanged];
    [self.memoryContentView addSubview:self.teleportSwitch];

    // Info content view
    UIScrollView *infoScrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 75, self.frame.size.width, self.frame.size.height - 75)];
    infoScrollView.backgroundColor = [UIColor clearColor];
    infoScrollView.showsVerticalScrollIndicator = YES;
    infoScrollView.hidden = YES;
    infoScrollView.tag = 200;
    [self addSubview:infoScrollView];
 
    self.infoContentView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.frame.size.width, 330)];
    self.infoContentView.backgroundColor = [UIColor clearColor];
    [infoScrollView addSubview:self.infoContentView];
    infoScrollView.contentSize = self.infoContentView.frame.size;
    
    UILabel *ownerLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 15, self.frame.size.width - 30, 25)];
    ownerLabel.text = @"Owner: @quangmodmap";
    ownerLabel.textColor = [UIColor whiteColor];
    ownerLabel.font = [UIFont boldSystemFontOfSize:15];
    [self.infoContentView addSubview:ownerLabel];
    
    UILabel *dateLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 45, self.frame.size.width - 30, 25)];
    dateLabel.text = @"Created: 2026-05-12";
    dateLabel.textColor = [UIColor colorWithWhite:0.7 alpha:1.0];
    dateLabel.font = [UIFont systemFontOfSize:13];
    [self.infoContentView addSubview:dateLabel];
    
    UILabel *featuresTitle = [[UILabel alloc] initWithFrame:CGRectMake(15, 80, self.frame.size.width - 30, 25)];
    featuresTitle.text = @"Features:";
    featuresTitle.textColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    featuresTitle.font = [UIFont boldSystemFontOfSize:14];
    [self.infoContentView addSubview:featuresTitle];
    
    NSArray *features = @[
        @"- No Cooldown Skill 1 & 2 (default ON)",
        @"- No Duration 1 & 2 (custom value)",
        @"- Speed Hack (fixed x10)",
        @"- Aimbot with FOV filter",
        @"- Teleport to Low HP Enemy",
        @"- Screen-space FOV overlay"
    ];
    for (int i = 0; i < features.count; i++) {
        UILabel *featLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 108 + i * 22, self.frame.size.width - 40, 20)];
        featLabel.text = features[i];
        featLabel.textColor = [UIColor colorWithWhite:0.8 alpha:1.0];
        featLabel.font = [UIFont systemFontOfSize:12];
        [self.infoContentView addSubview:featLabel];
    }
    
    UILabel *descLabel = [[UILabel alloc] initWithFrame:CGRectMake(15, 225, self.frame.size.width - 30, 40)];
    descLabel.text = @"WR2 Mod Menu - Optimized for\nWar Robots 2 with screen-space targeting";
    descLabel.numberOfLines = 2;
    descLabel.textColor = [UIColor colorWithWhite:0.5 alpha:1.0];
    descLabel.font = [UIFont systemFontOfSize:11];
    [self.infoContentView addSubview:descLabel];
    
    UIButton *joinGroupBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    joinGroupBtn.frame = CGRectMake(15, 275, self.frame.size.width - 30, 40);
    joinGroupBtn.backgroundColor = [UIColor colorWithRed:0.0 green:0.7 blue:0.9 alpha:1.0];
    joinGroupBtn.layer.cornerRadius = 8;
    [joinGroupBtn setTitle:@"Join Group" forState:UIControlStateNormal];
    [joinGroupBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    joinGroupBtn.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [joinGroupBtn addTarget:self action:@selector(joinGroupTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.infoContentView addSubview:joinGroupBtn];
    
    self.selectedTab = 0;
}

- (void)setupPanGesture {
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(menuPanned:)];
    [self.dragHandle addGestureRecognizer:pan];
}

- (void)menuPanned:(UIPanGestureRecognizer *)gesture {
    CGPoint translation = [gesture translationInView:self.superview];
    
    if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint newCenter = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);
        
        CGFloat halfW = self.frame.size.width / 2;
        CGFloat halfH = self.frame.size.height / 2;
        CGFloat minX = halfW;
        CGFloat maxX = [UIScreen mainScreen].bounds.size.width - halfW;
        CGFloat minY = halfH;
        CGFloat maxY = [UIScreen mainScreen].bounds.size.height - halfH;
        
        newCenter.x = MAX(minX, MIN(maxX, newCenter.x));
        newCenter.y = MAX(minY, MIN(maxY, newCenter.y));
        
        self.center = newCenter;
        [gesture setTranslation:CGPointZero inView:self.superview];
    }
}

- (void)closeTapped:(UIButton *)sender {
    [[MenuMain sharedInstance] hideMenu];
}

- (void)tabChanged:(UISegmentedControl *)sender {
    self.selectedTab = sender.selectedSegmentIndex;

    UIScrollView *memoryScroll = (UIScrollView *)[self viewWithTag:100];
    UIScrollView *infoScroll = (UIScrollView *)[self viewWithTag:200];

    memoryScroll.hidden = YES;
    infoScroll.hidden = YES;

    if (self.selectedTab == 0) {
        memoryScroll.hidden = NO;
    } else {
        infoScroll.hidden = NO;
    }
}

- (void)fovChanged:(UISlider *)sender {
    FovRadius = sender.value;
    self.fovValueLabel.text = [NSString stringWithFormat:@"%.0f", sender.value];
    // Refresh FOV overlay
    UIView *fovOverlay = [self.window viewWithTag:999];
    if (fovOverlay) [fovOverlay setNeedsDisplay];
}

- (void)joinGroupTapped:(UIButton *)sender {
    NSURL *url = [NSURL URLWithString:nssoxorany("https://t.me/LDVQuang")];
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)noCDsk1Changed:(UISwitch *)sender {
    NoCDsk1 = sender.isOn;
    ToggleHookNoCDsk1(sender.isOn);
}

- (void)noCDsk2Changed:(UISwitch *)sender {
    NoCDsk2 = sender.isOn;
    ToggleHookNoCDsk2(sender.isOn);
}

- (void)noDuration1Changed:(UISwitch *)sender {
    NoDuration1Enabled = sender.isOn;
    ToggleHookNoDuration1(sender.isOn);
}

- (void)noDuration2Changed:(UISwitch *)sender {
    NoDuration2Enabled = sender.isOn;
    ToggleHookNoDuration2(sender.isOn);
}

- (void)enableSpeedChanged:(UISwitch *)sender {
    EnableSpeed = sender.isOn;
}

- (void)aimbotChanged:(UISwitch *)sender {
    EnableAimbot = sender.isOn;
}

- (void)teleportChanged:(UISwitch *)sender {
    EnableTeleport = sender.isOn;
}

- (void)doneEditing:(id)sender {
    [self endEditing:YES];
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    if (textField == self.noDuration1TextField) {
        NSString *trimmed = [textField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (trimmed.length > 0) {
            NoDurationValue1 = [trimmed floatValue];
        }
        textField.text = [NSString stringWithFormat:@"%.0f", NoDurationValue1];
    } else if (textField == self.noDuration2TextField) {
        NSString *trimmed = [textField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (trimmed.length > 0) {
            NoDurationValue2 = [trimmed floatValue];
        }
        textField.text = [NSString stringWithFormat:@"%.0f", NoDurationValue2];
    }
}

@end


__attribute__((constructor))
static void initialize() {
    dispatch_async(dispatch_get_main_queue(), ^{
        
        [MenuMain sharedInstance];

    });
}
