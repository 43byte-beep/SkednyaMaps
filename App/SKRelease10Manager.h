#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>

extern NSString * const SKRelease10ThemeDidChangeNotification;

@interface SKRelease10Manager : NSObject
+ (instancetype)shared;

// 256 MB RAM & Security
- (void)configureLowMemoryEnvironment;
- (NSString *)sanitizedCacheFilenameForKey:(NSString *)rawKey;
- (BOOL)isSafeHTTPURL:(NSURL *)url;
- (NSDictionary *)safeJSONDictionaryFromData:(NSData *)data;
- (NSArray *)safeJSONArrayFromData:(NSData *)data;

// Map Compression (default OFF)
@property (nonatomic, assign) BOOL mapCompressionEnabled;
- (UIImage *)processImageForLowRAMAndCompression:(UIImage *)img;

// FPS Counter (default OFF, 4 corners: 0=TopLeft, 1=TopRight, 2=BottomLeft, 3=BottomRight)
@property (nonatomic, assign) BOOL fpsEnabled;
@property (nonatomic, assign) NSInteger fpsPosition;

// Cache Stats
- (void)computeCacheStatsWithCompletion:(void (^)(NSUInteger fileCount, unsigned long long totalBytes))completion;

// Reverse Geocoding (Street + District)
- (void)reverseGeocodeCoordinate:(CLLocationCoordinate2D)coord
                      completion:(void (^)(NSString *formattedAddress))completion;

// JSON Themes
@property (nonatomic, copy) NSString *activeThemeJSON;
- (NSDictionary *)parsedThemeDictionary;
- (UIColor *)themeColorForKey:(NSString *)key fallback:(UIColor *)fallback;
- (BOOL)applyThemeJSONString:(NSString *)jsonStr error:(NSString **)outError;
- (void)resetThemeToDefault;

// Export / Import Settings
- (NSString *)exportAllSettingsJSON;
- (BOOL)importAllSettingsFromJSON:(NSString *)jsonStr error:(NSString **)outError;

// GitHub Update Check
- (void)checkForUpdatesFromPresenter:(UIViewController *)presenter;
+ (BOOL)useOpenGLES1;
+ (void)setUseOpenGLES1:(BOOL)enabled;
+ (void)applyThemeToButton:(UIButton *)btn bgColor:(UIColor *)bg textColor:(UIColor *)fg;
@end
