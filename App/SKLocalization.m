#import "SKLocalization.h"

NSString * const SKLanguageDidChangeNotification = @"SKLanguageDidChangeNotification";

NSString *SKL(NSString *key) {
    if (!key) return @"";
    return [[SKLocalization shared] stringForKey:key];
}

@implementation SKLocalization

@synthesize currentLanguage = _currentLanguage;

+ (instancetype)shared {
    static SKLocalization *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SKLocalization alloc] init];
    });
    return instance;
}

+ (instancetype)sharedInstance {
    return [self shared];
}

- (instancetype)init {
    if ((self = [super init])) {
        NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"SK_Language"];
        _currentLanguage = [(saved ?: @"ru") copy];
    }
    return self;
}

- (void)setCurrentLanguage:(NSString *)currentLanguage {
    if (![_currentLanguage isEqualToString:currentLanguage]) {
        [_currentLanguage release];
        _currentLanguage = [currentLanguage copy];
        [[NSUserDefaults standardUserDefaults] setObject:_currentLanguage forKey:@"SK_Language"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [[NSNotificationCenter defaultCenter] postNotificationName:SKLanguageDidChangeNotification object:nil];
    }
}

- (BOOL)isEnglish {
    return [self.currentLanguage isEqualToString:@"en"];
}

- (NSString *)acceptLanguageHeader {
    return self.isEnglish ? @"en-US,en;q=0.9" : @"ru-RU,ru;q=0.9";
}

- (NSString *)overpassNameTag {
    return self.isEnglish ? @"name:en" : @"name";
}

- (NSString *)localizedStringForKey:(NSString *)key {
    return [self stringForKey:key];
}

- (NSString *)stringForKey:(NSString *)key {
    if (!key) return @"";
    static NSDictionary *dict = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        dict = [[NSDictionary alloc] initWithObjectsAndKeys:
            [NSDictionary dictionaryWithObjectsAndKeys:@"Поиск места или адреса...", @"ru", @"Search place or address...", @"en", nil], @"search_placeholder",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Дом", @"ru", @"Home", @"en", nil], @"home",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Работа", @"ru", @"Work", @"en", nil], @"work",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Темная тема", @"ru", @"Dark Theme", @"en", nil], @"dark_theme",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Тема со снегом", @"ru", @"Snow Effect", @"en", nil], @"snow_theme",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Оффлайн-режим", @"ru", @"Offline Mode", @"en", nil], @"offline_mode",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Скачать область карты", @"ru", @"Download Map Region", @"en", nil], @"download_area",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Автоудаление карты при выходе", @"ru", @"Auto-delete Map on Exit", @"en", nil], @"auto_delete",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Поезда и электрички", @"ru", @"Trains & Rail", @"en", nil], @"trains",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Пробки и события", @"ru", @"Traffic & Incidents", @"en", nil], @"traffic",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Язык карты и приложения", @"ru", @"App & Map Language", @"en", nil], @"language",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Поехали", @"ru", @"Navigate", @"en", nil], @"route_go",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Расписание обновлено", @"ru", @"Schedule updated", @"en", nil], @"schedule_updated",

            // Строки интерфейса из Beta 3
            [NSDictionary dictionaryWithObjectsAndKeys:@"Расписание", @"ru", @"Schedule", @"en", nil], @"Расписание",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Ищу...", @"ru", @"Locating...", @"en", nil], @"Ищу...",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Где я", @"ru", @"Where am I", @"en", nil], @"Где я",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Настройки", @"ru", @"Settings", @"en", nil], @"Настройки",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Найти место или адрес", @"ru", @"Search place or address", @"en", nil], @"Найти место или адрес",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Закрыть", @"ru", @"Close", @"en", nil], @"Закрыть",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Готово", @"ru", @"Done", @"en", nil], @"Готово",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Отмена", @"ru", @"Cancel", @"en", nil], @"Отмена",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Автобусы", @"ru", @"Buses", @"en", nil], @"Автобусы",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Самолеты", @"ru", @"Airplanes", @"en", nil], @"Самолеты",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Рестораны", @"ru", @"Restaurants", @"en", nil], @"Рестораны",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Остановка", @"ru", @"Stop", @"en", nil], @"Остановка",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Маршрут", @"ru", @"Route", @"en", nil], @"Маршрут",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Ошибка", @"ru", @"Error", @"en", nil], @"Ошибка",
            [NSDictionary dictionaryWithObjectsAndKeys:@"Ничего не найдено", @"ru", @"Nothing found", @"en", nil], @"Ничего не найдено",
            nil];
    });
    NSDictionary *entry = [dict objectForKey:key];
    NSString *val = [entry objectForKey:self.currentLanguage];
    return val ?: key;
}

- (void)dealloc {
    [_currentLanguage release];
    [super dealloc];
}
@end
