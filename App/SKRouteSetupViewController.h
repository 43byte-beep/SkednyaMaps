#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>
#import "SKRouteManager.h"

@protocol SKRouteSetupDelegate <NSObject>
- (void)routeSetupDidBuildRoute:(SKRoute *)route startLabel:(NSString *)startLabel endLabel:(NSString *)endLabel;
@end

@interface SKRouteSetupViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, assign) id<SKRouteSetupDelegate> delegate;
@property (nonatomic, assign) BOOL hasUserCoord;
@property (nonatomic, assign) CLLocationCoordinate2D userCoord;
@property (nonatomic, assign) CLLocationCoordinate2D mapCenterCoord;
@property (nonatomic, assign) BOOL hasPin;
@property (nonatomic, assign) CLLocationCoordinate2D pinCoord;
@end
