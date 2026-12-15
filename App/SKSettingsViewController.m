#import "SKSettingsViewController.h"
#import "SKServerListViewController.h"
#import "SKTileLoader.h"
#import "SKLocalization.h"
#import "SKMapView.h"
#import "SKRelease10Manager.h"

NSString * const SKSettingsChangedNotification = @"SKSettingsChangedNotification";

@interface SKSettingsViewController () <UIAlertViewDelegate>
@property (nonatomic, retain) UIView *defaultTableBgView;
@property (nonatomic, retain) UIColor *defaultTableBgColor;
@property (nonatomic, copy) NSString *cacheStatsText;
@property (nonatomic, assign) NSInteger activeAlertTag;
@end

@implementation SKSettingsViewController
@synthesize defaultTableBgView = _defaultTableBgView;
@synthesize defaultTableBgColor = _defaultTableBgColor;
@synthesize cacheStatsText = _cacheStatsText;
@synthesize activeAlertTag = _activeAlertTag;

+ (BOOL)showsAirplanes {
    if (![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowAirplanes"]) return YES;
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowAirplanes"];
}

+ (BOOL)showsBuses {
    if (![[NSUserDefaults standardUserDefaults] objectForKey:@"SK_ShowBuses"]) return YES;
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"SK_ShowBuses"];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [SKLocalization shared].isEnglish ? @"Settings (v1.0)" : @"Настройки (v1.0)";
    self.navigationItem.leftBarButtonItem = nil;
    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(dismissSettings)] autorelease];

    self.defaultTableBgView = self.tableView.backgroundView;
    self.defaultTableBgColor = self.tableView.backgroundColor;
    self.cacheStatsText = [SKLocalization shared].isEnglish ? @"Calculating..." : @"Подсчет...";

    [self applyThemeStyling];
    [self buildSecretFooter];
    [self refreshCacheStats];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.leftBarButtonItem = nil;
    self.title = [SKLocalization shared].isEnglish ? @"Settings (v1.0)" : @"Настройки (v1.0)";
    [self applyThemeStyling];
    [self refreshCacheStats];
    [self.tableView reloadData];
}

- (void)refreshCacheStats {
    BOOL en = [SKLocalization shared].isEnglish;
    [[SKRelease10Manager shared] computeCacheStatsWithCompletion:^(NSUInteger fileCount, unsigned long long totalBytes) {
        double mb = (double)totalBytes / (1024.0 * 1024.0);
        self.cacheStatsText = [NSString stringWithFormat:en ? @"%lu tiles (%.2f MB)" : @"%lu тайлов (%.2f МБ)",
                               (unsigned long)fileCount, mb];
        [self.tableView reloadData];
    }];
}

- (void)applyThemeStyling {
    BOOL dark = [SKTileLoader shared].darkModeEnabled;
    SKRelease10Manager *r10 = [SKRelease10Manager shared];
    UIColor *customBg = [r10 themeColorForKey:@"bg" fallback:nil];

    if (customBg) {
        self.tableView.backgroundView = nil;
        self.tableView.backgroundColor = customBg;
        self.tableView.separatorColor = [r10 themeColorForKey:@"border" fallback:[UIColor darkGrayColor]];
        self.navigationController.navigationBar.barStyle = dark ? UIBarStyleBlack : UIBarStyleDefault;
    } else if (dark) {
        self.tableView.backgroundView = nil;
        self.tableView.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1.0];
        self.tableView.separatorColor = [UIColor colorWithWhite:0.28 alpha:1.0];
        self.navigationController.navigationBar.barStyle = UIBarStyleBlack;
    } else {
        self.tableView.backgroundView = self.defaultTableBgView;
        self.tableView.backgroundColor = self.defaultTableBgColor ?: [UIColor groupTableViewBackgroundColor];
        self.tableView.separatorColor = [UIColor lightGrayColor];
        self.navigationController.navigationBar.barStyle = UIBarStyleDefault;
    }
}

- (void)buildSecretFooter {
    const unsigned char enc[] = {0x38, 0x23, 0x7A, 0x23, 0x3B, 0x31, 0x28, 0x2F, 0x2E, 0x35, 0x33, 0x7A, 0x72, 0x60};
    size_t len = sizeof(enc);
    char buf[32];
    for (size_t i = 0; i < len; i++) {
        buf[i] = (char)(enc[i] ^ 0x5A);
    }
    buf[len] = 0;

    UIView *footer = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 30)] autorelease];
    footer.backgroundColor = [UIColor clearColor];
    UILabel *lbl = [[[UILabel alloc] initWithFrame:CGRectMake(10, 4, 300, 18)] autorelease];
    lbl.backgroundColor = [UIColor clearColor];
    lbl.textAlignment = NSTextAlignmentCenter;
    lbl.font = [UIFont systemFontOfSize:9.0];
    lbl.textColor = [UIColor colorWithWhite:0.50 alpha:0.80];
    lbl.text = [NSString stringWithFormat:@"SkednyaMaps 1.0 Release · %s", buf];
    [footer addSubview:lbl];
    self.tableView.tableFooterView = footer;
}

- (void)dismissSettings {
    [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 5;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    BOOL en = [SKLocalization shared].isEnglish;
    if (section == 0) return en ? @"Appearance, Language & Server" : @"Оформление, язык и сервер";
    if (section == 1) return en ? @"Performance & 256 MB RAM" : @"Производительность и 256 МБ ОЗУ";
    if (section == 2) return en ? @"Transport & Traffic" : @"Транспорт и пробки";
    if (section == 3) return en ? @"Offline Manager & Cache" : @"Офлайн-менеджер и кэш";
    return en ? @"JSON Themes, Backup & Updates" : @"JSON-темы, бэкап и обновления";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 4;
    if (section == 1) return 3;
    if (section == 2) return 4;
    if (section == 3) return 6;
    return 4;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"SKSettingsCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:cellId] autorelease];
    }
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.detailTextLabel.text = nil;

    BOOL dark = [SKTileLoader shared].darkModeEnabled;
    SKRelease10Manager *r10 = [SKRelease10Manager shared];

    UIColor *defaultCellBg = dark ? [UIColor colorWithWhite:0.20 alpha:1.0] : [UIColor whiteColor];
    UIColor *defaultText = dark ? [UIColor whiteColor] : [UIColor blackColor];
    cell.backgroundColor = [r10 themeColorForKey:@"cell" fallback:defaultCellBg];
    cell.textLabel.backgroundColor = [UIColor clearColor];
    cell.detailTextLabel.backgroundColor = [UIColor clearColor];
    cell.textLabel.textColor = [r10 themeColorForKey:@"text" fallback:defaultText];
    cell.detailTextLabel.textColor = [r10 themeColorForKey:@"accent" fallback:(dark ? [UIColor lightGrayColor] : [UIColor grayColor])];

    SKLocalization *loc = [SKLocalization shared];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    BOOL en = loc.isEnglish;

    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            cell.textLabel.text = en ? @"Dark Theme" : @"Темная тема";
            cell.accessoryView = [self switchWithTag:101 isOn:[SKTileLoader shared].darkModeEnabled];
        } else if (indexPath.row == 1) {
            cell.textLabel.text = en ? @"Snow Theme" : @"Тема со снегом";
            cell.accessoryView = [self switchWithTag:102 isOn:[ud boolForKey:@"SK_SnowTheme"]];
        } else if (indexPath.row == 2) {
            cell.textLabel.text = en ? @"Language (UI + Map)" : @"Язык (меню + карты)";
            UISegmentedControl *seg = [[[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:@"RU", @"EN", nil]] autorelease];
            seg.segmentedControlStyle = UISegmentedControlStyleBar;
            seg.selectedSegmentIndex = en ? 1 : 0;
            [seg addTarget:self action:@selector(languageChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = seg;
        } else {
            cell.textLabel.text = en ? @"Map Server (108)" : @"Сервер карт (108)";
            cell.detailTextLabel.text = [[SKTileLoader shared] currentServerDisplayName];
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    } else if (indexPath.section == 1) {
        if (indexPath.row == 0) {
            cell.textLabel.text = en ? @"Map Compression" : @"Сжатие карты";
            cell.accessoryView = [self switchWithTag:401 isOn:r10.mapCompressionEnabled];
        } else if (indexPath.row == 1) {
            cell.textLabel.text = en ? @"Show FPS" : @"Показывать FPS";
            cell.accessoryView = [self switchWithTag:402 isOn:r10.fpsEnabled];
        } else {
            cell.textLabel.text = en ? @"FPS Corner" : @"Где показывать FPS";
            NSArray *posNames = en
                ? [NSArray arrayWithObjects:@"Top-Left", @"Top-Right", @"Bot-Left", @"Bot-Right", nil]
                : [NSArray arrayWithObjects:@"Верх-лево", @"Верх-право", @"Низ-лево", @"Низ-право", nil];
            NSInteger idx = r10.fpsPosition;
            if (idx < 0 || idx >= (NSInteger)posNames.count) idx = 0;
            cell.detailTextLabel.text = [posNames objectAtIndex:idx];
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    } else if (indexPath.section == 2) {
        if (indexPath.row == 0) {
            cell.textLabel.text = en ? @"Trains & Rail" : @"Поезда и электрички";
            BOOL on = ![ud objectForKey:@"SK_ShowTrains"] || [ud boolForKey:@"SK_ShowTrains"];
            cell.accessoryView = [self switchWithTag:201 isOn:on];
        } else if (indexPath.row == 1) {
            cell.textLabel.text = en ? @"Traffic & Cameras" : @"Пробки и камеры";
            BOOL on = ![ud objectForKey:@"SK_ShowTraffic"] || [ud boolForKey:@"SK_ShowTraffic"];
            cell.accessoryView = [self switchWithTag:202 isOn:on];
        } else if (indexPath.row == 2) {
            cell.textLabel.text = en ? @"Airplanes" : @"Самолеты";
            cell.accessoryView = [self switchWithTag:203 isOn:[SKSettingsViewController showsAirplanes]];
        } else {
            cell.textLabel.text = en ? @"Buses" : @"Автобусы";
            cell.accessoryView = [self switchWithTag:204 isOn:[SKSettingsViewController showsBuses]];
        }
    } else if (indexPath.section == 3) {
        if (indexPath.row == 0) {
            cell.textLabel.text = en ? @"Cache Usage" : @"Занято в кэше";
            cell.detailTextLabel.text = self.cacheStatsText ?: @"...";
        } else if (indexPath.row == 1) {
            cell.textLabel.text = en ? @"Offline Mode" : @"Оффлайн-режим";
            cell.accessoryView = [self switchWithTag:301 isOn:[SKTileLoader shared].offlineModeEnabled];
        } else if (indexPath.row == 2) {
            cell.textLabel.text = en ? @"Custom Tile Count" : @"Сколько тайлов скачать";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%ld", (long)[SKTileLoader shared].downloadTileLimit];
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row == 3) {
            cell.textLabel.text = en ? @"Download Area Now" : @"Скачать карту области";
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row == 4) {
            cell.textLabel.text = en ? @"Clear Tile Cache" : @"Очистить кэш карт";
            cell.textLabel.textColor = [UIColor colorWithRed:0.90 green:0.25 blue:0.25 alpha:1.0];
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
        } else {
            cell.textLabel.text = en ? @"Auto-delete on exit" : @"Автоудаление при выходе";
            cell.accessoryView = [self switchWithTag:302 isOn:[SKTileLoader shared].autoDeleteOnExit];
        }
    } else {
        if (indexPath.row == 0) {
            cell.textLabel.text = en ? @"JSON Theme" : @"JSON-тема оформления";
            cell.detailTextLabel.text = r10.activeThemeJSON.length > 0 ? (en ? @"Active" : @"Активна") : (en ? @"Default" : @"Стандарт");
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = en ? @"Export Settings (JSON)" : @"Сохранить / экспорт настроек";
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row == 2) {
            cell.textLabel.text = en ? @"Import Settings (JSON)" : @"Импорт настроек из буфера";
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else {
            cell.textLabel.text = en ? @"Check for Updates" : @"Проверить обновления";
            cell.detailTextLabel.text = @"v1.0";
            cell.selectionStyle = UITableViewCellSelectionStyleBlue;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    }
    return cell;
}

- (UISwitch *)switchWithTag:(NSInteger)tag isOn:(BOOL)isOn {
    UISwitch *sw = [[[UISwitch alloc] initWithFrame:CGRectZero] autorelease];
    sw.tag = tag;
    sw.on = isOn;
    [sw addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];
    return sw;
}

- (void)switchToggled:(UISwitch *)sender {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    SKRelease10Manager *r10 = [SKRelease10Manager shared];
    switch (sender.tag) {
        case 101:
            [SKTileLoader shared].darkModeEnabled = sender.isOn;
            [self applyThemeStyling];
            [self.tableView reloadData];
            break;
        case 102:
            [ud setBool:sender.isOn forKey:@"SK_SnowTheme"];
            break;
        case 201:
            [ud setBool:sender.isOn forKey:@"SK_ShowTrains"];
            break;
        case 202:
            [ud setBool:sender.isOn forKey:@"SK_ShowTraffic"];
            break;
        case 203:
            [ud setBool:sender.isOn forKey:@"SK_ShowAirplanes"];
            break;
        case 204:
            [ud setBool:sender.isOn forKey:@"SK_ShowBuses"];
            break;
        case 301:
            [SKTileLoader shared].offlineModeEnabled = sender.isOn;
            break;
        case 302:
            [SKTileLoader shared].autoDeleteOnExit = sender.isOn;
            break;
        case 401:
            r10.mapCompressionEnabled = sender.isOn;
            [[SKTileLoader shared] clearMemoryCacheAndNotify];
            break;
        case 402:
            r10.fpsEnabled = sender.isOn;
            break;
        default:
            break;
    }
    [ud synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
}

- (void)languageChanged:(UISegmentedControl *)sender {
    NSString *lang = (sender.selectedSegmentIndex == 1) ? @"en" : @"ru";
    SKLocalization *loc = [SKLocalization shared];
    if ([loc respondsToSelector:@selector(setCurrentLanguage:)]) {
        [loc performSelector:@selector(setCurrentLanguage:) withObject:lang];
    } else if ([loc respondsToSelector:@selector(setLanguage:)]) {
        [loc performSelector:@selector(setLanguage:) withObject:lang];
    }
    [[NSUserDefaults standardUserDefaults] setObject:lang forKey:@"SK_Language"];
    [[NSUserDefaults standardUserDefaults] synchronize];

    // Switch default map server to English Carto Voyager when EN is selected, or back to OSM DE for RU
    SKTileLoader *tl = [SKTileLoader shared];
    if ([lang isEqualToString:@"en"] && tl.serverIndex == 0) {
        for (NSInteger i = 0; i < [SKTileLoader totalServerCount]; i++) {
            NSString *url = [[SKTileLoader serverURLTemplateAtIndex:i] lowercaseString];
            if ([url rangeOfString:@"cartocdn"].location != NSNotFound || [url rangeOfString:@"wikimedia"].location != NSNotFound) {
                tl.serverIndex = i;
                break;
            }
        }
    } else if ([lang isEqualToString:@"ru"]) {
        NSString *cur = [[SKTileLoader serverURLTemplateAtIndex:tl.serverIndex] lowercaseString];
        if ([cur rangeOfString:@"cartocdn"].location != NSNotFound) {
            tl.serverIndex = 0;
        }
    }
    [tl clearMemoryCacheAndNotify];

    self.title = [SKLocalization shared].isEnglish ? @"Settings (v1.0)" : @"Настройки (v1.0)";
    [self refreshCacheStats];
    [self.tableView reloadData];
    [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    BOOL en = [SKLocalization shared].isEnglish;
    SKRelease10Manager *r10 = [SKRelease10Manager shared];

    if (indexPath.section == 0 && indexPath.row == 3) {
        SKServerListViewController *vc = [[[SKServerListViewController alloc] initWithStyle:UITableViewStylePlain] autorelease];
        [self.navigationController pushViewController:vc animated:YES];
    } else if (indexPath.section == 1 && indexPath.row == 2) {
        self.activeAlertTag = 502;
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"FPS Position" : @"Позиция счетчика FPS"
                                                      message:en ? @"Choose screen corner:" : @"Выберите угол экрана:"
                                                     delegate:self
                                            cancelButtonTitle:en ? @"Cancel" : @"Отмена"
                                            otherButtonTitles:
                            en ? @"Top-Left" : @"Верх-лево",
                            en ? @"Top-Right" : @"Верх-право",
                            en ? @"Bottom-Left" : @"Низ-лево",
                            en ? @"Bottom-Right" : @"Низ-право",
                            nil] autorelease];
        [av show];
    } else if (indexPath.section == 3 && indexPath.row == 2) {
        // Custom tile download count input
        self.activeAlertTag = 501;
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Custom Tile Limit" : @"Сколько тайлов скачать"
                                                      message:en ? @"Enter custom number of tiles (1 - 25000):" : @"Введите свое число тайлов (от 1 до 25000):"
                                                     delegate:self
                                            cancelButtonTitle:en ? @"Cancel" : @"Отмена"
                                            otherButtonTitles:en ? @"Save" : @"Сохранить", nil] autorelease];
        av.alertViewStyle = UIAlertViewStylePlainTextInput;
        UITextField *tf = [av textFieldAtIndex:0];
        tf.keyboardType = UIKeyboardTypeNumberPad;
        tf.text = [NSString stringWithFormat:@"%ld", (long)[SKTileLoader shared].downloadTileLimit];
        [av show];
    } else if (indexPath.section == 3 && indexPath.row == 3) {
        double lat = [[NSUserDefaults standardUserDefaults] doubleForKey:@"SK_LastMapLat"];
        double lon = [[NSUserDefaults standardUserDefaults] doubleForKey:@"SK_LastMapLon"];
        NSInteger z = [[NSUserDefaults standardUserDefaults] integerForKey:@"SK_LastMapZoom"];
        if (lat == 0 && lon == 0) { lat = 54.3141; lon = 48.4031; z = 13; }
        CLLocationCoordinate2D center = CLLocationCoordinate2DMake(lat, lon);

        UIAlertView *progAlert = [[[UIAlertView alloc] initWithTitle:en ? @"Downloading Tiles..." : @"Загрузка карты..."
                                                             message:@"0%"
                                                            delegate:nil
                                                   cancelButtonTitle:nil
                                                   otherButtonTitles:nil] autorelease];
        [progAlert show];

        [[SKTileLoader shared] downloadRegionWithCenter:center baseZoom:z progress:^(float progress, NSInteger done, NSInteger total) {
            progAlert.message = [NSString stringWithFormat:@"%.0f%% (%ld / %ld)", progress * 100.0f, (long)done, (long)total];
        } completion:^(NSInteger downloadedCount) {
            [progAlert dismissWithClickedButtonIndex:0 animated:YES];
            [self refreshCacheStats];
            UIAlertView *av = [[[UIAlertView alloc] initWithTitle:@"SkednyaMaps 1.0"
                                                          message:[NSString stringWithFormat:en ? @"Cached tiles: %ld" : @"Скачано тайлов: %ld", (long)downloadedCount]
                                                         delegate:nil
                                                cancelButtonTitle:@"OK"
                                                otherButtonTitles:nil] autorelease];
            [av show];
        }];
    } else if (indexPath.section == 3 && indexPath.row == 4) {
        [[SKTileLoader shared] wipeAllCachedTiles];
        [self refreshCacheStats];
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:@"SkednyaMaps 1.0"
                                                      message:en ? @"Tile cache cleared." : @"Кэш карт полностью очищен."
                                                     delegate:nil
                                            cancelButtonTitle:@"OK"
                                            otherButtonTitles:nil] autorelease];
        [av show];
    } else if (indexPath.section == 4 && indexPath.row == 0) {
        // JSON Theme selector / custom JSON paste
        self.activeAlertTag = 503;
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"JSON Themes" : @"JSON-темы"
                                                      message:en ? @"Select preset or paste JSON from clipboard:" : @"Выберите тему или вставьте JSON из буфера:"
                                                     delegate:self
                                            cancelButtonTitle:en ? @"Cancel" : @"Отмена"
                                            otherButtonTitles:
                            en ? @"Reset Default" : @"Сбросить стандарт",
                            @"Cyber Neon (JSON)",
                            @"OLED Pitch Black (JSON)",
                            en ? @"Paste JSON from Clipboard" : @"Вставить JSON из буфера",
                            nil] autorelease];
        [av show];
    } else if (indexPath.section == 4 && indexPath.row == 1) {
        // Export settings to clipboard
        NSString *exported = [r10 exportAllSettingsJSON];
        [UIPasteboard generalPasteboard].string = exported;
        UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Settings Saved" : @"Настройки сохранены"
                                                      message:en ? @"Settings JSON copied to clipboard!" : @"JSON всех настроек скопирован в буфер обмена!"
                                                     delegate:nil
                                            cancelButtonTitle:@"OK"
                                            otherButtonTitles:nil] autorelease];
        [av show];
    } else if (indexPath.section == 4 && indexPath.row == 2) {
        // Import settings from clipboard
        NSString *clip = [UIPasteboard generalPasteboard].string;
        NSString *err = nil;
        if ([r10 importAllSettingsFromJSON:clip error:&err]) {
            [self applyThemeStyling];
            [self.tableView reloadData];
            [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
            UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Import Success" : @"Импорт выполнен"
                                                          message:en ? @"Settings restored from JSON!" : @"Настройки успешно восстановлены из JSON!"
                                                         delegate:nil
                                                cancelButtonTitle:@"OK"
                                                otherButtonTitles:nil] autorelease];
            [av show];
        } else {
            UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Import Error" : @"Ошибка импорта"
                                                          message:err ?: @"Invalid JSON"
                                                         delegate:nil
                                                cancelButtonTitle:@"OK"
                                                otherButtonTitles:nil] autorelease];
            [av show];
        }
    } else if (indexPath.section == 4 && indexPath.row == 3) {
        [r10 checkForUpdatesFromPresenter:self];
    }
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex == alertView.cancelButtonIndex) return;
    BOOL en = [SKLocalization shared].isEnglish;
    SKRelease10Manager *r10 = [SKRelease10Manager shared];

    if (self.activeAlertTag == 501) {
        UITextField *tf = [alertView textFieldAtIndex:0];
        NSInteger val = [tf.text integerValue];
        if (val < 1) val = 1;
        if (val > 25000) val = 25000;
        [SKTileLoader shared].downloadTileLimit = val;
        [self.tableView reloadData];
    } else if (self.activeAlertTag == 502) {
        NSInteger pos = buttonIndex - 1;
        if (pos >= 0 && pos <= 3) {
            r10.fpsPosition = pos;
            [self.tableView reloadData];
            [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
        }
    } else if (self.activeAlertTag == 503) {
        if (buttonIndex == 1) {
            [r10 resetThemeToDefault];
        } else if (buttonIndex == 2) {
            [SKTileLoader shared].darkModeEnabled = YES;
            [r10 applyThemeJSONString:@"{\"bg\":\"#090D16\",\"cell\":\"#111827\",\"text\":\"#E0F2FE\",\"accent\":\"#38BDF8\",\"border\":\"#1E3A8A\",\"panelBg\":\"#090D16DD\"}" error:nil];
        } else if (buttonIndex == 3) {
            [SKTileLoader shared].darkModeEnabled = YES;
            [r10 applyThemeJSONString:@"{\"bg\":\"#000000\",\"cell\":\"#0A0A0A\",\"text\":\"#FFFFFF\",\"accent\":\"#22C55E\",\"border\":\"#262626\",\"panelBg\":\"#000000E6\"}" error:nil];
        } else if (buttonIndex == 4) {
            NSString *clip = [UIPasteboard generalPasteboard].string;
            NSString *err = nil;
            if (![r10 applyThemeJSONString:clip error:&err]) {
                UIAlertView *av = [[[UIAlertView alloc] initWithTitle:en ? @"Theme Error" : @"Ошибка JSON-темы"
                                                              message:err ?: @"Invalid JSON"
                                                             delegate:nil
                                                    cancelButtonTitle:@"OK"
                                                    otherButtonTitles:nil] autorelease];
                [av show];
            }
        }
        [self applyThemeStyling];
        [self.tableView reloadData];
        [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
    }
}

- (void)dealloc {
    [_defaultTableBgView release];
    [_defaultTableBgColor release];
    [_cacheStatsText release];
    [super dealloc];
}
@end
