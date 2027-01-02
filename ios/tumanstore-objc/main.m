#import "TSApp.h"

@interface TSAppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation TSAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    TSStoreViewController *root = [[TSStoreViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:root];
    [nav setNavigationBarHidden:YES animated:NO];
    nav.view.backgroundColor = TSThemeBg();

    UIWindow *window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    window.backgroundColor = TSThemeBg();
    window.rootViewController = nav;
    self.window = window;
    [window makeKeyAndVisible];
    return YES;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([TSAppDelegate class]));
    }
}
