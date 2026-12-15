#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>

@interface SKSavedPlace : NSObject
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *address;
@property (nonatomic, assign) CLLocationCoordinate2D coordinate;
@end

@interface SKSavedPlacesManager : NSObject
+ (instancetype)shared;
- (NSArray *)allPlaces;
- (SKSavedPlace *)homePlace;
- (SKSavedPlace *)workPlace;
- (void)savePlaceWithId:(NSString *)identifier label:(NSString *)label address:(NSString *)address coordinate:(CLLocationCoordinate2D)coord;
- (void)removePlaceWithId:(NSString *)identifier;
@end
