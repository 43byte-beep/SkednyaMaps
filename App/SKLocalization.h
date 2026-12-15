#import <Foundation/Foundation.h>

extern NSString * const SKLanguageDidChangeNotification;
FOUNDATION_EXPORT NSString *SKL(NSString *key);

@interface SKLocalization : NSObject
+ (instancetype)shared;
+ (instancetype)sharedInstance;
@property (nonatomic, copy) NSString *currentLanguage;
@property (nonatomic, readonly) BOOL isEnglish;
- (NSString *)stringForKey:(NSString *)key;
- (NSString *)localizedStringForKey:(NSString *)key;
- (NSString *)acceptLanguageHeader;
- (NSString *)overpassNameTag;
@end
