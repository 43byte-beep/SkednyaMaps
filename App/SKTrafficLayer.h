#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>

typedef NS_ENUM(NSInteger, SKTrafficEventType) {
    SKTrafficEventAccident,
    SKTrafficEventRoadworks,
    SKTrafficEventCamera,
    SKTrafficEventHeavyTraffic
};

@interface SKTrafficEvent : NSObject
@property (nonatomic, assign) SKTrafficEventType type;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) CLLocationCoordinate2D coordinate;
@property (nonatomic, assign) NSInteger congestionLevel;
@end

@interface SKTrafficLayer : NSObject
+ (instancetype)shared;
@property (nonatomic, retain, readonly) NSArray *events;
@property (nonatomic, assign, readonly) NSInteger cityTrafficScore;

- (void)refreshTrafficAround:(CLLocationCoordinate2D)coord completion:(void (^)(NSArray *events, NSInteger score))completion;
- (void)reportUserEventAt:(CLLocationCoordinate2D)coord type:(SKTrafficEventType)type comment:(NSString *)comment;
@end
