#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>

typedef NS_ENUM(NSInteger, SKTransportMode) {
    SKTransportDriving = 0,
    SKTransportWalking = 1,
    SKTransportCycling = 2
};

@interface SKRouteStep : NSObject
@property (nonatomic, copy) NSString *instruction;
@property (nonatomic, copy) NSString *arrowSymbol;
@property (nonatomic, assign) CLLocationDistance distanceMeters;
@property (nonatomic, assign) CLLocationCoordinate2D coordinate;
@end

@interface SKRoute : NSObject
@property (nonatomic, retain) NSArray *polylinePoints;
@property (nonatomic, retain) NSArray *steps;
@property (nonatomic, assign) CLLocationDistance totalDistanceMeters;
@property (nonatomic, assign) NSTimeInterval totalDurationSeconds;
@property (nonatomic, assign) CLLocationCoordinate2D startCoordinate;
@property (nonatomic, assign) CLLocationCoordinate2D endCoordinate;
@end

@interface SKRouteManager : NSObject
+ (instancetype)shared;

@property (nonatomic, retain, readonly) SKRoute *activeRoute;
@property (nonatomic, assign, readonly) BOOL isNavigating;

- (void)geocodeQuery:(NSString *)query
       nearCoordinate:(CLLocationCoordinate2D)near
           completion:(void (^)(CLLocationCoordinate2D coord, NSString *displayName, BOOL found))completion;

- (void)calculateRouteFrom:(CLLocationCoordinate2D)fromCoord
                        to:(CLLocationCoordinate2D)toCoord
                      mode:(SKTransportMode)mode
                completion:(void (^)(SKRoute *route, NSError *error))completion;

- (void)startTurnByTurnNavigationWithRoute:(SKRoute *)route
                              onStepUpdate:(void (^)(SKRouteStep *step, CLLocationDistance distanceToTurn))onStepUpdate
                                 onReroute:(void (^)(void))onReroute;
- (void)stopNavigation;
- (void)updateUserLocation:(CLLocation *)location;
@end
