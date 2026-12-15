#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>

@interface SKTrainStation : NSObject
@property (nonatomic, copy) NSString *stationId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) CLLocationCoordinate2D coordinate;
@property (nonatomic, copy) NSString *countryCode;
@property (nonatomic, retain) NSArray *departures;
@end

@interface SKTrainLayer : NSObject
+ (instancetype)shared;
@property (nonatomic, retain, readonly) NSArray *stations;
@property (nonatomic, retain) NSTimer *autoRefreshTimer;

- (void)startAutoScheduleUpdaterForCoordinate:(CLLocationCoordinate2D)coord;
- (void)fetchTrainsAroundCoordinate:(CLLocationCoordinate2D)coord
                       radiusMeters:(NSInteger)radius
                         completion:(void (^)(NSArray *stations))completion;
- (void)fetchScheduleForStation:(SKTrainStation *)station
                     completion:(void (^)(NSArray *departures))completion;
@end
