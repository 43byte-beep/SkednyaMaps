#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>

extern NSString * const SKTilesNeedReloadNotification;

@interface SKTileLoader : NSObject
+ (instancetype)shared;
+ (instancetype)sharedLoader;

@property (nonatomic, assign) BOOL darkModeEnabled;
@property (nonatomic, assign) BOOL offlineModeEnabled;
@property (nonatomic, assign) BOOL autoDeleteOnExit;
@property (nonatomic, assign) NSInteger serverIndex;
@property (nonatomic, copy) NSString *customServerTemplate;
@property (nonatomic, assign) NSInteger downloadTileLimit;

+ (NSInteger)totalServerCount;
+ (NSString *)serverNameAtIndex:(NSInteger)index;
+ (NSString *)serverURLTemplateAtIndex:(NSInteger)index;

+ (UIImage *)cachedTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z;
+ (void)loadTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z completion:(void (^)(UIImage *image))completion;
+ (UIImage *)tileForX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z;

- (UIImage *)cachedTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z;
- (void)sk_loadTileX:(NSInteger)x y:(NSInteger)y z:(NSInteger)z completion:(void (^)(UIImage *image))completion;
- (NSString *)currentServerDisplayName;
- (void)clearMemoryCacheAndNotify;
- (void)downloadRegionWithCenter:(CLLocationCoordinate2D)center
                        baseZoom:(NSInteger)baseZoom
                        progress:(void (^)(float progress, NSInteger done, NSInteger total))progress
                      completion:(void (^)(NSInteger downloadedCount))completion;
- (void)wipeAllCachedTiles;
@end
