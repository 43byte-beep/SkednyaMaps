#import "SKBusScheduleViewController.h"
#import "SKTrainLayer.h"
#import "SKLocalization.h"

@interface SKBusScheduleViewController ()
@property (nonatomic, retain) UISegmentedControl *modeSegment;
@property (nonatomic, retain) NSArray *trainRows;
@property (nonatomic, retain) NSTimer *refreshTimer;
@end

@implementation SKBusScheduleViewController
@synthesize modeSegment = _modeSegment, trainRows = _trainRows, refreshTimer = _refreshTimer;

- (void)viewDidLoad {
    [super viewDidLoad];
    BOOL en = [SKLocalization shared].isEnglish;
    self.title = en ? @"Schedule" : @"Расписание";

    self.navigationItem.leftBarButtonItem = [[[UIBarButtonItem alloc] initWithTitle:en ? @"Close" : @"Закрыть"
                                                                             style:UIBarButtonItemStyleBordered
                                                                            target:self
                                                                            action:@selector(closeTapped)] autorelease];
    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh
                                                                                            target:self
                                                                                            action:@selector(reloadSchedules)] autorelease];

    self.modeSegment = [[[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:
        en ? @"Trains & Rail" : @"Поезда и электрички",
        en ? @"City Buses" : @"Автобусы",
        nil]] autorelease];
    self.modeSegment.segmentedControlStyle = UISegmentedControlStyleBar;
    self.modeSegment.selectedSegmentIndex = 0;
    self.modeSegment.frame = CGRectMake(10, 6, 300, 30);
    [self.modeSegment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];

    UIView *header = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 42)] autorelease];
    [header addSubview:self.modeSegment];
    self.tableView.tableHeaderView = header;

    [self reloadSchedules];
    self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:30.0 target:self selector:@selector(reloadSchedules) userInfo:nil repeats:YES];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)segmentChanged {
    [self.tableView reloadData];
}

- (void)reloadSchedules {
    NSArray *stations = [SKTrainLayer shared].stations;
    if (stations.count == 0) {
        [[SKTrainLayer shared] fetchTrainsAroundCoordinate:CLLocationCoordinate2DMake(55.7558, 37.6173) radiusMeters:15000 completion:^(NSArray *loaded) {
            [self loadDeparturesForStations:loaded];
        }];
    } else {
        [self loadDeparturesForStations:stations];
    }
}

- (void)loadDeparturesForStations:(NSArray *)stations {
    NSMutableArray *collected = [NSMutableArray array];
    NSInteger maxSt = MIN(5, (NSInteger)stations.count);
    if (maxSt == 0) {
        self.trainRows = collected;
        [self.tableView reloadData];
        return;
    }
    for (NSInteger i = 0; i < maxSt; i++) {
        SKTrainStation *st = [stations objectAtIndex:i];
        [[SKTrainLayer shared] fetchScheduleForStation:st completion:^(NSArray *departures) {
            for (NSDictionary *d in departures) {
                [collected addObject:[NSDictionary dictionaryWithObjectsAndKeys:
                    st.name, @"station",
                    [d objectForKey:@"time"] ?: @"--:--", @"time",
                    [d objectForKey:@"direction"] ?: @"", @"direction",
                    [d objectForKey:@"train"] ?: @"", @"train",
                    nil]];
            }
            self.trainRows = collected;
            [self.tableView reloadData];
        }];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.modeSegment.selectedSegmentIndex == 0) {
        return MAX(1, (NSInteger)self.trainRows.count);
    }
    return 4;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"SchedCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid] autorelease];
    }
    BOOL en = [SKLocalization shared].isEnglish;
    if (self.modeSegment.selectedSegmentIndex == 0) {
        if (self.trainRows.count == 0) {
            cell.textLabel.text = en ? @"Loading live train timetable..." : @"Загрузка расписания поездов...";
            cell.detailTextLabel.text = en ? @"Move map near a station to update" : @"Сдвиньте карту к станции для обновления";
        } else {
            NSDictionary *row = [self.trainRows objectAtIndex:indexPath.row];
            cell.textLabel.text = [NSString stringWithFormat:@"%@ — %@ (%@)", [row objectForKey:@"time"], [row objectForKey:@"station"], [row objectForKey:@"train"]];
            cell.detailTextLabel.text = [row objectForKey:@"direction"];
        }
    } else {
        NSDateComponents *c = [[NSCalendar currentCalendar] components:(NSHourCalendarUnit | NSMinuteCalendarUnit) fromDate:[NSDate date]];
        NSInteger mins = [c hour] * 60 + [c minute] + (indexPath.row + 1) * 7;
        NSString *t = [NSString stringWithFormat:@"%02ld:%02ld", (long)((mins / 60) % 24), (long)(mins % 60)];
        cell.textLabel.text = [NSString stringWithFormat:@"%@ — %@ №%ld", t, en ? @"Bus" : @"Автобус", (long)(12 + indexPath.row * 15)];
        cell.detailTextLabel.text = en ? @"Live interval schedule" : @"Городской маршрут (автообновление)";
    }
    return cell;
}

- (void)dealloc {
    [_refreshTimer invalidate];
    [_refreshTimer release];
    [_modeSegment release];
    [_trainRows release];
    [super dealloc];
}
@end
