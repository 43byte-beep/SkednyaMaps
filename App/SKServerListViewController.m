#import "SKServerListViewController.h"
#import "SKTileLoader.h"
#import "SKLocalization.h"
#import "SKSettingsViewController.h"

@interface SKServerListViewController ()
@property (nonatomic, retain) UISearchBar *searchBar;
@property (nonatomic, retain) NSArray *filteredIndices;
@end

@implementation SKServerListViewController
@synthesize searchBar = _searchBar;
@synthesize filteredIndices = _filteredIndices;

- (void)viewDidLoad {
    [super viewDidLoad];
    BOOL en = [SKLocalization shared].isEnglish;
    NSInteger total = [SKTileLoader totalServerCount];
    self.title = en ? [NSString stringWithFormat:@"Servers (%ld)", (long)total]
                    : [NSString stringWithFormat:@"Серверы (%ld)", (long)total];

    self.searchBar = [[[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, 320, 44)] autorelease];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = en ? @"Search 108 map servers..." : @"Поиск среди 108 серверов...";
    self.tableView.tableHeaderView = self.searchBar;

    BOOL dark = [SKTileLoader shared].darkModeEnabled;
    if (dark) {
        self.tableView.backgroundView = nil;
        self.tableView.backgroundColor = [UIColor colorWithWhite:0.14 alpha:1.0];
        self.tableView.separatorColor = [UIColor colorWithWhite:0.28 alpha:1.0];
        self.searchBar.barStyle = UIBarStyleBlack;
    }

    [self rebuildFilteredListWithQuery:@""];
}

- (void)rebuildFilteredListWithQuery:(NSString *)query {
    NSInteger total = [SKTileLoader totalServerCount];
    NSMutableArray *arr = [NSMutableArray arrayWithCapacity:total];
    NSString *q = [[query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    for (NSInteger i = 0; i < total; i++) {
        if (q.length == 0) {
            [arr addObject:[NSNumber numberWithInteger:i]];
        } else {
            NSString *name = [[SKTileLoader serverNameAtIndex:i] lowercaseString];
            NSString *url = [[SKTileLoader serverURLTemplateAtIndex:i] lowercaseString];
            if ([name rangeOfString:q].location != NSNotFound || [url rangeOfString:q].location != NSNotFound) {
                [arr addObject:[NSNumber numberWithInteger:i]];
            }
        }
    }
    self.filteredIndices = arr;
    [self.tableView reloadData];
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    [self rebuildFilteredListWithQuery:searchText];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 1;
    return (NSInteger)self.filteredIndices.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    BOOL en = [SKLocalization shared].isEnglish;
    if (section == 0) return en ? @"Custom Server" : @"Пользовательский сервер";
    return en ? @"Available Map Servers (108)" : @"Доступные серверы карт (108)";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"SKServerCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid] autorelease];
    }

    BOOL dark = [SKTileLoader shared].darkModeEnabled;
    BOOL en = [SKLocalization shared].isEnglish;
    cell.backgroundColor = dark ? [UIColor colorWithWhite:0.20 alpha:1.0] : [UIColor whiteColor];
    cell.textLabel.backgroundColor = [UIColor clearColor];
    cell.detailTextLabel.backgroundColor = [UIColor clearColor];
    cell.textLabel.textColor = dark ? [UIColor whiteColor] : [UIColor blackColor];
    cell.detailTextLabel.textColor = dark ? [UIColor lightGrayColor] : [UIColor grayColor];
    cell.textLabel.font = [UIFont boldSystemFontOfSize:13.5];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:10.5];

    NSInteger activeIdx = [SKTileLoader shared].serverIndex;

    if (indexPath.section == 0) {
        cell.textLabel.text = en ? @"Custom URL ({z}/{x}/{y})..." : @"Свой URL ({z}/{x}/{y})...";
        cell.detailTextLabel.text = [SKTileLoader shared].customServerTemplate ?: @"http://...";
        cell.accessoryType = (activeIdx == -1) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryDisclosureIndicator;
    } else {
        NSInteger srvIdx = [[self.filteredIndices objectAtIndex:indexPath.row] integerValue];
        cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)(srvIdx + 1), [SKTileLoader serverNameAtIndex:srvIdx]];
        cell.detailTextLabel.text = [SKTileLoader serverURLTemplateAtIndex:srvIdx];
        cell.accessoryType = (activeIdx == srvIdx) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [self.searchBar resignFirstResponder];
    BOOL en = [SKLocalization shared].isEnglish;

    if (indexPath.section == 0) {
        UIAlertView *inp = [[[UIAlertView alloc] initWithTitle:en ? @"Custom Tile URL" : @"Свой URL сервера"
                                                       message:@"http://example.com/{z}/{x}/{y}.png"
                                                      delegate:self
                                             cancelButtonTitle:en ? @"Cancel" : @"Отмена"
                                             otherButtonTitles:@"OK", nil] autorelease];
        inp.alertViewStyle = UIAlertViewStylePlainTextInput;
        [inp textFieldAtIndex:0].text = [SKTileLoader shared].customServerTemplate ?: @"http://tile.openstreetmap.de/tiles/osmde/{z}/{x}/{y}.png";
        [inp show];
    } else {
        NSInteger srvIdx = [[self.filteredIndices objectAtIndex:indexPath.row] integerValue];
        [SKTileLoader shared].serverIndex = srvIdx;
        [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex == alertView.cancelButtonIndex) return;
    NSString *url = [alertView textFieldAtIndex:0].text;
    if (url.length > 5) {
        [SKTileLoader shared].customServerTemplate = url;
        [SKTileLoader shared].serverIndex = -1;
        [[NSNotificationCenter defaultCenter] postNotificationName:SKSettingsChangedNotification object:nil];
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)dealloc {
    [_searchBar release];
    [_filteredIndices release];
    [super dealloc];
}
@end
