//
//  DCAppDelegate.m
//  Discord Classic
//

#import "DCAppDelegate.h"
#import "DCServerCommunicator.h"
#import "DCViewController.h"
#import "DCGuildListViewController.h"

@interface DCAppDelegate ()
@property (nonatomic) BOOL shouldReload;
@end

@implementation DCAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)launchOptions;

    UIColor *background = [UIColor colorWithRed:32.0/255.0 green:34.0/255.0 blue:37.0/255.0 alpha:1.0];
    [UINavigationBar.appearance setBackgroundImage:[UIImage imageNamed:@"TbarBG"] forBarMetrics:UIBarMetricsDefault];
    UINavigationBar.appearance.barStyle = UIBarStyleBlack;
    UINavigationBar.appearance.barTintColor = background;
    UINavigationBar.appearance.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
    UINavigationBar.appearance.translucent = NO;
    UINavigationBar.appearance.titleTextAttributes = @{
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.97 alpha:1.0],
        NSFontAttributeName: [UIFont boldSystemFontOfSize:17.0]
    };
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent animated:NO];

    NSURLCache *urlCache = [[NSURLCache alloc] initWithMemoryCapacity:1024 * 1024 * 8
                                                        diskCapacity:1024 * 1024 * 60
                                                            diskPath:nil];
    [NSURLCache setSharedURLCache:urlCache];

    DCGuildListViewController *guilds = [[DCGuildListViewController alloc] initWithStyle:UITableViewStylePlain];
    guilds.navigationItem.title = @"Servidores";
    DCViewController *navigation = [[DCViewController alloc] initWithRootViewController:guilds];
    navigation.navigationBar.barStyle = UIBarStyleBlack;
    navigation.navigationBar.barTintColor = background;
    navigation.navigationBar.tintColor = [UIColor colorWithRed:88.0/255.0 green:101.0/255.0 blue:242.0/255.0 alpha:1.0];
    navigation.navigationBar.translucent = NO;

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.backgroundColor = background;
    self.window.rootViewController = navigation;
    [self.window makeKeyAndVisible];

    if (DCServerCommunicator.sharedInstance.token.length > 0)
        [DCServerCommunicator.sharedInstance startCommunicator];

    return YES;
}

- (void)applicationWillResignActive:(UIApplication *)application {
    (void)application;
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    (void)application;
    self.shouldReload = DCServerCommunicator.sharedInstance.didAuthenticate;
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    (void)application;
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    (void)application;
    if (self.shouldReload)
        [DCServerCommunicator.sharedInstance sendResume];
}

- (void)applicationWillTerminate:(UIApplication *)application {
    (void)application;
}

@end
