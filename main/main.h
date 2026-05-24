#import <UIKit/UIKit.h>

@interface MenuMain : NSObject

+ (void)show;
+ (void)hide;
+ (BOOL)isVisible;
+ (instancetype)sharedInstance;

@end
