//
//  ZPStreamResolver.m
//  ZalipayIOS
//

#import "ZPStreamResolver.h"
#import "ZPAPIClient.h"

@implementation ZPStream
@end

@interface ZPStreamResolver ()
@property (nonatomic, strong) NSURLSession *session;
@end


// Vibix: gq8.a — «p» из /api/v1/embed/* : reverse → base64 → XOR.
static NSString *zp_decodeVibixP(NSString *p) {
    if (p.length == 0) return nil;
    NSMutableString *rev = [NSMutableString stringWithCapacity:p.length];
    for (NSInteger i = (NSInteger)p.length - 1; i >= 0; i--) {
        [rev appendFormat:@"%C", [p characterAtIndex:(NSUInteger)i]];
    }
    NSUInteger pad = (4 - (rev.length % 4)) % 4;
    for (NSUInteger i = 0; i < pad; i++) [rev appendString:@"="];
    NSData *b = [[NSData alloc] initWithBase64EncodedString:rev options:0];
    if (b.length == 0) return nil;
    const char *key = "RySdvcyu5iTUxn97vn4HwoniwgxaCynA";
    NSUInteger klen = strlen(key);
    NSMutableData *out = [NSMutableData dataWithLength:b.length];
    const uint8_t *in = b.bytes;
    uint8_t *dst = out.mutableBytes;
    for (NSUInteger i = 0; i < b.length; i++) dst[i] = in[i] ^ (uint8_t)key[i % klen];
    return [[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding];
}

@implementation ZPStreamResolver

+ (instancetype)sharedResolver {
    static ZPStreamResolver *r = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        r = [[ZPStreamResolver alloc] init];
    });
    return r;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 20.0;
        self.session = [NSURLSession sessionWithConfiguration:cfg];
    }
    return self;
}

#pragma mark - networking

- (void)getData:(NSString *)urlStr headers:(NSDictionary *)headers completion:(void (^)(NSData *data, NSError *error))completion {
    NSURL *url = [NSURL URLWithString:urlStr];
    if (!url) {
        if (completion) completion(nil, [NSError errorWithDomain:@"ZPStream" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"bad url"}]);
        return;
    }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setValue:@"Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Mobile Safari/537.36" forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    for (NSString *k in headers) [req setValue:headers[k] forHTTPHeaderField:k];

    [[self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) { if (completion) completion(nil, error); return; }
        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        if ([http isKindOfClass:[NSHTTPURLResponse class]] && http.statusCode >= 400) {
            NSError *e = [NSError errorWithDomain:@"ZPStream" code:http.statusCode userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"HTTP %ld", (long)http.statusCode]}];
            if (completion) completion(nil, e);
            return;
        }
        if (completion) completion(data, nil);
    }] resume];
}

#pragma mark - resolve

- (void)resolveStreamsForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion {
    [self resolveCollapsForItem:item completion:^(NSArray *streams, NSError *error) {
        if (streams.count > 0) {
            if (completion) completion(streams, nil);
            return;
        }
        [self listCDNVideoHubForItem:item completion:^(NSArray *hub, NSError *hubError) {
            if (hub.count > 0) {
                if (completion) completion(hub, nil);
                return;
            }
            [self listHDVBForItem:item completion:^(NSArray *hdvb, NSError *hdvbError) {
                if (hdvb.count > 0) {
                    if (completion) completion(hdvb, nil);
                    return;
                }
                [self listVeoVeoForItem:item completion:^(NSArray *veo, NSError *veoError) {
                    if (veo.count > 0) {
                        if (completion) completion(veo, nil);
                    } else {
                        if (completion) completion(streams ?: @[], veoError ?: hdvbError ?: hubError ?: error);
                    }
                }];
            }];
        }];
    }];
}

- (void)resolveCollapsForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion {
    NSArray *hosts = @[
        @[@"https://api.bhcesh.me", @"4c250f7ac0a8c8a658c789186b9a58a5"],
        @[@"https://apicollaps.cc", @"0763bbaae9b9aab3bdd731c918773bd2"]
    ];
    [self tryHostAtIndex:0 hosts:hosts item:item lastError:nil completion:completion];
}

#pragma mark - CDNVideoHub (листинг озвучек/серий)

- (void)listCDNVideoHubForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion {
    if (!item.kpId || [item.kpId integerValue] <= 0) {
        if (completion) {
            completion(@[], [NSError errorWithDomain:@"ZPStream" code:-30 userInfo:@{NSLocalizedDescriptionKey: @"VideoHUB: нужен kinopoisk_id"}]);
        }
        return;
    }
    NSString *urlStr = [NSString stringWithFormat:@"https://plapi.cdnvideohub.com/api/v1/player/sv/playlist?pub=12&aggr=kp&id=%ld", (long)[item.kpId integerValue]];
    __weak typeof(self) weakSelf = self;
    [self getData:urlStr headers:@{@"Referer": @"http://lostfilm5.org"} completion:^(NSData *data, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (error || !data) {
            if (completion) completion(@[], error ?: [NSError errorWithDomain:@"ZPStream" code:-31 userInfo:@{NSLocalizedDescriptionKey: @"VideoHUB: нет ответа"}]);
            return;
        }
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        NSArray *items = [json isKindOfClass:[NSDictionary class]] ? json[@"items"] : nil;
        if (![items isKindOfClass:[NSArray class]] || items.count == 0) {
            if (completion) completion(@[], nil);
            return;
        }
        NSMutableArray *streams = [NSMutableArray array];
        for (NSDictionary *it in items) {
            if (![it isKindOfClass:[NSDictionary class]]) continue;
            NSString *cvh = it[@"cvhId"];
            if (![cvh isKindOfClass:[NSString class]] || cvh.length == 0) continue;

            ZPStream *s = [[ZPStream alloc] init];
            s.externalID = cvh;
            s.provider = @"VideoHUB";
            s.urlString = [NSString stringWithFormat:@"https://plapi.cdnvideohub.com/api/v1/player/sv/video/%@", cvh];

            NSString *voice = it[@"voiceStudio"];
            NSString *vtype = it[@"voiceType"];
            NSString *name = it[@"name"];
            NSNumber *season = it[@"season"];
            NSNumber *episode = it[@"episode"];
            NSMutableString *t = [NSMutableString string];
            if ([voice isKindOfClass:[NSString class]] && voice.length) [t appendString:voice];
            if ([vtype isKindOfClass:[NSString class]] && vtype.length) {
                if (t.length) [t appendString:@" · "];
                [t appendString:vtype];
            }
            if ([name isKindOfClass:[NSString class]] && name.length) {
                if (t.length) [t appendString:@" · "];
                [t appendString:name];
            }
            if ([season isKindOfClass:[NSNumber class]] && [episode isKindOfClass:[NSNumber class]]) {
                if (t.length) [t appendString:@" · "];
                [t appendFormat:@"S%@E%@", season, episode];
            }
            s.title = t;
            s.quality = [vtype isKindOfClass:[NSString class]] ? vtype : @"";
            ([streams addObject:s]);
        }
        if (completion) completion(streams, nil);
    }];
}

- (void)tryHostAtIndex:(NSUInteger)idx hosts:(NSArray *)hosts item:(ZPCatalogItem *)item
             lastError:(NSError *)lastError completion:(ZPStreamCompletion)completion {
    if (idx >= hosts.count) {
        if (completion) completion(@[], lastError);
        return;
    }
    NSArray *pair = hosts[idx];
    NSString *host = pair[0];
    NSString *token = pair[1];

    NSString *query = nil;
    if (item.kpId && [item.kpId integerValue] > 0) {
        query = [NSString stringWithFormat:@"kinopoisk_id=%ld", (long)[item.kpId integerValue]];
    } else if (item.imdbId.length > 0) {
        NSString *digits = [item.imdbId stringByReplacingOccurrencesOfString:@"tt" withString:@""];
        query = [NSString stringWithFormat:@"imdb_id=%@", digits];
    } else if (item.tmdbId && [item.tmdbId integerValue] > 0) {
        query = [NSString stringWithFormat:@"tmdb_id=%ld", (long)[item.tmdbId integerValue]];
    }
    if (!query) {
        if (completion) completion(@[], [NSError errorWithDomain:@"ZPStream" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"Нет идентификатора для поиска источника"}]);
        return;
    }

    NSString *urlStr = [NSString stringWithFormat:@"%@/list?token=%@&%@", host, token, query];
    __weak typeof(self) weakSelf = self;
    [self getData:urlStr headers:@{@"Referer": [host stringByAppendingString:@"/"]} completion:^(NSData *data, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (error || !data) { [strongSelf tryHostAtIndex:idx + 1 hosts:hosts item:item lastError:error completion:completion]; return; }

        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        NSArray *results = [json isKindOfClass:[NSDictionary class]] ? json[@"results"] : nil;
        NSDictionary *first = [results isKindOfClass:[NSArray class]] && results.count > 0 ? results[0] : nil;
        if (![first isKindOfClass:[NSDictionary class]]) {
            [strongSelf tryHostAtIndex:idx + 1 hosts:hosts item:item lastError:nil completion:completion];
            return;
        }

        NSString *iframe = first[@"iframe_url"];
        if (iframe.length == 0 && [first[@"seasons"] isKindOfClass:[NSArray class]] && [first[@"seasons"] count] > 0) {
            NSDictionary *s0 = first[@"seasons"][0];
            if ([s0 isKindOfClass:[NSDictionary class]]) {
                NSArray *eps = s0[@"episodes"];
                if ([eps isKindOfClass:[NSArray class]] && eps.count > 0){
                    NSDictionary *e0 = eps[0];
                    if ([e0 isKindOfClass:[NSDictionary class]]) iframe = e0[@"iframe_url"];
                }
                if (iframe.length == 0) iframe = s0[@"iframe_url"];
            }
        }
        if (iframe.length == 0) {
            [strongSelf tryHostAtIndex:idx + 1 hosts:hosts item:item lastError:nil completion:completion];
            return;
        }

        [strongSelf fetchStreamsFromIframe:iframe referer:host quality:(first[@"quality"] ?: @"") item:item hosts:hosts idx:idx completion:completion];
    }];
}

- (void)fetchStreamsFromIframe:(NSString *)iframe referer:(NSString *)referer quality:(NSString *)quality
                          item:(ZPCatalogItem *)item hosts:(NSArray *)hosts idx:(NSUInteger)idx
                    completion:(ZPStreamCompletion)completion {
    __weak typeof(self) weakSelf = self;
    [self getData:iframe headers:@{@"Referer": [referer stringByAppendingString:@"/"]} completion:^(NSData *data, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (error || !data) { [strongSelf tryHostAtIndex:idx + 1 hosts:hosts item:item lastError:error completion:completion]; return; }

        NSString *html = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (!html) html = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
        NSMutableArray *streams = [NSMutableArray array];
        if (html.length > 0) {
            NSError *reError = nil;
            NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"https?://[^\"'\\s<>]+?master\\.m3u8[^\"'\\s<>]*" options:0 error:&reError];
            NSArray *matches = [re matchesInString:html options:0 range:NSMakeRange(0, html.length)];
            NSMutableSet *seen = [NSMutableSet set];
            for (NSTextCheckingResult *m in matches) {
                NSString *u = [html substringWithRange:m.range];
                if ([seen containsObject:u]) continue;
                [seen addObject:u];
                ZPStream *s = [[ZPStream alloc] init];
                s.urlString = u;
                s.provider = @"Collaps";
                s.quality = quality.length > 0 ? quality : @"";
                [streams addObject:s];
            }
        }

        if (streams.count > 0) {
            if (completion) completion(streams, nil);
        } else {
            [strongSelf tryHostAtIndex:idx + 1 hosts:hosts item:item lastError:nil completion:completion];
        }
    }];
}


#pragma mark - HDVB (apivb.com)

- (void)listHDVBForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion {
    if (!item.kpId || [item.kpId integerValue] <= 0) {
        if (completion) completion(@[], [NSError errorWithDomain:@"ZPStream" code:-40 userInfo:@{NSLocalizedDescriptionKey: @"HDVB: нужен kinopoisk_id"}]);
        return;
    }
    NSString *urlStr = [NSString stringWithFormat:@"https://apivb.com/api/videos.json?token=5e2fe4c70bafd9a7414c4f170ee1b192&id_kp=%ld",
                        (long)[item.kpId integerValue]];
    __weak typeof(self) weakSelf = self;
    [self getData:urlStr headers:@{@"Referer": @"https://apivb.com/"} completion:^(NSData *data, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        if (error || !data) {
            if (completion) completion(@[], error ?: [NSError errorWithDomain:@"ZPStream" code:-41 userInfo:@{NSLocalizedDescriptionKey: @"HDVB: нет ответа"}]);
            return;
        }
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![json isKindOfClass:[NSArray class]] || [(NSArray *)json count] == 0) {
            if (completion) completion(@[], nil);
            return;
        }
        NSMutableArray *streams = [NSMutableArray array];
        for (NSDictionary *it in (NSArray *)json) {
            if (![it isKindOfClass:[NSDictionary class]]) continue;
            NSString *iframe = it[@"iframe_url"];
            if (![iframe isKindOfClass:[NSString class]] || iframe.length == 0) continue;

            ZPStream *s = [[ZPStream alloc] init];
            s.provider = @"HDVB";
            s.urlString = iframe;
            NSString *tr = it[@"translator"];
            NSString *q = it[@"quality"];
            NSMutableString *t = [NSMutableString string];
            if ([tr isKindOfClass:[NSString class]] && tr.length) [t appendString:tr];
            if ([q isKindOfClass:[NSString class]] && q.length) {
                if (t.length) [t appendString:@" · "];
                [t appendString:q];
            }
            s.title = t;
            s.quality = [q isKindOfClass:[NSString class]] ? q : @"";
            [streams addObject:s];
        }
        if (completion) completion(streams, nil);
    }];
}


#pragma mark - Vibix

- (void)listVibixForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion {
    NSString *dataType = nil;
    NSString *dataId = nil;
    if (item.kpId && [item.kpId integerValue] > 0) {
        dataType = @"kp";
        dataId = [NSString stringWithFormat:@"%ld", (long)[item.kpId integerValue]];
    } else if (item.imdbId.length > 0) {
        dataType = @"imdb";
        dataId = [item.imdbId stringByReplacingOccurrencesOfString:@"tt" withString:@""];
    }
    if (!dataType) {
        if (completion) completion(@[], [NSError errorWithDomain:@"ZPStream" code:-50 userInfo:@{NSLocalizedDescriptionKey: @"Vibix: нужен kinopoisk_id/imdb_id"}]);
        return;
    }
    NSString *urlStr = [NSString stringWithFormat:@"https://vibix.org/api/v1/publisher/videos/%@/%@", dataType, dataId];
    NSURL *url = [NSURL URLWithString:urlStr];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setValue:@"Bearer 33784|LGG8Ja2QYj2Ng2JopyxJ8OoMtDxmzCfolSMseXsz8ab364c5" forHTTPHeaderField:@"Authorization"];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [req setValue:@"Mozilla/5.0" forHTTPHeaderField:@"User-Agent"];
    [req setValue:@"https://vibix.org/" forHTTPHeaderField:@"Referer"];

    __weak typeof(self) weakSelf = self;
    [[self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        if (error || ([http isKindOfClass:[NSHTTPURLResponse class]] && http.statusCode >= 400) || !data) {
            if (completion) completion(@[], error ?: [NSError errorWithDomain:@"ZPStream" code:-51 userInfo:@{NSLocalizedDescriptionKey: @"Vibix: нет ответа"}]);
            return;
        }
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![json isKindOfClass:[NSDictionary class]]) {
            if (completion) completion(@[], nil);
            return;
        }
        NSDictionary *d = (NSDictionary *)json;
        NSString *pub = d[@"publisher-id"] ?: d[@"publisher_id"] ?: d[@"publisherId"];
        NSString *typ = d[@"type"];
        NSString *ident = d[@"id"] ?: d[@"data_id"] ?: d[@"dataId"];
        if (![pub isKindOfClass:[NSString class]]) pub = [pub description];
        if (![typ isKindOfClass:[NSString class]]) typ = [typ description];
        if (![ident isKindOfClass:[NSString class]]) ident = [ident description];
        if (pub.length == 0 || typ.length == 0 || ident.length == 0) {
            if (completion) completion(@[], nil);
            return;
        }

        ZPStream *s = [[ZPStream alloc] init];
        s.provider = @"Vibix";
        s.externalID = [NSString stringWithFormat:@"%@|%@|%@", pub, typ, ident];
        // Следующий шаг — /api/v1/publisher/videos/<publisherId>/<dataType> (см. APK).
        s.urlString = [NSString stringWithFormat:@"https://vibix.org/api/v1/publisher/videos/%@/%@", pub, typ];
        s.title = [d[@"name"] isKindOfClass:[NSString class]] ? d[@"name"] : @"Vibix";
        s.quality = @"";
        if (completion) completion(@[s], nil);
    }] resume];
}


#pragma mark - VeoVeo

- (void)listVeoVeoForItem:(ZPCatalogItem *)item completion:(ZPStreamCompletion)completion {
    if (!item.kpId || [item.kpId integerValue] <= 0) {
        if (completion) completion(@[], [NSError errorWithDomain:@"ZPStream" code:-60 userInfo:@{NSLocalizedDescriptionKey: @"VeoVeo: нужен kinopoisk_id"}]);
        return;
    }
    NSString *q = [NSString stringWithFormat:@"kp=%ld", (long)[item.kpId integerValue]];
    __weak typeof(self) weakSelf = self;
    [[ZPAPIClient sharedClient] veoveoLookupWithQuery:q completion:^(NSDictionary *json, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        NSNumber *veoId = [json isKindOfClass:[NSDictionary class]] ? json[@"id"] : nil;
        if (![veoId isKindOfClass:[NSNumber class]] && ![veoId isKindOfClass:[NSString class]]) {
            if (completion) completion(@[], error);
            return;
        }
        NSString *urlStr = [NSString stringWithFormat:@"https://api.rstprgapipt.com/balancer-api/proxy/playlists/catalog-api/episodes?content-id=%@", veoId];
        [strongSelf getData:urlStr headers:@{@"Referer": @"https://veoveo.tv/"} completion:^(NSData *data, NSError *e2) {
            if (e2 || !data) { if (completion) completion(@[], e2); return; }
            id arr = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            NSMutableArray *streams = [NSMutableArray array];
            if ([arr isKindOfClass:[NSArray class]]) {
                for (NSDictionary *ep in (NSArray *)arr) {
                    if (![ep isKindOfClass:[NSDictionary class]]) continue;
                    NSString *epTitle = [ep[@"title"] isKindOfClass:[NSString class]] ? ep[@"title"] : @"";
                    NSArray *vars = ep[@"episodeVariants"];
                    if (![vars isKindOfClass:[NSArray class]]) continue;
                    for (NSDictionary *v in vars) {
                        if (![v isKindOfClass:[NSDictionary class]]) continue;
                        NSString *fp = v[@"filepath"];
                        if (![fp isKindOfClass:[NSString class]] || fp.length == 0) continue;
                        ZPStream *st = [[ZPStream alloc] init];
                        st.provider = @"VeoVeo";
                        st.urlString = fp;
                        NSString *vtitle = [v[@"title"] isKindOfClass:[NSString class]] ? v[@"title"] : @"";
                        NSMutableString *t = [NSMutableString string];
                        if (epTitle.length) [t appendString:epTitle];
                        if (vtitle.length) { if (t.length) [t appendString:@" · "]; [t appendString:vtitle]; }
                        st.title = t;
                        st.quality = [v[@"streamQuality"] isKindOfClass:[NSString class]] ? v[@"streamQuality"] : @"";
                        [streams addObject:st];
                    }
                }
            }
            if (completion) completion(streams, nil);
        }];
    }];
}

@end
