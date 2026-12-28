//
//  ZPOnboardingViewController.h
//  ZalipayIOS
//
//  Первый запуск (как в APK): «Войдите через Telegram для облачной синхронизации
//  или начните с локального профиля».
//

#import <UIKit/UIKit.h>

typedef void (^ZPOnboardingCompletion)(void);

@interface ZPOnboardingViewController : UIViewController

@property (nonatomic, copy) ZPOnboardingCompletion onFinished;
@property (nonatomic, assign) BOOL standalone; // открыт из «Профиль» (можно отменить)

@end
