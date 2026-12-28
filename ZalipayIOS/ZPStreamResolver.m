//
//  ZPStreamResolver.m
//  ZalipayIOS
//

#import "ZPStreamResolver.h"

@implementation ZPStream
@end

@interface ZPStreamResolver ()
@property (nonatomic, strong) NSURLSession *session;
@end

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
    NSArray *hosts = @[
        @[@"https://api.bhcesh.me", @"4c250f7ac0a8c8a658c789186b9a58a5"],
        @[@"https://apicollaps.cc", @"0763bbaae9b9aab3bdd731c918773bd2"]
    ];
    [self tryHostAtIndex:0 hosts:hosts item:item lastError:nil completion:completion];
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

@end
