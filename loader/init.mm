#import "init.h"

@implementation MenuLoad

+ (instancetype)share
{
    static MenuLoad *menu = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        menu = [[MenuLoad alloc] init];
    });
    return menu;
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        // Paid/key check can be added here if needed
    }
    return self;
}

@end
