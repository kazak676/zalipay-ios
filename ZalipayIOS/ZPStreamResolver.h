//
//  ZPStreamResolver.h
//  ZalipayIOS
//
//  Источники видео как в APK: Collaps (api.bhcesh.me / apicollaps.cc) →
//  iframe_url → HLS (master.m3u8); CDNVideoHub — листинг озвучек/серий.
//

#import <Foundation/Foundation.h>
#import "ZPCatalogItem.h"

@interface ZPStream : NSObject
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, copy) NSString *provider;
@property (nonatomic, copy) NSString *quality;
@property (nonatomic, copy) NSString *title;      // озвучка / серия (для VideoHUB)
@property (nonatomic, copy) NSString *externalID; // cvhId и т.п.
@end

typedef void (^ZPStreamCompletion)(NSArray *streams, NSError *error);

@interface ZPStreamResolver : NSObject

+ (instancetype)sharedResolver;

// Collaps → HLS (и, если пусто, CDNVideoHub-листинг).
- (void)resolveStreamsForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

// Только Collaps.
- (void)resolveCollapsForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

// Только CDNVideoHub (листинг: озвучки/серии, cvhId).
- (void)listCDNVideoHubForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

- (void)listHDVBForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

- (void)listVibixForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

- (void)listVeoVeoForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion;

@end
