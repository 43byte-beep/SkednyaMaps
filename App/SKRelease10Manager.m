#import <QuartzCore/QuartzCore.h>
#import "SKRelease10Manager.h"
#import "SKTileLoader.h"
#import "SKLocalization.h"

NSString * const SKRelease10ThemeDidChangeNotification = @"SKRelease10ThemeDidChangeNotification";

@implementation SKRelease10Manager

+ (instancetype)shared {
    static SKRelease10Manager *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[SKRelease10Manager alloc] init];
    });
    return inst;
}

- (void)configureLowMemoryEnvironment {
    NSURLCache *shared = [NSURLCache sharedURLCache];
    [shared setMemoryCapacity:512 * 1024];
    [shared setDiskCapacity:4 * 1024 * 1024];
}

// Security Fix: Path Traversal sanitization
- (NSString *)sanitizedCacheFilenameForKey:(NSString *)rawKey {
    if (![rawKey isKindOfClass:[NSString class]] || rawKey.length == 0) {
        return @"v5_invalid.tile";
    }
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-"];
    NSMutableString *clean = [NSMutableString stringWithCapacity:rawKey.length];
    for (NSUInteger i = 0; i < rawKey.length; i++) {
        unichar c = [rawKey characterAtIndex:i];
        if ([allowed characterIsMember:c]) {
            [clean appendFormat:@"%C", c];
        } else {
            [clean appendString:@"_"];
        }
    }
    while ([clean rangeOfString:@".."].location != NSNotFound) {
        [clean replaceOccurrencesOfString:@".." withString:@"_" options:0 range:NSMakeRange(0, clean.length)];
    }
    if (clean.length > 120) {
        return [clean substringToIndex:120];
    }
    return clean;
}

// Security Fix: Validate URL scheme & host
- (BOOL)isSafeHTTPURL:(NSURL *)url {
    if (![url isKindOfClass:[NSURL class]]) return NO;
    NSString *scheme = [[url scheme] lowercaseString];
    if (![scheme isEqualToString:@"http"] && ![scheme isEqualToString:@"https"]) return NO;
    NSString *host = [[url host] lowercaseString];
    if (host.length == 0 || [host isEqualToString:@"localhost"] || [host hasPrefix:@"127."] || [host hasPrefix:@"169.254."]) {
        return NO;
    }
    return YES;
}

// Security Fix: Strict JSON validation against NSNull / Captive Portal HTML crashes
- (NSDictionary *)safeJSONDictionaryFromData:(NSData *)data {
    if (![data isKindOfClass:[NSData class]] || data.length == 0 || data.length > 4 * 1024 * 1024) return nil;
    NSError *err = nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
    if (err || ![obj isKindOfClass:[NSDictionary class]]) return nil;
    return (NSDictionary *)obj;
}

- (NSArray *)safeJSONArrayFromData:(NSData *)data {
    if (![data isKindOfClass:[NSData class]] || data.length == 0 || data.length > 4 * 1024 * 1024) return nil;
    NSError *err = nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
    if (err || ![obj isKindOfClass:[NSArray class]]) return nil;
    return (NSArray *)obj;
}

#pragma mark - Map Compression (Default OFF)

- (BOOL)mapCompressionEnabled {
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_MapCompression"];
}

- (void)setMapCompressionEnabled:(BOOL)mapCompressionEnabled {
    [[NSUserDefaults standardUserDefaults] setBool:mapCompressionEnabled forKey:@"SK_MapCompression"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (UIImage *)processImageForLowRAMAndCompression:(UIImage *)img {
    if (!img) return nil;
    if (!self.mapCompressionEnabled) return img;
    @autoreleasepool {
        NSData *jpg = UIImageJPEGRepresentation(img, 0.42f);
        if (jpg && jpg.length > 0) {
            UIImage *compressed = [UIImage imageWithData:jpg];
            if (compressed) return compressed;
        }
    }
    return img;
}

#pragma mark - FPS Counter (Default OFF)

- (BOOL)fpsEnabled {
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowFPS"];
}

- (void)setFpsEnabled:(BOOL)fpsEnabled {
    [[NSUserDefaults standardUserDefaults] setBool:fpsEnabled forKey:@"SK_ShowFPS"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSInteger)fpsPosition {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"SK_FPSPosition"];
}

- (void)setFpsPosition:(NSInteger)fpsPosition {
    [[NSUserDefaults standardUserDefaults] setInteger:fpsPosition forKey:@"SK_FPSPosition"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

#pragma mark - Cache Stats

- (void)computeCacheStatsWithCompletion:(void (^)(NSUInteger fileCount, unsigned long long totalBytes))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSArray *paths = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
        NSString *cacheDir = paths.count > 0 ? [paths objectAtIndex:0] : NSTemporaryDirectory();
        NSArray *files = [fm contentsOfDirectoryAtPath:cacheDir error:nil];
        NSUInteger count = 0;
        unsigned long long bytes = 0;
        for (NSString *fn in files) {
            if ([fn hasPrefix:@"v5_"] || [fn hasSuffix:@".png"] || [fn hasSuffix:@".jpg"] || [fn hasSuffix:@".tile"]) {
                NSString *full = [cacheDir stringByAppendingPathComponent:fn];
                NSDictionary *attrs = [fm attributesOfItemAtPath:full error:nil];
                if (attrs) {
                    count++;
                    bytes += [attrs fileSize];
                }
            }
        }
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(count, bytes);
            });
        }
    });
}

#pragma mark - Reverse Geocoding (Street + District)

- (void)reverseGeocodeCoordinate:(CLLocationCoordinate2D)coord
                      completion:(void (^)(NSString *formattedAddress))completion {
    BOOL en = [SKLocalization shared].isEnglish;
    NSString *lang = en ? @"en" : @"ru";
    NSString *urlStr = [NSString stringWithFormat:
                        @"https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=%.6f&lon=%.6f&zoom=18&addressdetails=1&accept-language=%@",
                        coord.latitude, coord.longitude, lang];
    NSURL *url = [NSURL URLWithString:urlStr];
    if (![self isSafeHTTPURL:url]) {
        if (completion) completion(nil);
        return;
    }

    // Security Fix: Do not persist GPS lookup in NSURLCache
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData
                                                   timeoutInterval:8.0];
    [req setValue:@"SkednyaMaps/1.0 (iOS 6)" forHTTPHeaderField:@"User-Agent"];

    [NSURLConnection sendAsynchronousRequest:req
                                       queue:[NSOperationQueue mainQueue]
                           completionHandler:^(NSURLResponse *response, NSData *data, NSError *connectionError) {
        NSDictionary *json = [self safeJSONDictionaryFromData:data];
        if (!json) {
            // Fallback HTTP for legacy iOS 6 without modern root CA
            NSString *httpStr = [urlStr stringByReplacingOccurrencesOfString:@"https://" withString:@"http://"];
            NSMutableURLRequest *httpReq = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:httpStr]
                                                                   cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData
                                                               timeoutInterval:8.0];
            [httpReq setValue:@"SkednyaMaps/1.0 (iOS 6)" forHTTPHeaderField:@"User-Agent"];
            [NSURLConnection sendAsynchronousRequest:httpReq
                                               queue:[NSOperationQueue mainQueue]
                                   completionHandler:^(NSURLResponse *r2, NSData *d2, NSError *e2) {
                NSString *parsed = [self extractAddressFromNominatimDict:[self safeJSONDictionaryFromData:d2] isEnglish:en];
                if (completion) completion(parsed);
            }];
            return;
        }
        NSString *parsed = [self extractAddressFromNominatimDict:json isEnglish:en];
        if (completion) completion(parsed);
    }];
}

- (NSString *)extractAddressFromNominatimDict:(NSDictionary *)json isEnglish:(BOOL)en {
    if (![json isKindOfClass:[NSDictionary class]]) return nil;
    NSDictionary *addr = [json objectForKey:@"address"];
    if (![addr isKindOfClass:[NSDictionary class]]) {
        id disp = [json objectForKey:@"display_name"];
        return [disp isKindOfClass:[NSString class]] ? disp : nil;
    }

    NSString *road = nil;
    NSArray *roadKeys = [NSArray arrayWithObjects:@"road", @"pedestrian", @"footway", @"street", @"square", @"place", nil];
    for (NSString *k in roadKeys) {
        id val = [addr objectForKey:k];
        if ([val isKindOfClass:[NSString class]] && [(NSString *)val length] > 0) {
            road = val;
            break;
        }
    }

    NSString *house = nil;
    id hn = [addr objectForKey:@"house_number"];
    if ([hn isKindOfClass:[NSString class]] && [(NSString *)hn length] > 0) {
        house = hn;
    }

    NSString *district = nil;
    NSArray *distKeys = [NSArray arrayWithObjects:@"city_district", @"suburb", @"borough", @"district", @"neighbourhood", @"quarter", nil];
    for (NSString *k in distKeys) {
        id val = [addr objectForKey:k];
        if ([val isKindOfClass:[NSString class]] && [(NSString *)val length] > 0) {
            district = val;
            break;
        }
    }

    NSString *city = nil;
    NSArray *cityKeys = [NSArray arrayWithObjects:@"city", @"town", @"village", @"state", nil];
    for (NSString *k in cityKeys) {
        id val = [addr objectForKey:k];
        if ([val isKindOfClass:[NSString class]] && [(NSString *)val length] > 0) {
            city = val;
            break;
        }
    }

    NSMutableArray *parts = [NSMutableArray array];
    if (road && house) {
        [parts addObject:[NSString stringWithFormat:@"%@, %@", road, house]];
    } else if (road) {
        [parts addObject:road];
    }
    if (district) {
        [parts addObject:district];
    }
    if (city && (!district || ![city isEqualToString:district])) {
        [parts addObject:city];
    }

    if (parts.count > 0) {
        return [parts componentsJoinedByString:@" · "];
    }
    id disp = [json objectForKey:@"display_name"];
    return [disp isKindOfClass:[NSString class]] ? disp : nil;
}

#pragma mark - JSON Themes

- (NSString *)activeThemeJSON {
    return [[NSUserDefaults standardUserDefaults] stringForKey:@"SK_CustomThemeJSON"];
}

- (void)setActiveThemeJSON:(NSString *)activeThemeJSON {
    if (activeThemeJSON.length > 0) {
        [[NSUserDefaults standardUserDefaults] setObject:activeThemeJSON forKey:@"SK_CustomThemeJSON"];
    } else {
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"SK_CustomThemeJSON"];
    }
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSDictionary *)parsedThemeDictionary {
    NSString *raw = self.activeThemeJSON;
    if (raw.length == 0) return nil;
    NSData *d = [raw dataUsingEncoding:NSUTF8StringEncoding];
    return [self safeJSONDictionaryFromData:d];
}

- (UIColor *)colorFromHex:(NSString *)hex {
    if (![hex isKindOfClass:[NSString class]]) return nil;
    NSString *clean = [[hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] stringByReplacingOccurrencesOfString:@"#" withString:@""];
    if (clean.length != 6 && clean.length != 8) return nil;
    unsigned int val = 0;
    NSScanner *sc = [NSScanner scannerWithString:clean];
    if (![sc scanHexInt:&val]) return nil;
    if (clean.length == 6) {
        return [UIColor colorWithRed:((val >> 16) & 0xFF) / 255.0
                               green:((val >> 8) & 0xFF) / 255.0
                                blue:(val & 0xFF) / 255.0
                               alpha:1.0];
    } else {
        return [UIColor colorWithRed:((val >> 24) & 0xFF) / 255.0
                               green:((val >> 16) & 0xFF) / 255.0
                                blue:((val >> 8) & 0xFF) / 255.0
                               alpha:(val & 0xFF) / 255.0];
    }
}

- (UIColor *)themeColorForKey:(NSString *)key fallback:(UIColor *)fallback {
    NSDictionary *dict = [self parsedThemeDictionary];
    if (!dict) return fallback;
    id hex = [dict objectForKey:key];
    UIColor *c = [self colorFromHex:hex];
    return c ?: fallback;
}

- (BOOL)applyThemeJSONString:(NSString *)jsonStr error:(NSString **)outError {
    if (![jsonStr isKindOfClass:[NSString class]] || jsonStr.length == 0) {
        if (outError) *outError = @"Empty JSON";
        return NO;
    }
    NSData *d = [jsonStr dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *dict = [self safeJSONDictionaryFromData:d];
    if (!dict) {
        if (outError) *outError = @"Invalid JSON object";
        return NO;
    }
    self.activeThemeJSON = jsonStr;
    [[NSNotificationCenter defaultCenter] postNotificationName:SKRelease10ThemeDidChangeNotification object:nil];
    return YES;
}

- (void)resetThemeToDefault {
    self.activeThemeJSON = nil;
    [[NSNotificationCenter defaultCenter] postNotificationName:SKRelease10ThemeDidChangeNotification object:nil];
}

#pragma mark - Export / Import Settings

- (NSString *)exportAllSettingsJSON {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    SKTileLoader *tl = [SKTileLoader shared];
    NSMutableDictionary *cfg = [NSMutableDictionary dictionary];
    [cfg setObject:@"1.0" forKey:@"appVersion"];
    [cfg setObject:[NSNumber numberWithBool:tl.darkModeEnabled] forKey:@"darkMode"];
    [cfg setObject:[NSNumber numberWithBool:[ud boolForKey:@"SK_SnowTheme"]] forKey:@"snowTheme"];
    [cfg setObject:[NSNumber numberWithInteger:tl.serverIndex] forKey:@"serverIndex"];
    [cfg setObject:[NSNumber numberWithBool:tl.offlineModeEnabled] forKey:@"offlineMode"];
    [cfg setObject:[NSNumber numberWithBool:tl.autoDeleteOnExit] forKey:@"autoDeleteOnExit"];
    [cfg setObject:[NSNumber numberWithInteger:tl.downloadTileLimit] forKey:@"downloadTileLimit"];
    [cfg setObject:[NSNumber numberWithBool:self.mapCompressionEnabled] forKey:@"mapCompression"];
    [cfg setObject:[NSNumber numberWithBool:self.fpsEnabled] forKey:@"fpsEnabled"];
    [cfg setObject:[NSNumber numberWithInteger:self.fpsPosition] forKey:@"fpsPosition"];
    [cfg setObject:([SKLocalization shared].isEnglish ? @"en" : @"ru") forKey:@"language"];
    if (self.activeThemeJSON.length > 0) {
        [cfg setObject:self.activeThemeJSON forKey:@"themeJSON"];
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:cfg options:NSJSONWritingPrettyPrinted error:nil];
    if (!data) return @"{}";
    return [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] autorelease];
}

- (BOOL)importAllSettingsFromJSON:(NSString *)jsonStr error:(NSString **)outError {
    if (![jsonStr isKindOfClass:[NSString class]] || jsonStr.length == 0) {
        if (outError) *outError = @"Clipboard is empty";
        return NO;
    }
    NSDictionary *cfg = [self safeJSONDictionaryFromData:[jsonStr dataUsingEncoding:NSUTF8StringEncoding]];
    if (!cfg) {
        if (outError) *outError = @"Invalid settings JSON";
        return NO;
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    SKTileLoader *tl = [SKTileLoader shared];

    id dark = [cfg objectForKey:@"darkMode"];
    if ([dark respondsToSelector:@selector(boolValue)]) tl.darkModeEnabled = [dark boolValue];

    id snow = [cfg objectForKey:@"snowTheme"];
    if ([snow respondsToSelector:@selector(boolValue)]) [ud setBool:[snow boolValue] forKey:@"SK_SnowTheme"];

    id srv = [cfg objectForKey:@"serverIndex"];
    if ([srv respondsToSelector:@selector(integerValue)]) {
        NSInteger idx = [srv integerValue];
        if (idx >= 0 && idx < [SKTileLoader totalServerCount]) tl.serverIndex = idx;
    }

    id off = [cfg objectForKey:@"offlineMode"];
    if ([off respondsToSelector:@selector(boolValue)]) tl.offlineModeEnabled = [off boolValue];

    id autoDel = [cfg objectForKey:@"autoDeleteOnExit"];
    if ([autoDel respondsToSelector:@selector(boolValue)]) tl.autoDeleteOnExit = [autoDel boolValue];

    id lim = [cfg objectForKey:@"downloadTileLimit"];
    if ([lim respondsToSelector:@selector(integerValue)]) {
        NSInteger v = [lim integerValue];
        if (v >= 1 && v <= 50000) tl.downloadTileLimit = v;
    }

    id comp = [cfg objectForKey:@"mapCompression"];
    if ([comp respondsToSelector:@selector(boolValue)]) self.mapCompressionEnabled = [comp boolValue];

    id fps = [cfg objectForKey:@"fpsEnabled"];
    if ([fps respondsToSelector:@selector(boolValue)]) self.fpsEnabled = [fps boolValue];

    id fpsPos = [cfg objectForKey:@"fpsPosition"];
    if ([fpsPos respondsToSelector:@selector(integerValue)]) {
        NSInteger p = [fpsPos integerValue];
        if (p >= 0 && p <= 3) self.fpsPosition = p;
    }

    id lang = [cfg objectForKey:@"language"];
    if ([lang isKindOfClass:[NSString class]] && ([lang isEqualToString:@"en"] || [lang isEqualToString:@"ru"])) {
        [SKLocalization shared].currentLanguage = lang;
        [ud setObject:lang forKey:@"SK_Language"];
    }

    id theme = [cfg objectForKey:@"themeJSON"];
    if ([theme isKindOfClass:[NSString class]]) {
        self.activeThemeJSON = theme;
    }

    [ud synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:SKRelease10ThemeDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] postNotificationName:SKTilesNeedReloadNotification object:nil];
    return YES;
}

#pragma mark - GitHub Update Check

- (void)checkForUpdatesFromPresenter:(UIViewController *)presenter {
    BOOL en = [SKLocalization shared].isEnglish;
    NSURL *url = [NSURL URLWithString:@"https://api.github.com/repos/43byte-beep/SkednyaMaps/releases/latest"];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData
                                                   timeoutInterval:8.0];
    [req setValue:@"SkednyaMaps/1.0" forHTTPHeaderField:@"User-Agent"];

    [NSURLConnection sendAsynchronousRequest:req
                                       queue:[NSOperationQueue mainQueue]
                           completionHandler:^(NSURLResponse *response, NSData *data, NSError *connectionError) {
        NSDictionary *json = [self safeJSONDictionaryFromData:data];
        NSString *tag = [json objectForKey:@"tag_name"];
        if (![tag isKindOfClass:[NSString class]] || tag.length == 0) {
            UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Updates" : @"Обновления"
                                                          message:en ? @"Current version: 1.0 (Release).\nCould not reach GitHub API right now." : @"Текущая версия: 1.0 (Release).\nНе удалось проверить GitHub (проверьте сеть или SSL)."
                                                         delegate:nil
                                                cancelButtonTitle:@"OK"
                                                otherButtonTitles:nil] autorelease];
            [av show];
            return;
        }
        NSString *cleanTag = [tag stringByReplacingOccurrencesOfString:@"v" withString:@""];
        BOOL isLatest = [cleanTag isEqualToString:@"1.0"] || [cleanTag isEqualToString:@"1.0.0"];
        NSString *msg = isLatest
            ? (en ? [NSString stringWithFormat:@"You are using the latest release (%@)!", tag]
                  : [NSString stringWithFormat:@"У вас установлена актуальная версия (%@)!", tag])
            : (en ? [NSString stringWithFormat:@"New version available: %@\nCurrent: 1.0\n\nDownload on GitHub: 43byte-beep/SkednyaMaps", tag]
                  : [NSString stringWithFormat:@"Доступна новая версия: %@\nТекущая: 1.0\n\nСкачать: github.com/43byte-beep/SkednyaMaps", tag]);
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Update Check" : @"Проверка обновлений"
                                                      message:msg
                                                     delegate:nil
                                            cancelButtonTitle:@"OK"
                                            otherButtonTitles:nil] autorelease];
        [av show];
    }];
}


+ (BOOL)useOpenGLES1 {
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"sk_use_opengl_es1"];
}

+ (void)setUseOpenGLES1:(BOOL)enabled {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:enabled forKey:@"sk_use_opengl_es1"];
    [ud synchronize];
}

+ (void)applyThemeToButton:(UIButton *)btn bgColor:(UIColor *)bg textColor:(UIColor *)fg {
    if (!btn) return;
    // На iOS 4-6 RoundedRect всегда рисует белое стекло; используем Custom + слой
    btn.backgroundColor = bg ? bg : [UIColor colorWithRed:0.14 green:0.16 blue:0.20 alpha:0.95];
    [btn setTitleColor:(fg ? fg : [UIColor whiteColor]) forState:UIControlStateNormal];
    btn.layer.cornerRadius = 8.0f;
    btn.layer.masksToBounds = YES;
    btn.layer.borderWidth = 1.0f;
    btn.layer.borderColor = [[UIColor colorWithWhite:1.0 alpha:0.18] CGColor];
}

@end
