//
//  ZPProfileStore.h
//  ZalipayIOS
//
//  Локальные профили (первый запуск, как в APK: «Локальный профиль — это устройство»).
//

#import <Foundation/Foundation.h>

@interface ZPProfile : NSObject

@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *pin;   // может быть пустым
@property (nonatomic, assign) NSInteger createdAt;

@end

@interface ZPProfileStore : NSObject

+ (instancetype)sharedStore;

@property (nonatomic, strong, readonly) NSMutableArray *profiles; // ZPProfile
@property (nonatomic, assign) NSInteger currentIndex;

- (BOOL)hasProfiles;
- (ZPProfile *)currentProfile;
- (ZPProfile *)createProfileWithName:(NSString *)name pin:(NSString *)pin;
- (void)selectProfileAtIndex:(NSInteger)index;
- (void)save;

@end
