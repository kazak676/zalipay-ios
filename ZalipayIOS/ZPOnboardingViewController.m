//
//  ZPOnboardingViewController.m
//  ZalipayIOS
//

#import "ZPOnboardingViewController.h"
#import "ZPColors.h"
#import "ZPProfileStore.h"

@interface ZPOnboardingViewController () <UITextFieldDelegate>
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIButton *localButton;
@property (nonatomic, strong) UIButton *tgButton;
@property (nonatomic, strong) UILabel *hintLabel;

// форма создания локального профиля
@property (nonatomic, strong) UIView *formView;
@property (nonatomic, strong) UILabel *formTitle;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UITextField *pinField;
@property (nonatomic, strong) UIButton *createButton;
@property (nonatomic, strong) UIButton *cancelButton;

@property (nonatomic, assign) BOOL showForm;
@end

@implementation ZPOnboardingViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = ZPColorBackground();
    self.title = @"Залипай";

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scroll.backgroundColor = [UIColor clearColor];
    self.scroll.alwaysBounceVertical = YES;
    [self.view addSubview:self.scroll];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.titleLabel.text = @"Залипай";
    self.titleLabel.font = [UIFont boldSystemFontOfSize:34.0];
    self.titleLabel.textColor = ZPColorText();
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.scroll addSubview:self.titleLabel];

    self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.subtitleLabel.text = @"Войдите через Telegram для облачной синхронизации\nили начните с локального профиля";
    self.subtitleLabel.numberOfLines = 0;
    self.subtitleLabel.textAlignment = NSTextAlignmentCenter;
    self.subtitleLabel.font = [UIFont systemFontOfSize:15.0];
    self.subtitleLabel.textColor = ZPColorTextSecondary();
    [self.scroll addSubview:self.subtitleLabel];

    self.localButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.localButton setTitle:@"Начать с локального профиля" forState:UIControlStateNormal];
    [self.localButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.localButton.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    self.localButton.backgroundColor = ZPColorAccent();
    self.localButton.layer.cornerRadius = 8.0;
    [self.localButton addTarget:self action:@selector(localTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.scroll addSubview:self.localButton];

    self.tgButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.tgButton setTitle:@"Войти через Telegram" forState:UIControlStateNormal];
    [self.tgButton setTitleColor:ZPColorText() forState:UIControlStateNormal];
    self.tgButton.titleLabel.font = [UIFont systemFontOfSize:16.0];
    self.tgButton.backgroundColor = ZPColorSurface();
    self.tgButton.layer.cornerRadius = 8.0;
    self.tgButton.layer.borderWidth = 1.0;
    self.tgButton.layer.borderColor = ZPColorSeparator().CGColor;
    [self.tgButton addTarget:self action:@selector(tgTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.scroll addSubview:self.tgButton];

    self.hintLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.hintLabel.text = @"Локальный профиль — это устройство.\nИстория, избранное и прогресс хранятся только здесь.";
    self.hintLabel.numberOfLines = 0;
    self.hintLabel.textAlignment = NSTextAlignmentCenter;
    self.hintLabel.font = [UIFont systemFontOfSize:12.0];
    self.hintLabel.textColor = ZPColorTextSecondary();
    [self.scroll addSubview:self.hintLabel];

    [self buildForm];
    [self updateFormVisibility];
}

- (void)buildForm {
    self.formView = [[UIView alloc] initWithFrame:CGRectZero];
    self.formView.backgroundColor = [UIColor clearColor];
    [self.scroll addSubview:self.formView];

    self.formTitle = [[UILabel alloc] initWithFrame:CGRectZero];
    self.formTitle.text = @"Новый профиль";
    self.formTitle.font = [UIFont boldSystemFontOfSize:20.0];
    self.formTitle.textColor = ZPColorText();
    [self.formView addSubview:self.formTitle];

    self.nameField = [[UITextField alloc] initWithFrame:CGRectZero];
    self.nameField.placeholder = @"Имя профиля";
    self.nameField.textColor = ZPColorText();
    self.nameField.backgroundColor = ZPColorCard();
    self.nameField.layer.cornerRadius = 6.0;
    self.nameField.returnKeyType = UIReturnKeyNext;
    self.nameField.delegate = self;
    self.nameField.autocapitalizationType = UITextAutocapitalizationTypeWords;
    [self pad:self.nameField];
    [self.formView addSubview:self.nameField];

    self.pinField = [[UITextField alloc] initWithFrame:CGRectZero];
    self.pinField.placeholder = @"4-значный PIN-код (опционально)";
    self.pinField.textColor = ZPColorText();
    self.pinField.backgroundColor = ZPColorCard();
    self.pinField.layer.cornerRadius = 6.0;
    self.pinField.keyboardType = UIKeyboardTypeNumberPad;
    self.pinField.delegate = self;
    [self pad:self.pinField];
    [self.formView addSubview:self.pinField];

    self.createButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.createButton setTitle:@"Создать" forState:UIControlStateNormal];
    [self.createButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.createButton.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    self.createButton.backgroundColor = ZPColorAccent();
    self.createButton.layer.cornerRadius = 8.0;
    [self.createButton addTarget:self action:@selector(createTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.formView addSubview:self.createButton];

    self.cancelButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.cancelButton setTitle:@"Назад" forState:UIControlStateNormal];
    [self.cancelButton setTitleColor:ZPColorTextSecondary() forState:UIControlStateNormal];
    self.cancelButton.titleLabel.font = [UIFont systemFontOfSize:15.0];
    [self.cancelButton addTarget:self action:@selector(cancelTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.formView addSubview:self.cancelButton];
}

- (UIView *)padView {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 44)];
    return v;
}

- (void)pad:(UITextField *)tf {
    tf.leftView = [self padView];
    tf.leftViewMode = UITextFieldViewModeAlways;
}

- (void)updateFormVisibility {
    self.formView.hidden = !self.showForm;
    self.localButton.hidden = self.showForm;
    self.tgButton.hidden = self.showForm;
    self.hintLabel.hidden = self.showForm;
    self.subtitleLabel.hidden = self.showForm;
    [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.scroll.frame = self.view.bounds;

    CGFloat pad = 24.0;
    CGFloat y = 60.0;

    self.titleLabel.frame = CGRectMake(pad, y, w - pad * 2, 42.0);
    y += 52.0;
    self.subtitleLabel.frame = CGRectMake(pad, y, w - pad * 2, 44.0);
    y += 60.0;

    self.localButton.frame = CGRectMake(pad, y, w - pad * 2, 48.0);
    y += 58.0;
    self.tgButton.frame = CGRectMake(pad, y, w - pad * 2, 44.0);
    y += 60.0;
    self.hintLabel.frame = CGRectMake(pad, y, w - pad * 2, 34.0);

    // форма
    y = 40.0;
    self.formTitle.frame = CGRectMake(pad, y, w - pad * 2, 28.0);
    y += 38.0;
    self.nameField.frame = CGRectMake(pad, y, w - pad * 2, 44.0);
    y += 54.0;
    self.pinField.frame = CGRectMake(pad, y, w - pad * 2, 44.0);
    y += 60.0;
    self.createButton.frame = CGRectMake(pad, y, w - pad * 2, 48.0);
    y += 56.0;
    self.cancelButton.frame = CGRectMake(pad, y, w - pad * 2, 30.0);
    y += 40.0;

    self.formView.frame = CGRectMake(0, 0, w, y);
    self.scroll.contentSize = CGSizeMake(w, MAX(h + 1.0, y + 20.0));
}

#pragma mark - Actions

- (void)localTapped {
    self.showForm = YES;
    [self updateFormVisibility];
    [self.view setNeedsLayout];
    [self.nameField becomeFirstResponder];
}

- (void)tgTapped {
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Telegram"
                                                    message:@"Вход через Telegram: Настройки → Синхронизация.\nВ этой сборке доступен локальный профиль."
                                                   delegate:nil
                                          cancelButtonTitle:@"OK"
                                          otherButtonTitles:nil];
    [alert show];
}

- (void)cancelTapped {
    self.showForm = NO;
    [self.view endEditing:YES];
    [self updateFormVisibility];
    [self.view setNeedsLayout];
    if (self.standalone) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)createTapped {
    NSString *name = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *pin = [self.pinField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (pin.length > 0 && pin.length != 4) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"PIN"
                                                        message:@"PIN-код должен состоять из 4 цифр или быть пустым."
                                                       delegate:nil
                                              cancelButtonTitle:@"OK"
                                              otherButtonTitles:nil];
        [alert show];
        return;
    }
    if (name.length == 0) name = @"Профиль";

    [[ZPProfileStore sharedStore] createProfileWithName:name pin:pin];
    [self.view endEditing:YES];

    if (self.standalone) {
        [self dismissViewControllerAnimated:YES completion:nil];
    } else if (self.onFinished) {
        self.onFinished();
    }
}

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.nameField) {
        [self.pinField becomeFirstResponder];
    } else {
        [textField resignFirstResponder];
    }
    return YES;
}

@end
