//
//  ZPProfileStore.m
//  ZalipayIOS
//

#import "ZPProfileStore.h"

static NSString * const ZPProfilesKey = @"zp_profiles_v1";
static NSString * const ZPCurrentProfileKey = @"zp_current_profile_v1";

@implementation ZPProfile

@end

@interface ZPProfileStore ()
@property (nonatomic, strong, readwrite) NSMutableArray *profiles;
@end

@implementation ZPProfileStore

+ (instancetype)sharedStore {
    static ZPProfileStore *store = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[ZPProfileStore alloc] init];
    });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _profiles = [NSMutableArray array];
        [self load];
    }
    return self;
}

- (void)load {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSArray *raw = [d arrayForKey:ZPProfilesKey];
    [self.profiles removeAllObjects];
    for (NSDictionary *item in raw) {
        if (![item isKindOfClass:[NSDictionary class]]) continue;
        ZPProfile *p = [[ZPProfile alloc] init];
        p.name = [item[@"name"] isKindOfClass:[NSString class]] ? item[@"name"] : @"Профиль";
        p.pin = [item[@"pin"] isKindOfClass:[NSString class]] ? item[@"pin"] : @"";
        p.createdAt = [item[@"createdAt"] integerValue];
        [self.profiles addObject:p];
    }
    NSInteger idx = [d integerForKey:ZPCurrentProfileKey];
    if (idx < 0 || idx >= (NSInteger)self.profiles.count) idx = 0;
    self.currentIndex = idx;
}

- (void)save {
    NSMutableArray *raw = [NSMutableArray array];
    for (ZPProfile *p in self.profiles) {
        [raw addObject:@{
            @"name": p.name ?: @"Профиль",
            @"pin": p.pin ?: @"",
            @"createdAt": @(p.createdAt)
        }];
    }
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setObject:raw forKey:ZPProfilesKey];
    [d setInteger:self.currentIndex forKey:ZPCurrentProfileKey];
    [d synchronize];
}

- (BOOL)hasProfiles {
    return self.profiles.count > 0;
}

- (ZPProfile *)currentProfile {
    if (self.profiles.count == 0) return nil;
    if (self.currentIndex < 0 || self.currentIndex >= (NSInteger)self.profiles.count) self.currentIndex = 0;
    return self.profiles[self.currentIndex];
}

- (ZPProfile *)createProfileWithName:(NSString *)name pin:(NSString *)pin {
    ZPProfile *p = [[ZPProfile alloc] init];
    p.name = (name.length > 0) ? name : @"Профиль";
    p.pin = pin ?: @"";
    p.createdAt = (NSInteger)[[NSDate date] timeIntervalSince1970];
    [self.profiles addObject:p];
    self.currentIndex = (NSInteger)self.profiles.count - 1;
    [self save];
    return p;
}

- (void)selectProfileAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.profiles.count) return;
    self.currentIndex = index;
    [self save];
}

@end
