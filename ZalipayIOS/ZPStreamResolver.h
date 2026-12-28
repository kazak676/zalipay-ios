//
//  ZPStreamResolver.h
//  ZalipayIOS
//
//  Источники видео как в APK: Collaps (api.bhcesh.me / apicollaps.cc) →
//  iframe_url → HLS (master.m3u8).
//

#import <Foundation/Foundation.h>
#import "ZPCatalogItem.h"

@interface ZPStream : NSObject
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, copy) NSString *provider;
@property (nonatomic, copy) NSString *quality;
@end

typedef void (^ZPStreamCompletion)(NSArray *streams, NSError *error);

@interface ZPStreamResolver : NSObject

+ (instancetype)sharedResolver;

- (void)resolveStreamsForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

@end
