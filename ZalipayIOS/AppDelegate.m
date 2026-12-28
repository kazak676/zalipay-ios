//
//  AppDelegate.m
//  ZalipayIOS
//

#import "AppDelegate.h"
#import "ZPColors.h"
#import "ZPHomeViewController.h"
#import "ZPCatalogViewController.h"
#import "ZPSearchViewController.h"
#import "ZPFavoritesViewController.h"
#import "ZPProfileViewController.h"
#import "ZPProfileStore.h"
#import "ZPOnboardingViewController.h"
#import <math.h>

@implementation AppDelegate

- (UIImage *)tabImageWithName:(NSString *)name {
    // Simple placeholder 30x30 template image with a letter/symbol
    CGSize size = CGSizeMake(30, 30);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    [[UIColor whiteColor] setFill];

    if ([name isEqualToString:@"home"]) {
        // house
        UIBezierPath *p = [UIBezierPath bezierPath];
        [p moveToPoint:CGPointMake(15, 5)];
        [p addLineToPoint:CGPointMake(26, 14)];
        [p addLineToPoint:CGPointMake(23, 14)];
        [p addLineToPoint:CGPointMake(23, 25)];
        [p addLineToPoint:CGPointMake(17, 25)];
        [p addLineToPoint:CGPointMake(17, 19)];
        [p addLineToPoint:CGPointMake(13, 19)];
        [p addLineToPoint:CGPointMake(13, 25)];
        [p addLineToPoint:CGPointMake(7, 25)];
        [p addLineToPoint:CGPointMake(7, 14)];
        [p addLineToPoint:CGPointMake(4, 14)];
        [p closePath];
        [p fill];
    } else if ([name isEqualToString:@"catalog"]) {
        // grid
        for (int r = 0; r < 2; r++) {
            for (int c = 0; c < 2; c++) {
                UIBezierPath *rect = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(5 + c*11, 5 + r*11, 9, 9) cornerRadius:2];
                [rect fill];
            }
        }
    } else if ([name isEqualToString:@"search"]) {
        // magnifier
        UIBezierPath *circle = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(6, 5, 14, 14)];
        circle.lineWidth = 2.0;
        [circle stroke];
        CGContextSetLineWidth(ctx, 2.0);
        CGContextMoveToPoint(ctx, 18.5, 17.5);
        CGContextAddLineToPoint(ctx, 25, 24);
        CGContextStrokePath(ctx);
    } else if ([name isEqualToString:@"fav"]) {
        // star
        UIBezierPath *star = [UIBezierPath bezierPath];
        CGPoint center = CGPointMake(15, 15);
        CGFloat outer = 11.0;
        CGFloat inner = 4.5;
        for (int i = 0; i < 10; i++) {
            CGFloat angle = -M_PI_2 + i * M_PI / 5.0;
            CGFloat r = (i % 2 == 0) ? outer : inner;
            CGPoint pt = CGPointMake(center.x + r * cos(angle), center.y + r * sin(angle));
            if (i == 0) [star moveToPoint:pt]; else [star addLineToPoint:pt];
        }
        [star closePath];
        [star fill];
    } else if ([name isEqualToString:@"profile"]) {
        // person
        UIBezierPath *head = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(10, 4, 10, 10)];
        [head fill];
        UIBezierPath *body = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(6, 16, 18, 10) cornerRadius:5];
        [body fill];
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

- (UINavigationController *)wrap:(UIViewController *)vc {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.navigationBar.barTintColor = ZPColorBackground();
    nav.navigationBar.tintColor = ZPColorAccent();
    nav.navigationBar.titleTextAttributes = @{
        NSForegroundColorAttributeName: ZPColorText(),
        NSFontAttributeName: [UIFont boldSystemFontOfSize:18.0]
    };
    // iOS 7/8: barStyle affects status bar
    nav.navigationBar.barStyle = UIBarStyleBlack;
    nav.navigationBar.translucent = NO;
    return nav;
}

- (void)showMainInterface {
    ZPHomeViewController *home = [[ZPHomeViewController alloc] init];
    ZPCatalogViewController *catalog = [[ZPCatalogViewController alloc] init];
    ZPSearchViewController *search = [[ZPSearchViewController alloc] init];
    ZPFavoritesViewController *fav = [[ZPFavoritesViewController alloc] init];
    ZPProfileViewController *profile = [[ZPProfileViewController alloc] init];

    UINavigationController *homeNav = [self wrap:home];
    UINavigationController *catalogNav = [self wrap:catalog];
    UINavigationController *searchNav = [self wrap:search];
    UINavigationController *favNav = [self wrap:fav];
    UINavigationController *profileNav = [self wrap:profile];

    homeNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Главная" image:[self tabImageWithName:@"home"] tag:0];
    catalogNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Каталог" image:[self tabImageWithName:@"catalog"] tag:1];
    searchNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Поиск" image:[self tabImageWithName:@"search"] tag:2];
    favNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Избранное" image:[self tabImageWithName:@"fav"] tag:3];
    profileNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Профиль" image:[self tabImageWithName:@"profile"] tag:4];

    UITabBarController *tabs = [[UITabBarController alloc] init];
    tabs.viewControllers = @[homeNav, catalogNav, searchNav, favNav, profileNav];
    tabs.tabBar.barTintColor = [UIColor colorWithRed:12.0/255.0 green:2.0/255.0 blue:24.0/255.0 alpha:1.0];
    tabs.tabBar.tintColor = ZPColorAccent();
    tabs.tabBar.translucent = NO;
    tabs.tabBar.barStyle = UIBarStyleBlack;

    // iOS 8 tab bar item text color
    [[UITabBarItem appearance] setTitleTextAttributes:@{NSForegroundColorAttributeName: ZPColorTextSecondary()} forState:UIControlStateNormal];
    [[UITabBarItem appearance] setTitleTextAttributes:@{NSForegroundColorAttributeName: ZPColorAccent()} forState:UIControlStateSelected];

    self.window.rootViewController = tabs;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.window.backgroundColor = ZPColorBackground();

    if (![[ZPProfileStore sharedStore] hasProfiles]) {
        // Первый запуск — как в APK: локальный профиль или Telegram.
        ZPOnboardingViewController *onb = [[ZPOnboardingViewController alloc] init];
        __weak typeof(self) weakSelf = self;
        onb.onFinished = ^{ [weakSelf showMainInterface]; };
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:onb];
        nav.navigationBar.barTintColor = ZPColorBackground();
        nav.navigationBar.tintColor = ZPColorAccent();
        nav.navigationBar.titleTextAttributes = @{NSForegroundColorAttributeName: ZPColorText()};
        nav.navigationBar.barStyle = UIBarStyleBlack;
        nav.navigationBar.translucent = NO;
        self.window.rootViewController = nav;
    } else {
        [self showMainInterface];
    }

    [self.window makeKeyAndVisible];
    application.statusBarStyle = UIStatusBarStyleLightContent;
    return YES;
}

@end
