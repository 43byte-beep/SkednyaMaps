#import "SKRouteSetupViewController.h"
#import "SKSavedPlacesManager.h"
#import "SKLocalization.h"
#import "SKTileLoader.h"
#import <QuartzCore/QuartzCore.h>

@interface SKRouteSetupViewController ()
@property (nonatomic, retain) UITextField *fromField;
@property (nonatomic, retain) UITextField *toField;
@property (nonatomic, retain) UISegmentedControl *modeSegment;
@property (nonatomic, retain) UIButton *goButton;
@property (nonatomic, retain) UIActivityIndicatorView *spinner;

@property (nonatomic, assign) BOOL hasCustomFromCoord;
@property (nonatomic, assign) CLLocationCoordinate2D chosenFromCoord;
@property (nonatomic, assign) BOOL hasCustomToCoord;
@property (nonatomic, assign) CLLocationCoordinate2D chosenToCoord;
@end

@implementation SKRouteSetupViewController
@synthesize delegate = _delegate, hasUserCoord = _hasUserCoord, userCoord = _userCoord, mapCenterCoord = _mapCenterCoord, hasPin = _hasPin, pinCoord = _pinCoord;
@synthesize fromField = _fromField, toField = _toField, modeSegment = _modeSegment, goButton = _goButton, spinner = _spinner;
@synthesize hasCustomFromCoord = _hasCustomFromCoord, chosenFromCoord = _chosenFromCoord, hasCustomToCoord = _hasCustomToCoord, chosenToCoord = _chosenToCoord;

- (void)viewDidLoad {
    [super viewDidLoad];
    BOOL en = [SKLocalization shared].isEnglish;
    BOOL dark = [SKTileLoader shared].darkModeEnabled;

    self.title = en ? @"Route" : @"Маршрут";
    self.view.backgroundColor = dark ? [UIColor colorWithWhite:0.14 alpha:1.0] : [UIColor groupTableViewBackgroundColor];

    self.navigationItem.leftBarButtonItem = [[[UIBarButtonItem alloc] initWithTitle:en ? @"Close" : @"Закрыть"
                                                                             style:UIBarButtonItemStyleBordered
                                                                            target:self
                                                                            action:@selector(closeTapped)] autorelease];

    CGFloat w = self.view.bounds.size.width;

    // Откуда
    self.fromField = [self makeFieldWithFrame:CGRectMake(12, 12, w - 24, 34) placeholder:en ? @"From: address or coordinates" : @"Откуда: адрес или координаты"];
    [self.view addSubview:self.fromField];

    UIView *fromChips = [self makeChipsRowAtY:50 isFrom:YES];
    [self.view addSubview:fromChips];

    // Куда
    self.toField = [self makeFieldWithFrame:CGRectMake(12, 86, w - 24, 34) placeholder:en ? @"To: address or coordinates" : @"Куда: адрес или координаты"];
    [self.view addSubview:self.toField];

    UIView *toChips = [self makeChipsRowAtY:124 isFrom:NO];
    [self.view addSubview:toChips];

    // Режим транспорта
    self.modeSegment = [[[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:
        en ? @"Car" : @"Авто",
        en ? @"Walk" : @"Пешком",
        en ? @"Bike" : @"Вело",
        nil]] autorelease];
    self.modeSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    self.modeSegment.selectedSegmentIndex = 0;
    self.modeSegment.frame = CGRectMake(12, 162, w - 24, 30);
    [self.view addSubview:self.modeSegment];

    // Кнопка Построить
    self.goButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.goButton.frame = CGRectMake(12, 202, w - 24, 40);
    self.goButton.backgroundColor = [UIColor colorWithRed:0.10 green:0.52 blue:0.92 alpha:1.0];
    self.goButton.layer.cornerRadius = 8.0;
    self.goButton.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [self.goButton setTitle:en ? @"Build Route" : @"Построить маршрут" forState:UIControlStateNormal];
    [self.goButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.goButton addTarget:self action:@selector(buildTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.goButton];

    self.spinner = [[[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite] autorelease];
    self.spinner.center = CGPointMake(w - 34, 222);
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    // Автозаполнение по умолчанию
    if (self.hasUserCoord) {
        self.fromField.text = en ? @"My GPS Location" : @"Моё местоположение (GPS)";
        self.hasCustomFromCoord = YES;
        self.chosenFromCoord = self.userCoord;
    } else {
        self.fromField.text = en ? @"Map Center" : @"Центр карты";
        self.hasCustomFromCoord = YES;
        self.chosenFromCoord = self.mapCenterCoord;
    }

    if (self.hasPin) {
        self.toField.text = en ? @"Pin on Map" : @"Пин на карте";
        self.hasCustomToCoord = YES;
        self.chosenToCoord = self.pinCoord;
    } else {
        [self.toField becomeFirstResponder];
    }
}

- (UITextField *)makeFieldWithFrame:(CGRect)frame placeholder:(NSString *)ph {
    UITextField *tf = [[[UITextField alloc] initWithFrame:frame] autorelease];
    tf.borderStyle = UITextBorderStyleRoundedRect;
    tf.font = [UIFont systemFontOfSize:13.5];
    tf.placeholder = ph;
    tf.clearButtonMode = UITextFieldViewModeWhileEditing;
    tf.returnKeyType = UIReturnKeyGo;
    tf.delegate = self;
    return tf;
}

- (UIView *)makeChipsRowAtY:(CGFloat)y isFrom:(BOOL)isFrom {
    BOOL en = [SKLocalization shared].isEnglish;
    CGFloat w = self.view.bounds.size.width;
    UIView *row = [[[UIView alloc] initWithFrame:CGRectMake(12, y, w - 24, 26)] autorelease];

    NSArray *titles = isFrom
        ? [NSArray arrayWithObjects:en ? @"GPS" : @"GPS", en ? @"Center" : @"Центр", en ? @"Home" : @"Дом", en ? @"Work" : @"Работа", nil]
        : [NSArray arrayWithObjects:en ? @"Pin" : @"Пин", en ? @"Center" : @"Центр", en ? @"Home" : @"Дом", en ? @"Work" : @"Работа", nil];

    CGFloat cw = (row.bounds.size.width - 12.0) / 4.0;
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.frame = CGRectMake(i * (cw + 4.0), 0, cw, 25);
        b.backgroundColor = [UIColor colorWithWhite:0.35 alpha:0.9];
        b.layer.cornerRadius = 5.0;
        b.titleLabel.font = [UIFont boldSystemFontOfSize:11];
        [b setTitle:[titles objectAtIndex:i] forState:UIControlStateNormal];
        [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        b.tag = (isFrom ? 100 : 200) + i;
        [b addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
        [row addSubview:b];
    }
    return row;
}

- (void)chipTapped:(UIButton *)sender {
    BOOL en = [SKLocalization shared].isEnglish;
    BOOL isFrom = (sender.tag < 200);
    NSInteger idx = sender.tag % 100;

    CLLocationCoordinate2D coord = CLLocationCoordinate2DMake(0, 0);
    NSString *label = nil;

    if (isFrom && idx == 0) {
        if (!self.hasUserCoord) {
            [self showMsg:en ? @"GPS signal not locked yet" : @"GPS-сигнал ещё не получен"];
            return;
        }
        coord = self.userCoord;
        label = en ? @"GPS" : @"GPS";
    } else if (!isFrom && idx == 0) {
        if (!self.hasPin) {
            [self showMsg:en ? @"No pin placed on map" : @"На карте не поставлен пин"];
            return;
        }
        coord = self.pinCoord;
        label = en ? @"Pin" : @"Пин";
    } else if (idx == 1) {
        coord = self.mapCenterCoord;
        label = en ? @"Center" : @"Центр карты";
    } else if (idx == 2) {
        SKSavedPlace *h = [[SKSavedPlacesManager shared] homePlace];
        if (!h) {
            [self showMsg:en ? @"Save Home first" : @"Сначала сохраните «Дом»"];
            return;
        }
        coord = h.coordinate;
        label = en ? @"Home" : @"Дом";
    } else if (idx == 3) {
        SKSavedPlace *w = [[SKSavedPlacesManager shared] workPlace];
        if (!w) {
            [self showMsg:en ? @"Save Work first" : @"Сначала сохраните «Работа»"];
            return;
        }
        coord = w.coordinate;
        label = en ? @"Work" : @"Работа";
    }

    if (isFrom) {
        self.fromField.text = label;
        self.chosenFromCoord = coord;
        self.hasCustomFromCoord = YES;
    } else {
        self.toField.text = label;
        self.chosenToCoord = coord;
        self.hasCustomToCoord = YES;
    }
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    if (textField == self.fromField) self.hasCustomFromCoord = NO;
    if (textField == self.toField) self.hasCustomToCoord = NO;
    return YES;
}

- (BOOL)textFieldShouldClear:(UITextField *)textField {
    if (textField == self.fromField) self.hasCustomFromCoord = NO;
    if (textField == self.toField) self.hasCustomToCoord = NO;
    return YES;
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self buildTapped];
    return YES;
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)showMsg:(NSString *)msg {
    UIAlertView *av = [[[UIAlertView alloc] initWithTitle:@"SkednyaMaps" message:msg delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil] autorelease];
    [av show];
}

- (void)buildTapped {
    [self.fromField resignFirstResponder];
    [self.toField resignFirstResponder];
    BOOL en = [SKLocalization shared].isEnglish;

    if (self.fromField.text.length == 0 || self.toField.text.length == 0) {
        [self showMsg:en ? @"Enter start and destination" : @"Укажите точки «Откуда» и «Куда»"];
        return;
    }

    self.goButton.enabled = NO;
    [self.spinner startAnimating];

    void (^resolveDestination)(CLLocationCoordinate2D, NSString *) = ^(CLLocationCoordinate2D startC, NSString *startName) {
        if (self.hasCustomToCoord) {
            [self finishRouteFrom:startC startName:startName to:self.chosenToCoord endName:self.toField.text];
        } else {
            [[SKRouteManager shared] geocodeQuery:self.toField.text nearCoordinate:startC completion:^(CLLocationCoordinate2D coord, NSString *displayName, BOOL found) {
                if (!found) {
                    self.goButton.enabled = YES;
                    [self.spinner stopAnimating];
                    [self showMsg:en ? @"Destination not found" : @"Адрес назначения не найден"];
                    return;
                }
                [self finishRouteFrom:startC startName:startName to:coord endName:self.toField.text];
            }];
        }
    };

    if (self.hasCustomFromCoord) {
        resolveDestination(self.chosenFromCoord, self.fromField.text);
    } else {
        [[SKRouteManager shared] geocodeQuery:self.fromField.text nearCoordinate:self.mapCenterCoord completion:^(CLLocationCoordinate2D coord, NSString *displayName, BOOL found) {
            if (!found) {
                self.goButton.enabled = YES;
                [self.spinner stopAnimating];
                [self showMsg:en ? @"Start address not found" : @"Начальный адрес не найден"];
                return;
            }
            resolveDestination(coord, self.fromField.text);
        }];
    }
}

- (void)finishRouteFrom:(CLLocationCoordinate2D)fromC
              startName:(NSString *)sName
                     to:(CLLocationCoordinate2D)toC
                endName:(NSString *)eName {
    SKTransportMode mode = (SKTransportMode)self.modeSegment.selectedSegmentIndex;
    [[SKRouteManager shared] calculateRouteFrom:fromC to:toC mode:mode completion:^(SKRoute *route, NSError *error) {
        self.goButton.enabled = YES;
        [self.spinner stopAnimating];
        if (!route) return;
        if ([self.delegate respondsToSelector:@selector(routeSetupDidBuildRoute:startLabel:endLabel:)]) {
            [self.delegate routeSetupDidBuildRoute:route startLabel:sName endLabel:eName];
        }
        [self dismissViewControllerAnimated:YES completion:nil];
    }];
}

- (void)dealloc {
    [_fromField release];
    [_toField release];
    [_modeSegment release];
    [_goButton release];
    [_spinner release];
    [super dealloc];
}
@end
